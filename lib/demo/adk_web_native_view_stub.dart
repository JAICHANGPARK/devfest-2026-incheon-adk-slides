import 'package:material_ui/material_ui.dart';

/// Native `WKWebView` is not supported on Web targets.
const bool kSupportsNativeAdkWebView = false;

/// Web stub for [probeAdkWebServer].
Future<({bool reachable, String? detail})> probeAdkWebServer(String rawUrl) async =>
    (reachable: false, detail: 'Web platform does not support direct loopback probe');

/// Stub placeholder when `dart:io` is unavailable.
class AdkWebNativeView extends StatelessWidget {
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
  Widget build(BuildContext context) => const SizedBox.shrink();
}
