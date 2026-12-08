import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'presenter_companion_server.dart';
import 'presenter_window_bridge.dart';
import 'talk_controller.dart';

/// Desktop (`dart:io`) [MethodChannel] bridge controlling the native macOS
/// secondary `NSWindow` Presenter View.
class PlatformPresenterWindowBridge extends ChangeNotifier
    implements PresenterWindowBridge {
  PlatformPresenterWindowBridge(
    this.talk,
    this.companionServer, {
    this.onRunScenario,
    this.onRequestPreview,
  }) {
    talk.addListener(_onSourceChanged);
    companionServer.addListener(_onSourceChanged);
    if (isSupported) {
      _channel.setMethodCallHandler(_handleNativeCall);
    }
  }

  static const MethodChannel _channel = MethodChannel(
    'adk_slides/presenter_window',
  );

  /// Slide deck controller synchronized with the presenter window.
  final TalkController talk;

  /// Optional companion server whose status/URL is surfaced in Presenter View.
  final PresenterCompanionServer companionServer;

  /// Callback invoked when the presenter triggers `코드 실행 (R)`.
  final VoidCallback? onRunScenario;

  /// Callback invoked when the presenter requests a fresh slide preview frame.
  final VoidCallback? onRequestPreview;

  bool _isOpen = false;
  bool _disposed = false;
  String _lastSentSignature = '';

  @override
  bool get isSupported => Platform.isMacOS;

  @override
  bool get isOpen => _isOpen;

  @override
  Future<bool> open() async {
    if (_disposed || !isSupported) return false;
    final state = _buildStateMap();
    try {
      final ok = await _channel.invokeMethod<bool>('open', state);
      if (ok == true) {
        _isOpen = true;
        _lastSentSignature = _stateSignature(state);
        if (!_disposed) notifyListeners();
        return true;
      }
      return false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> close() async {
    if (_disposed || !isSupported) return;
    try {
      await _channel.invokeMethod<bool>('close');
    } on MissingPluginException {
      // Ignore in headless tests.
    } on PlatformException {
      // Ignore transient platform errors during close.
    }
    if (_isOpen) {
      _isOpen = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  Future<bool> toggle() async {
    if (_isOpen) {
      await close();
      return false;
    }
    return open();
  }

  @override
  void sendPreviewPng(Uint8List bytes) {
    if (_disposed || !isSupported || !_isOpen || bytes.isEmpty) return;
    unawaited(_sendPreviewInternal(bytes));
  }

  Future<void> _sendPreviewInternal(Uint8List bytes) async {
    try {
      await _channel.invokeMethod<void>('updatePreview', bytes);
    } on MissingPluginException {
      // Ignore in headless tests.
    } on PlatformException {
      // Ignore transient channel errors.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    talk.removeListener(_onSourceChanged);
    companionServer.removeListener(_onSourceChanged);
    if (isSupported) {
      _channel.setMethodCallHandler(null);
    }
    super.dispose();
  }

  void _onSourceChanged() {
    if (_disposed || !isSupported || !_isOpen) return;
    final state = _buildStateMap();
    final sig = _stateSignature(state);
    if (sig == _lastSentSignature) return;
    _lastSentSignature = sig;
    unawaited(_sendStateInternal(state));
  }

  Future<void> _sendStateInternal(Map<String, Object?> state) async {
    try {
      await _channel.invokeMethod<void>('updateState', state);
    } on MissingPluginException {
      // Ignore in headless tests.
    } on PlatformException {
      // Ignore transient errors.
    }
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (_disposed) return null;
    switch (call.method) {
      case 'onClosed':
        if (_isOpen) {
          _isOpen = false;
          notifyListeners();
        }
        return null;
      case 'onPresenterAction':
        final args = call.arguments;
        if (args is Map) {
          final action = args['action'] as String?;
          switch (action) {
            case 'next':
              talk.next();
            case 'back':
              talk.back();
            case 'overview':
              talk.toggleOverview();
            case 'blank':
              talk.toggleBlank();
            case 'live':
              talk.toggleLivePanel();
            case 'runScenario':
              onRunScenario?.call();
            case 'jump':
              final page = args['page'];
              if (page is int) {
                talk.jumpToGlobalBeat(page - 1);
              }
            case 'startCompanion':
              unawaited(companionServer.start());
            case 'stopCompanion':
              unawaited(companionServer.stop());
            case 'requestPreview':
              onRequestPreview?.call();
          }
        }
        return null;
      default:
        return null;
    }
  }

  List<Map<String, Object?>> _buildSectionSummaries() {
    final list = <Map<String, Object?>>[];
    var offset = 0;
    for (final section in talk.sections) {
      list.add(<String, Object?>{
        'number': section.number,
        'title': section.title,
        'startPage': offset + 1,
      });
      for (final stop in section.stops) {
        offset += stop.beats.length;
      }
    }
    return list;
  }

  Map<String, Object?> _buildStateMap() {
    return <String, Object?>{
      'globalBeatIndex': talk.globalBeatIndex,
      'totalBeats': talk.totalBeats,
      'sectionIndex': talk.sectionIndex,
      'sectionNumber': talk.section.number,
      'sectionTitle': talk.section.title,
      'stopId': talk.stop.id,
      'isOverview': talk.isOverview,
      'isBlank': talk.isBlank,
      'showLivePanel': talk.showLivePanel,
      'hasRunnableScenario': talk.card.runnableScenario != null,
      'companionUrl': companionServer.url,
      'companionClients': companionServer.clientCount,
      'sections': _buildSectionSummaries(),
    };
  }

  String _stateSignature(Map<String, Object?> s) {
    return '${s['globalBeatIndex']}|${s['totalBeats']}|${s['sectionIndex']}|'
        '${s['isOverview']}|${s['isBlank']}|${s['showLivePanel']}|'
        '${s['hasRunnableScenario']}|${s['companionUrl']}|'
        '${s['companionClients']}';
  }
}
