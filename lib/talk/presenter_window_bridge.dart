import 'package:flutter/foundation.dart';

import 'presenter_companion_server.dart';
import 'presenter_window_bridge_web.dart'
    if (dart.library.io) 'presenter_window_bridge_io.dart';
import 'talk_controller.dart';

/// Cross-platform bridge managing the native macOS multi-window Presenter
/// View (`FlutterEngine` + `NSWindow`), with a no-op stub on Web/WASM.
abstract class PresenterWindowBridge implements ChangeNotifier {
  /// Creates a platform-appropriate [PresenterWindowBridge] bound to [talk]
  /// and [companionServer].
  factory PresenterWindowBridge(
    TalkController talk,
    PresenterCompanionServer companionServer, {
    VoidCallback? onRunScenario,
    VoidCallback? onRequestPreview,
  }) => PlatformPresenterWindowBridge(
    talk,
    companionServer,
    onRunScenario: onRunScenario,
    onRequestPreview: onRequestPreview,
  );

  /// Whether a native secondary presenter window is supported on this OS.
  bool get isSupported;

  /// Whether the secondary presenter window is currently open.
  bool get isOpen;

  /// Opens (or focuses) the secondary presenter window. Returns `false` if
  /// unsupported or unavailable (e.g., headless widget tests).
  Future<bool> open();

  /// Closes the secondary presenter window if open.
  Future<void> close();

  /// Toggles the secondary presenter window open/closed.
  Future<bool> toggle();

  /// Pushes a compressed PNG snapshot of the current slide to the presenter
  /// window's live monitor preview.
  void sendPreviewPng(Uint8List bytes);

  @override
  void dispose();
}
