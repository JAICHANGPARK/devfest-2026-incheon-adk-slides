import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_adk/flutter_adk.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'package:adk_dart_3d_slides/demo/adk_markdown_view.dart';
import 'package:adk_dart_3d_slides/demo/adk_web_studio_view.dart';
import 'package:adk_dart_3d_slides/demo/before_server_phone_widget.dart';
import 'package:adk_dart_3d_slides/demo/demo_adk_runtime.dart';
import 'package:adk_dart_3d_slides/demo/demo_adk_runtime_io.dart' as io_runtime;
import 'package:adk_dart_3d_slides/demo/demo_scenarios.dart';
import 'package:adk_dart_3d_slides/demo/devfest_timetable_catalog.dart';
import 'package:adk_dart_3d_slides/demo/in_app_adk_phone_widget.dart';
import 'package:adk_dart_3d_slides/demo/live_adk_panel.dart';
import 'package:adk_dart_3d_slides/demo/local_llm_studio_view.dart';
import 'package:adk_dart_3d_slides/demo/offline_prompt_router.dart';
import 'package:adk_dart_3d_slides/demo/web_search_tool.dart';
import 'package:adk_dart_3d_slides/main.dart'
    show
        computeScenePixelRatio,
        isTextInputFocused,
        shouldPause3dSceneForStudio,
        shouldShowMobileDeckControls,
        shouldThrottlePreviewTick;
import 'package:adk_dart_3d_slides/talk/adk_deep_dive_slides.dart';
import 'package:adk_dart_3d_slides/talk/intro_slide_view.dart';
import 'package:adk_dart_3d_slides/talk/intro_slides.dart';
import 'package:adk_dart_3d_slides/talk/presenter_companion_server.dart';
import 'package:adk_dart_3d_slides/talk/presenter_notes_panel.dart';
import 'package:adk_dart_3d_slides/talk/presenter_window_app.dart';
import 'package:adk_dart_3d_slides/talk/speaker_notes.dart';
import 'package:adk_dart_3d_slides/talk/talk_controller.dart';
import 'package:adk_dart_3d_slides/talk/talk_models.dart';
import 'package:adk_dart_3d_slides/talk/talk_overlay.dart';
import 'package:adk_dart_3d_slides/talk/talk_sections.dart';
import 'package:adk_dart_3d_slides/theme/deck_theme.dart';
import 'package:adk_dart_3d_slides/world/boiler_steam_system.dart';
import 'package:adk_dart_3d_slides/world/city_scenery.dart';
import 'package:adk_dart_3d_slides/world/city_traffic.dart';
import 'package:adk_dart_3d_slides/world/conference_room.dart';
import 'package:adk_dart_3d_slides/world/snowfall_system.dart';
import 'package:adk_dart_3d_slides/world/dash_life.dart';
import 'package:adk_dart_3d_slides/world/data_center_room.dart';
import 'package:adk_dart_3d_slides/world/dash_mascot.dart';
import 'package:adk_dart_3d_slides/world/day_cycle.dart';
import 'package:adk_dart_3d_slides/world/desk_scene.dart';
import 'package:adk_dart_3d_slides/world/districts.dart';
import 'package:adk_dart_3d_slides/world/drone_show.dart';
import 'package:adk_dart_3d_slides/world/eval_board_display.dart';
import 'package:adk_dart_3d_slides/world/fireworks_system.dart';
import 'package:adk_dart_3d_slides/world/flight.dart';
import 'package:adk_dart_3d_slides/world/flutter_phone_app.dart';
import 'package:adk_dart_3d_slides/world/glb_catalog.dart';
import 'package:adk_dart_3d_slides/world/math_helpers.dart';
import 'package:adk_dart_3d_slides/world/pbr_materials.dart';
import 'package:adk_dart_3d_slides/world/plaza_device_screens.dart';
import 'package:adk_dart_3d_slides/world/shot.dart';
import 'package:adk_dart_3d_slides/world/songdo_plan.dart';
import 'package:adk_dart_3d_slides/world/space_station_scene.dart';
import 'package:adk_dart_3d_slides/world/tool_pipeline_display.dart';
import 'package:adk_dart_3d_slides/world/world_3d.dart';

class _FakeFlightHost implements CameraFlightHost {
  Shot? lastShot;
  Object? lastDistrict;
  double lastDayProgress = 0.0;
  double lastLidClose = 0.0;
  double lastDataCenterLidOpen = 0.0;
  int lastMonitorPage = 0;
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

  @override
  void setDayProgress(double progress) {
    lastDayProgress = progress;
  }

  @override
  void setLaptopLidClose(double progress) {
    lastLidClose = progress;
  }

  @override
  void setDataCenterLidOpen(double progress) {
    lastDataCenterLidOpen = progress;
  }

  @override
  void setConferenceMonitorPage(int page) {
    lastMonitorPage = page;
  }
}

class _HangingLlm extends BaseLlm {
  _HangingLlm() : super(model: kDefaultGeminiModel);

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    await Future<void>.delayed(const Duration(seconds: 5));
    yield LlmResponse(
      content: Content.modelText('unreachable'),
      turnComplete: true,
    );
  }
}

class _ThrowingLlm extends BaseLlm {
  _ThrowingLlm() : super(model: kDefaultGeminiModel);

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    throw StateError('HTTP 503 Service Unavailable');
  }
}

class _LiveCounterToolLlm extends BaseLlm {
  _LiveCounterToolLlm({required this.seenTools})
    : super(model: kDefaultGeminiModel);

  final Set<String> seenTools;

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    for (final tool in request.config.tools ?? const <ToolDeclaration>[]) {
      for (final decl in tool.functionDeclarations) {
        seenTools.add(decl.name);
      }
    }
    FunctionResponse? latestToolResponse;
    if (request.contents.isNotEmpty) {
      for (final p in request.contents.last.parts) {
        if (p.functionResponse != null) {
          latestToolResponse = p.functionResponse;
        }
      }
    }
    if (latestToolResponse == null) {
      yield LlmResponse(
        content: Content(
          role: 'model',
          parts: <Part>[
            Part.fromFunctionCall(
              name: 'get_counter_state',
              args: const <String, Object?>{},
              id: 'call_counter_live',
            ),
          ],
        ),
        partial: false,
      );
      return;
    }
    final count = latestToolResponse.response['count'];
    yield LlmResponse(
      content: Content.modelText('실시간 Gemini 확인 결과 현재 카운터는 $count회입니다.'),
      turnComplete: true,
    );
  }
}

class _LiveWorkflowApprovalLlm extends BaseLlm {
  _LiveWorkflowApprovalLlm({required this.receivedPrompts})
    : super(model: kDefaultGeminiModel);

