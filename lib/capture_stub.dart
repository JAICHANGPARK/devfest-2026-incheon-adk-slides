import 'dart:typed_data';

/// No-op capture sink stub for web and non-IO environments.
class SlideCaptureSink {
  SlideCaptureSink(String tag);

  void save(String name, Uint8List png) {}

  void log(String line) {}

  void finish() {}
}
