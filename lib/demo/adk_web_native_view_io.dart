import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Whether this platform embeds the native macOS `WKWebView` for live `adk web`.
bool get kSupportsNativeAdkWebView => Platform.isMacOS;

/// Native macOS `WKWebView` wrapper backed by `adk_web_view` PlatformView.
class AdkWebNativeView extends StatefulWidget {
  const AdkWebNativeView({
    super.key,
    required this.url,
    this.reloadNonce = 0,
  });

  final String url;
  final int reloadNonce;

  @override
  State<AdkWebNativeView> createState() => _AdkWebNativeViewState();
}

class _AdkWebNativeViewState extends State<AdkWebNativeView> {
  MethodChannel? _channel;

  @override
  void didUpdateWidget(covariant AdkWebNativeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.url != oldWidget.url) {
      _channel?.invokeMethod<void>('loadUrl', widget.url);
    } else if (widget.reloadNonce != oldWidget.reloadNonce) {
      _channel?.invokeMethod<void>('reload');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Platform.isMacOS) {
      return const SizedBox.shrink();
    }
    return AppKitView(
      viewType: 'adk_web_view',
      creationParams: <String, Object?>{'url': widget.url},
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: (int id) {
        _channel = MethodChannel('adk_web_view_$id');
      },
    );
  }
}
