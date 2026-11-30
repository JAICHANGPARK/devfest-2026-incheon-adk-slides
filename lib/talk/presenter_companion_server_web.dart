import 'package:flutter/foundation.dart';

import 'presenter_companion_server.dart';
import 'talk_controller.dart';

/// Web no-op stub for [PresenterCompanionServer].
class PlatformPresenterCompanionServer extends ChangeNotifier
    implements PresenterCompanionServer {
  /// Creates a no-op server on Web.
  PlatformPresenterCompanionServer(
    TalkController talk, {
    int preferredPort = 4848,
  });

  @override
  bool get isSupported => false;

  @override
  bool get isRunning => false;

  @override
  String? get url => null;

  @override
  int get clientCount => 0;

  @override
  String? get lastError => null;

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}
}