  final List<String> receivedPrompts;

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    final text = request.contents
        .expand((c) => c.parts)
        .map((p) => p.text ?? '')
        .join(' ');
    receivedPrompts.add(text);
    yield LlmResponse(
      content: Content.modelText('### 실시간 Gemini DAG 승인 완료\n- 보안·성능 병렬 결과를 반영해 최종 승인했습니다.'),
      turnComplete: true,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('2D Intro → 3D Laptop Reveal', () {
    test('starts on 2D intro Page 0 and triggers deskReveal curve after page 7', () {
      final host = _FakeFlightHost();
      final talk = TalkController(host);

      expect(IntroSlides.count, 8);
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

      // Next beat enters the 3D conference room via curved monitor zoom.
      talk.next();
      expect(talk.stop.id, 'what_is_adk');
      expect(talk.isDeepDive2d, isTrue);
      expect(host.curveCount, 2);
      expect(talk.deepDiveFadeOpacity, 0.0);

      talk.tick(2.0);
      expect(talk.deepDiveFadeOpacity, 0.0);

      talk.tick(1.7);
      expect(talk.deepDiveFadeOpacity, 1.0);

      // Step through Pages 10..16 and pull back out of conference room toward Page 17.
      for (var k = 0; k < 6; k++) {
        talk.next();
      }
      expect(talk.beat.deepDivePage, 6);
      expect(host.lastMonitorPage, 6);

      talk.next();
      expect(talk.stop.id, 'why_adk_dart');
      expect(host.curveCount, 3);
      expect(host.lastMonitorPage, 6);
      expect(talk.activeDeepDivePage, 6);
      expect(talk.deepDiveFadeOpacity, 1.0);
      expect(talk.hudCardOpacity, 0.0);

      talk.tick(0.5);
      expect(talk.deepDiveFadeOpacity, 0.0);
      expect(talk.hudCardOpacity, 0.0);

      talk.tick(3.0);
      expect(talk.hudCardOpacity, 1.0);
    });

    test('ConferenceRoomScene paints monitor preview and flies smoothly from city overview into north monitor', () {
      for (final page in const [0, 3]) {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder, const ui.Rect.fromLTWH(0, 0, 1600, 900));
        ConferenceRoomScene.paintMonitorPreview(
          canvas,
          const Size(1600, 900),
          page: page,
        );
        final picture = recorder.endRecording();
        picture.dispose();
      }

      final start = ConferenceRoomScene.computeEntryShot(0.0);
      final mid = ConferenceRoomScene.computeEntryShot(0.58);
      final lock = ConferenceRoomScene.computeEntryShot(1.0);

      expect(start.eye.distanceTo(DeskScene.revealEndShot.eye), lessThan(1e-4));
      expect((mid.eye.x - ConferenceRoomScene.origin.x).abs(), lessThan(1.0));
      expect(mid.eye.z, greaterThan(ConferenceRoomScene.origin.z));
      expect(lock.fovDegrees, closeTo(34.0, 1e-4));
      expect(lock.target.distanceTo(ConferenceRoomScene.screenMid), lessThan(1e-5));

      final destShot = Shot.rightFramed(
        eye: vm.Vector3(-32.5, 9.5, 21.0),
        subject: vm.Vector3(-32.5, 3.0, 0.6),
        fov: 45,
        rightBias: 0.44,
      );
      final exitStart = ConferenceRoomScene.computeExitShot(0.0, destShot);
      final exitDoorway = ConferenceRoomScene.computeExitShot(0.45, destShot);
      final exitArc = ConferenceRoomScene.computeExitShot(0.72, destShot);
      final exitEnd = ConferenceRoomScene.computeExitShot(1.0, destShot);

      expect(
        exitStart.eye.distanceTo(ConferenceRoomScene.monitorLockShot.eye),
        lessThan(1e-4),
      );
      expect(exitDoorway.eye.z, greaterThan(ConferenceRoomScene.origin.z + 10.0));
      expect(exitArc.eye.y, greaterThan(7.5));
      expect(exitEnd.eye.distanceTo(destShot.eye), lessThan(1e-4));
    });

    test('IntroSlides paints all 8 2D pages cleanly without layout or canvas errors', () {
      for (var p = 0; p < IntroSlides.count; p++) {
        for (final t in const [0.0, 5.0]) {
          final recorder = ui.PictureRecorder();
          final canvas = ui.Canvas(recorder, const ui.Rect.fromLTWH(0, 0, 1600, 900));
          IntroSlides.paint(canvas, const Size(1600, 900), p, t);
          final picture = recorder.endRecording();
          picture.dispose();
        }
      }
    });

    testWidgets('IntroSlideView renders selectable pages and cleaned speaker intro with LinkedIn QR', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1600, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (var p = 0; p < IntroSlides.count; p++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: IntroSlideView(page: p, time: 5.0),
            ),
          ),
        );
        expect(find.byType(SelectionArea), findsOneWidget);
        if (p == 0) {
          expect(find.text('Incheon'), findsOneWidget);
          expect(find.text('2026'), findsOneWidget);
          expect(find.text('Dart와 Flutter로 끝내는\nAI 에이전트 개발'), findsOneWidget);
          expect(find.textContaining('박제창 (Jaichang Park)'), findsOneWidget);
        } else if (p == 1) {
          expect(find.text('LinkedIn'), findsOneWidget);
          expect(find.text('QR 코드로 연결하기'), findsOneWidget);
          expect(find.text(IntroSlides.linkedInUrl), findsNothing);
          expect(find.textContaining('오픈소스'), findsNothing);
          expect(find.textContaining('Flutter 앱은 Dart로 만들고 있는데'), findsNothing);
        } else if (p == 3) {
          expect(find.text('OpenAI Agents SDK'), findsOneWidget);
          expect(find.text('Anthropic · Claude Agent SDK'), findsOneWidget);
          expect(find.text('ADK (Agent Development Kit)'), findsOneWidget);
        } else if (p == 7) {
          expect(find.text('오늘 살펴볼 내용'), findsOneWidget);
          expect(find.text('이제 3D ADK City로 들어가 보겠습니다'), findsNothing);
        }
      }
    });

    test('DeskScene.computeRevealShot keeps rooftop cafe and laptop visible in end & overview shots', () {
      final start = DeskScene.computeRevealShot(0.0);
      final end = DeskScene.computeRevealShot(1.0);

      expect(start.target.distanceTo(DeskScene.screenMid), lessThan(1e-5));
      expect(start.fovDegrees, closeTo(30.0, 1e-4));
      expect(end.fovDegrees, closeTo(48.0, 1e-4));
      expect(end.eye.y, closeTo(80.0, 1e-4));
      expect(end.eye.distanceTo(overviewCityShot.eye), lessThan(1e-4));
      expect(end.target.distanceTo(overviewCityShot.target), lessThan(1e-4));

      // Verify rooftop cafe sits cleanly between inner_south (z=12.2) and outer_south (z=36.5).
      expect(DeskScene.deckOrigin.z, inInclusiveRange(18.0, 30.0));

      // Verify the laptop screen remains inside the camera frustum at revealEndShot and overviewCityShot.
      for (final shot in [end, overviewCityShot]) {
        final forward = (shot.target - shot.eye).normalized();
        final right = forward.cross(vm.Vector3(0, 1, 0)).normalized();
        final up = right.cross(forward).normalized();
        final toLaptop = DeskScene.screenMid - shot.eye;
        final depth = toLaptop.dot(forward);
        expect(depth, greaterThan(5.0));

        final halfV = math.tan(shot.fovRadians * 0.5);
        final ndcY = toLaptop.dot(up) / (depth * halfV);
        final ndcX = toLaptop.dot(right) / (depth * halfV * (16.0 / 9.0));
        expect(ndcY.abs(), lessThan(0.85));
        expect(ndcX.abs(), lessThan(0.85));
      }

      // Verify Eval Lab, Launch Station, and LZ-1 Recovery Pad all stay inside overviewCityShot.
      final ovFwd = (overviewCityShot.target - overviewCityShot.eye).normalized();
      final ovRight = ovFwd.cross(vm.Vector3(0, 1, 0)).normalized();
      final ovUp = ovRight.cross(ovFwd).normalized();
      final ovHalfV = math.tan(overviewCityShot.fovRadians * 0.5);
      for (final pt in [
        SongdoPlan.evalLabCenter + vm.Vector3(0, 6, 0),
        SongdoPlan.launchStationCenter + vm.Vector3(0, 8, 0),
        SongdoPlan.boosterRecoveryCenter + vm.Vector3(0, 4, 0),
      ]) {
        final v = pt - overviewCityShot.eye;
        final d = v.dot(ovFwd);
        final nx = v.dot(ovRight) / (d * ovHalfV * (16.0 / 9.0));
        final ny = v.dot(ovUp) / (d * ovHalfV);
        expect(d, greaterThan(5.0));
        expect(nx.abs(), lessThan(0.90));
        expect(ny.abs(), lessThan(0.85));
      }
    });

    test('provides Dash guide perches for every district', () {
      for (final district in DistrictId.values) {
        final perch = dashPerchFor(district);
        expect(perch.y, greaterThan(5.0));
      }
    });

    test('DashLifeSystem samples finite patrol, flight, workout, and tag paths', () {
      final route = [
        vm.Vector3(0, 0, 0),
        vm.Vector3(4, 0, 0),
        vm.Vector3(4, 0, 4),
      ];
      final (p1, _, pause1) = DashLifeSystem.sampleClosedRoute(
        route,
        1.0,
        speed: 1.5,
        phase: 0.0,
        pauseInterval: 8.0,
      );
      final (p2, _, pause2) = DashLifeSystem.sampleClosedRoute(
        route,
        7.0,
        speed: 1.5,
        phase: 0.0,
        pauseInterval: 8.0,
      );
      expect(pause1, isFalse);
      expect(pause2, isTrue);
      expect(p1.distanceTo(p2), greaterThan(0.2));

      final fly0 = DashLifeSystem.sampleFlyerPoint(
        vm.Vector3.zero(),
        14.0,
        11.0,
        8.0,
        1.0,
        0.0,
        figureEight: true,
      );
      final fly1 = DashLifeSystem.sampleFlyerPoint(
        vm.Vector3.zero(),
        14.0,
        11.0,
        8.0,
        1.0,
        1.2,
        figureEight: true,
      );
      expect(fly0.y, greaterThan(5.0));
      expect(fly1.y, greaterThan(5.0));
      expect(fly0.distanceTo(fly1), greaterThan(1.0));

      final lifts = [for (var i = 0; i < 10; i++) DashLifeSystem.sampleWorkoutLift(i * 0.25)];
      expect(lifts.every((v) => v >= 0.0 && v <= 1.0), isTrue);
      expect(lifts.reduce((a, b) => a > b ? a : b), greaterThan(0.8));
      expect(lifts.reduce((a, b) => a < b ? a : b), lessThan(0.2));

      final tagA = DashLifeSystem.sampleTagPoint(0.2);
      final tagB = DashLifeSystem.sampleTagPoint(1.8);
      expect(tagA.distanceTo(tagB), greaterThan(0.5));

      final (vx0, vz0, vyaw0) = CityTrafficSystem.sampleRoadLoop(
        CityTrafficSystem.innerParkLoop,
        4.0,
        laneOffset: 0.96,
      );
      final (vx1, vz1, vyaw1) = CityTrafficSystem.sampleRoadLoop(
        CityTrafficSystem.innerParkLoop,
        36.0,
        laneOffset: 0.96,
      );
      expect(vx0.isFinite && vz0.isFinite && vyaw0.isFinite, isTrue);
      expect(vx1.isFinite && vz1.isFinite && vyaw1.isFinite, isTrue);
      expect(vm.Vector2(vx0, vz0).distanceTo(vm.Vector2(vx1, vz1)), greaterThan(2.0));
    });

    test('CityTrafficSystem signals cycle cleanly and vehicles never collide over 60s', () {
      // Signal state verification: never both green simultaneously.
      final seenEw = <SignalAspect>{};
      final seenNs = <SignalAspect>{};
      for (var t = 0.0; t < TrafficSimulation.cycleSeconds; t += 0.25) {
        final s = CityTrafficSystem.signalStateAt(t);
        expect(s.ew == SignalAspect.green && s.ns == SignalAspect.green, isFalse);
        seenEw.add(s.ew);
        seenNs.add(s.ns);
      }
      expect(seenEw, containsAll(SignalAspect.values));
      expect(seenNs, containsAll(SignalAspect.values));

      // Step full traffic simulation for 60s at 30fps and assert zero collisions.
      final sim = TrafficSimulation();
      var sawStopAtSignal = false;
      var minPairDist = double.infinity;
      const dt = 1.0 / 30.0;

      for (var frame = 0; frame < 1800; frame++) {
        final time = frame * dt;
        sim.step(dt, time);

        if (sim.vehicles.any((v) => v.trackIndex <= 1 && v.speed < 0.08)) {
          sawStopAtSignal = true;
        }

        for (var i = 0; i < sim.vehicles.length; i++) {
          for (var j = i + 1; j < sim.vehicles.length; j++) {
            final a = sim.vehicles[i];
            final b = sim.vehicles[j];
            final d = vm.Vector2(a.x, a.z).distanceTo(vm.Vector2(b.x, b.z));
            if (d < minPairDist) minPairDist = d;
            if (a.trackIndex == b.trackIndex) {
              expect(
                d,
                greaterThan(a.halfLength + b.halfLength + 0.8),
                reason: 'Same-lane overlap between ${a.id} and ${b.id} at t=$time',
              );
            } else {
              expect(
                d,
                greaterThan(2.4),
                reason: 'Cross-lane collision between ${a.id} and ${b.id} at t=$time',
              );
            }
          }
        }
      }

      expect(sawStopAtSignal, isTrue);
      expect(minPairDist, greaterThan(2.4));
    });

    test('CityTrafficSystem stops at every red light across all 4 tracks and aligns 3D gantries with controlled axes', () {
      // 1. Every gantry arm must hang over its controlled road and its lamps must face that axis.
      expect(CityTrafficSystem.gantrySpecs.length, 12);
      for (final spec in CityTrafficSystem.gantrySpecs) {
        final xform = trs(vm.Vector3(spec.x, 0.0, spec.z), rotY: spec.yaw);
        final headPos = xform.transform3(vm.Vector3(2.25, 0.0, 0.0));
        final faceNormal = xform.transformed3(vm.Vector3(0.0, 0.0, 1.0)) -
            xform.transformed3(vm.Vector3.zero());

        if (spec.isEastWest) {
          expect(
            faceNormal.x.abs(),
            greaterThan(0.99),
            reason: 'EW gantry ${spec.id} lamp normal must face +-X (got $faceNormal)',
          );
          final overEwRoad = SongdoPlan.ewZs.any(
            (z) => (headPos.z - z).abs() <= SongdoPlan.roadHalf,
          );
          expect(
            overEwRoad,
            isTrue,
            reason: 'EW gantry ${spec.id} signal head $headPos must overhang an EW road',
          );
        } else {
          expect(
            faceNormal.z.abs(),
            greaterThan(0.99),
            reason: 'NS gantry ${spec.id} lamp normal must face +-Z (got $faceNormal)',
          );
          final overNsRoad = SongdoPlan.nsXs.any(
            (x) => (headPos.x - x).abs() <= SongdoPlan.roadHalf,
          );
          expect(
            overNsRoad,
            isTrue,
            reason: 'NS gantry ${spec.id} signal head $headPos must overhang an NS road',
          );
        }
      }

      // 2. Over 60s at 30fps, zero vehicles may cross a red stop line on any track,
      // and outer boulevard vehicles must also stop at outer signalized junctions.
      final sim = TrafficSimulation();
      for (final track in sim.tracks) {
        expect(track.stopLines.length, 4, reason: 'Track ${track.id} must have 4 signalized stop lines');
      }

      var sawOuterStop = false;
      const dt = 1.0 / 30.0;
      for (var frame = 0; frame < 1800; frame++) {
        final time = frame * dt;
        final signals = TrafficSimulation.signalStateAt(time);
        final prevFronts = <String, double>{
          for (final v in sim.vehicles)
            v.id: ((v.dist + v.halfLength) % sim.tracks[v.trackIndex].totalLength),
        };

        sim.step(dt, time);

        for (final v in sim.vehicles) {
          final track = sim.tracks[v.trackIndex];
          final perim = track.totalLength;
          final prevFront = prevFronts[v.id]!;
          final curFront = (v.dist + v.halfLength) % perim;
          if (v.trackIndex >= 2 && v.speed < 0.08) {
            sawOuterStop = true;
          }

          for (final sl in track.stopLines) {
            final aspect = sl.isEastWest ? signals.ew : signals.ns;
            if (aspect != SignalAspect.red) continue;

            var prevDelta = sl.stopDist - prevFront;
            if (prevDelta <= -perim * 0.5) prevDelta += perim;
            if (prevDelta > perim * 0.5) prevDelta -= perim;

            var curDelta = sl.stopDist - curFront;
            if (curDelta <= -perim * 0.5) curDelta += perim;
            if (curDelta > perim * 0.5) curDelta -= perim;

            if (prevDelta >= -0.05 && prevDelta < 10.0) {
              expect(
                curDelta,
                greaterThanOrEqualTo(-0.06),
                reason:
                    'Vehicle ${v.id} on ${track.id} ran red light at stopDist=${sl.stopDist} (t=$time)',
              );
            }
          }
        }
      }

      expect(sawOuterStop, isTrue);
    });

    test('buildCuratedTreeSpots places trees inside park lawns and never on roads or buildings', () {
      final spots = buildCuratedTreeSpots();
      expect(spots.length, greaterThanOrEqualTo(40));

      // Verify all 4 Central Park corner lawn trees exist (`(±8.4, ±7.8)`) cleanly inside park grass.
      final centralParkTrees = spots.where((t) => t.$1.abs() < 9.5 && t.$2.abs() < 9.5).toList();
      expect(centralParkTrees.length, 4);

      for (final (x, z, _, _) in spots) {
        final isCentralCorner = x.abs() < 9.5 && z.abs() < 9.5;
        expect(
          isBlockedForTree(x, z, pad: isCentralCorner ? 0.20 : 1.2),
          isFalse,
          reason: 'Tree at ($x, $z) overlaps road, sidewalk, or building',
        );
      }
    });

    test('SongdoPlan places every district, cafe, and landmark cleanly inside its block lot off asphalt', () {
      final centers = <(String, vm.Vector3)>[
        ('plaza', SongdoPlan.plazaCenter),
        ('entryGate', SongdoPlan.entryGateCenter),
        ('eventHighway', SongdoPlan.eventHighwayCenter),
        ('orchestration', SongdoPlan.orchestrationCenter),
        ('toolsFoundry', SongdoPlan.toolsFoundryCenter),
        ('eastGym', SongdoPlan.eastGymCenter),
        ('protocolBridges', SongdoPlan.protocolBridgesCenter),
        ('evalLab', SongdoPlan.evalLabCenter),
        ('seesaw', SongdoPlan.seesawCenter),
        ('rooftopCafe', SongdoPlan.cafeDeckOrigin),
        ('hanok', SongdoPlan.hanokCenter),
        ('triBowl', SongdoPlan.triBowlCenter),
        ('poscoTower', SongdoPlan.poscoCenter),
        ('gTower', SongdoPlan.gTowerCenter),
        ('convensia', SongdoPlan.convensiaCenter),
      ];
      for (final (label, p) in centers) {
        expect(
          SongdoPlan.isOnRoadOrSidewalk(p.x, p.z, pad: 0.5),
          isFalse,
          reason: '$label at (${p.x}, ${p.z}) overlaps road or sidewalk',
        );
      }

      expect(SongdoPlan.northCenterLot.contains(SongdoPlan.canalRect.cx, SongdoPlan.canalRect.cz), isTrue);
      expect(SongdoPlan.westCenterLot.contains(SongdoPlan.entryGateCenter.x, SongdoPlan.entryGateCenter.z), isTrue);
      expect(SongdoPlan.northWestLot.contains(SongdoPlan.eventHighwayCenter.x, SongdoPlan.eventHighwayCenter.z), isTrue);
      expect(SongdoPlan.northEastLot.contains(SongdoPlan.orchestrationCenter.x, SongdoPlan.orchestrationCenter.z), isTrue);
      expect(SongdoPlan.eastCenterLot.contains(SongdoPlan.toolsFoundryCenter.x, SongdoPlan.toolsFoundryCenter.z), isTrue);
      expect(SongdoPlan.eastCenterLot.contains(SongdoPlan.eastGymCenter.x, SongdoPlan.eastGymCenter.z), isTrue);
      expect(SongdoPlan.southEastLot.contains(SongdoPlan.protocolBridgesCenter.x, SongdoPlan.protocolBridgesCenter.z), isTrue);
      expect(SongdoPlan.southWestLot.contains(SongdoPlan.seesawCenter.x, SongdoPlan.seesawCenter.z), isTrue);
      expect(SongdoPlan.southCenterLot.contains(SongdoPlan.cafeDeckOrigin.x, SongdoPlan.cafeDeckOrigin.z), isTrue);
    });

    test('All streetside buildings, landmarks, and urban infill footprints stay strictly off roads and sidewalks', () {
      for (var i = 0; i < SongdoPlan.streetsideBuildingRects.length; i++) {
        final r = SongdoPlan.streetsideBuildingRects[i];
        expect(
          SongdoPlan.rectOverlapsRoadOrSidewalk(r.x0, r.z0, r.x1, r.z1, pad: 0.25),
          isFalse,
          reason: 'streetsideBuildingRects[$i] (${r.x0},${r.z0})..(${r.x1},${r.z1}) overlaps road or sidewalk',
        );
      }

      // Check every physical landmark/district rect (excluding the South reveal camera corridor).
      for (var i = 0; i < SongdoPlan.landmarkAndDistrictRects.length - 1; i++) {
        final r = SongdoPlan.landmarkAndDistrictRects[i];
        expect(
          SongdoPlan.rectOverlapsRoadAsphalt(r.x0, r.z0, r.x1, r.z1),
          isFalse,
          reason: 'landmarkAndDistrictRects[$i] (${r.x0},${r.z0})..(${r.x1},${r.z1}) overlaps road asphalt',
        );
      }

      expect(SongdoPlan.roadNorthEdge, closeTo(SongdoPlan.ewZs.first - SongdoPlan.roadHalf, 1e-6));
      expect(SongdoPlan.roadSouthEdge, closeTo(SongdoPlan.ewZs.last + SongdoPlan.roadHalf, 1e-6));
      expect(SongdoPlan.roadWestEdge, closeTo(SongdoPlan.nsXs.first - SongdoPlan.roadHalf, 1e-6));
      expect(SongdoPlan.roadEastEdge, closeTo(SongdoPlan.nsXs.last + SongdoPlan.roadHalf, 1e-6));

      final infill = buildUrbanInfillPlacements();
      expect(infill.length, greaterThanOrEqualTo(60));
      expect(infill.where((s) => s.z < -81.0 && s.z > -106.0).length, greaterThanOrEqualTo(10));
      expect(infill.where((s) => s.z < -95.0).length, greaterThanOrEqualTo(15));
      expect(infill.where((s) => s.x > 110.0).length, greaterThanOrEqualTo(10));
      expect(infill.where((s) => s.z > 65.0).length, greaterThanOrEqualTo(6));
      for (final spec in infill) {
        final r = spec.footprintRect;
        expect(
          SongdoPlan.rectOverlapsRoadOrSidewalk(r.x0, r.z0, r.x1, r.z1, pad: 0.25),
          isFalse,
          reason: 'Infill seed=${spec.seed} (${r.x0},${r.z0})..(${r.x1},${r.z1}) overlaps road or sidewalk',
        );
        expect(
          r.overlaps(SongdoPlan.launchStationRect, pad: 0.35),
          isFalse,
          reason: 'Infill seed=${spec.seed} overlaps Launch Station',
        );
        expect(
          r.overlaps(SongdoPlan.boosterRecoveryRect, pad: 0.35),
          isFalse,
          reason: 'Infill seed=${spec.seed} overlaps LZ-1 Booster Recovery Pad',
        );
        // Keep central southern camera corridor and Launch Station sightline clear.
        expect(
          spec.x.abs() < 18.0 && spec.z > 44.0,
          isFalse,
          reason: 'Infill seed=${spec.seed} intrudes on South central camera corridor',
        );
        expect(
          spec.x > 50.0 && spec.x < 84.5 && spec.z > 48.0,
          isFalse,
          reason: 'Infill seed=${spec.seed} intrudes on Launch Station southern sightline',
        );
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

      // Section 00 -> what_is_adk goes straight to 7 2D deep-dive slides.
      talk.jumpToSection(0);
      talk.jumpToStop(1);
      expect(talk.stop.id, 'what_is_adk');
      expect(talk.stop.beats.length, 7);
      for (var p = 0; p < 7; p++) {
        talk.jumpToBeat(p);
        expect(talk.isDeepDive2d, isTrue);
        expect(talk.beat.deepDivePage, p);
        expect(talk.chromeOpacity, 1.0);
        expect(talk.introFadeOpacity, 0.0);
      }

      // Section 01 -> why_adk_dart + adk_packages stops cleanly showcase the 5 packages.
      talk.jumpToSection(1);
      expect(talk.section.stops.length, 2);
      expect(talk.stop.id, 'why_adk_dart');
      expect(talk.stop.beats.length, 1);

      talk.next();
      expect(talk.stop.id, 'adk_packages');
      expect(talk.stop.beats.length, 2);
      expect(talk.beat.district, DistrictId.flutterPlaza);
      final packageLabels = talk.card.facts
          .whereType<FactRow>()
          .map((f) => f.label)
          .toList();
      expect(
        packageLabels,
        containsAll(const <String>[
          'adk',
          'adk_dart',
          'flutter_adk',
          'adk_mcp',
          'adk_litertlm',
        ]),
      );
      expect(
        talk.card.codeSnippet,
        contains('adk · flutter_adk · adk_litertlm -> adk_dart -> adk_mcp'),
      );

      // Step-by-step FactFlow navigation (Section 02 -> how_adk_works has 5 beats).
      talk.jumpToSection(2);
      expect(talk.stop.id, 'how_adk_works');
      expect(talk.stop.beats.length, 5);
      final flow = talk.card.facts.whereType<FactFlow>().first;
      expect(flow.highlightActiveBeat, isTrue);
      expect(flow.steps.length, 5);
      for (final step in flow.steps) {
        expect(step.headline, isNotNull);
        expect(step.dataFlow, isNotNull);
        expect(step.details, isNotEmpty);
        expect(step.apiSignature, isNotNull);
      }
      expect(flow.steps[3].apiSignature, contains('tool.run('));
      talk.jumpToBeat(3);
      expect(talk.beatIndex, 3);
      talk.jumpToBeat(1);
      expect(talk.beatIndex, 1);

      // Section 03 -> sequential_relay, parallel_squad, loop_arena include '언제 쓰나요?'.
      talk.jumpToSection(3);
      for (final stopId in const <String>[
        'sequential_relay',
        'parallel_squad',
        'loop_arena',
      ]) {
        final stop = talk.section.stops.firstWhere((s) => s.id == stopId);
        expect(
          stop.card.facts.whereType<FactRow>().any((r) => r.label == '언제 쓰나요?'),
          isTrue,
        );
      }
      final adk2Idx = talk.section.stops.indexWhere((s) => s.id == 'adk_2_overview');
      final dagIdx = talk.section.stops.indexWhere((s) => s.id == 'workflow_dag');
      expect(adk2Idx, greaterThanOrEqualTo(0));
      expect(dagIdx, adk2Idx + 1);
      expect(talk.section.stops[adk2Idx].beats.length, 1);
      expect(talk.totalBeats, 76);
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

    test('DayCycleController progresses from morning -> midday -> festival night', () {
      final morning = DayCycleController.sample(0.0);
      final midday = DayCycleController.sample(0.5);
      final sunset = DayCycleController.sample(0.75);
      final night = DayCycleController.sample(1.0);

      expect(morning.nightFactor, 0.0);
      expect(morning.fireworkIntensity, 0.0);
      expect(midday.lightIntensity, greaterThan(morning.lightIntensity));
      expect(midday.lightIntensity, greaterThan(sunset.lightIntensity));
      expect(sunset.horizon.x, greaterThan(sunset.horizon.z)); // Warm sunset sky
      expect(night.nightFactor, 1.0);
      expect(night.fireworkIntensity, 1.0);
      expect(night.lightIntensity, greaterThanOrEqualTo(1.4));
      expect(night.environmentIntensity, greaterThanOrEqualTo(0.55));
      expect(night.zenith.y, lessThan(morning.zenith.y));
    });

    test('FireworksSystem stays parked during daylight and bursts sparks at night', () {
      final fireworks = FireworksSystem();
      expect(fireworks.hasDashPattern, isTrue);
      final dashSparks = FireworksSystem.buildDashSparkTemplate();
      expect(dashSparks.length, FireworksSystem.dashSparkCount);
      var maxAbsX = 0.0;
      for (final s in dashSparks) {
        expect(s.offset.x.isFinite && s.offset.y.isFinite && s.offset.z.isFinite, isTrue);
        maxAbsX = math.max(maxAbsX, s.offset.x.abs());
      }
      // Wings stay compact and tucked like official Flutter Dash (not wide seagull arcs).
      expect(maxAbsX, lessThanOrEqualTo(1.05));

      fireworks.update(0.2, intensity: 0.0);
      expect(fireworks.activeIntensity, 0.0);
      expect(fireworks.visibleSparkCount, 0);

      var sawSparks = false;
      for (var i = 0; i < 40; i++) {
        fireworks.update(0.1, intensity: 1.0);
        if (fireworks.visibleSparkCount > 0) {
          sawSparks = true;
        }
      }
      expect(fireworks.activeIntensity, 1.0);
      expect(sawSparks, isTrue);

      fireworks.update(0.1, intensity: 0.0);
      expect(fireworks.visibleSparkCount, 0);
    });

    test('DroneShowSystem forms 144-drone ADK, Dash, GDG, and DEVFEST night formations', () {
      for (final formation in DroneFormation.values) {
        final pts = DroneShowSystem.buildFormation(formation);
        expect(pts.length, DroneShowSystem.droneCount);
        var minX = double.infinity;
        var maxX = double.negativeInfinity;
        for (final p in pts) {
          expect(p.offset.x.isFinite && p.offset.y.isFinite && p.offset.z.isFinite, isTrue);
          minX = math.min(minX, p.offset.x);
          maxX = math.max(maxX, p.offset.x);
        }
        expect(maxX - minX, greaterThan(10.0));
        if (formation == DroneFormation.dash) {
          // Plump Dash wings stay tucked neatly around body width.
          expect(maxX, lessThanOrEqualTo(6.0));
          expect(minX, greaterThanOrEqualTo(-6.0));
        }
        if (formation == DroneFormation.devfest) {
          expect(maxX - minX, greaterThan(18.0));
          expect((minX + maxX).abs(), lessThan(1.0));
        }
      }

      final show = DroneShowSystem();
      show.update(0.2, intensity: 0.0);
      expect(show.activeDroneCount, 0);

      // Verify horizontal left-to-right readability when camera faces North (-Z):
      // screen-left is +X, screen-right is -X.
      final leftLetterPos = DroneShowSystem.worldPositionForOffset(
        vm.Vector3(-6.8, 0.0, 0.0),
      );
      final rightLetterPos = DroneShowSystem.worldPositionForOffset(
        vm.Vector3(6.8, 0.0, 0.0),
      );
      expect(leftLetterPos.x, greaterThan(rightLetterPos.x));

      // Verify fireworks launch zones stay well separated horizontally from drones.
      final fireworks = FireworksSystem();
      for (final launch in fireworks.launchPositions) {
        final dx = launch.x - DroneShowSystem.showCenter.x;
        final dz = launch.z - DroneShowSystem.showCenter.z;
        final xzDist = math.sqrt(dx * dx + dz * dz);
        expect(xzDist, greaterThanOrEqualTo(22.0));
      }

      final seenFormations = <DroneFormation>{};
      for (var i = 0; i < 130; i++) {
        show.update(0.2, intensity: 1.0);
        expect(show.activeDroneCount, DroneShowSystem.droneCount);
        seenFormations.add(show.currentFormation);
      }
      expect(seenFormations, containsAll(DroneFormation.values));

      show.update(0.1, intensity: 0.0);
      expect(show.activeDroneCount, 0);
    });

    test('TalkController progresses time-of-day monotonically and closes laptop at finale', () {
      final host = _FakeFlightHost();
      final talk = TalkController(host);

      expect(talk.dayProgress, 0.0);
      expect(talk.isDeskClosing, isFalse);
      expect(talk.laptopLidCloseProgress, 0.0);

      talk.jumpToSection(3);
      expect(talk.dayProgress, inInclusiveRange(0.45, 0.65));
      expect(host.lastDayProgress, talk.dayProgress);

      // Section 06 enters Orbital Spaceship (`adk_web_station`) then returns for Flutter finale (`flutter_adk_ui`).
      talk.jumpToSection(6);
      expect(talk.section.stops.map((s) => s.id), ['adk_web_station', 'flutter_adk_ui']);
      expect(talk.stop.id, 'adk_web_station');
      expect(talk.dayProgress, greaterThanOrEqualTo(0.90));
      expect(host.lastDayProgress, greaterThanOrEqualTo(0.90));

      talk.next();
      expect(talk.isAdkWebStudio2d, isTrue);
      talk.next();
      expect(talk.stop.id, 'flutter_adk_ui');
      expect(talk.dayProgress, greaterThanOrEqualTo(0.94));

      talk.jumpToSection(7);
      expect(talk.section.stops.length, 1);
      expect(talk.section.stops.map((s) => s.id), ['closing']);
      expect(talk.stop.id, 'closing');
      expect(talk.isDeskClosing, isTrue);
      expect(talk.dayProgress, 1.0);
      expect(host.lastDayProgress, 1.0);
      expect(talk.laptopLidCloseProgress, 0.0);
      expect(talk.closingBannerOpacity, 0.0);

      // Simulate time advancing so the lid closes and closing banner appears.
      for (var i = 0; i < 36; i++) {
        talk.tick(0.1);
      }
      expect(talk.laptopLidCloseProgress, 1.0);
      expect(host.lastLidClose, 1.0);
      expect(talk.closingBannerOpacity, 1.0);
      expect(talk.chromeOpacity, 0.0);

      // Stepping backward returns to Section 06 and reopens the lid cleanly.
      talk.back();
      expect(talk.isDeskClosing, isFalse);
      expect(talk.laptopLidCloseProgress, 0.0);
      expect(host.lastLidClose, 0.0);
    });

    test('DeskScene.closingLaptopShot stays on rooftop cafe facing north over laptop', () {
      final shot = DeskScene.closingLaptopShot;
      expect(shot.target.z, lessThan(shot.eye.z));
      expect(
        (shot.eye.x - DeskScene.deckOrigin.x).abs(),
        lessThan(4.0),
      );
      expect(
        (shot.eye.z - DeskScene.deckOrigin.z).abs(),
        lessThan(3.2),
      );
      expect(shot.eye.y, greaterThan(DeskScene.deckOrigin.y + 1.0));
    });

    test('Shot.rightFramed places key 3D Dash clusters in visible right half clear of left HUD card', () {
      final talk = TalkController(_FakeFlightHost());
      const viewport = Size(1600, 900);

      void expectOnRightHalf(Shot shot, vm.Vector3 worldPoint, String label) {
        final cam = PerspectiveCamera(
          position: shot.eye,
          target: shot.target,
          fovRadiansY: shot.fovRadians,
          fovNear: 0.2,
          fovFar: 400.0,
        );
        final projected = projectToScreen(worldPoint, cam, viewport);
        expect(projected, isNotNull, reason: '$label should project inside view');
        expect(
          projected!.dx,
          inInclusiveRange(840.0, 1560.0),
          reason: '$label projected x=${projected.dx.toStringAsFixed(1)} must clear 810px HUD card',
        );
      }

      // Section 01: Entry Gate Before (screen-LEFT) -> After (screen-RIGHT)
      talk.jumpToSection(1);
      expectOnRightHalf(talk.beat.shot, vm.Vector3(-32.5, 3.0, 0.6), '01_entry_gate');
      final entryCam = PerspectiveCamera(
        position: talk.beat.shot.eye,
        target: talk.beat.shot.target,
        fovRadiansY: talk.beat.shot.fovRadians,
        fovNear: 0.2,
        fovFar: 400.0,
      );
      final beforePinPos = projectToScreen(talk.beat.pins[0].worldPos, entryCam, viewport);
      final afterPinPos = projectToScreen(talk.beat.pins[1].worldPos, entryCam, viewport);
      expect(beforePinPos, isNotNull);
      expect(afterPinPos, isNotNull);
      expect(beforePinPos!.dx, inInclusiveRange(840.0, 1560.0));
      expect(afterPinPos!.dx, inInclusiveRange(840.0, 1560.0));
      expect(beforePinPos.dx, lessThan(afterPinPos.dx));

      // Section 02: Event Highway center
      talk.jumpToSection(2);
      expectOnRightHalf(talk.beat.shot, vm.Vector3(-37.0, 3.6, -29.5), '02_event_highway');

      // Section 03: Sequential, Parallel, Loop, Workflow DAG
      talk.jumpToSection(3);
      talk.jumpToStop(0);
      expectOnRightHalf(talk.beat.shot, vm.Vector3(25.5, 2.2, -34.1), '03_sequential');
      talk.jumpToStop(1);
      expectOnRightHalf(talk.beat.shot, vm.Vector3(35.5, 2.2, -34.1), '03_parallel');
      talk.jumpToStop(2);
      expectOnRightHalf(talk.beat.shot, vm.Vector3(26.2, 1.6, -26.3), '03_loop');
      talk.jumpToStop(3);
      expectOnRightHalf(talk.beat.shot, vm.Vector3(35.5, 2.2, -26.3), '03_workflow_dag');

      // Section 04: Tools Foundry (tool_dash on left -> Runner center -> Tool stations right)
      talk.jumpToSection(4);
      expectOnRightHalf(talk.beat.shot, vm.Vector3(35.0, 2.5, -2.0), '04_tools_foundry');
      for (var b = 0; b < talk.stop.beats.length; b++) {
        talk.jumpToBeat(b);
        for (var p = 0; p < talk.beat.pins.length; p++) {
          expectOnRightHalf(
            talk.beat.shot,
            talk.beat.pins[p].worldPos,
            '04_tools_foundry_b${b}_p$p',
          );
        }
      }
      talk.jumpToBeat(0);
      final toolsCam = PerspectiveCamera(
        position: talk.beat.shot.eye,
        target: talk.beat.shot.target,
        fovRadiansY: talk.beat.shot.fovRadians,
        fovNear: 0.2,
        fovFar: 400.0,
      );
      final dashPinX = projectToScreen(talk.beat.pins[0].worldPos, toolsCam, viewport)!.dx;
      final stationPinX = projectToScreen(talk.beat.pins[1].worldPos, toolsCam, viewport)!.dx;
      expect(dashPinX, lessThan(stationPinX));

      // Section 05: MCP & A2A Bridges
      talk.jumpToSection(5);
      talk.jumpToStop(0);
      expectOnRightHalf(talk.beat.shot, vm.Vector3(33.5, 2.6, 26.0), '05_mcp_bridge');
      talk.jumpToStop(1);
      expectOnRightHalf(talk.beat.shot, vm.Vector3(30.5, 2.4, 28.5), '05_a2a_bridge');
    });

    test('FlutterPhoneAppDisplay paints Counter UI and increments count on Dash press cycles', () {
      for (final (count, pressed) in [(0, false), (7, true)]) {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder, const ui.Rect.fromLTWH(0, 0, 360, 500));
        FlutterPhoneAppDisplay.paintCounterApp(
          canvas,
          const Size(360, 500),
          count: count,
          pressed: pressed,
        );
        final picture = recorder.endRecording();
        picture.dispose();
      }

      final display = FlutterPhoneAppDisplay();
      expect(display.count, 0);

      var sawJump = false;
      var sawPress = false;
      for (var i = 0; i < 64; i++) {
        final res = display.step(0.05);
        if (res.dashHopY > 0.3) sawJump = true;
        if (res.buttonPress > 0.5) sawPress = true;
      }

      expect(sawJump, isTrue);
      expect(sawPress, isTrue);
      expect(display.count, greaterThanOrEqualTo(2));
    });

    test('Slide 22 first_agent code includes customizable domain instruction', () {
      final spec = DemoScenarios.of(DemoScenarioId.streamSingle);
      expect(spec.runnableCode, contains('instruction:'));
      final lines = spec.runnableCode.split('\n');
      expect(lines.length, greaterThanOrEqualTo(14));
    });

    test('ToolPipelineDisplay paints 3 Tool Calling stages and cycles sequentially', () {
      for (var stage = 0; stage < 3; stage++) {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder, const ui.Rect.fromLTWH(0, 0, 420, 280));
        ToolPipelineDisplay.paintPipelineScreen(
          canvas,
          const Size(420, 280),
          activeStage: stage,
        );
        final picture = recorder.endRecording();
        picture.dispose();
      }

      final display = ToolPipelineDisplay();
      final seenStages = <int>{};
      for (var i = 0; i < 40; i++) {
        seenStages.add(display.step(0.1).stage);
      }
      expect(seenStages, containsAll(const <int>[0, 1, 2]));
    });
  });

  group('DemoAdkRuntime: All 8 Dash Scenarios', () {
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

    test('falls back to offline RoleShowcaseLlm on live timeout', () async {
      final pulsedAgents = <String>{};
      final runtime = io_runtime.DemoAdkRuntime(
        initialApiKey: 'test-live-key',
        readProcessEnv: false,
        autoFallback: true,
        liveTimeout: const Duration(milliseconds: 60),
        liveLlmBuilder: (_, _) => _HangingLlm(),
        onAgentPulse: pulsedAgents.add,
      );
      addTearDown(runtime.dispose);

      await runtime.runScenario(DemoScenarioId.streamSingle);

      expect(runtime.isRunning, isFalse);
      expect(runtime.lastRunUsedFallback, isTrue);
      expect(runtime.traces.any((t) => t.kind == 'Fallback'), isTrue);
      expect(runtime.traces.any((t) => t.kind == 'Error'), isFalse);
      expect(runtime.streamedAnswer.isNotEmpty, isTrue);
      expect(pulsedAgents.contains('stream_dash'), isTrue);
    });

    test('falls back cleanly when live LLM throws an API error', () async {
      final pulsedAgents = <String>{};
      final runtime = io_runtime.DemoAdkRuntime(
        initialApiKey: 'test-live-key',
        readProcessEnv: false,
        autoFallback: true,
        liveLlmBuilder: (_, _) => _ThrowingLlm(),
        onAgentPulse: pulsedAgents.add,
      );
      addTearDown(runtime.dispose);

      await runtime.runScenario(DemoScenarioId.sequential);

      expect(runtime.isRunning, isFalse);
      expect(runtime.lastRunUsedFallback, isTrue);
      expect(runtime.traces.any((t) => t.kind == 'Fallback'), isTrue);
      expect(runtime.traces.any((t) => t.kind == 'Error'), isFalse);
      expect(runtime.streamedAnswer.isNotEmpty, isTrue);
      expect(
        pulsedAgents.containsAll(const <String>[
          'scout_dash',
          'writer_dash',
          'reviewer_dash',
        ]),
        isTrue,
      );
    });

    testWidgets('LiveAdkPanel renders clean back-of-room readable layout without noise', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1600, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final runtime = DemoAdkRuntime(
        initialApiKey: '',
        readProcessEnv: false,
      );
      addTearDown(runtime.dispose);

      await tester.runAsync(
        () => runtime.runScenario(DemoScenarioId.streamSingle),
      );
      final focus = FocusNode();
      addTearDown(focus.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.centerRight,
              child: LiveAdkPanel(
                runtime: runtime,
                inputFocusNode: focus,
                onClose: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('flutter_adk 라이브 러너'), findsOneWidget);
      expect(find.text('내장 러너 (InMemoryRunner)'), findsOneWidget);
      expect(find.text('최종 응답 (Stream<Event>)'), findsOneWidget);
      expect(find.byType(AdkMarkdownView), findsOneWidget);
      expect(find.textContaining('GeminiRestApiException'), findsNothing);
      expect(find.text('자동 폴백'), findsNothing);

      // Horizontal scenario bar supports mouse wheel, mouse drag, and arrow buttons.
      final barFinder = find.descendant(
        of: find.byType(LiveAdkPanel),
        matching: find.byWidgetPredicate(
          (w) => w is ListView && w.scrollDirection == Axis.horizontal,
        ),
      );
      expect(barFinder, findsOneWidget);
      final initialScroll = tester.widget<ListView>(barFinder).controller!.offset;
      expect(initialScroll, 0.0);

      // Mouse wheel scroll down/right advances horizontal offset.
      final center = tester.getCenter(barFinder);
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(pointer.hover(center));
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, 120)));
      await tester.pumpAndSettle();
      final afterWheel = tester.widget<ListView>(barFinder).controller!.offset;
      expect(afterWheel, greaterThan(0.0));

      // Right chevron button scrolls further to reveal right-side chips.
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ListView>(barFinder).controller!.offset,
        greaterThan(afterWheel),
      );
      expect(find.text('Workflow DAG'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Offline streamSingle routes custom questions cleanly and AdkMarkdownView renders blocks', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1600, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final runtime = DemoAdkRuntime(
        initialApiKey: '',
        readProcessEnv: false,
      );
      addTearDown(runtime.dispose);

      // 1. Identity prompt -> must not call get_devfest_session_info.
      await tester.runAsync(
        () => runtime.runScenario(
          DemoScenarioId.streamSingle,
          customPrompt: '너는 누구인가요?',
        ),
      );
      expect(
        runtime.traces.any((t) => t.kind == 'FunctionCall'),
        isFalse,
      );
      expect(runtime.finalAnswerAuthor, 'stream_dash');
      expect(runtime.streamedAnswer, contains('stream_dash'));
      expect(runtime.streamedAnswer, contains('###'));

      // 2. Weather prompt -> must call get_incheon_weather.
      await tester.runAsync(
        () => runtime.runScenario(
          DemoScenarioId.streamSingle,
          customPrompt: '인천 송도 날씨 어때?',
        ),
      );
      expect(
        runtime.traces.any(
          (t) =>
              t.kind == 'FunctionCall' &&
              t.summary.contains('get_incheon_weather'),
        ),
        isTrue,
      );
      expect(runtime.streamedAnswer, contains('인천 송도'));
      expect(runtime.streamedAnswer, contains('1°C'));
      expect(runtime.streamedAnswer, contains('offline_fallback'));

      // 3. Markdown block rendering check at 640px panel width.
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 580,
              child: SingleChildScrollView(
                child: AdkMarkdownView(
                  markdown: '''### 제목 테스트
**굵은 글씨**와 `inlineCode` 설명입니다.

- 첫 번째 항목
- 두 번째 항목

```dart
final agent = Agent(name: 'dash');
```

| 구분 | 설명 |
| --- | --- |
| ADK 1.x | 트리 조합 |
| ADK 2.0 | DAG 그래프 |''',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(AdkMarkdownView), findsOneWidget);
      expect(find.byType(Table), findsOneWidget);
      expect(find.textContaining('제목 테스트', findRichText: true), findsOneWidget);
      expect(find.textContaining("final agent = Agent(name: 'dash');"), findsOneWidget);
    });

    testWidgets('Intro slides Page 2 title and Page 7 language logos render cleanly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1600, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Page 2 (index 1): Speaker Intro title
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: IntroSlideView(page: 1, time: 3.0),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('발표자 소개'), findsOneWidget);
      expect(find.text('안녕하세요, 박제창입니다'), findsNothing);

      // Page 7 (index 6): Language logos + titles + status
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: IntroSlideView(page: 6, time: 3.0),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Python'), findsOneWidget);
      expect(find.text('JS / TS'), findsOneWidget);
      expect(find.text('Java'), findsOneWidget);
      expect(find.text('Kotlin'), findsOneWidget);
      expect(find.text('Go'), findsOneWidget);
      expect(find.text('Dart / Flutter'), findsOneWidget);

      // Also exercise offscreen Canvas renderer path for all language logos.
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      IntroSlides.paint(canvas, const Size(1600, 900), 1, 3.0);
      IntroSlides.paint(canvas, const Size(1600, 900), 6, 3.0);
      final picture = recorder.endRecording();
      picture.dispose();
    });

    testWidgets('AdkDeepDiveSlide Pages 12-13 clearly explain Session/Memory and Runner without overflow', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1600, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdkDeepDiveSlide(
              page: 2,
              onSelectStep: (_) {},
              onBackTo3d: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('Session · State · Memory'), findsOneWidget);
      expect(find.textContaining('MemoryService'), findsOneWidget);
      expect(find.textContaining('appName'), findsAtLeastNWidgets(1));
      expect(find.textContaining('userId'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdkDeepDiveSlide(
              page: 3,
              onSelectStep: (_) {},
              onBackTo3d: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('(appName, userId, sessionId)'), findsAtLeastNWidgets(1));
      expect(find.textContaining('local_user'), findsAtLeastNWidgets(1));
      expect(find.textContaining('MemoryService'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdkDeepDiveSlide(
              page: AdkDeepDiveSlide.adk2IntroPage,
              onSelectStep: (_) {},
              onBackTo3d: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('06 ADK 2.0'), findsOneWidget);
      expect(find.textContaining('FunctionNode'), findsAtLeastNWidgets(1));
      expect(find.textContaining('RouteMap'), findsAtLeastNWidgets(1));
      expect(find.textContaining('ReplayManager'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdkDeepDiveSlide(
              page: AdkDeepDiveSlide.dagWhyPage,
              onSelectStep: (_) {},
              onBackTo3d: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('ADK 1.x의 3가지 한계'), findsOneWidget);
      expect(find.textContaining('DAG(Directed Acyclic Graph)'), findsAtLeastNWidgets(1));
      expect(find.textContaining('JoinNode'), findsAtLeastNWidgets(1));
      expect(find.textContaining('ReplayManager'), findsAtLeastNWidgets(1));
      expect(find.textContaining('WorkflowTool'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdkDeepDiveSlide(
              page: 4,
              onSelectStep: (_) {},
              onBackTo3d: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('설계도(Agent)'), findsOneWidget);
      expect(find.text('Agent (설계도)'), findsOneWidget);
      expect(find.textContaining('Yield -> Commit -> Resume'), findsAtLeastNWidgets(1));
      expect(find.textContaining('RunConfig'), findsAtLeastNWidgets(1));
      expect(find.textContaining('InMemoryRunner'), findsAtLeastNWidgets(1));
    });

    testWidgets('Local LM Studio Gemma 4 stop and provider configuration work cleanly', (tester) async {
      final talk = TalkController(_FakeFlightHost());
      final sec2 = talk.sections[2];
      final localStop = sec2.stops.firstWhere((s) => s.id == 'local_llm_gemma');
      expect(localStop.beats.length, 3);
      expect(localStop.card.codeTitle, 'lm_studio_gemma4.dart');
      expect(localStop.card.codeSnippet, contains('LiteLlm('));
      expect(localStop.card.codeSnippet, contains('http://localhost:1234/v1'));
      expect(localStop.card.codeSnippet, contains('google/gemma-4-e2b-it'));

      String? capturedModel;
      String? capturedKey;
      final runtime = io_runtime.DemoAdkRuntime(
        initialApiKey: '',
        initialProvider: LiveModelProvider.localOpenAi,
        initialLocalBaseUrl: kDefaultLmStudioBaseUrl,
        initialLocalModel: kDefaultLocalGemmaModel,
        readProcessEnv: false,
        autoFallback: true,
        liveLlmBuilder: (model, key) {
          capturedModel = model;
          capturedKey = key;
          return _ThrowingLlm();
        },
      );
      addTearDown(runtime.dispose);

      await tester.runAsync(
        () => runtime.runScenario(DemoScenarioId.localLlm),
      );
      expect(capturedModel, kDefaultLocalGemmaModel);
      expect(capturedKey, 'lm-studio');
      expect(runtime.lastRunUsedFallback, isTrue);
      expect(runtime.streamedAnswer.isNotEmpty, isTrue);

      // Reconfigure to non-throwing default and verify Local status badge.
      final localBadgeRuntime = DemoAdkRuntime(
        initialApiKey: '',
        initialProvider: LiveModelProvider.localOpenAi,
        initialLocalBaseUrl: kDefaultLmStudioBaseUrl,
        initialLocalModel: kDefaultLocalGemmaModel,
        readProcessEnv: false,
      );
      addTearDown(localBadgeRuntime.dispose);

      await tester.binding.setSurfaceSize(const Size(1600, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final focus = FocusNode();
      addTearDown(focus.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.centerRight,
              child: LiveAdkPanel(
                runtime: localBadgeRuntime,
                inputFocusNode: focus,
                onClose: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Local · $kDefaultLocalGemmaModel'), findsOneWidget);
      expect(find.text('로컬 Gemma 4'), findsOneWidget);

      // Verify web_search FunctionTool code and offline web_search trace execution.
      expect(localStop.card.codeSnippet, contains('web_search'));
      expect(localStop.beats[0].useDataCenterEntryFlight, isTrue);
      expect(localStop.beats[2].overlayMode, SlideOverlayMode.localLlmStudio2d);

      await tester.runAsync(
        () => localBadgeRuntime.runScenario(DemoScenarioId.localLlm),
      );
      expect(
        localBadgeRuntime.traces.any(
          (t) => t.kind == 'FunctionCall' && t.summary.contains('web_search'),
        ),
        isTrue,
      );
      expect(
        localBadgeRuntime.traces.any(
          (t) =>
              t.kind == 'FunctionResponse' && t.summary.contains('web_search'),
        ),
        isTrue,
      );

      // Full-screen LocalLlmStudioView renders cleanly without overflow at 1600x900.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LocalLlmStudioView(
              runtime: localBadgeRuntime,
              inputFocusNode: focus,
              onBackTo3d: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.text('ADK Local Studio · LM Studio + Gemma 4 + Web Search'),
        findsOneWidget,
      );
      expect(find.byType(AdkMarkdownView), findsOneWidget);
      expect(find.text('이름 묻기 (툴 미호출 · 바로 응답)'), findsOneWidget);
      expect(find.text('인천 송도 젤라또 맛집 (웹 검색)'), findsOneWidget);

      // Simple identity question must NOT invoke web_search.
      await tester.runAsync(
        () => localBadgeRuntime.runScenario(
          DemoScenarioId.localLlm,
          customPrompt: '이름이 무엇인가요?',
        ),
      );
      expect(
        localBadgeRuntime.traces.any((t) => t.kind == 'FunctionCall'),
        isFalse,
      );
      expect(localBadgeRuntime.streamedAnswer, contains('gemma_dash'));

      // Songdo gelato search query MUST invoke web_search.
      await tester.runAsync(
        () => localBadgeRuntime.runScenario(
          DemoScenarioId.localLlm,
          customPrompt: '인천 송도 근처 맛있는 젤라또 집 찾아줘',
        ),
      );
      expect(
        localBadgeRuntime.traces.any(
          (t) => t.kind == 'FunctionCall' && t.summary.contains('web_search'),
        ),
        isTrue,
      );
      expect(
        localBadgeRuntime.traces.any(
          (t) =>
              t.kind == 'FunctionResponse' && t.summary.contains('web_search'),
        ),
        isTrue,
      );
    });

    test('DataCenterRoomScene placement, camera shots, and lid transitions work cleanly', () {
      expect(
        SongdoPlan.isOnRoadOrSidewalk(
          SongdoPlan.dataCenterOrigin.x,
          SongdoPlan.dataCenterOrigin.z,
        ),
        isFalse,
      );

      for (final shot in <Shot>[
        DataCenterRoomScene.roomOverviewShot,
        DataCenterRoomScene.laptopLockShot,
        DataCenterRoomScene.computeEntryShot(0.0, overviewCityShot),
        DataCenterRoomScene.computeEntryShot(0.5, overviewCityShot),
        DataCenterRoomScene.computeEntryShot(1.0, overviewCityShot),
        DataCenterRoomScene.computeLaptopZoomShot(0.5),
        DataCenterRoomScene.computeLaptopZoomShot(1.0),
        DataCenterRoomScene.computeExitShot(0.3, overviewCityShot),
        DataCenterRoomScene.computeExitShot(0.8, overviewCityShot),
      ]) {
        expect(shot.eye.x.isFinite && shot.eye.y.isFinite && shot.eye.z.isFinite, isTrue);
        expect(shot.target.x.isFinite && shot.target.y.isFinite && shot.target.z.isFinite, isTrue);
      }

      final host = _FakeFlightHost();
      final talk = TalkController(host);
      talk.jumpToSection(2);
      final localIdx = talk.section.stops.indexWhere((s) => s.id == 'local_llm_gemma');
      expect(localIdx, greaterThanOrEqualTo(0));
      talk.jumpToStop(localIdx);
      expect(talk.stop.id, 'local_llm_gemma');
      expect(talk.beatIndex, 0);

      for (var i = 0; i < 60; i++) {
        talk.tick(0.05);
      }
      expect(host.lastDataCenterLidOpen, greaterThan(0.9));

      talk.next();
      talk.next();
      expect(talk.isLocalLlmStudio2d, isTrue);
      talk.settleForCapture();
      expect(talk.localStudioFadeOpacity, closeTo(1.0, 1e-4));

      // Advance into Section 03 and verify clean Data Center exit flight.
      talk.next();
      expect(talk.sectionIndex, 3);
      expect(talk.isLocalLlmStudio2d, isFalse);
      talk.tick(0.05);
      expect(host.curveCount, greaterThanOrEqualTo(1));
    });

    test('Slide code snippets match real adk_dart APIs', () {
      // Direct compile-checked instantiations against exported flutter_adk APIs.
      final skillToolset = SkillToolset(
        skills: <Skill>[
          Skill(
            name: 'devfest-guide',
            description: 'DevFest 2026 Incheon guide',
            instructions: 'Summarize sessions cleanly.',
          ),
        ],
      );
      final liteLlm = LiteLlm(
        model: 'google/gemma-4-e2b-it',
        baseUrl: kDefaultLmStudioBaseUrl,
        apiKey: 'lm-studio',
      );
      final event = Event(invocationId: 'inv', author: 'tool_dash');
      final validateNode = FunctionNode(
        name: 'validate',
        function: (_, _) async => 'ok',
      );
      final reviewNode = AgentNode(
        name: 'review',
        agent: Agent(name: 'r', model: Gemini(model: kDefaultGeminiModel)),
      );
      final mcp = McpToolset(
        connectionParams: StreamableHTTPConnectionParams(
          url: 'https://mcp.devfest.example/mcp',
        ),
      );
      final declaredTool = FunctionTool(
        name: 'get_session_info',
        description: '세션 정보 조회',
        declaration: FunctionDeclaration(
          name: 'get_session_info',
          description: '세션 정보 조회',
          parameters: <String, dynamic>{
            'type': 'object',
            'properties': <String, dynamic>{
              'query': <String, dynamic>{'type': 'string'},
            },
          },
        ),
        func: ({String query = ''}) => <String, Object?>{'query': query},
      );
      final autoCreateRunner = InMemoryRunner(
        agent: Agent(name: 'check', model: Gemini(model: kDefaultGeminiModel)),
        autoCreateSession: true,
      );
      expect(skillToolset.discoveryMode, SkillDiscoveryMode.lazy);
      expect(liteLlm.model, 'google/gemma-4-e2b-it');
      expect(event.getFunctionResponses().isEmpty, isTrue);
      expect(validateNode.name, 'validate');
      expect(reviewNode.name, 'review');
      expect(mcp, isNotNull);
      expect(declaredTool.name, 'get_session_info');
      expect(autoCreateRunner.autoCreateSession, isTrue);

      for (final id in <DemoScenarioId>[
        DemoScenarioId.streamSingle,
        DemoScenarioId.localLlm,
        DemoScenarioId.parallel,
        DemoScenarioId.toolsFoundry,
        DemoScenarioId.mcpA2a,
      ]) {
        expect(
          DemoScenarios.of(id).runnableCode,
          contains('autoCreateSession: true'),
          reason: '${id.name} snippet must specify autoCreateSession: true for 2026.11.29',
        );
      }
      expect(
        DemoScenarios.of(DemoScenarioId.streamSingle).runnableCode,
        contains("FunctionTool(name: 'get_session_info'"),
      );

      final toolsCode = DemoScenarios.of(DemoScenarioId.toolsFoundry).runnableCode;
      expect(toolsCode, contains('OpenAPIToolset(specStr:'));
      expect(toolsCode, contains("specStrType: 'yaml'"));
      expect(toolsCode, contains('SkillToolset(skills:'));
      expect(toolsCode, contains('event.getFunctionResponses().isNotEmpty'));

      final a2aCode = DemoScenarios.of(DemoScenarioId.mcpA2a).runnableCode;
      expect(a2aCode, contains('agentCard:'));
      expect(a2aCode, isNot(contains('agentCardUrl:')));
    });

    testWidgets('InAppAdkPhoneWidget supports real counter taps and ADK chatbot messaging', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1600, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final runtime = DemoAdkRuntime(
        initialApiKey: '',
        readProcessEnv: false,
      );
      addTearDown(runtime.dispose);

      final syncedCounts = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.centerRight,
              child: InAppAdkPhoneWidget(
                runtime: runtime,
                onCounterChanged: syncedCounts.add,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('0'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('in_app_counter_fab')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('in_app_counter_fab')));
      await tester.pump();

      expect(find.text('2'), findsOneWidget);
      expect(syncedCounts, <int>[1, 2]);

      // Verify 3D phone display sync helpers work directly.
      final phoneDisplay = FlutterPhoneAppDisplay();
      phoneDisplay.setCount(2);
      expect(phoneDisplay.count, 2);
      phoneDisplay.tapIncrement();
      expect(phoneDisplay.count, 3);

      // Switch to ADK Chatbot tab and verify live counter query + real adk_dart chat.
      await tester.tap(find.text('ADK 챗봇'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('현재 카운터 몇 번 눌렀어?'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pumpAndSettle();
      expect(find.textContaining('2회'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '세션 3 요약해줘');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1400)));
      await tester.pumpAndSettle();
      expect(find.byType(AdkMarkdownView), findsWidgets);
      expect(find.textContaining('GDG DevFest Incheon 2026'), findsOneWidget);

      // Verify embedded 3D screen layout (392x536), SelectionArea, and zoom shot framing.
      final embeddedCounts = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 392,
                height: 536,
                child: InAppAdkPhoneWidget(
                  runtime: runtime,
                  embeddedIn3dScreen: true,
                  onCounterChanged: embeddedCounts.add,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('3D Live Widget'), findsOneWidget);
      expect(find.byType(SelectionArea), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('in_app_counter_fab')));
      await tester.pump();
      expect(embeddedCounts, <int>[1]);

      await tester.tap(find.text('ADK 챗봇'));
      await tester.pumpAndSettle();
      expect(find.byType(SelectionArea), findsAtLeastNWidgets(1));
      expect(find.byType(TextField), findsOneWidget);

      final zoomCam = PerspectiveCamera(
        position: World3D.entryPhoneZoomShot.eye,
        target: World3D.entryPhoneZoomShot.target,
        fovRadiansY: World3D.entryPhoneZoomShot.fovRadians,
        fovNear: 0.2,
        fovFar: 400.0,
      );
      final phoneCenter = projectToScreen(
        vm.Vector3(-35.8, 3.52, 0.21),
        zoomCam,
        const Size(1600, 900),
      );
      expect(phoneCenter, isNotNull);
      expect(phoneCenter!.dx, inInclusiveRange(840.0, 1560.0));

      expect(World3D.beforePhoneZoomShot.eye.x.isFinite, isTrue);
      expect(
        World3D.beforePhoneZoomShot.eye.z,
        greaterThan(World3D.beforePhoneZoomShot.target.z),
      );
      expect(
        World3D.beforePhoneZoomShot.target.x,
        greaterThan(World3D.entryPhoneZoomShot.target.x),
      );
    });

    test('PlazaDeviceScreens paints ADK logo mobile, desktop, and web WASM screens cleanly', () {
      expect(File(PlazaDeviceScreens.logoAssetPath).existsSync(), isTrue);

      for (final (size, painter) in <(Size, void Function(Canvas, Size))>[
        (const Size(360, 640), (c, s) => PlazaDeviceScreens.paintMobileScreen(c, s)),
        (const Size(640, 400), (c, s) => PlazaDeviceScreens.paintDesktopScreen(c, s)),
        (const Size(512, 512), (c, s) => PlazaDeviceScreens.paintWebWasmScreen(c, s)),
      ]) {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder, Offset.zero & size);
        painter(canvas, size);
        final picture = recorder.endRecording();
        picture.dispose();
      }
    });

    testWidgets('TalkOverlay world pins and bottom bar stay auditorium-readable without overflow', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1600, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final host = _FakeFlightHost();
      final talk = TalkController(host);
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final runtime = DemoAdkRuntime(initialApiKey: '', readProcessEnv: false);
      addTearDown(runtime.dispose);

      Widget buildOverlay(PerspectiveCamera cam) => MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 1600,
            height: 900,
            child: TalkOverlay(
              talk: talk,
              camera: cam,
              runtime: runtime,
              liveInputFocus: focus,
            ),
          ),
        ),
      );

      PerspectiveCamera cameraFor(Shot shot) => PerspectiveCamera(
        position: shot.eye,
        target: shot.target,
        fovRadiansY: shot.fovRadians,
        fovNear: 0.2,
        fovFar: 400.0,
      );

      // Page 9 / 50 (desk_reveal): full-city overview pins must render large (>= 18.0).
      talk.jumpToSection(0);
      talk.jumpToStop(0);
      talk.jumpToBeat(8);
      talk.settleForCapture();
      await tester.pumpWidget(buildOverlay(cameraFor(talk.beat.shot)));
      await tester.pumpAndSettle();

      final plazaPin = tester.widget<Text>(find.text('06 Flutter 통합'));
      expect(plazaPin.style?.fontSize, greaterThanOrEqualTo(18.0));
      expect(find.text('03 멀티 에이전트'), findsOneWidget);

      // Section 02 (with long local_llm_gemma stop label) and Section 03 (5 stops) must not overflow.
      talk.jumpToSection(2);
      talk.settleForCapture();
      await tester.pumpWidget(buildOverlay(cameraFor(talk.beat.shot)));
      await tester.pump();

      talk.jumpToSection(3);
      talk.settleForCapture();
      await tester.pumpWidget(buildOverlay(cameraFor(talk.beat.shot)));
      await tester.pump();
      expect(find.text('Workflow 2.0 DAG'), findsOneWidget);
    });

    testWidgets('isTextInputFocused detects anonymous and tracked TextFields including 3D phone chat', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // 1. Anonymous TextField (no explicit FocusNode, e.g. settings dialog / URL field)
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: TextField()),
          ),
        ),
      );
      expect(isTextInputFocused(), isFalse);
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(isTextInputFocused(), isTrue);

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(isTextInputFocused(), isFalse);

      // 2. InAppAdkPhoneWidget chat input with Enter submission
      final runtime = DemoAdkRuntime(
        initialApiKey: '',
        readProcessEnv: false,
      );
      addTearDown(runtime.dispose);
      final phoneFocus = FocusNode();
      addTearDown(phoneFocus.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 392,
                height: 536,
                child: InAppAdkPhoneWidget(
                  runtime: runtime,
                  embeddedIn3dScreen: true,
                  inputFocusNode: phoneFocus,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ADK 챗봇'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(isTextInputFocused(<FocusNode>[phoneFocus]), isTrue);
      expect(isTextInputFocused(), isTrue);

      await tester.enterText(find.byType(TextField), '이름이 무엇인가요?');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pumpAndSettle();
      expect(find.textContaining('stream_dash'), findsWidgets);
    });

    test('CityPbrAssets guards against unmasked flat night glow and paints all 6 window specs', () {
      final pbr = CityPbrAssets();
      pbr.setNightGlow(1.0);
      for (final mat in pbr.facades) {
        expect(mat.emissiveTexture, isNull);
        expect(mat.emissiveStrength, equals(0.0));
      }

      expect(CityPbrAssets.facadeWindowSpecs.length, equals(6));
      for (final spec in CityPbrAssets.facadeWindowSpecs) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 256, 256));
        CityPbrAssets.paintWindowEmissiveMask(canvas, const Size(256, 256), spec);
        CityPbrAssets.paintCartoonGlassFacade(
          canvas,
          const Size(256, 256),
          spec,
          glassBase: const Color(0xFF38BDF8),
          skySlash: const Color(0xFFBAE6FD),
          mullion: const Color(0xFF1E3A8A),
          spandrel: const Color(0xFFE0F2FE),
        );
        CityPbrAssets.paintCartoonWallFacade(
          canvas,
          const Size(256, 256),
          spec,
          wallColor: const Color(0xFFEEF4FA),
          seamColor: const Color(0xFFCBD5E1),
        );
        final picture = recorder.endRecording();
        picture.dispose();
      }
      for (final fn in [
        CityPbrAssets.paintCartoonGrass,
        CityPbrAssets.paintCartoonPlaza,
        CityPbrAssets.paintCartoonAsphalt,
        CityPbrAssets.paintLiveIncheonBillboard,
      ]) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 256, 128));
        fn(canvas, const Size(256, 128));
        recorder.endRecording().dispose();
      }
    });

    test('GlbCatalog bundledAssets all exist with valid glTF binary headers', () {
      expect(GlbCatalog.bundledAssets.length, greaterThanOrEqualTo(40));
      for (final assetPath in GlbCatalog.bundledAssets) {
        final file = File(assetPath);
        expect(file.existsSync(), isTrue, reason: 'Missing GLB asset: $assetPath');
        final bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(128), reason: 'Empty GLB: $assetPath');
        expect(
          String.fromCharCodes(bytes.sublist(0, 4)),
          equals('glTF'),
          reason: 'Invalid glTF magic header in $assetPath',
        );
        final bd = bytes.buffer.asByteData();
        final jsonLen = bd.getUint32(12, Endian.little);
        final gltf = jsonDecode(
          utf8.decode(bytes.sublist(20, 20 + jsonLen)),
        ) as Map<String, dynamic>;
        final images = (gltf['images'] as List?) ?? const <dynamic>[];
        final bufferViews = (gltf['bufferViews'] as List?) ?? const <dynamic>[];
        final binPayloadOffset = 20 + jsonLen + 8;
        for (var i = 0; i < images.length; i++) {
          final img = images[i] as Map<String, dynamic>;
          expect(
            img.containsKey('uri'),
            isFalse,
            reason:
                '$assetPath image[$i] must be embedded in BIN chunk, not external URI (${img['uri']})',
          );
          final bvIdx = img['bufferView'] as int?;
          expect(bvIdx, isNotNull, reason: '$assetPath image[$i] missing bufferView');
          final bv = bufferViews[bvIdx!] as Map<String, dynamic>;
          final imgOff = binPayloadOffset + ((bv['byteOffset'] as int?) ?? 0);
          final imgLen = bv['byteLength'] as int;
          expect(imgOff + imgLen, lessThanOrEqualTo(bytes.length));
          // Verify embedded PNG signature.
          expect(
            bytes.sublist(imgOff, imgOff + 4),
            equals(<int>[0x89, 0x50, 0x4E, 0x47]),
            reason: '$assetPath image[$i] does not start with PNG header',
          );
        }
      }

      for (final customAsset in const <String>[
        'assets/models/custom_christmas_tree.glb',
        'assets/models/custom_snowman.glb',
        'assets/models/custom_korean_lamp.glb',
        'assets/models/custom_holiday_arch.glb',
      ]) {
        expect(GlbCatalog.bundledAssets, contains(customAsset));
        final bytes = File(customAsset).readAsBytesSync();
        final bd = bytes.buffer.asByteData();
        final version = bd.getUint32(4, Endian.little);
        final jsonLen = bd.getUint32(12, Endian.little);
        expect(version, equals(2));
        final gltf = jsonDecode(
          utf8.decode(bytes.sublist(20, 20 + jsonLen)),
        ) as Map<String, dynamic>;
        expect((gltf['meshes'] as List).isNotEmpty, isTrue);
        final materials = gltf['materials'] as List;
        expect(materials.isNotEmpty, isTrue);
        expect(
          materials.any((m) => (m as Map<String, dynamic>)['name'] == 'toon_ink'),
          isTrue,
          reason: '$customAsset must include toon_ink webtoon outline material',
        );
        expect((gltf['nodes'] as List).isNotEmpty, isTrue);
      }

      // Verify GlbCatalog.normalizeCartoonMaterial fixes UniGLTF metallicFactor=1.0 on nature assets.
      for (final natureAsset in const <String>[
        'assets/models/nat_tree_detailed.glb',
        'assets/models/nat_bush.glb',
        'assets/models/nat_flower_purple.glb',
      ]) {
        final mat = PhysicallyBasedMaterial()
          ..metallicFactor = 1.0
          ..roughnessFactor = 0.5;
        GlbCatalog.normalizeCartoonMaterial(mat, natureAsset);
        expect(mat.metallicFactor, equals(0.0));
        expect(mat.roughnessFactor, greaterThanOrEqualTo(0.86));
      }
      final rackMat = PhysicallyBasedMaterial()
        ..metallicFactor = 0.8
        ..roughnessFactor = 0.3;
      GlbCatalog.normalizeCartoonMaterial(rackMat, 'assets/models/dc_server_rack.glb');
      expect(rackMat.metallicFactor, equals(0.8));
    });

    test('kSpeakerNotes aligns 1:1 with all 76 beats and TalkController supports notes & global jump', () {
      final host = _FakeFlightHost();
      final talk = TalkController(host);

      expect(kSpeakerNotes.length, talk.totalBeats);
      expect(kSpeakerNotes.length, 76);
      expect(kPreTalkChecklist, isNotEmpty);
      expect(kExpectedQa.length, 6);

      for (var i = 0; i < kSpeakerNotes.length; i++) {
        final note = kSpeakerNotes[i];
        expect(note.page, i + 1);
        expect(note.sectionLabel, isNotEmpty);
        expect(note.title, isNotEmpty);
        expect(note.durationLabel, isNotEmpty);
        expect(note.cue, isNotEmpty);
        expect(note.script, isNotEmpty);
      }

      expect(talk.notesVisible, isFalse);
      talk.toggleNotes();
      expect(talk.notesVisible, isTrue);

      for (final idx in const <int>[0, 13, 26, 55, 70, 75]) {
        talk.jumpToGlobalBeat(idx);
        expect(talk.globalBeatIndex, idx);
        expect(speakerNoteForIndex(idx).page, idx + 1);
      }
    });

    test('Section 05 includes adk_eval stop with 4 beats and 2026.12.11 parity metadata', () {
      final host = _FakeFlightHost();
      final talk = TalkController(host);

      talk.jumpToSection(5);
      expect(talk.section.stops.map((s) => s.id), contains('adk_eval'));
      final evalStop = talk.section.stops.firstWhere((s) => s.id == 'adk_eval');
      expect(evalStop.beats.length, 4);
      expect(evalStop.card.eyebrow, contains('2026.12.11'));
      expect(evalStop.card.codeSnippet, contains('AgentEvaluator.evaluate'));
      expect(evalStop.card.codeSnippet, contains('adk eval'));

      final a2aStop = talk.section.stops.firstWhere((s) => s.id == 'a2a_bridge');
      final a2aFlow = a2aStop.card.facts.whereType<FactFlow>().first;
      expect(a2aFlow.steps[1].details.join(' '), contains('HttpA2aClient'));

      talk.jumpToSection(1);
      final pkgStop = talk.section.stops.firstWhere((s) => s.id == 'adk_packages');
      final pkgRowsText = pkgStop.card.facts
          .whereType<FactRow>()
          .map((r) => r.value)
          .join(' ');
      expect(pkgRowsText, contains('material_ui'));
      expect(pkgRowsText, contains('litertlm_dart'));

      talk.jumpToSection(3);
      final adk2Stop = talk.section.stops.firstWhere((s) => s.id == 'adk_2_overview');
      final flow = adk2Stop.card.facts.whereType<FactFlow>().first;
      expect(flow.steps[1].dataFlow, contains('2026.12.11'));
    });

    testWidgets('PresenterNotesPanel renders live synced notes, timer, font controls, and Q&A tab', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final host = _FakeFlightHost();
      final talk = TalkController(host);
      final server = PresenterCompanionServer(talk, preferredPort: 0);
      addTearDown(server.dispose);

      var closed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  right: 24,
                  top: 24,
                  bottom: 86,
                  child: PresenterNotesPanel(
                    talk: talk,
                    companionServer: server,
                    onClose: () => closed = true,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('발표자 노트'), findsOneWidget);
      expect(find.text('1 / 76'), findsOneWidget);
      expect(find.textContaining('다음 슬라이드 (2 / 76)'), findsOneWidget);

      talk.next();
      await tester.pump();
      expect(find.text('2 / 76'), findsOneWidget);
      expect(find.text('발표자 소개'), findsOneWidget);

      await tester.tap(find.text('A+'));
      await tester.pump();
      await tester.tap(find.text('시작'));
      await tester.pump();
      expect(find.text('일시정지'), findsOneWidget);

      await tester.tap(find.text('Q&A · 체크'));
      await tester.pumpAndSettle();
      expect(find.text('발표 전 1분 사전 체크리스트'), findsOneWidget);
      expect(find.text('예상 Q&A Top 5'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(closed, isTrue);
    });

    test('PresenterCompanionServer serves HTML, JSON state, and handles remote slide actions', () async {
      await HttpOverrides.runWithHttpOverrides(() async {
        final host = _FakeFlightHost();
        final talk = TalkController(host);
        final server = PresenterCompanionServer(talk, preferredPort: 0);
        expect(server.isSupported, isTrue);

        await server.start();
        expect(server.isRunning, isTrue);
        final baseUrl = Uri.parse(server.url!);

        final client = HttpClient();
        try {
          final htmlReq = await client.getUrl(baseUrl);
          final htmlRes = await htmlReq.close();
          expect(htmlRes.statusCode, HttpStatus.ok);
          final htmlBody = await utf8.decoder.bind(htmlRes).join();
          expect(htmlBody, contains('발표자 노트'));

          final stateReq = await client.getUrl(baseUrl.resolve('/api/state'));
          final stateRes = await stateReq.close();
          expect(stateRes.statusCode, HttpStatus.ok);
          final stateJson =
              jsonDecode(await utf8.decoder.bind(stateRes).join())
                  as Map<String, dynamic>;
          expect(stateJson['page'], 1);
          expect(stateJson['total'], 76);

          final actionReq = await client.postUrl(baseUrl.resolve('/api/action'));
          actionReq.headers.contentType = ContentType.json;
          actionReq.write(jsonEncode(<String, dynamic>{'action': 'next'}));
          final actionRes = await actionReq.close();
          expect(actionRes.statusCode, HttpStatus.ok);
          final afterJson =
              jsonDecode(await utf8.decoder.bind(actionRes).join())
                  as Map<String, dynamic>;
          expect(afterJson['page'], 2);
          expect(talk.globalBeatIndex, 1);
        } finally {
          client.close(force: true);
          await server.stop();
          server.dispose();
        }
      }, _RealHttpOverrides());
    });

    testWidgets('BeforeServerPhoneWidget renders HTTP REST chat and handles quick prompt taps', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 560));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                height: 470,
                child: BeforeServerPhoneWidget(),
              ),
            ),
          ),
        ),
      );

      expect(find.text('기존 앱 (REST 클라이언트)'), findsOneWidget);
      expect(find.text('세션 3 어디서 해?'), findsOneWidget);
      expect(find.text('200 OK · JSON · 420ms'), findsOneWidget);

      await tester.tap(find.text('카운터 동기화'));
      await tester.pump();
      expect(find.text('현재 카운터 몇 번 눌렀어?'), findsOneWidget);
      expect(find.textContaining('JSON 직렬화 대기 중'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('상태 동기화 필요 · 490ms'), findsOneWidget);
      expect(find.textContaining('/api/state 동기화가 필요합니다'), findsOneWidget);
    });

    test('CityTrafficSystem glbHeadingOffset aligns post-import -Z vehicle front with travel direction', () {
      // Post-import glTF vehicles have their authored +Z front flipped to -Z.
      final importedFront = vm.Vector3(0, 0, -1);
      final sim = TrafficSimulation();
      for (final track in sim.tracks) {
        for (final d in <double>[4.0, 18.0, 36.0, 62.0]) {
          final (x0, z0, yaw) = track.sampleAt(d);
          final (x1, z1, _) = track.sampleAt(d + 0.25);
          final travelDir = vm.Vector3(x1 - x0, 0, z1 - z0).normalized();
          final rot = trs(
            vm.Vector3.zero(),
            rotY: yaw + CityTrafficSystem.glbHeadingOffset,
          );
          final worldFront = rot.transformed3(importedFront).normalized();
          expect(
            worldFront.dot(travelDir),
            greaterThan(0.95),
            reason: 'Vehicle on ${track.id} at d=$d should face forward along travelDir',
          );
        }
      }
    });

    test('EvalBoardDisplay paints all 4 stages and adk_eval stop targets DistrictId.evalLab', () {
      for (var stage = 0; stage < 4; stage++) {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(
          recorder,
          ui.Rect.fromLTWH(
            0,
            0,
            EvalBoardDisplay.texWidth.toDouble(),
            EvalBoardDisplay.texHeight.toDouble(),
          ),
        );
        EvalBoardDisplay.paintEvalBoard(
          canvas,
          Size(
            EvalBoardDisplay.texWidth.toDouble(),
            EvalBoardDisplay.texHeight.toDouble(),
          ),
          activeStage: stage,
        );
        final picture = recorder.endRecording();
        picture.dispose();
      }

      final talk = TalkController(_FakeFlightHost());
      talk.jumpToSection(5);
      final evalStop = talk.section.stops.firstWhere((s) => s.id == 'adk_eval');
      expect(evalStop.beats.length, 4);
      for (final beat in evalStop.beats) {
        expect(beat.district, DistrictId.evalLab);
      }
      expect(dashPerchFor(DistrictId.evalLab).y, greaterThan(5.0));
    });

    test('SpaceStationScene orbital curves and DayCycleController spaceFactor stay clean', () {
      expect(SpaceStationScene.origin.y, greaterThanOrEqualTo(500.0));
      expect(dashPerchFor(DistrictId.spaceStation).y, greaterThan(500.0));
      expect(SpaceStationScene.rocketOrbitPark.x, greaterThan(0.0));

      expect(
        SongdoPlan.rectOverlapsRoadOrSidewalk(
          SongdoPlan.launchStationRect.x0,
          SongdoPlan.launchStationRect.z0,
          SongdoPlan.launchStationRect.x1,
          SongdoPlan.launchStationRect.z1,
        ),
        isFalse,
      );
      for (final spec in buildUrbanInfillPlacements()) {
        expect(
          spec.footprintRect.overlaps(SongdoPlan.launchStationRect, pad: 0.5),
          isFalse,
        );
      }

      final rPad = SpaceStationScene.computeRocketPose(0.0);
      final rIgnite = SpaceStationScene.computeRocketPose(0.12);
      final rLiftoff = SpaceStationScene.computeRocketPose(0.28);
      final rMeco = SpaceStationScene.computeRocketPose(0.33);
      final rSeco = SpaceStationScene.computeRocketPose(0.49);
      final rClimb = SpaceStationScene.computeRocketPose(0.56);
      final rAlien = SpaceStationScene.computeRocketPose(0.85);
      final rEnd = SpaceStationScene.computeRocketPose(1.0);
      expect(rPad.position.y, closeTo(SpaceStationScene.rocketLaunchStart.y, 0.01));
      expect(rPad.thrust, equals(0.0));
      expect(rIgnite.position.y, closeTo(SpaceStationScene.rocketLaunchStart.y, 0.01));
      expect(rIgnite.thrust, greaterThan(0.0));
      expect(rLiftoff.position.y, greaterThan(15.0));
      expect(rMeco.thrust, equals(0.0));
      expect(rSeco.thrust, equals(0.0));
      expect(rClimb.position.y, greaterThan(180.0));
      expect(rClimb.thrust, greaterThan(0.5));
      expect(rAlien.position.x, closeTo(SpaceStationScene.rocketOrbitPark.x, 0.01));
      expect(rAlien.position.y, closeTo(SpaceStationScene.rocketOrbitPark.y, 0.01));
      expect(rAlien.thrust, equals(0.0));
      expect(rEnd.position.y, closeTo(SpaceStationScene.rocketOrbitPark.y, 0.01));

      final worldUp = vm.Vector3(0.0, 1.0, 0.0);
      final rClear = SpaceStationScene.computeRocketPose(0.16);
      final rTurn = SpaceStationScene.computeRocketPose(0.36);
      expect(rClear.rotation.rotated(worldUp).dot(worldUp), greaterThan(0.96));
      expect((rTurn.position.x - SpaceStationScene.rocketLaunchStart.x).abs(), greaterThan(25.0));
      expect(rTurn.rotation.rotated(worldUp).dot(worldUp), lessThan(0.92));
      expect(rAlien.rotation.rotated(worldUp).dot(worldUp), greaterThan(0.999));

      final sep1 = SpaceStationScene.computeStageSeparation(0.25);
      final sep2 = SpaceStationScene.computeStageSeparation(0.40);
      final sep3 = SpaceStationScene.computeStageSeparation(0.56);
      final sepDesc = SpaceStationScene.computeStageSeparation(0.5, descending: true);
      expect(sep1.activeStage, equals(1));
      expect(sep1.stage1Sep, equals(0.0));
      expect(sep2.activeStage, equals(2));
      expect(sep2.stage1Sep, greaterThan(0.0));
      expect(sep2.stage2Sep, equals(0.0));
      expect(sep3.activeStage, equals(3));
      expect(sep3.stage1Sep, equals(1.0));
      expect(sep3.stage2Sep, greaterThan(0.0));
      expect(sepDesc.activeStage, equals(3));

      expect(
        SongdoPlan.rectOverlapsRoadOrSidewalk(
          SongdoPlan.boosterRecoveryRect.x0,
          SongdoPlan.boosterRecoveryRect.z0,
          SongdoPlan.boosterRecoveryRect.x1,
          SongdoPlan.boosterRecoveryRect.z1,
        ),
        isFalse,
      );
      expect(
        SongdoPlan.launchStationRect.overlaps(SongdoPlan.boosterRecoveryRect),
        isFalse,
      );
      for (final spec in buildUrbanInfillPlacements()) {
        expect(
          spec.footprintRect.overlaps(SongdoPlan.boosterRecoveryRect, pad: 0.5),
          isFalse,
        );
      }

      final s1Stacked = SpaceStationScene.computeStage1BoosterPose(0.25);
      final s1Burn = SpaceStationScene.computeStage1BoosterPose(0.74);
      final s1Landed = SpaceStationScene.computeStage1BoosterPose(0.85);
      final s1Desc = SpaceStationScene.computeStage1BoosterPose(0.5, descending: true);
      expect(s1Stacked.position.y, closeTo(SpaceStationScene.computeRocketPose(0.25).position.y, 0.01));
      expect(s1Burn.thrust, greaterThan(0.0));
      expect(s1Landed.position.x, closeTo(SpaceStationScene.boosterRecoveryLandPos.x, 0.01));
      expect(s1Landed.position.y, closeTo(SpaceStationScene.boosterRecoveryLandPos.y, 0.01));
      expect(s1Landed.thrust, equals(0.0));
      expect(s1Desc.position.x, closeTo(SpaceStationScene.boosterRecoveryLandPos.x, 0.01));

      final s2Stacked = SpaceStationScene.computeStage2BoosterPose(0.40);
      final s2Burn = SpaceStationScene.computeStage2BoosterPose(0.75);
      final s2Landed = SpaceStationScene.computeStage2BoosterPose(0.86);
      final s2Desc = SpaceStationScene.computeStage2BoosterPose(0.5, descending: true);
      expect(s2Stacked.position.y, closeTo(SpaceStationScene.computeRocketPose(0.40).position.y, 0.01));
      expect(s2Burn.thrust, greaterThan(0.0));
      expect(s2Landed.position.x, closeTo(SpaceStationScene.stage2OrbitPark.x, 0.01));
      expect(s2Landed.position.y, closeTo(SpaceStationScene.stage2OrbitPark.y, 0.01));
      expect(s2Landed.thrust, equals(0.0));
      expect(s2Desc.position.x, closeTo(SpaceStationScene.stage2OrbitPark.x, 0.01));

      final fromSongdo = Shot.at(56.5, 9.4, 45.0, 61.0, 2.9, 28.5, fov: 42.0);
      final atPad = SpaceStationScene.computeEntryShot(0.15, fromSongdo);
      final climb = SpaceStationScene.computeEntryShot(0.56, fromSongdo);
      final atAlien = SpaceStationScene.computeEntryShot(0.80, fromSongdo);
      final arrived = SpaceStationScene.computeEntryShot(1.0, fromSongdo);
      expect(atPad.eye.x, closeTo(SpaceStationScene.launchPadHeroShot.eye.x, 0.05));
      expect(atPad.eye.y, closeTo(SpaceStationScene.launchPadHeroShot.eye.y, 0.05));
      expect(climb.eye.y, greaterThan(180.0));
      expect(atAlien.eye.y, greaterThan(515.0));
      expect(arrived.eye.y, closeTo(SpaceStationScene.bridgeOverviewShot.eye.y, 0.01));

      final zoomed = SpaceStationScene.computeMonitorZoomShot(1.0);
      expect(zoomed.eye.z, closeTo(SpaceStationScene.monitorLockShot.eye.z, 0.01));

      final returnedMid = SpaceStationScene.computeExitShot(0.45, fromSongdo);
      final returnedPad = SpaceStationScene.computeExitShot(0.84, fromSongdo);
      final returned = SpaceStationScene.computeExitShot(1.0, fromSongdo);
      expect(returnedMid.eye.y, inInclusiveRange(100.0, 420.0));
      expect(returnedPad.eye.y, lessThan(20.0));
      expect(returned.eye.y, closeTo(fromSongdo.eye.y, 0.01));

      final dStart = SpaceStationScene.computeRocketPose(0.0, descending: true);
      final dMid = SpaceStationScene.computeRocketPose(0.45, descending: true);
      final dLanded = SpaceStationScene.computeRocketPose(0.85, descending: true);
      final dEnd = SpaceStationScene.computeRocketPose(1.0, descending: true);
      expect(dStart.position.x, closeTo(SpaceStationScene.rocketOrbitPark.x, 0.01));
      expect(dStart.position.y, closeTo(SpaceStationScene.rocketOrbitPark.y, 0.01));
      expect(dMid.position.y, inInclusiveRange(100.0, 420.0));
      expect(dLanded.position.x, closeTo(SpaceStationScene.rocketReturnLandPos.x, 0.01));
      expect(dLanded.position.y, closeTo(SpaceStationScene.rocketReturnLandPos.y, 0.01));
      expect(dLanded.position.z, closeTo(SpaceStationScene.rocketReturnLandPos.z, 0.01));
      expect(dLanded.thrust, equals(0.0));
      expect(dEnd.position.y, closeTo(SpaceStationScene.rocketReturnLandPos.y, 0.01));

      final sample = DayCycleController.sample(0.90);
      expect(sample.nightFactor, greaterThan(0.5));

      final fakeHost = _FakeFlightHost();
      final talk = TalkController(fakeHost);
      for (var step = 0;
          step < talk.totalBeats && !talk.beat.useSpaceEntryFlight;
          step++) {
        talk.next();
      }
      expect(talk.beat.useSpaceEntryFlight, isTrue);
      expect(talk.hudCardOpacity, equals(0.0));
      talk.tick(6.5);
      expect(talk.hudCardOpacity, equals(0.0));
      talk.tick(2.4);
      expect(talk.hudCardOpacity, equals(1.0));
      talk.dispose();

      for (final (w, h, fn) in [
        (256, 128, SpaceStationScene.paintCartoonEarth),
        (256, 128, SpaceStationScene.paintCartoonClouds),
        (128, 64, SpaceStationScene.paintCartoonMoon),
        (128, 64, SpaceStationScene.paintCartoonRingedPlanet),
        (256, 256, SpaceStationScene.paintCartoonRocketHull),
        (256, 100, SpaceStationScene.paintLaunchStationSign),
        (256, 100, SpaceStationScene.paintRecoveryPadSign),
      ]) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, w * 1.0, h * 1.0));
        fn(canvas, Size(w * 1.0, h * 1.0));
        recorder.endRecording().dispose();
      }
    });

    testWidgets('AdkWebStudioView renders built-in adk_dart console, tabs, and presets without overflow', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final runtime = DemoAdkRuntime(
        initialApiKey: '',
        readProcessEnv: false,
      );
      addTearDown(runtime.dispose);
      final focus = FocusNode();
      addTearDown(focus.dispose);

      var backPressed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdkWebStudioView(
              runtime: runtime,
              inputFocusNode: focus,
              disableNativeWebView: true,
              onBackTo3d: () => backPressed = true,
            ),
          ),
        ),
      );

      expect(find.text('ADK WEB · ORBITAL DEV UI'), findsOneWidget);
      expect(find.text('내장 adk_dart 모드'), findsOneWidget);
      expect(find.text('Events'), findsOneWidget);
      expect(find.text('Trace'), findsOneWidget);
      expect(find.text('State'), findsOneWidget);
      expect(find.text('사용법'), findsOneWidget);

      await tester.tap(find.text('Trace'));
      await tester.pump();
      expect(find.text('invocation (adk web /run_sse)'), findsOneWidget);

      await tester.tap(find.text('State'));
      await tester.pump();
      expect(find.textContaining('"sessionId": "orbital_s1"'), findsOneWidget);

      await tester.tap(find.text('사용법'));
      await tester.pump();
      expect(find.textContaining('final rootAgent = Agent('), findsOneWidget);

      await tester.tap(find.text('세션 3 정보 조회'));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();

      await tester.tap(find.text('3D 함교로 복귀'));
      expect(backPressed, isTrue);
      expect(tester.takeException(), isNull);
    });

    test('TalkController delays HUD card across Data Center entry and cross-stop flights only', () {
      final host = _FakeFlightHost();
      final talk = TalkController(host);

      // 1. Cross-stop Songdo flight (`why_adk_dart` -> `agent_loop` / next stop)
      talk.jumpToSection(1);
      talk.settleForCapture();
      final firstStopId = talk.stop.id;
      for (var i = 0; i < 10 && talk.stop.id == firstStopId; i++) {
        talk.next();
      }
      expect(talk.stop.id, isNot(equals(firstStopId)));
      expect(talk.hudCardOpacity, equals(0.0));
      talk.tick(4.5);
      expect(talk.hudCardOpacity, equals(1.0));

      // 2. Same-stop beat step keeps HUD card visible with zero flicker
      final stopWithMultiBeats = talk.stop.id;
      if (talk.stop.beats.length > 1) {
        talk.next();
        expect(talk.stop.id, equals(stopWithMultiBeats));
        expect(talk.hudCardOpacity, equals(1.0));
      }

      // 3. Beat 24 -> Beat 25 (`local_llm_gemma` Data Center entry flight)
      for (var i = 0; i < talk.totalBeats && !talk.beat.useDataCenterEntryFlight; i++) {
        talk.next();
      }
      expect(talk.beat.useDataCenterEntryFlight, isTrue);
      expect(talk.hudCardOpacity, equals(0.0));
      talk.tick(talk.beat.fly + 0.1);
      expect(talk.hudCardOpacity, equals(1.0));

      talk.dispose();
    });

    test('SnowfallSystem samples gently falling snowflakes inside Songdo bounds and hides in space', () {
      final snow = SnowfallSystem();
      snow.update(0.016, spaceFactor: 0.0);
      expect(snow.root.visible, isTrue);

      for (var i = 0; i < SnowfallSystem.flakeCount; i += 24) {
        final p0 = SnowfallSystem.sampleFlakePosition(i, 0.0);
        final p1 = SnowfallSystem.sampleFlakePosition(i, 0.5);
        expect(p0.x.isFinite && p0.y.isFinite && p0.z.isFinite, isTrue);
        expect(p0.y, inInclusiveRange(SnowfallSystem.minY, SnowfallSystem.maxY));
        expect(p1.y, inInclusiveRange(SnowfallSystem.minY, SnowfallSystem.maxY));
        expect(p1.distanceTo(p0), greaterThan(0.1));
      }

      snow.update(0.016, spaceFactor: 0.5);
      expect(snow.root.visible, isFalse);
    });

    test('BoilerSteamSystem samples rising wind-drifted winter steam plumes and hides in space', () {
      final steam = BoilerSteamSystem();
      final source = vm.Vector3(28.0, 18.0, -30.0);
      steam.update(0.016, spaceFactor: 0.0, nightFactor: 0.0);
      expect(steam.root.visible, isTrue);

      for (var p = 0; p < BoilerSteamSystem.corePuffsPerSource; p++) {
        final s0 = BoilerSteamSystem.samplePuff(
          source,
          0,
          p,
          BoilerSteamSystem.corePuffsPerSource,
          1.0,
        );
        expect(s0.pos.x.isFinite && s0.pos.y.isFinite && s0.pos.z.isFinite, isTrue);
        expect(s0.pos.y, greaterThanOrEqualTo(source.y));
        expect(s0.scale, greaterThan(0.0));
      }

      final early = BoilerSteamSystem.samplePuff(source, 2, 0, 5, 0.2);
      final later = BoilerSteamSystem.samplePuff(source, 2, 0, 5, 1.8);
      expect(later.pos.y, greaterThan(early.pos.y));
      expect(later.pos.x, greaterThan(early.pos.x));

      steam.update(0.016, spaceFactor: 0.5, nightFactor: 0.5);
      expect(steam.root.visible, isFalse);
    });

    test('shouldPause3dSceneForStudio pauses 3D rendering only during settled 2D studios', () {
      expect(
        shouldPause3dSceneForStudio(
          isCapturing: false,
          inFlight: false,
          showUnscaledAdkWeb: true,
          localStudioFadeOpacity: 0.0,
          isOverview: false,
          isBlank: false,
          helpVisible: false,
          notesVisible: false,
        ),
        isTrue,
      );
      expect(
        shouldPause3dSceneForStudio(
          isCapturing: false,
          inFlight: false,
          showUnscaledAdkWeb: false,
          localStudioFadeOpacity: 1.0,
          isOverview: false,
          isBlank: false,
          helpVisible: false,
          notesVisible: false,
        ),
        isTrue,
      );
      expect(
        shouldPause3dSceneForStudio(
          isCapturing: false,
          inFlight: true,
          showUnscaledAdkWeb: true,
          localStudioFadeOpacity: 0.0,
          isOverview: false,
          isBlank: false,
          helpVisible: false,
          notesVisible: false,
        ),
        isFalse,
      );
      expect(
        shouldPause3dSceneForStudio(
          isCapturing: false,
          inFlight: false,
          showUnscaledAdkWeb: false,
          localStudioFadeOpacity: 0.0,
          isOverview: false,
          isBlank: false,
          helpVisible: false,
          notesVisible: false,
        ),
        isFalse,
      );
    });

    test('Live API key calls get_counter_state tool and workflowDag approval LLM without fallback', () async {
      expect(kDefaultLiveTimeout, const Duration(seconds: 20));
      expect(kPresetGeminiModels, isNot(contains('gemini-4-argon')));
      expect(kPresetGeminiModels, contains('gemini-4-hydrogen'));

      final seenTools = <String>{};
      final liveCounterRuntime = io_runtime.DemoAdkRuntime(
        initialApiKey: 'test-live-key',
        readProcessEnv: false,
        autoFallback: true,
        liveLlmBuilder: (_, _) => _LiveCounterToolLlm(seenTools: seenTools),
      );
      addTearDown(liveCounterRuntime.dispose);

      liveCounterRuntime.setInAppCounter(7);
      await liveCounterRuntime.runScenario(
        DemoScenarioId.streamSingle,
        customPrompt: '현재 카운터 몇 번 눌렀어?',
      );

      expect(seenTools, contains('get_counter_state'));
      expect(liveCounterRuntime.lastRunUsedFallback, isFalse);
      expect(
        liveCounterRuntime.traces.any(
          (t) =>
              t.kind == 'FunctionCall' &&
              t.summary.contains('get_counter_state'),
        ),
        isTrue,
      );
      expect(liveCounterRuntime.streamedAnswer, contains('7회'));

      final workflowPrompts = <String>[];
      final liveWorkflowRuntime = io_runtime.DemoAdkRuntime(
        initialApiKey: 'test-live-key',
        readProcessEnv: false,
        autoFallback: true,
        liveLlmBuilder: (_, _) =>
            _LiveWorkflowApprovalLlm(receivedPrompts: workflowPrompts),
      );
      addTearDown(liveWorkflowRuntime.dispose);

      await liveWorkflowRuntime.runScenario(DemoScenarioId.workflowDag);
      expect(liveWorkflowRuntime.lastRunUsedFallback, isFalse);
      expect(workflowPrompts, isNotEmpty);
      expect(workflowPrompts.first, contains('security_dash'));
      expect(workflowPrompts.first, contains('perf_dash'));
      expect(liveWorkflowRuntime.streamedAnswer, contains('실시간 Gemini DAG 승인 완료'));

      final adkScript = File('scripts/run_adk_web_demo.sh').readAsStringSync();
      expect(adkScript, contains('gemini-4-hydrogen'));
      expect(adkScript, contains('Gemini('));
      expect(adkScript, contains('_DevFestFallbackLlm'));
      expect(adkScript, isNot(contains('class EchoModel')));
    });

    test('computeWorldPinLayouts keeps all 3D Dash pins clear of left HUD card and viewport edges', () {
      final host = _FakeFlightHost();
      final talk = TalkController(host);
      addTearDown(talk.dispose);

      for (final section in talk.sections) {
        for (final stop in section.stops) {
          for (var b = 0; b < stop.beats.length; b++) {
            final beat = stop.beats[b];
            final card = beat.cardOverride ?? stop.card;
            final showFacts =
                beat.cardDisplay != TalkCardDisplay.codeOnly &&
                card.facts.isNotEmpty;
            final showCode =
                beat.cardDisplay != TalkCardDisplay.conceptOnly &&
                card.codeSnippet != null;
            final hasWideFlow =
                showFacts &&
                card.facts.any((f) => f is FactFlow && f.steps.length >= 4);
            final cardWidth = showCode
                ? 810.0
                : hasWideFlow
                ? 750.0
                : 630.0;
            final cardRect = Rect.fromLTWH(DeckLayout.margin, 26, cardWidth, 784);
            if (!beat.showCard || beat.pins.isEmpty) continue;
            final cam = PerspectiveCamera(
              position: beat.shot.eye,
              target: beat.shot.target,
              fovRadiansY: beat.shot.fovRadians,
              fovNear: 0.2,
              fovFar: 520.0,
            );
            final projected = [
              for (final p in beat.pins)
                projectToScreen(p.worldPos, cam, DeckLayout.canvasSize),
            ];
            final placed = computeWorldPinLayouts(
              pins: beat.pins,
              projectedPositions: projected,
              canvasSize: DeckLayout.canvasSize,
              spacious: beat.pins.length <= 4,
              occludedCardRect: cardRect,
            );

            for (final item in placed) {
              expect(
                item.rect.left,
                greaterThanOrEqualTo(cardRect.right + 16.0 - 0.01),
                reason:
                    '${stop.id}[$b] pin "${item.pin.label}" clipped behind left HUD card (${item.rect.left} < ${cardRect.right + 16})',
              );
              expect(
                item.rect.right,
                lessThanOrEqualTo(DeckLayout.canvasSize.width - 15.9),
                reason:
                    '${stop.id}[$b] pin "${item.pin.label}" overflowed right viewport edge',
              );
            }

            if (stop.id == 'how_adk_works' && b == 0) {
              expect(
                placed.map((e) => e.pin.label),
                containsAll(<String>[
                  '1. User -> Content',
                  'Stream<Event> 파이프라인',
                ]),
              );
              expect(placed[0].rect.overlaps(placed[1].rect), isFalse);
            }
          }
        }
      }
    });

    testWidgets('Every slide left HUD card fits within viewport with zero vertical scrolling', (tester) async {
      await tester.binding.setSurfaceSize(DeckLayout.canvasSize);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final host = _FakeFlightHost();
      final talk = TalkController(host);
      addTearDown(talk.dispose);
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final runtime = DemoAdkRuntime(initialApiKey: '', readProcessEnv: false);
      addTearDown(runtime.dispose);

      PerspectiveCamera cameraFor(Shot shot) => PerspectiveCamera(
        position: shot.eye,
        target: shot.target,
        fovRadiansY: shot.fovRadians,
        fovNear: 0.45,
        fovFar: 520.0,
      );

      final overflows = <String>[];
      for (var i = 0; i < talk.totalBeats; i++) {
        talk.jumpToGlobalBeat(i);
        talk.settleForCapture();
        if (!talk.beat.showCard || talk.beat.overlayMode != SlideOverlayMode.none) {
          continue;
        }
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: DeckLayout.canvasSize.width,
                height: DeckLayout.canvasSize.height,
                child: TalkOverlay(
                  talk: talk,
                  camera: cameraFor(talk.beat.shot),
                  runtime: runtime,
                  liveInputFocus: focus,
                  disableNativeWebView: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scrollables = tester.widgetList<SingleChildScrollView>(
          find.byType(SingleChildScrollView),
        );
        for (final element in find.byType(SingleChildScrollView).evaluate()) {
          final widget = element.widget as SingleChildScrollView;
          if (widget.scrollDirection != Axis.vertical) continue;
          final scrollableState = tester.state<ScrollableState>(
            find.descendant(
              of: find.byWidget(widget),
              matching: find.byType(Scrollable),
            ),
          );
          final ext = scrollableState.position.maxScrollExtent;
          if (ext > 0.5) {
            overflows.add(
              'Page ${i + 1}/${talk.totalBeats} (${talk.stop.id}[${talk.beatIndex}]): overflow ${ext.toStringAsFixed(1)}px',
            );
          }
        }
        expect(scrollables, isNotEmpty);
      }
      expect(overflows, isEmpty, reason: overflows.join('\n'));
    });

    test('parsePresentationDotEnv parses quotes, export, comments and skips placeholder', () {
      final parsed = io_runtime.parsePresentationDotEnv('''
# Comment line
GEMINI_API_KEY="AIzaTestKey123"
export GEMINI_MODEL='gemini-4-hydrogen'
IGNORED_PLACEHOLDER=YOUR_API_KEY
EMPTY_VAL=
ADK_WEB_PORT=8000
''');
      expect(parsed['GEMINI_API_KEY'], 'AIzaTestKey123');
      expect(parsed['GEMINI_MODEL'], 'gemini-4-hydrogen');
      expect(parsed['ADK_WEB_PORT'], '8000');
      expect(parsed.containsKey('IGNORED_PLACEHOLDER'), isFalse);
      expect(parsed.containsKey('EMPTY_VAL'), isFalse);
    });

    test('FallbackLlm strips googleSearch on 429 and retries live without offline fallback', () async {
      final primary = _GoogleSearch429Llm();
      final fallback = io_runtime.RoleShowcaseLlm(
        roleId: 'web_dash',
        responseText: 'offline-fallback',
      );
      var bypassCalled = false;
      var fallbackCalled = false;
      final wrapped = io_runtime.FallbackLlm(
        primary: primary,
        fallback: fallback,
        timeout: const Duration(seconds: 5),
        onSearchBypass: (_) => bypassCalled = true,
        onFallback: (_) => fallbackCalled = true,
      );

      final req = LlmRequest(
        model: 'gemini-4-hydrogen',
        contents: <Content>[Content.userText('hello')],
        config: GenerateContentConfig(
          tools: <ToolDeclaration>[
            ToolDeclaration(googleSearch: const <String, Object?>{}),
          ],
        ),
      );

      final responses = await wrapped.generateContent(req).toList();
      expect(bypassCalled, isTrue);
      expect(fallbackCalled, isFalse);
      expect(primary.calls, 2);
      expect(responses.last.content?.parts.first.text, 'live-without-search');

      // Also verify DemoScenarioId.parallel declares googleSearch on web_dash and recovers on 429.
      final parallelLlm = _GoogleSearch429Llm();
      final parallelRuntime = io_runtime.DemoAdkRuntime(
        initialApiKey: 'test-live-key',
        readProcessEnv: false,
        autoFallback: true,
        liveLlmBuilder: (_, _) => parallelLlm,
      );
      addTearDown(parallelRuntime.dispose);

      await parallelRuntime.runScenario(
        DemoScenarioId.parallel,
        customPrompt: 'adk_dart 생태계 동향 요약',
      );
      expect(parallelLlm.sawGoogleSearchDeclaration, isTrue);
      expect(parallelRuntime.lastRunUsedFallback, isFalse);
      expect(
        parallelRuntime.traces.any((t) => t.kind == 'GoogleSearch'),
        isTrue,
      );
    });

    testWidgets('FallbackLlm hard timeout, cancelRun(), resend, and LocalLlmStudioView Stop/Resend UI work cleanly', (tester) async {
      // 1. Hard timeout breaks out even when primary hangs forever & blocks onCancel.
      final hungPrimary = _HungCancelLlm();
      final fallback = io_runtime.RoleShowcaseLlm(
        roleId: 'gemma_dash',
        responseText: 'fallback-after-hang',
      );
      String? fallbackReason;
      final wrapped = io_runtime.FallbackLlm(
        primary: hungPrimary,
        fallback: fallback,
        timeout: const Duration(milliseconds: 80),
        onFallback: (r) => fallbackReason = r,
      );
      final req = LlmRequest(
        model: 'google/gemma-4-e2b-it',
        contents: <Content>[Content.userText('hi')],
      );
      final out = await tester.runAsync(
        () => wrapped.generateContent(req).toList(),
      );
      expect(fallbackReason, contains('응답 시간 초과'));
      expect(
        out!.map((r) => r.content?.parts.first.text ?? '').join(),
        'fallback-after-hang',
      );

      // 2. DemoAdkRuntime.cancelRun() cancels immediately & restartIfRunning resends.
      final ioRuntime = io_runtime.DemoAdkRuntime(
        initialApiKey: '',
        initialProvider: LiveModelProvider.localOpenAi,
        initialLocalBaseUrl: kDefaultLmStudioBaseUrl,
        initialLocalModel: kDefaultLocalGemmaModel,
        readProcessEnv: false,
        autoFallback: false,
        liveLlmBuilder: (_, _) => _HungCancelLlm(),
      );
      addTearDown(ioRuntime.dispose);

      unawaited(
        ioRuntime.runScenario(
          DemoScenarioId.localLlm,
          customPrompt: '첫 번째 질문',
        ),
      );
      await tester.pump();
      expect(ioRuntime.isRunning, isTrue);

      ioRuntime.cancelRun();
      expect(ioRuntime.isRunning, isFalse);
      expect(
        ioRuntime.traces.any((t) => t.kind == 'Canceled'),
        isTrue,
      );

      // Resend via restartIfRunning while another hung run is active.
      unawaited(
        ioRuntime.runScenario(
          DemoScenarioId.localLlm,
          customPrompt: '첫 번째 질문',
        ),
      );
      await tester.pump();
      expect(ioRuntime.isRunning, isTrue);

      unawaited(
        ioRuntime.runScenario(
          DemoScenarioId.localLlm,
          customPrompt: '두 번째 질문',
          restartIfRunning: true,
        ),
      );
      await tester.pump();
      expect(ioRuntime.isRunning, isTrue);
      expect(ioRuntime.activeUserPrompt, '두 번째 질문');
      ioRuntime.cancelRun();

      // 3. LocalLlmStudioView renders Stop ('정지') while running & Resend ('다시 보내기') after stop.
      final uiRuntime = DemoAdkRuntime(
        initialApiKey: '',
        initialProvider: LiveModelProvider.gemini,
        readProcessEnv: false,
        autoFallback: true,
      );
      addTearDown(uiRuntime.dispose);

      await tester.binding.setSurfaceSize(const Size(1600, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final focus = FocusNode();
      addTearDown(focus.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LocalLlmStudioView(
              runtime: uiRuntime,
              inputFocusNode: focus,
            ),
          ),
        ),
      );
      await tester.pump();

      unawaited(
        uiRuntime.runScenario(
          DemoScenarioId.localLlm,
          customPrompt: '첫 번째 질문',
        ),
      );
      await tester.pump(const Duration(milliseconds: 20));
      expect(uiRuntime.isRunning, isTrue);
      expect(find.text('정지'), findsAtLeastNWidgets(1));

      uiRuntime.cancelRun();
      await tester.pump(const Duration(milliseconds: 120));
      expect(uiRuntime.isRunning, isFalse);
      expect(find.text('다시 보내기'), findsOneWidget);
    });

    test(
      'DevFest Incheon 2026 full 32-session catalog searches across tools and runtimes',
      () async {
        expect(kDevfest2026Sessions.length, 32);

        final legacySelf = searchDevfestTimetable(query: '세션 3');
        final legacySessions = legacySelf['sessions'] as List<Object?>;
        expect(legacySessions, hasLength(1));
        final selfMap = legacySessions.first as Map<Object?, Object?>;
        expect(selfMap['id'], 's13');
        expect(selfMap['speaker'], '박제창');
        expect(selfMap['room'], '102-103');
        expect(selfMap['time'], '15:10-15:50');

        final adkRes = searchDevfestTimetable(query: 'ADK');
        final adkIds = (adkRes['sessions'] as List<Object?>)
            .map((e) => (e as Map<Object?, Object?>)['id'])
            .toList();
        expect(adkIds, containsAll(<String>['s13', 's7', 's30']));

        final speaker1 = searchDevfestTimetable(query: '박해선');
        expect(
          ((speaker1['sessions'] as List<Object?>).first
              as Map<Object?, Object?>)['id'],
          's27',
        );

        final speaker2 = searchDevfestTimetable(query: '유저스틴');
        expect(
          ((speaker2['sessions'] as List<Object?>).first
              as Map<Object?, Object?>)['id'],
          's6',
        );

        final roomRes = searchDevfestTimetable(room: '110-111');
        final roomIds = (roomRes['sessions'] as List<Object?>)
            .map((e) => (e as Map<Object?, Object?>)['id'])
            .toList();
        expect(roomIds, containsAll(<String>['s9', 's28', 's30']));

        final handsOnRes = searchDevfestTimetable(query: '핸즈온');
        final handsOnIds = (handsOnRes['sessions'] as List<Object?>)
            .map((e) => (e as Map<Object?, Object?>)['id'])
            .toList();
        expect(handsOnIds, containsAll(<String>['s9', 's28', 's30']));

        final overviewRes = searchDevfestTimetable(
          query: 'DevFest 2026 인천 전체 타임테이블',
        );
        expect(overviewRes['mode'], 'overview');
        expect(overviewRes['totalSessions'], 32);

        final webRes = await executeWebSearch(
          'DevFest 2026 인천 Gemma 세션',
          allowNetwork: false,
        );
        expect(webRes['source'], 'devfest_2026_timetable');
        expect(jsonEncode(webRes['results']), contains('지주영'));

        final weatherPlan = buildOfflineStreamSinglePlan('인천 송도 날씨 어때?');
        expect(weatherPlan.toolToCall, 'get_incheon_weather');

        final gelatoPlan = buildOfflineLocalLlmPlan(
          '인천 송도 근처 맛있는 젤라또 집 찾아줘',
          localModel: 'google/gemma-4-e2b-it',
        );
        expect(gelatoPlan.toolToCall, 'web_search');

        final streamRuntime = DemoAdkRuntime(
          initialApiKey: '',
          initialProvider: LiveModelProvider.gemini,
          readProcessEnv: false,
          autoFallback: true,
        );
        addTearDown(streamRuntime.dispose);
        await streamRuntime.runScenario(
          DemoScenarioId.streamSingle,
          customPrompt: 'DevFest 2026 인천에서 이봉호 연사 세션 알려줘',
        );
        expect(streamRuntime.streamedAnswer, contains('지어낸 답이 만점을 받았습니다'));
        expect(streamRuntime.streamedAnswer, contains('s7'));

        final localRuntime = DemoAdkRuntime(
          initialApiKey: '',
          initialProvider: LiveModelProvider.gemini,
          readProcessEnv: false,
          autoFallback: true,
        );
        addTearDown(localRuntime.dispose);
        await localRuntime.runScenario(
          DemoScenarioId.localLlm,
          customPrompt: 'DevFest 2026 인천에서 이봉호 연사 세션 알려줘',
        );
        expect(localRuntime.streamedAnswer, contains('지어낸 답이 만점을 받았습니다'));
        expect(localRuntime.streamedAnswer, contains('s7'));
      },
    );

    testWidgets(
      'PresenterWindowScreen renders timer with reset, live/next preview, Q&A Top 6, and slide jump',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final actions = <Map<String, Object?>>[];
        await tester.pumpWidget(
          MaterialApp(
            home: PresenterWindowScreen(
              initialState: const PresenterViewState(
                globalBeatIndex: 0,
                totalBeats: 76,
                sectionIndex: 0,
                sectionNumber: '00',
                sectionTitle: '시작하며',
              ),
              onAction: actions.add,
            ),
          ),
        );
        await tester.pump();

        expect(find.text('01 / 76'), findsOneWidget);
        expect(find.text('00:00'), findsOneWidget);
        expect(find.textContaining('다음 슬라이드 · 2 / 76'), findsOneWidget);

        // Start timer and advance 2 seconds.
        await tester.tap(find.text('시작'));
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('00:02'), findsOneWidget);

        // Shift +1분 -> 01:02, then 리셋 -> 00:00.
        await tester.tap(find.text('+1분'));
        await tester.pump();
        expect(find.text('01:02'), findsOneWidget);

        await tester.tap(find.text('리셋'));
        await tester.pump();
        expect(find.text('00:00'), findsOneWidget);

        // Slide control actions.
        await tester.tap(find.text('다음 →'));
        await tester.tap(find.text('← 이전'));
        await tester.tap(find.text('전체 맵 (O)'));
        await tester.tap(find.text('블랙아웃 (B)'));
        expect(
          actions.map((a) => a['action']).toList(),
          equals(<String>['next', 'back', 'overview', 'blank']),
        );

        // Switch to Q&A Top 6 tab.
        await tester.tap(find.text('예상 Q&A Top 6'));
        await tester.pump();
        expect(find.textContaining('Q1.'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.textContaining('Q6.'),
          240,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.textContaining('Q6.'), findsOneWidget);

        // Switch to 체크리스트 · 외부 연결 tab.
        await tester.tap(find.text('체크리스트 · 외부 연결'));
        await tester.pump();
        expect(find.text('발표 전 1분 체크리스트'), findsOneWidget);

        // Switch to 전체 슬라이드 (76) tab and jump to Page 3.
        await tester.tap(find.text('전체 슬라이드 (76)'));
        await tester.pump();
        await tester.tap(find.text('AI Agent란? 일반 LLM과 무엇이 다를까요?'));
        await tester.pump();
        expect(
          actions.last,
          equals(<String, Object?>{'action': 'jump', 'page': 3}),
        );
      },
    );

    testWidgets(
      'TalkOverlay hides presenter notes button and N shortcut when enablePresenterNotes is false',
      (tester) async {
        tester.view.physicalSize = const Size(1600, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final host = _FakeFlightHost();
        final talk = TalkController(host);
        talk.jumpToSection(1);
        talk.settleForCapture();
        final cam = PerspectiveCamera(
          position: talk.beat.shot.eye,
          target: talk.beat.shot.target,
          fovRadiansY: talk.beat.shot.fovRadians,
          fovNear: 0.2,
          fovFar: 400.0,
        );

        Widget buildWithFlag(bool enabled) => MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 1600,
              height: 900,
              child: TalkOverlay(
                talk: talk,
                camera: cam,
                enablePresenterNotes: enabled,
              ),
            ),
          ),
        );

        await tester.pumpWidget(buildWithFlag(false));
        await tester.pump();
        expect(find.text('발표자 뷰 (N)'), findsNothing);
        expect(find.text('발표자 뷰 닫기 (N)'), findsNothing);

        talk.toggleHelp();
        await tester.pump();
        expect(find.text('발표 컨트롤 단축키'), findsOneWidget);
        expect(
          find.text('발표자 뷰 별도 창 토글 (Shift+N: 인앱 오버레이)'),
          findsNothing,
        );

        await tester.pumpWidget(buildWithFlag(true));
        await tester.pump();
        expect(find.text('발표자 뷰 (N)'), findsOneWidget);
        expect(
          find.text('발표자 뷰 별도 창 토글 (Shift+N: 인앱 오버레이)'),
          findsOneWidget,
        );
      },
    );

    test('DeckText.code uses bundled JetBrains Mono while DeckText.mono stays SF Mono', () {
      expect(DeckText.code(16).fontFamily, 'JetBrains Mono');
      expect(DeckText.mono(16).fontFamily, 'SF Mono');
      for (final fileName in const [
        'JetBrainsMono-Regular.ttf',
        'JetBrainsMono-Medium.ttf',
        'JetBrainsMono-SemiBold.ttf',
        'JetBrainsMono-Bold.ttf',
      ]) {
        expect(File('assets/fonts/$fileName').existsSync(), isTrue);
      }
    });

    test('shouldThrottlePreviewTick captures periodically across 60Hz ticks without starving', () {
      var lastCaptureMs = 0;
      var captures = 0;
      for (var t = 16; t <= 5000; t += 16) {
        if (shouldThrottlePreviewTick(
          elapsedMs: t,
          lastCaptureMs: lastCaptureMs,
        )) {
          lastCaptureMs = t;
          captures++;
        }
      }
      expect(captures, greaterThanOrEqualTo(20));
    });

    testWidgets(
      'Merged closing slide (76/76) renders Quick Start info and LinkedIn/YouTube QR cards without overflow',
      (tester) async {
        for (final size in const <Size>[Size(1600, 900), Size(1280, 720)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final host = _FakeFlightHost();
          final talk = TalkController(host);
          talk.jumpToGlobalBeat(talk.totalBeats - 1);
          talk.settleForCapture();
          expect(talk.globalBeatIndex, 75);
          expect(talk.closingBannerOpacity, 1.0);
          final cam = PerspectiveCamera(
            position: talk.beat.shot.eye,
            target: talk.beat.shot.target,
            fovRadiansY: talk.beat.shot.fovRadians,
            fovNear: 0.2,
            fovFar: 400.0,
          );

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: TalkOverlay(
                    talk: talk,
                    camera: cam,
                  ),
                ),
              ),
            ),
          );
          await tester.pump();

          expect(find.text('감사합니다 · 지금 바로 시작하기'), findsOneWidget);
          expect(
            find.text('dart pub add adk_dart  /  flutter pub add flutter_adk'),
            findsOneWidget,
          );
          expect(
            find.text('github.com/adk-labs/adk_dart  |  adk.dev'),
            findsOneWidget,
          );
          expect(find.text('LinkedIn'), findsOneWidget);
          expect(find.text('발표 영상 (YouTube)'), findsOneWidget);

          final images = tester.widgetList<Image>(find.byType(Image)).toList();
          final assetPaths = images
              .map((img) => img.image)
              .whereType<AssetImage>()
              .map((a) => a.assetName)
              .toSet();
          expect(assetPaths, contains('assets/images/linkedin_qr.png'));
          expect(assetPaths, contains('assets/images/youtube_talk_qr.png'));
          expect(tester.takeException(), isNull);
        }
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    test('computeScenePixelRatio and shouldShowMobileDeckControls cap WebGL2 memory on mobile Safari', () {
      // Native macOS/desktop keeps null (default full Retina resolution) and hides mobile touch bar.
      expect(
        computeScenePixelRatio(
          viewportSize: const Size(1440, 900),
          devicePixelRatio: 2.0,
          isWeb: false,
        ),
        isNull,
      );
      expect(
        shouldShowMobileDeckControls(
          viewportSize: const Size(390, 844),
          isWeb: false,
        ),
        isFalse,
      );

      // iPhone Pro portrait (390x844 @ 3.0x) caps framebuffer width <= 960px (ratio <= 0.6)
      // instead of allocating 1600*3 = 4800px wide.
      final iphonePortrait = computeScenePixelRatio(
        viewportSize: const Size(390, 844),
        devicePixelRatio: 3.0,
        isWeb: true,
      );
      expect(iphonePortrait, isNotNull);
      expect(iphonePortrait!, lessThanOrEqualTo(0.6));
      expect(iphonePortrait * 1600.0, lessThanOrEqualTo(960.0));
      expect(
        shouldShowMobileDeckControls(
          viewportSize: const Size(390, 844),
          isWeb: true,
        ),
        isTrue,
      );

      // iPhone Pro landscape (844x390 @ 3.0x) also caps <= 960px wide and keeps mobile touch bar.
      final iphoneLandscape = computeScenePixelRatio(
        viewportSize: const Size(844, 390),
        devicePixelRatio: 3.0,
        isWeb: true,
      );
      expect(iphoneLandscape, isNotNull);
      expect(iphoneLandscape!, lessThanOrEqualTo(0.6));
      expect(
        shouldShowMobileDeckControls(
          viewportSize: const Size(844, 390),
          isWeb: true,
        ),
        isTrue,
      );

      // Desktop Web (1440x900 @ 2.0x) caps <= 1920px wide (ratio <= 1.2) and hides mobile touch bar.
      final desktopWeb = computeScenePixelRatio(
        viewportSize: const Size(1440, 900),
        devicePixelRatio: 2.0,
        isWeb: true,
      );
      expect(desktopWeb, isNotNull);
      expect(desktopWeb!, lessThanOrEqualTo(1.2));
      expect(
        shouldShowMobileDeckControls(
          viewportSize: const Size(1440, 900),
          isWeb: true,
        ),
        isFalse,
      );
    });

    testWidgets(
      'LocalLlmStudioView preserves multi-turn ADK Session history and resets cleanly on 새 대화',
      (tester) async {
        tester.view.physicalSize = const Size(1600, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final capturedContentsLengths = <int>[];
        final seenHistoryTexts = <List<String>>[];

        final runtime = io_runtime.DemoAdkRuntime(
          initialProvider: LiveModelProvider.localOpenAi,
          initialLocalBaseUrl: 'http://localhost:1234/v1',
          initialLocalModel: 'google/gemma-4-e2b',
          readProcessEnv: false,
          autoFallback: false,
          liveLlmBuilder: (model, apiKey) => _MultiTurnRecordingLlm(
            model: model,
            onRequest: (req) {
              capturedContentsLengths.add(req.contents.length);
              seenHistoryTexts.add(
                req.contents
                    .expand((c) => c.parts.map((p) => p.text ?? ''))
                    .where((t) => t.trim().isNotEmpty)
                    .toList(),
              );
            },
          ),
        );
        addTearDown(runtime.dispose);

        final uiRuntime = DemoAdkRuntime(
          initialProvider: LiveModelProvider.gemini,
          readProcessEnv: false,
          autoFallback: true,
        );
        addTearDown(uiRuntime.dispose);

        final focus = FocusNode();
        addTearDown(focus.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: LocalLlmStudioView(
                runtime: uiRuntime,
                inputFocusNode: focus,
              ),
            ),
          ),
        );
        await tester.pump();

        // Turn 1 (IO runtime verifies ADK Session + LlmRequest.contents history)
        await tester.runAsync(
          () => runtime.runScenario(
            DemoScenarioId.localLlm,
            customPrompt: '내 이름은 제창이야',
          ),
        );
        final firstSessionId = runtime.localLlmSessionId;
        expect(firstSessionId, isNotNull);
        expect(runtime.localChatTurns.length, 1);
        expect(capturedContentsLengths.last, 1);

        // Turn 2: must reuse the same sessionId and include Turn 1 user+model history
        await tester.runAsync(
          () => runtime.runScenario(
            DemoScenarioId.localLlm,
            customPrompt: '내 이름이 뭐였지?',
          ),
        );

        expect(runtime.localLlmSessionId, firstSessionId);
        expect(runtime.localChatTurns.length, 2);
        expect(capturedContentsLengths.last, greaterThanOrEqualTo(3));
        expect(seenHistoryTexts.last.join(' '), contains('내 이름은 제창이야'));
        expect(seenHistoryTexts.last.join(' '), contains('내 이름이 뭐였지?'));

        // UI multi-turn check via conditional-export DemoAdkRuntime
        await tester.runAsync(
          () => uiRuntime.runScenario(
            DemoScenarioId.localLlm,
            customPrompt: '내 이름은 제창이야',
          ),
        );
        await tester.pump();
        await tester.runAsync(
          () => uiRuntime.runScenario(
            DemoScenarioId.localLlm,
            customPrompt: '내 이름이 뭐였지?',
          ),
        );
        await tester.pump();

        expect(uiRuntime.localChatTurns.length, 2);
        expect(find.text('내 이름은 제창이야'), findsOneWidget);
        expect(find.text('내 이름이 뭐였지?'), findsAtLeastNWidgets(1));
        expect(find.text('새 대화'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Tap 새 대화 -> clears turns and resets ADK session
        await tester.tap(find.text('새 대화'));
        await tester.pump();
        expect(uiRuntime.localChatTurns, isEmpty);

        runtime.resetLocalChatSession();
        expect(runtime.localChatTurns, isEmpty);
        expect(runtime.localLlmSessionId, isNull);

        // Next turn starts a brand-new session with only 1 content item
        await tester.runAsync(
          () => runtime.runScenario(
            DemoScenarioId.localLlm,
            customPrompt: '새 세션 첫 질문',
          ),
        );
        expect(runtime.localChatTurns.length, 1);
        expect(runtime.localLlmSessionId, isNot(equals(firstSessionId)));
        expect(capturedContentsLengths.last, 1);
      },
    );

    test('searchDevfestTimetable returns both ADK (s13) and 90-min hands-on sessions for union query', () async {
      final unionRes = searchDevfestTimetable(
        query: 'DevFest 2026 인천에서 ADK나 핸즈온 세션 뭐가 있는지 찾아줘',
      );
      final unionSessions =
          (unionRes['sessions'] as List<Object?>).cast<Map<String, Object?>>();
      expect(unionSessions.length, greaterThanOrEqualTo(4));
      expect(unionSessions.any((s) => s['id'] == 's13'), isTrue);
      expect(unionSessions.any((s) => s['durationMinutes'] == 90), isTrue);

      final handsOnOnly = searchDevfestTimetable(query: '핸즈온 세션 알려줘');
      final handsOnSessions =
          (handsOnOnly['sessions'] as List<Object?>).cast<Map<String, Object?>>();
      expect(handsOnSessions, isNotEmpty);
      expect(
        handsOnSessions.every((s) => s['durationMinutes'] == 90),
        isTrue,
      );

      final webRes = await executeWebSearch(
        '최신 Flutter 릴리즈와 adk_dart 패키지 정보',
        allowNetwork: false,
      );
      final webItems =
          (webRes['results'] as List<Object?>).cast<Map<String, Object?>>();
      expect(
        webItems.any(
          (r) =>
              (r['title'] ?? '').toString().contains('adk_dart') &&
              (r['snippet'] ?? '').toString().contains('ADK'),
        ),
        isTrue,
      );
    });
  });
}

