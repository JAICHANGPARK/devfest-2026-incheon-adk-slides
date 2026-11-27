import 'package:flutter_test/flutter_test.dart';

import 'package:adk_dart_3d_slides/demo/demo_adk_runtime.dart';
import 'package:adk_dart_3d_slides/demo/demo_scenarios.dart';
import 'package:adk_dart_3d_slides/talk/intro_slides.dart';
import 'package:adk_dart_3d_slides/talk/talk_controller.dart';
import 'package:adk_dart_3d_slides/talk/talk_models.dart';
import 'package:adk_dart_3d_slides/world/dash_mascot.dart';
import 'package:adk_dart_3d_slides/world/desk_scene.dart';
import 'package:adk_dart_3d_slides/world/districts.dart';
import 'package:adk_dart_3d_slides/world/flight.dart';
import 'package:adk_dart_3d_slides/world/shot.dart';

class _FakeFlightHost implements CameraFlightHost {
  Shot? lastShot;
  Object? lastDistrict;
  int flyCount = 0;
  int curveCount = 0;

  @override
  void flyTo(Shot targetShot, {double fly = 1.6, bool back = false, bool cut = false}) {
    lastShot = targetShot;
    flyCount++;
  }

  @override
  void flyCurve(ShotCurveEvaluator evaluator, {required double duration}) {
    curveCount++;
    lastShot = evaluator(1.0);
  }

  @override
  void setActiveDistrict(Object district) {
    lastDistrict = district;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('2D Intro → 3D Laptop Reveal', () {
    test('starts on 2D intro Page 0 and triggers deskReveal curve after page 4', () {
      final host = _FakeFlightHost();
      final talk = TalkController(host);

      expect(talk.isIntro2d, isTrue);
      expect(talk.activeIntroPage, 0);
      expect(talk.introFadeOpacity, 1.0);
      expect(talk.chromeOpacity, 0.0);

      for (var p = 1; p < IntroSlides.count; p++) {
        talk.next();
        expect(talk.isIntro2d, isTrue);
        expect(talk.activeIntroPage, p);
      }

      talk.next();
      expect(talk.beat.overlayMode, SlideOverlayMode.deskReveal);
      expect(talk.isDeskReveal, isTrue);
      expect(host.curveCount, 1);
      expect(talk.introFadeOpacity, 1.0);

      talk.tick(0.5);
      expect(talk.introFadeOpacity, 0.0);

      talk.tick(2.4);
      expect(talk.chromeOpacity, 1.0);
    });

    test('DeskScene.computeRevealShot locks on screen at 0 and reaches city at 1', () {
      final start = DeskScene.computeRevealShot(0.0);
      final end = DeskScene.computeRevealShot(1.0);

      expect(start.target.distanceTo(DeskScene.screenMid), lessThan(1e-5));
      expect(start.fovDegrees, closeTo(30.0, 1e-4));
      expect(end.fovDegrees, closeTo(44.0, 1e-4));
      expect(end.eye.y, closeTo(26.0, 1e-4));
    });

    test('provides Dash guide perches for every district', () {
      for (final district in DistrictId.values) {
        final perch = dashPerchFor(district);
        expect(perch.y, greaterThan(5.0));
      }
    });
  });

  group('TalkController & Flight', () {
    test('traverses all 8 sections forward and backward cleanly', () {
      final host = _FakeFlightHost();
      final talk = TalkController(host);

      expect(talk.sections.length, 8);
      expect(talk.sectionIndex, 0);
      expect(talk.globalBeatIndex, 0);
      expect(host.flyCount, 1);

      final total = talk.totalBeats;
      expect(total, greaterThanOrEqualTo(15));

      for (var i = 0; i < total - 1; i++) {
        talk.next();
      }
      expect(talk.sectionIndex, talk.sections.length - 1);
      expect(talk.globalBeatIndex, total - 1);

      for (var i = 0; i < total - 1; i++) {
        talk.back();
      }
      expect(talk.sectionIndex, 0);
      expect(talk.globalBeatIndex, 0);
    });

    test('supports section jump, blank mode, overview, and live panel toggle', () {
      final host = _FakeFlightHost();
      final talk = TalkController(host);

      talk.jumpToSection(5);
      expect(talk.sectionIndex, 5);
      expect(talk.section.number, '05');

      talk.toggleBlank();
      expect(talk.isBlank, isTrue);
      talk.next();
      expect(talk.isBlank, isFalse);

      talk.toggleOverview();
      expect(talk.isOverview, isTrue);
      talk.toggleOverview();
      expect(talk.isOverview, isFalse);

      talk.toggleLivePanel();
      expect(talk.showLivePanel, isTrue);
    });

    test('Flight interpolates start to end pose smoothly with arc lift', () {
      final from = Shot.at(-20, 8, 20, -10, 2, 10, fov: 44, drift: 0);
      final to = Shot.at(20, 10, -20, 10, 2, -10, fov: 38, drift: 0);
      final flight = Flight(from, to, fly: 1.5);

      final start = flight.sample(0.0);
      final mid = flight.sample(0.5);
      final end = flight.sample(1.0);

      expect(start.eye.distanceTo(from.eye), lessThan(1e-4));
      expect(end.eye.distanceTo(to.eye), lessThan(1e-4));
      expect(mid.eye.y, greaterThan((from.eye.y + to.eye.y) * 0.5));
      expect(end.fovRadians, closeTo(to.fovRadians, 1e-5));
    });
  });

  group('DemoAdkRuntime — All 7 Dash Scenarios', () {
    test('executes every real adk_dart scenario and pulses matching Dash agents', () async {
      final pulsedAgents = <String>{};
      final runtime = DemoAdkRuntime(
        initialApiKey: '',
        readProcessEnv: false,
        onAgentPulse: pulsedAgents.add,
      );
      addTearDown(runtime.dispose);

      expect(runtime.model, kDefaultGeminiModel);
      runtime.configure(apiKey: '', mcpUrl: '', model: 'gemini-4-neon');
      expect(runtime.model, 'gemini-4-neon');
      runtime.configure(apiKey: '', mcpUrl: '', model: kDefaultGeminiModel);
      expect(runtime.model, 'gemini-4-hydrogen');

      for (final spec in DemoScenarios.all.values) {
        pulsedAgents.clear();
        await runtime.runScenario(spec.id);

        expect(runtime.isRunning, isFalse, reason: '${spec.id} finished');
        expect(
          runtime.traces.any((t) => t.kind == 'Error'),
          isFalse,
          reason: '${spec.id} had no runtime error',
        );
        expect(
          runtime.streamedAnswer.isNotEmpty,
          isTrue,
          reason: '${spec.id} produced streamed output',
        );
        for (final expectedDash in spec.dashIds) {
          expect(
            pulsedAgents.contains(expectedDash),
            isTrue,
            reason: '${spec.id} should pulse $expectedDash (got $pulsedAgents)',
          );
        }
      }
    });
  });
}
