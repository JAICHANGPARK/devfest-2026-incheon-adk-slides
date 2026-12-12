import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart';

import 'capture_stub.dart' if (dart.library.io) 'capture_io.dart';
import 'demo/adk_web_studio_view.dart';
import 'demo/before_server_phone_widget.dart';
import 'demo/demo_adk_runtime.dart';
import 'demo/demo_scenarios.dart';
import 'demo/in_app_adk_phone_widget.dart';
import 'demo/live_adk_panel.dart';
import 'talk/intro_slides.dart';
import 'talk/presenter_companion_server.dart';
import 'talk/presenter_notes_panel.dart';
import 'talk/presenter_window_app.dart';
import 'talk/presenter_window_bridge.dart';
import 'talk/talk_controller.dart';
import 'talk/talk_overlay.dart';
import 'theme/deck_theme.dart';
import 'world/world_3d.dart';

const String _captureTag = String.fromEnvironment('CAPTURE_TAG');
const String _captureStop = String.fromEnvironment('CAPTURE_STOP');
const String _capturePixelRatioRaw = String.fromEnvironment(
  'CAPTURE_PIXEL_RATIO',
  defaultValue: '2.0',
);
const bool kEnablePresenterNotes = bool.fromEnvironment(
  'ENABLE_PRESENTER_NOTES',
  defaultValue: true,
);

/// Returns `true` when any [TextField] or [EditableText] currently owns focus,
/// including inputs hosted inside dialogs or `flutter_scene` `WidgetComponent`s.
bool isTextInputFocused([
  Iterable<FocusNode> trackedNodes = const <FocusNode>[],
]) {
  for (final node in trackedNodes) {
    if (node.hasFocus) return true;
  }
  final primary = FocusManager.instance.primaryFocus;
  final ctx = primary?.context;
  if (ctx == null) return false;
  if (ctx.widget is EditableText || ctx.widget is TextField) {
    return true;
  }
  return ctx.findAncestorStateOfType<EditableTextState>() != null ||
      ctx.findAncestorWidgetOfExactType<EditableText>() != null ||
      ctx.findAncestorWidgetOfExactType<TextField>() != null;
}

/// Returns `true` when an opaque full-screen 2D interactive studio (`adk web`
/// or Local Gemma 4 Studio) has settled in front of the 3D world so pausing
/// `SceneView`'s 60fps tick frees the main thread/GPU for responsive typing
/// and macOS Korean IME composition.
bool shouldPause3dSceneForStudio({
  required bool isCapturing,
  required bool inFlight,
  required bool showUnscaledAdkWeb,
  required double localStudioFadeOpacity,
  required bool isOverview,
  required bool isBlank,
  required bool helpVisible,
  required bool notesVisible,
}) {
  if (isCapturing || inFlight) return false;
  if (showUnscaledAdkWeb) return true;
  return localStudioFadeOpacity > 0.99 &&
      !isOverview &&
      !isBlank &&
      !helpVisible &&
      !notesVisible;
}

/// Returns `true` when enough time has elapsed since the previous Presenter
/// View preview capture to emit another throttled frame during a transition.
bool shouldThrottlePreviewTick({
  required int elapsedMs,
  required int lastCaptureMs,
  int minIntervalMs = 220,
}) => (elapsedMs - lastCaptureMs) >= minIntervalMs;

/// Computes a safe [SceneView.pixelRatio] on Web so mobile Safari (`devicePixelRatio`
/// up to 3.0 inside a `1600x900` `FittedBox`) never allocates a `4800x2700`
/// WebGL2 framebuffer and triggers iOS Jetsam OOM crashes. Returns `null` on
/// native desktop/mobile to preserve full Retina quality.
double? computeScenePixelRatio({
  required Size viewportSize,
  required double devicePixelRatio,
  required bool isWeb,
  Size canvasSize = DeckLayout.canvasSize,
}) {
  if (!isWeb) return null;
  if (viewportSize.width <= 0 ||
      viewportSize.height <= 0 ||
      canvasSize.width <= 0 ||
      canvasSize.height <= 0) {
    return 0.5;
  }
  final fitScale = math.min(
    viewportSize.width / canvasSize.width,
    viewportSize.height / canvasSize.height,
  );
  final isMobile = viewportSize.shortestSide < 640.0;
  final maxPhysicalWidth = isMobile ? 960.0 : 1920.0;
  final rawRatio = fitScale * devicePixelRatio;
  final maxRatio = maxPhysicalWidth / canvasSize.width;
  return rawRatio.clamp(0.35, maxRatio).toDouble();
}