class _MultiTurnRecordingLlm extends BaseLlm {
  _MultiTurnRecordingLlm({
    required super.model,
    required this.onRequest,
  });

  final void Function(LlmRequest request) onRequest;

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    onRequest(request);
    final lastPrompt = request.contents.last.parts
        .map((p) => p.text ?? '')
        .join(' ')
        .trim();
    yield LlmResponse(
      content: Content.modelText(
        'turn=${request.contents.length} reply=$lastPrompt',
      ),
      turnComplete: true,
    );
  }
}

class _HungCancelLlm extends BaseLlm {
  _HungCancelLlm() : super(model: 'google/gemma-4-e2b-it');

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) {
    final controller = StreamController<LlmResponse>();
    controller.onCancel = () async {
      // Simulate a hung HTTP socket whose cancel() does not immediately resolve.
      await Completer<void>().future;
    };
    return controller.stream;
  }
}

class _GoogleSearch429Llm extends BaseLlm {
  _GoogleSearch429Llm() : super(model: 'gemini-4-hydrogen');

  int calls = 0;
  bool sawGoogleSearchDeclaration = false;

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    calls++;
    final hasSearch =
        request.config.tools?.any(
          (t) => t.googleSearch != null || t.googleSearchRetrieval != null,
        ) ??
        false;
    if (hasSearch) {
      sawGoogleSearchDeclaration = true;
      throw StateError('429 RESOURCE_EXHAUSTED');
    }
    yield LlmResponse(
      content: Content.modelText('live-without-search'),
      turnComplete: true,
    );
  }
}

class _RealHttpOverrides extends HttpOverrides {}
