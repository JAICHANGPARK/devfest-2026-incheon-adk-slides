import 'dart:io' show HttpClient, Platform;

import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart'
    show EagerGestureRecognizer, OneSequenceGestureRecognizer;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Whether this platform embeds the native macOS `WKWebView` for live `adk web`.
bool get kSupportsNativeAdkWebView => Platform.isMacOS;

/// Probes the local `adk web` server bypassing any inherited `HTTP_PROXY` /
/// `HTTPS_PROXY` environment variables for loopback addresses.
Future<({bool reachable, String? detail})> probeAdkWebServer(String rawUrl) async {
  final parsed = Uri.tryParse(rawUrl.trim());
  if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) {
    return (reachable: false, detail: '올바른 URL 형식이 아닙니다: $rawUrl');
  }

  final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
  client.findProxy = (Uri uri) {
    final host = uri.host.toLowerCase();
    if (host == '127.0.0.1' || host == 'localhost' || host == '::1') {
      return 'DIRECT';
    }
    return HttpClient.findProxyFromEnvironment(uri);
  };

  try {
    final listAppsUri = parsed.replace(path: '/list-apps', query: null);
    final req = await client.getUrl(listAppsUri).timeout(const Duration(seconds: 2));
    final resp = await req.close().timeout(const Duration(seconds: 2));
    await resp.drain<void>();
    if (resp.statusCode >= 200 && resp.statusCode < 400) {
      return (reachable: true, detail: null);
    }

    final req2 = await client.getUrl(parsed).timeout(const Duration(seconds: 2));
    final resp2 = await req2.close().timeout(const Duration(seconds: 2));
    await resp2.drain<void>();
    if (resp2.statusCode >= 200 && resp2.statusCode < 400) {
      return (reachable: true, detail: null);
    }
    return (
      reachable: false,
      detail: 'HTTP ${resp.statusCode} 응답 (경로: ${listAppsUri.toString()})',
    );
  } catch (e) {
    return (reachable: false, detail: '$e');
  } finally {
    client.close(force: true);
  }
}

/// Native macOS `WKWebView` wrapper backed by `adk_web_view` PlatformView.
class AdkWebNativeView extends StatefulWidget {
  const AdkWebNativeView({
    super.key,
    required this.url,
    this.reloadNonce = 0,
    this.onLoadStart,
    this.onLoadFinish,
    this.onLoadError,
  });

  final String url;
  final int reloadNonce;
  final VoidCallback? onLoadStart;
  final VoidCallback? onLoadFinish;
  final ValueChanged<String>? onLoadError;

  @override
  State<AdkWebNativeView> createState() => _AdkWebNativeViewState();
}

class _AdkWebNativeViewState extends State<AdkWebNativeView> {
  MethodChannel? _channel;

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AdkWebNativeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.url != oldWidget.url ||
        widget.reloadNonce != oldWidget.reloadNonce) {
      _channel?.invokeMethod<void>('loadUrl', widget.url);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Platform.isMacOS) {
      return const SizedBox.shrink();
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        final primary = FocusManager.instance.primaryFocus;
        if (primary != null && primary.hasFocus) {
          primary.unfocus();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _channel?.invokeMethod<void>('focus');
            }
          });
        }
      },
      child: AppKitView(
        viewType: 'adk_web_view',
        creationParams: <String, Object?>{'url': widget.url},
        creationParamsCodec: const StandardMessageCodec(),
        gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
          Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
        },
        onPlatformViewCreated: (int id) {
          _channel?.setMethodCallHandler(null);
          final channel = MethodChannel('adk_web_view_$id');
          channel.setMethodCallHandler((MethodCall call) async {
            switch (call.method) {
              case 'onLoadStart':
                widget.onLoadStart?.call();
              case 'onLoadFinish':
                widget.onLoadFinish?.call();
              case 'onLoadError':
                widget.onLoadError?.call(
                  call.arguments?.toString() ?? 'Unknown error',
                );
            }
          });
          _channel = channel;
        },
      ),
    );
  }
}