/// Returns `true` on phone/tablet Web viewports where touch navigation controls
/// should be rendered at native resolution outside the `1600x900` `FittedBox`.
bool shouldShowMobileDeckControls({
  required Size viewportSize,
  required bool isWeb,
}) => isWeb && (viewportSize.shortestSide < 640.0 || viewportSize.width < 900.0);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AdkDart3dSlidesApp());
}

/// Secondary macOS window entrypoint hosting the dedicated Presenter View.
@pragma('vm:entry-point')
void presenterMain() {
  if (!kEnablePresenterNotes) return;
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PresenterWindowApp());
}

/// Interactive 3D presentation app for DevFest 2026 Incheon (Session 3 · adk_dart).
class AdkDart3dSlidesApp extends StatelessWidget {
  const AdkDart3dSlidesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _DesktopMouseScrollBehavior(),
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: DeckPalette.bg,
        colorScheme: const ColorScheme.light(
          primary: DeckPalette.cyan,
          secondary: DeckPalette.emerald,
          surface: DeckPalette.panel,
        ),
      ),
      home: const _SlidesStage(),
    );
  }
}

class _DesktopMouseScrollBehavior extends MaterialScrollBehavior {
  const _DesktopMouseScrollBehavior();

  @override
  Set<ui.PointerDeviceKind> get dragDevices => const <ui.PointerDeviceKind>{
    ui.PointerDeviceKind.touch,
    ui.PointerDeviceKind.mouse,
    ui.PointerDeviceKind.trackpad,
    ui.PointerDeviceKind.stylus,
    ui.PointerDeviceKind.invertedStylus,
  };
}

class _SlidesStage extends StatefulWidget {
  const _SlidesStage();

  @override
  State<_SlidesStage> createState() => _SlidesStageState();
}

enum _EntryPhoneZoomTarget { none, before, after }

class _SlidesStageState extends State<_SlidesStage> {
  late final World3D _world;
  late final TalkController _talk;
  late final DemoAdkRuntime _adkRuntime;
  late final PresenterCompanionServer _presenterServer;
  late final PresenterWindowBridge _presenterWindow;
  final FocusNode _liveInputFocus = FocusNode();
  final FocusNode _phoneInputFocus = FocusNode();
  final GlobalKey _captureKey = GlobalKey();
  bool _pointerOnWidgetSurface = false;
  _EntryPhoneZoomTarget _entryPhoneZoom = _EntryPhoneZoomTarget.none;
  bool _notesDockLeft = false;
  Timer? _previewSettleTimer;
  final Stopwatch _previewClock = Stopwatch()..start();
  String _lastPreviewStateSig = '';
  bool _previewCaptureQueued = false;
  bool _wasPreviewTransitioning = false;
  int _lastPreviewCaptureMs = 0;
  bool _capturingPreview = false;

  @override
  void initState() {
    super.initState();
    _world = World3D();
    _talk = TalkController(_world);
    _presenterServer = PresenterCompanionServer(_talk);
    _presenterWindow = PresenterWindowBridge(
      _talk,
      _presenterServer,
      onRunScenario: () =>
          _runScenario(_talk.card.runnableScenario ?? DemoScenarioId.streamSingle),
      onRequestPreview: () => _schedulePreviewCapture(immediate: true),
    );
    _adkRuntime = DemoAdkRuntime(onAgentPulse: _world.triggerAgentPulse);
    _world.attachBeforePhoneWidget(const BeforeServerPhoneWidget());
    _world.attachEntryPhoneWidget(
      InAppAdkPhoneWidget(
        runtime: _adkRuntime,
        embeddedIn3dScreen: true,
        inputFocusNode: _phoneInputFocus,
        onCounterChanged: _world.syncEntryPhoneCounter,
      ),
    );
    _talk.addListener(_onTalkChanged);
    HardwareKeyboard.instance.addHandler(_onKey);
    final introReady = IntroSlides.loadAssets().then((_) {
      if (mounted) setState(() {});
    });
    final texReady = Future.wait<void>(<Future<void>>[
      Scene.initializeStaticResources(),
      introReady,
    ]).then((_) => _world.initTextures()).catchError((Object error) {
      debugPrint('World3D init error: $error');
    });
    if (_captureTag.isNotEmpty) {
      Future.wait<void>(<Future<void>>[texReady, introReady]).then((_) {
        _runSlideCapture(_captureTag);
      });
    }
  }

