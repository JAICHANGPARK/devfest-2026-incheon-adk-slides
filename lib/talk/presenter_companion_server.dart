import 'package:flutter/foundation.dart';

import 'presenter_companion_server_web.dart'
    if (dart.library.io) 'presenter_companion_server_io.dart'
    as impl;
import 'talk_controller.dart';

/// Platform-adaptive local companion HTTP/SSE server for dual-monitor
/// presenter notes.
///
/// On desktop (`dart:io`), binds a loopback HTTP server on `127.0.0.1` so the
/// speaker can open a clean Presenter View in a separate browser window on
/// their laptop screen while the audience sees only the 3D deck. On Web,
/// returns a lightweight no-op implementation (`isSupported == false`).
abstract interface class PresenterCompanionServer implements Listenable {
  /// Creates a platform-appropriate [PresenterCompanionServer] bound to [talk].
  factory PresenterCompanionServer(TalkController talk, {int preferredPort}) =
      impl.PlatformPresenterCompanionServer;

  /// Whether local HTTP companion serving is supported on this platform.
  bool get isSupported;

  /// Whether the loopback HTTP server is currently listening.
  bool get isRunning;

  /// Loopback URL (`http://127.0.0.1:<port>`) when running, or `null`.
  String? get url;

  /// Number of currently connected SSE browser clients.
  int get clientCount;

  /// Last startup error message, if any.
  String? get lastError;

  /// Starts the loopback HTTP server.
  Future<void> start();

  /// Stops the loopback HTTP server and disconnects SSE clients.
  Future<void> stop();

  /// Disposes listeners and stops the server.
  void dispose();
}
