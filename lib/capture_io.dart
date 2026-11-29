import 'dart:io';
import 'dart:typed_data';

/// Writes captured slide PNGs into a sandbox-safe temporary folder and signals
/// host scripts via `CAPTURE_DONE <path>` before exiting cleanly.
class SlideCaptureSink {
  SlideCaptureSink(String tag)
    : _dir = Directory('${Directory.systemTemp.path}/adk_slides_capture/$tag') {
    _dir.createSync(recursive: true);
    for (final entity in _dir.listSync()) {
      if (entity is File && entity.path.endsWith('.png')) {
        entity.deleteSync();
      }
    }
  }

  final Directory _dir;

  void save(String name, Uint8List png) {
    File('${_dir.path}/$name').writeAsBytesSync(png);
  }

  void log(String line) {
    stdout.writeln(line);
  }

  Never finish() {
    stdout.writeln('CAPTURE_DONE ${_dir.path}');
    stdout.flush();
    exit(0);
  }
}