  Future<void> _pumpFrames(int count) async {
    for (var f = 0; f < count; f++) {
      if (!mounted) return;
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  Future<void> _runSlideCapture(String tag) async {
    final sink = SlideCaptureSink(tag);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    await _pumpFrames(4);

    Future<void> captureFrame(String filename) async {
      if (mounted) setState(() {});
      await _pumpFrames(3);
      final ctx = _captureKey.currentContext;
      if (ctx == null || !ctx.mounted) return;
      final boundary = ctx.findRenderObject()! as RenderRepaintBoundary;
      final pixelRatio = (double.tryParse(_capturePixelRatioRaw) ?? 2.0).clamp(
        1.0,
        3.0,
      );
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final ByteData? png = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      image.dispose();
      if (png != null) {
        sink.save(filename, png.buffer.asUint8List());
        sink.log('captured $filename');
      }
    }

    if (_captureStop.isNotEmpty) {
      if (_captureStop == 'desk_reveal') {
        _talk.jumpToSection(0);
        _talk.jumpToStop(0);
        _talk.jumpToBeat(8);
        _talk.settleForCapture();
        for (var step = 0; step < 75; step++) {
          _world.update(0.05);
        }
        await _pumpFrames(6);
        await captureFrame('desk_reveal_wide.png');

        _talk.jumpToSection(1);
        _talk.jumpToStop(1);
        _talk.settleForCapture();
        for (var step = 0; step < 75; step++) {
          _world.update(0.05);
        }
        await _pumpFrames(6);
        await captureFrame('adk_packages_wide.png');
        sink.finish();
      }
      for (var sIdx = 0; sIdx < _talk.sections.length; sIdx++) {
        final stops = _talk.sections[sIdx].stops;
        final stopIdx = stops.indexWhere((s) => s.id == _captureStop);
        if (stopIdx >= 0) {
          _talk.jumpToSection(sIdx);
          _talk.jumpToStop(stopIdx);
          break;
        }
      }
      _talk.settleForCapture();
      var steps = 0;
      while ((_world.director.inFlight || steps < 45) && steps < 220) {
        _world.update(0.05);
        steps++;
      }
      await _pumpFrames(6);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      _world.update(0.05);
      await _pumpFrames(4);
      await captureFrame('${_captureStop}_wide.png');

      if (_captureStop == 'why_adk_dart' && mounted) {
        _setEntryPhoneZoom(_EntryPhoneZoomTarget.after);
        for (var step = 0; step < 40; step++) {
          _world.update(0.05);
        }
        await _pumpFrames(6);
        await captureFrame('${_captureStop}_zoom.png');
      }

      sink.finish();
    }

    final total = _talk.totalBeats;
    for (var i = 0; i < total; i++) {
      if (!mounted) return;
      _talk.jumpToGlobalBeat(i);
      _talk.settleForCapture();
      var steps = 0;
      while ((_world.director.inFlight || steps < 45) && steps < 220) {
        _world.update(0.05);
        steps++;
      }
      if (mounted) setState(() {});
      await _pumpFrames(2);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await _pumpFrames(4);
      if (_talk.showLivePanel ||
          _talk.isLocalLlmStudio2d ||
          _talk.isAdkWebStudio2d) {
        var waitedMs = 0;
        while (_adkRuntime.isRunning && waitedMs < 2500) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          waitedMs += 100;
        }
        await Future<void>.delayed(const Duration(milliseconds: 350));
        await _pumpFrames(4);
      }
      _talk.settleForCapture();
      final numStr = (i + 1).toString().padLeft(2, '0');
      final filename =
          '${numStr}_${_talk.section.number}_${_talk.stop.id}_b${_talk.beatIndex}.png';
      await captureFrame(filename);
    }

    if (mounted) {
      _talk.toggleOverview();
      _talk.settleForCapture();
      for (var step = 0; step < 40; step++) {
        _world.update(0.05);
      }
      final numStr = (total + 1).toString().padLeft(2, '0');
      await captureFrame('${numStr}_overview_songdo_map.png');
    }

    sink.finish();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _talk.removeListener(_onTalkChanged);
    _previewSettleTimer?.cancel();
    _previewClock.stop();
    _liveInputFocus.dispose();
    _phoneInputFocus.dispose();
    _presenterWindow.dispose();
    _presenterServer.dispose();
    _adkRuntime.dispose();
    _talk.dispose();
    super.dispose();
  }

  void _onTalkChanged() {
    if (_entryPhoneZoom != _EntryPhoneZoomTarget.none &&
        _talk.stop.id != 'why_adk_dart') {
      _entryPhoneZoom = _EntryPhoneZoomTarget.none;
    }
    final preset = _talk.takePendingLivePrompt();
    if (preset != null &&
        (_talk.showLivePanel ||
            _talk.isLocalLlmStudio2d ||
            _talk.isAdkWebStudio2d) &&
        _adkRuntime.activeUserPrompt != preset &&
        !_adkRuntime.isRunning) {
      final scenario = _talk.card.runnableScenario ?? DemoScenarioId.streamSingle;
      _adkRuntime.runScenario(scenario, customPrompt: preset);
    }
    if (_presenterWindow.isOpen && _captureTag.isEmpty) {
      final sig = _currentPreviewStateSig();
      if (sig != _lastPreviewStateSig) {
        _lastPreviewStateSig = sig;
        _schedulePreviewCapture(immediate: true);
      }
    }
    if (mounted) setState(() {});
  }

  String _currentPreviewStateSig() =>
      '${_talk.globalBeatIndex}|${_talk.isOverview}|${_talk.isBlank}|'
      '${_talk.showLivePanel}|${_talk.helpVisible}|${_talk.notesVisible}|'
      '${_entryPhoneZoom.index}';

  bool _isPreviewTransitioning() {
    if (_world.director.inFlight) return true;
    if (_talk.hudCardOpacity < 0.99) return true;
    final intro = _talk.introFadeOpacity;
    if (intro > 0.01 && intro < 0.99) return true;
    final deep = _talk.deepDiveFadeOpacity;
    if (deep > 0.01 && deep < 0.99) return true;
    final local = _talk.localStudioFadeOpacity;
    if (local > 0.01 && local < 0.99) return true;
    final adkWeb = _talk.adkWebStudioFadeOpacity;
    if (adkWeb > 0.01 && adkWeb < 0.99) return true;
    if (_talk.isIntro2d && _talk.beatElapsed < 1.25) return true;
    return false;
  }

  void _schedulePreviewCapture({bool immediate = false}) {
    if (!_presenterWindow.isOpen || _captureTag.isNotEmpty) return;
    if (immediate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _presenterWindow.isOpen) {
          unawaited(_capturePreviewSnapshot());
        }
      });
      _previewSettleTimer?.cancel();
      _previewSettleTimer = Timer(
        const Duration(milliseconds: 380),
        () => unawaited(_capturePreviewSnapshot()),
      );
      return;
    }
    if (!_capturingPreview &&
        shouldThrottlePreviewTick(
          elapsedMs: _previewClock.elapsedMilliseconds,
          lastCaptureMs: _lastPreviewCaptureMs,
        )) {
      unawaited(_capturePreviewSnapshot());
    }
  }

  Future<void> _capturePreviewSnapshot() async {
    if (!mounted || !_presenterWindow.isOpen || _captureTag.isNotEmpty) {
      return;
    }
    if (_capturingPreview) {
      _previewCaptureQueued = true;
      return;
    }
    final ctx = _captureKey.currentContext;
    if (ctx == null || !ctx.mounted) return;
    final renderObj = ctx.findRenderObject();
    if (renderObj is! RenderRepaintBoundary) return;
    _capturingPreview = true;
    _lastPreviewCaptureMs = _previewClock.elapsedMilliseconds;
    try {
      final image = await renderObj.toImage(pixelRatio: 0.42);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData != null && mounted && _presenterWindow.isOpen) {
        _presenterWindow.sendPreviewPng(byteData.buffer.asUint8List());
      }
    } catch (_) {
      // Ignore transient capture errors during layout transitions.
    } finally {
      _capturingPreview = false;
      if (_previewCaptureQueued && mounted && _presenterWindow.isOpen) {
        _previewCaptureQueued = false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _presenterWindow.isOpen) {
            unawaited(_capturePreviewSnapshot());
          }
        });
      }
    }
  }

  Future<void> _togglePresenterView() async {
    if (!kEnablePresenterNotes) return;
    if (_presenterWindow.isSupported) {
      if (_presenterWindow.isOpen) {
        await _presenterWindow.close();
        return;
      }
      if (_talk.notesVisible) {
        _talk.toggleNotes();
      }
      final ok = await _presenterWindow.open();
      if (ok) {
        _schedulePreviewCapture(immediate: true);
        return;
      }
    }
    _talk.toggleNotes();
  }

  bool _shouldPause3dScene() {
    final showUnscaledAdkWeb =
        _captureTag.isEmpty &&
        _talk.adkWebStudioFadeOpacity > 0.95 &&
        !_talk.isOverview &&
        !_talk.isBlank &&
        !_talk.helpVisible &&
        !_talk.notesVisible;
    return shouldPause3dSceneForStudio(
      isCapturing: _captureTag.isNotEmpty,
      inFlight: _world.director.inFlight,
      showUnscaledAdkWeb: showUnscaledAdkWeb,
      localStudioFadeOpacity: _talk.localStudioFadeOpacity,
      isOverview: _talk.isOverview,
      isBlank: _talk.isBlank,
      helpVisible: _talk.helpVisible,
      notesVisible: _talk.notesVisible,
    );
  }

  bool _hitsWidgetSurface(Offset localPosition) {
    final hit = _world.scene.raycast(
      _world.director.camera.screenPointToRay(
        localPosition,
        DeckLayout.canvasSize,
      ),
    );
    return hit?.node.getComponent<WidgetComponent>() != null;
  }

  void _setEntryPhoneZoom(_EntryPhoneZoomTarget target) {
    final next = target == _entryPhoneZoom ? _EntryPhoneZoomTarget.none : target;
    setState(() {
      _entryPhoneZoom = next;
    });
    final shot = switch (next) {
      _EntryPhoneZoomTarget.before => World3D.beforePhoneZoomShot,
      _EntryPhoneZoomTarget.after => World3D.entryPhoneZoomShot,
      _EntryPhoneZoomTarget.none => _talk.beat.shot,
    };
    _world.flyTo(shot, fly: 0.85);
    if (_presenterWindow.isOpen) {
      _lastPreviewStateSig = _currentPreviewStateSig();
      _schedulePreviewCapture(immediate: true);
    }
  }

  void _runScenario(DemoScenarioId scenario) {
    if (!_talk.isLocalLlmStudio2d) {
      _talk.openLivePanel();
    }
    _adkRuntime.runScenario(scenario);
  }

  bool _onKey(KeyEvent event) {
    if (_captureTag.isNotEmpty) return false;
    if (event is! KeyDownEvent) return false;
    final key = event.logicalKey;

    // Yield all typing keys when any TextField or EditableText is focused.
    if (isTextInputFocused(<FocusNode>[_liveInputFocus, _phoneInputFocus])) {
      if (key == LogicalKeyboardKey.escape) {
        FocusManager.instance.primaryFocus?.unfocus();
        _liveInputFocus.unfocus();
        _phoneInputFocus.unfocus();
        return true;
      }
      return false;
    }

    // While the native WKWebView Orbital Studio is active, yield all non-Escape
    // keys so typing, Space, Enter, Backspace, and arrows go straight to WebView.
    if (_talk.isAdkWebStudio2d &&
        !_talk.isOverview &&
        !_talk.helpVisible &&
        !_talk.notesVisible &&
        !_talk.isBlank &&
        key != LogicalKeyboardKey.escape) {
      return false;
    }

    if (HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isAltPressed) {
      return false;
    }

    if (key == LogicalKeyboardKey.keyB || key == LogicalKeyboardKey.period) {
      _talk.toggleBlank();
      return true;
    }

    if (key == LogicalKeyboardKey.keyO) {
      _talk.toggleOverview();
      return true;
    }

    if (key == LogicalKeyboardKey.keyL) {
      _talk.toggleLivePanel();
      return true;
    }

    if (key == LogicalKeyboardKey.keyR) {
      _runScenario(_talk.card.runnableScenario ?? DemoScenarioId.streamSingle);
      return true;
    }

    if (key == LogicalKeyboardKey.keyH) {
      _talk.toggleHelp();
      return true;
    }

    if (kEnablePresenterNotes && key == LogicalKeyboardKey.keyN) {
      if (HardwareKeyboard.instance.isShiftPressed) {
        _talk.toggleNotes();
      } else {
        unawaited(_togglePresenterView());
      }
      return true;
    }

    if (key == LogicalKeyboardKey.escape) {
      if (_talk.helpVisible) {
        _talk.toggleHelp();
        return true;
      }
      if (_talk.notesVisible) {
        _talk.toggleNotes();
        return true;
      }
      if (_talk.isBlank) {
        _talk.toggleBlank();
        return true;
      }
      if (_talk.isOverview) {
        _talk.toggleOverview();
        return true;
      }
      return false;
    }

    final VoidCallback? action = switch (key) {
      LogicalKeyboardKey.arrowRight ||
      LogicalKeyboardKey.arrowDown ||
      LogicalKeyboardKey.pageDown ||
      LogicalKeyboardKey.space ||
      LogicalKeyboardKey.enter => _talk.next,
      LogicalKeyboardKey.arrowLeft ||
      LogicalKeyboardKey.arrowUp ||
      LogicalKeyboardKey.pageUp ||
      LogicalKeyboardKey.backspace => _talk.back,
      LogicalKeyboardKey.home => _talk.firstInSection,
      LogicalKeyboardKey.end => _talk.lastInSection,
      _ => switch (_digitKey(key)) {
        final d? when d < _talk.sections.length => () => _talk.jumpToSection(d),
        _ => null,
      },
    };

    if (action == null) return false;
    action();
    return true;
  }

  static int? _digitKey(LogicalKeyboardKey key) {
    for (var d = 0; d <= 9; d++) {
      if (key == LogicalKeyboardKey(LogicalKeyboardKey.digit0.keyId + d) ||
          key == LogicalKeyboardKey(LogicalKeyboardKey.numpad0.keyId + d)) {
        return d;
      }
    }
    return null;
  }

  void _showMobileSectionPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '섹션 이동 (${_talk.globalBeatIndex + 1} / ${_talk.totalBeats})',
                    style: DeckText.display(16, weight: FontWeight.w800),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _talk.sections.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: DeckPalette.line.withValues(alpha: 0.6)),
                  itemBuilder: (_, idx) {
                    final sec = _talk.sections[idx];
                    final active = idx == _talk.sectionIndex;
                    return ListTile(
                      dense: true,
                      selected: active,
                      leading: Text(
                        sec.number,
                        style: DeckText.mono(
                          13,
                          color: active ? DeckPalette.cyan : DeckPalette.inkDim,
                          weight: FontWeight.w700,
                        ),
                      ),
                      title: Text(
                        sec.title,
                        style: DeckText.body(
                          14,
                          color: active ? DeckPalette.cyan : DeckPalette.ink,
                          weight: active ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        sec.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DeckText.body(12, color: DeckPalette.inkDim),
                      ),
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _talk.jumpToSection(idx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isMobileWeb = shouldShowMobileDeckControls(
      viewportSize: media.size,
      isWeb: kIsWeb,
    );
    final scenePixelRatio = computeScenePixelRatio(
      viewportSize: media.size,
      devicePixelRatio: media.devicePixelRatio,
      isWeb: kIsWeb,
    );
    if (isMobileWeb) {
      _world.applyMobileWebQuality(true);
    }
    final isPortraitMobile =
        isMobileWeb && media.size.height > media.size.width;
    final showUnscaledAdkWeb =
        _captureTag.isEmpty &&
        _talk.adkWebStudioFadeOpacity > 0.95 &&
        !_talk.isOverview &&
        !_talk.isBlank &&
        !_talk.helpVisible &&
        !_talk.notesVisible;
    final pause3dScene = _shouldPause3dScene();

    return Scaffold(
      backgroundColor: DeckPalette.bgDeep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.contain,
              alignment: Alignment.center,
              child: RepaintBoundary(
                key: _captureKey,
                child: SizedBox.fromSize(
                  size: DeckLayout.canvasSize,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.15, -0.25),
                  radius: 1.25,
                  colors: [
                    Color(0xFFF5F8FC),
                    DeckPalette.bg,
                    DeckPalette.bgDeep,
                  ],
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Interactive 3D SceneView (Flutter GPU).
                  Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: (e) {
                      _pointerOnWidgetSurface = _hitsWidgetSurface(
                        e.localPosition,
                      );
                      if (!_pointerOnWidgetSurface) {
                        FocusManager.instance.primaryFocus?.unfocus();
                      }
                    },
                    onPointerUp: (_) => _pointerOnWidgetSurface = false,
                    onPointerCancel: (_) => _pointerOnWidgetSurface = false,
                    child: GestureDetector(
                      onPanUpdate: (d) {
                        if (_pointerOnWidgetSurface) return;
                        _world.director.orbitDelta(d.delta.dx, d.delta.dy);
                      },
                      onDoubleTap: () {
                        if (_pointerOnWidgetSurface) return;
                        _world.director.resetOrbit();
                      },
                      child: SceneView(
                      _world.scene,
                      camera: _world.director.camera,
                      autoTick: !pause3dScene,
                      pixelRatio: scenePixelRatio,
                      maxFrameRate: isMobileWeb ? 30.0 : null,
                      onTick: (_, dt) {
                        if (_shouldPause3dScene()) return;
                        _world.update(dt);
                        _talk.tick(dt);
                        if (_presenterWindow.isOpen && _captureTag.isEmpty) {
                          final transitioning = _isPreviewTransitioning();
                          if (transitioning) {
                            _schedulePreviewCapture(immediate: false);
                          } else if (_wasPreviewTransitioning) {
                            _schedulePreviewCapture(immediate: true);
                          }
                          _wasPreviewTransitioning = transitioning;
                        }
                        if (mounted) setState(() {});
                      },
                      loadingBuilder: (context, progress) => Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              color: DeckPalette.cyan,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'ADK City 3D 씬 초기화 중... ${(progress * 100).round()}%',
                              style: DeckText.mono(13, color: DeckPalette.inkDim),
                            ),
                          ],
                        ),
                      ),
                      errorBuilder: (context, error, retry) => Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '3D 렌더러 초기화 오류: $error',
                              style: DeckText.body(15, color: DeckPalette.coral),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: retry,
                              child: const Text('다시 시도'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  ),

                  // 2D Presentation HUD Overlay (Top bar, World pins, TalkCard, Footer).
                  ListenableBuilder(
                    listenable: _presenterWindow,
                    builder: (context, _) => TalkOverlay(
                      talk: _talk,
                      camera: _world.director.camera,
                      onRunScenario: _runScenario,
                      runtime: _adkRuntime,
                      liveInputFocus: _liveInputFocus,
                      disableNativeWebView:
                          _captureTag.isNotEmpty ||
                          _talk.adkWebStudioFadeOpacity <= 0.95,
                      hideAdkWebStudio: showUnscaledAdkWeb,
                      notesActiveOverride:
                          _talk.notesVisible || _presenterWindow.isOpen,
                      onToggleNotes: () => unawaited(_togglePresenterView()),
                      enablePresenterNotes: kEnablePresenterNotes,
                    ),
                  ),

                  // Close-up toggle pill for the interactive 3D smartphone on Page 14 (`why_adk_dart`).
                  ListenableBuilder(
                    listenable: _talk,
                    builder: (context, _) {
                      final showPhoneZoom =
                          !_talk.isOverview &&
                          !_talk.isBlank &&
                          !_talk.showLivePanel &&
                          _talk.stop.id == 'why_adk_dart';
                      if (!showPhoneZoom) {
                        return const SizedBox.shrink();
                      }
                      return Positioned(
                        right: 44,
                        bottom: 92,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FilledButton.icon(
                              onPressed: () =>
                                  _setEntryPhoneZoom(_EntryPhoneZoomTarget.before),
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    _entryPhoneZoom == _EntryPhoneZoomTarget.before
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFFEA580C),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 12,
                                ),
                                elevation: 6,
                              ),
                              icon: Icon(
                                _entryPhoneZoom == _EntryPhoneZoomTarget.before
                                    ? Icons.zoom_out_rounded
                                    : Icons.zoom_in_rounded,
                                size: 18,
                              ),
                              label: Text(
                                _entryPhoneZoom == _EntryPhoneZoomTarget.before
                                    ? '전체 보기'
                                    : 'Before 폰 가까이 보기',
                                style: DeckText.display(
                                  13.5,
                                  color: Colors.white,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            FilledButton.icon(
                              onPressed: () =>
                                  _setEntryPhoneZoom(_EntryPhoneZoomTarget.after),
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    _entryPhoneZoom == _EntryPhoneZoomTarget.after
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFF0284C7),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 12,
                                ),
                                elevation: 6,
                              ),
                              icon: Icon(
                                _entryPhoneZoom == _EntryPhoneZoomTarget.after
                                    ? Icons.zoom_out_rounded
                                    : Icons.zoom_in_rounded,
                                size: 18,
                              ),
                              label: Text(
                                _entryPhoneZoom == _EntryPhoneZoomTarget.after
                                    ? '전체 보기'
                                    : 'After 폰 가까이 보기',
                                style: DeckText.display(
                                  13.5,
                                  color: Colors.white,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  // Embedded Live flutter_adk Stage Drawer (right side).
                  ListenableBuilder(
                    listenable: _talk,
                    builder: (context, _) => AnimatedPositioned(
                      duration: const Duration(milliseconds: 340),
                      curve: Curves.easeOutCubic,
                      right: (_talk.showLivePanel &&
                              !_talk.isLocalLlmStudio2d &&
                              !_talk.isAdkWebStudio2d)
                          ? DeckLayout.margin
                          : -700,
                      top: 38,
                      bottom: 86,
                      child: IgnorePointer(
                        ignoring: !_talk.showLivePanel ||
                            _talk.isLocalLlmStudio2d ||
                            _talk.isAdkWebStudio2d,
                        child: LiveAdkPanel(
                          runtime: _adkRuntime,
                          inputFocusNode: _liveInputFocus,
                          onClose: _talk.toggleLivePanel,
                        ),
                      ),
                    ),
                  ),

                  // In-app Presenter Notes teleprompter drawer (`N`).
                  if (kEnablePresenterNotes)
                    ListenableBuilder(
                    listenable: _talk,
                    builder: (context, _) {
                      if (!_talk.notesVisible) {
                        return const SizedBox.shrink();
                      }
                      final dockLeft =
                          _notesDockLeft ||
                          (_talk.showLivePanel && !_talk.isLocalLlmStudio2d);
                      return Positioned(
                        left: dockLeft ? DeckLayout.margin : null,
                        right: dockLeft ? null : DeckLayout.margin,
                        top: 24,
                        bottom: 86,
                        child: PresenterNotesPanel(
                          talk: _talk,
                          companionServer: _presenterServer,
                          dockLeft: dockLeft,
                          onOpenNativeWindow: _presenterWindow.isSupported
                              ? () {
                                  if (_talk.notesVisible) {
                                    _talk.toggleNotes();
                                  }
                                  unawaited(
                                    _presenterWindow.open().then((ok) {
                                      if (ok) {
                                        _schedulePreviewCapture(
                                          immediate: true,
                                        );
                                      }
                                    }),
                                  );
                                }
                              : null,
                          onToggleDock: () {
                            setState(() {
                              _notesDockLeft = !_notesDockLeft;
                            });
                          },
                          onClose: _talk.toggleNotes,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            ),
          ),
        ),
        ),
          if (showUnscaledAdkWeb)
            LayoutBuilder(
              builder: (context, constraints) {
                final scale = math.min(
                  constraints.maxWidth / DeckLayout.canvasSize.width,
                  constraints.maxHeight / DeckLayout.canvasSize.height,
                );
                final stageW = DeckLayout.canvasSize.width * scale;
                final stageH = DeckLayout.canvasSize.height * scale;
                final offsetX = (constraints.maxWidth - stageW) * 0.5;
                final offsetY = (constraints.maxHeight - stageH) * 0.5;
                final barH = 74.0 * scale;
                return Stack(
                  children: [
                    Positioned(
                      left: offsetX,
                      top: offsetY,
                      width: stageW,
                      height: math.max(0.0, stageH - barH),
                      child: AdkWebStudioView(
                        key: const ValueKey<String>('adk_web_studio_unscaled'),
                        runtime: _adkRuntime,
                        inputFocusNode: _liveInputFocus,
                        disableNativeWebView: _captureTag.isNotEmpty,
                        onBackTo3d: () => _talk.jumpToBeat(0),
                      ),
                    ),
                  ],
                );
              },
            ),
          if (isPortraitMobile)
            Positioned(
              top: 10,
              left: 12,
              right: 12,
              child: SafeArea(
                bottom: false,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'DevFest 2026 인천 · ADK Dart  |  가로 회전 권장',
                        style: DeckText.body(
                          11.5,
                          color: Colors.white,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (isMobileWeb)
            ListenableBuilder(
              listenable: _talk,
              builder: (context, _) {
                if (_talk.isBlank) return const SizedBox.shrink();
                return Positioned(
                  left: 12,
                  right: 12,
                  bottom: 10,
                  child: SafeArea(
                    top: false,
                    child: _MobileDeckControlBar(
                      page: _talk.globalBeatIndex + 1,
                      total: _talk.totalBeats,
                      sectionLabel: '${_talk.section.number} ${_talk.section.title}',
                      onPrev: _talk.back,
                      onNext: _talk.next,
                      onPickSection: _showMobileSectionPicker,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _MobileDeckControlBar extends StatelessWidget {
  const _MobileDeckControlBar({
    required this.page,
    required this.total,
    required this.sectionLabel,
    required this.onPrev,
    required this.onNext,
    required this.onPickSection,
  });

  final int page;
  final int total;
  final String sectionLabel;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPickSection;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DeckPalette.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F0F172A),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed: page > 1 ? onPrev : null,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                '← 이전',
                style: DeckText.body(13, weight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              onTap: onPickSection,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: DeckPalette.bgDeep,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$page / $total',
                      style: DeckText.mono(
                        13,
                        color: DeckPalette.cyan,
                        weight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      sectionLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DeckText.body(
                        11,
                        color: DeckPalette.inkDim,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 44,
            child: FilledButton(
              onPressed: page < total ? onNext : null,
              style: FilledButton.styleFrom(
                backgroundColor: DeckPalette.cyan,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                '다음 →',
                style: DeckText.body(
                  13,
                  color: Colors.white,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
