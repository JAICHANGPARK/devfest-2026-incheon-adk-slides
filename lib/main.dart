import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart';

import 'demo/demo_adk_runtime.dart';
import 'demo/demo_scenarios.dart';
import 'demo/live_adk_panel.dart';
import 'talk/intro_slides.dart';
import 'talk/talk_controller.dart';
import 'talk/talk_overlay.dart';
import 'theme/deck_theme.dart';
import 'world/world_3d.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AdkDart3dSlidesApp());
}

/// Interactive 3D presentation app for DevFest 2026 Incheon (Session 3 · adk_dart).
class AdkDart3dSlidesApp extends StatelessWidget {
  const AdkDart3dSlidesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기',
      debugShowCheckedModeBanner: false,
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

class _SlidesStage extends StatefulWidget {
  const _SlidesStage();

  @override
  State<_SlidesStage> createState() => _SlidesStageState();
}

class _SlidesStageState extends State<_SlidesStage> {
  late final World3D _world;
  late final TalkController _talk;
  late final DemoAdkRuntime _adkRuntime;
  final FocusNode _liveInputFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _world = World3D();
    _talk = TalkController(_world);
    _adkRuntime = DemoAdkRuntime(onAgentPulse: _world.triggerAgentPulse);
    _talk.addListener(_onTalkChanged);
    HardwareKeyboard.instance.addHandler(_onKey);
    Scene.initializeStaticResources().then((_) => _world.initTextures());
    IntroSlides.loadAssets().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _talk.removeListener(_onTalkChanged);
    _liveInputFocus.dispose();
    _adkRuntime.dispose();
    _talk.dispose();
    super.dispose();
  }

  void _onTalkChanged() {
    final preset = _talk.takePendingLivePrompt();
    if (preset != null &&
        _talk.showLivePanel &&
        _adkRuntime.activeUserPrompt != preset &&
        !_adkRuntime.isRunning) {
      final scenario = _talk.card.runnableScenario ?? DemoScenarioId.streamSingle;
      _adkRuntime.runScenario(scenario, customPrompt: preset);
    }
  }

  void _runScenario(DemoScenarioId scenario) {
    _talk.openLivePanel();
    _adkRuntime.runScenario(scenario);
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    final key = event.logicalKey;

    // Yield typing keys when the live ADK input field is focused.
    if (_liveInputFocus.hasFocus) {
      if (key == LogicalKeyboardKey.escape) {
        _liveInputFocus.unfocus();
        return true;
      }
      return false;
    }

    if (HardwareKeyboard.instance.isMetaPressed) return false;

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

    if (key == LogicalKeyboardKey.escape) {
      if (_talk.helpVisible) {
        _talk.toggleHelp();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DeckPalette.bgDeep,
      body: Center(
        child: FittedBox(
          fit: BoxFit.contain,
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
                  GestureDetector(
                    onPanUpdate: (d) =>
                        _world.director.orbitDelta(d.delta.dx, d.delta.dy),
                    onDoubleTap: _world.director.resetOrbit,
                    child: SceneView(
                      _world.scene,
                      camera: _world.director.camera,
                      onTick: (_, dt) {
                        _world.update(dt);
                        _talk.tick(dt);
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

                  // 2D Presentation HUD Overlay (Top bar, World pins, TalkCard, Footer).
                  TalkOverlay(
                    talk: _talk,
                    camera: _world.director.camera,
                    onRunScenario: _runScenario,
                  ),

                  // Embedded Live flutter_adk Stage Drawer (right side).
                  ListenableBuilder(
                    listenable: _talk,
                    builder: (context, _) => AnimatedPositioned(
                      duration: const Duration(milliseconds: 340),
                      curve: Curves.easeOutCubic,
                      right: _talk.showLivePanel ? DeckLayout.margin : -600,
                      top: 62,
                      bottom: 92,
                      child: IgnorePointer(
                        ignoring: !_talk.showLivePanel,
                        child: LiveAdkPanel(
                          runtime: _adkRuntime,
                          inputFocusNode: _liveInputFocus,
                          onClose: _talk.toggleLivePanel,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
