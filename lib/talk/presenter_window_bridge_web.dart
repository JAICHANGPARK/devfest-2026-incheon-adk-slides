import 'package:flutter/foundation.dart';

import 'presenter_companion_server.dart';
import 'presenter_window_bridge.dart';
import 'talk_controller.dart';

/// Web/WASM stub implementation of [PresenterWindowBridge].
class PlatformPresenterWindowBridge extends ChangeNotifier
    implements PresenterWindowBridge {
  PlatformPresenterWindowBridge(
    TalkController talk,
    PresenterCompanionServer companionServer, {
    VoidCallback? onRunScenario,
    VoidCallback? onRequestPreview,
  });

  @override
  bool get isSupported => false;

  @override
  bool get isOpen => false;

  @override
  Future<bool> open() async => false;

  @override
  Future<void> close() async {}

  @override
  Future<bool> toggle() async => false;

  @override
  void sendPreviewPng(Uint8List bytes) {}
}
