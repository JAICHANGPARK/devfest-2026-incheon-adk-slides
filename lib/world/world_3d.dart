import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'city_models.dart';
import 'city_traffic.dart';
import 'dash_life.dart';
import 'dash_mascot.dart';
import 'desk_scene.dart';
import 'districts.dart';
import 'flight.dart';
import 'math_helpers.dart';
import 'pbr_materials.dart';
import 'shot.dart';

/// Top-level 3D world state for ADK Runtime City, coordinating [Scene],
/// [CameraDirector], PBR textures/HDRI skybox, instanced sculpted city models,
/// animated traffic, animated citizen Dashes, and district animations.
class World3D implements CameraFlightHost {
  World3D()
    : director = CameraDirector(DeskScene.screenLockShot) {
    _configureScene();
    _handles = buildAdkRuntimeCity(scene, pbrAssets);
    dashLife = DashLifeSystem(_handles);
    scene.add(dashLife.root);
    scene.add(cityTraffic.root);
    desk = DeskScene(scene);
  }

  final Scene scene = Scene();
  final CameraDirector director;
  final CityPbrAssets pbrAssets = CityPbrAssets();
  final CityModelAssets cityModels = CityModelAssets();
  final CityTrafficSystem cityTraffic = CityTrafficSystem();
  late final CityAnimationHandles _handles;
  late final DashLifeSystem dashLife;
  late final DeskScene desk;

  double _time = 0.0;
  double _eventSpeedBoost = 0.0;
  DistrictId activeDistrict = DistrictId.overview;
  late vm.Vector3 _guidePos = dashPerchFor(DistrictId.overview);
  double _guideYaw = 0.2;

  /// Loads HDRI sky environment IBL, PBR textures, laptop texture, instanced
  /// trees & props, gym equipment, and `dash.glb`.
  Future<void> initTextures() async {
    await Future.wait<void>(<Future<void>>[
      _loadSkyEnvironment(),
      desk.bakeSlideTexture(),
      pbrAssets.loadTextures(),
      cityModels.populate(scene, _handles),
      cityTraffic.init(cityModels),
      dashLife.attachGymProps(cityModels),
      _loadOfficialDashes(),
    ]);
  }

  Future<void> _loadSkyEnvironment() async {
    try {
      await scene.loadEnvironment(
        'assets/sky/sky_2k.hdr',
        showSkybox: true,
        rotationY: 2.0,
        intensity: 0.72,
        exposure: 0.90,
      );
      scene.skybox?.intensity = 1.38;
    } catch (error) {
      debugPrint('World3D: failed to load HDRI skybox ($error)');
    }
  }

  Future<void> _loadOfficialDashes() async {
    final template = await DashMascot.loadOfficialTemplate();
    if (template != null) {
      var phase = 0.0;
      desk.deskDash.attachOfficialModel(template, phase: phase);
      for (final dash in _handles.allCityDashes) {
        phase += 0.7;
        dash.attachOfficialModel(template, phase: phase);
      }
    }
  }

  @override
  void flyTo(Shot targetShot, {double fly = 1.6, bool back = false, bool cut = false}) {
    director.flyTo(targetShot, fly: fly, back: back, cut: cut);
  }

  @override
  void flyCurve(ShotCurveEvaluator evaluator, {required double duration}) {
    director.flyCurve(evaluator, duration: duration);
  }

  @override
  void setActiveDistrict(Object district) {
    if (district is DistrictId) {
      activeDistrict = district;
    }
  }

  void _configureScene() {
    scene.antiAliasingMode = AntiAliasingMode.auto;
    scene.toneMapping = ToneMappingMode.pbrNeutral;
    scene.exposure = 0.92;

    // Height-aware horizon fog taking atmospheric sky color toward the sun.
    scene.fog
      ..enabled = true
      ..mode = FogMode.exponential
      ..color = linRgb(const Color(0xFFD5E1EE))
      ..density = 0.0012
      ..heightFalloff = 0.032
      ..height = 0.0
      ..skyColorInfluence = 0.85
      ..sunInScatter = 0.28
      ..sunInScatterExponent = 10.0;

    // Crisp contact grounding (desktop): shadows stay sharp near feet & curbs.
    scene.ambientOcclusion
      ..enabled = !kIsWeb
      ..method = AmbientOcclusionMethod.groundTruth
      ..intensity = 1.05
      ..radius = 0.55
      ..power = 1.45
      ..halfResolution = true;

    scene.screenSpaceReflections
      ..enabled = !kIsWeb
      ..intensity = 0.42
      ..maxSteps = 40;

    // Photographic daylight color balance (no artificial neon bloom).
    scene.postProcess.bloom
      ..enabled = !kIsWeb
      ..threshold = 1.75
      ..intensity = 0.03
      ..scatter = 0.65;
    scene.postProcess.colorGrading
      ..enabled = true
      ..saturation = 1.08
      ..contrast = 1.07;

    // Warm morning directional sunlight with PCSS contact-hardening shadows.
    scene.directionalLight = DirectionalLight(
      direction: vm.Vector3(-0.52, -0.78, 0.34).normalized(),
      color: linRgb(const Color(0xFFFFF5E6)),
      intensity: 3.15,
      castsShadow: true,
      shadowMaxDistance: 95.0,
      shadowCascadeCount: kIsWeb ? 2 : 3,
      shadowMapResolution: kIsWeb ? 1024 : 2048,
      shadowFilter: kIsWeb
          ? DirectionalShadowFilter.rotatedPoisson
          : DirectionalShadowFilter.pcss,
      angularRadius: 0.0047,
      shadowSoftness: 0.04,
      contactShadows: !kIsWeb,
      contactShadowDistance: 0.35,
      shadowDepthBias: 0.015,
      shadowNormalBias: 0.02,
    );
  }

  /// Pulses the Event Highway and excites the specific 3D Dash [agentId]
  /// whenever `adk_dart` emits a runtime event or workflow node transition.
  void triggerAgentPulse([String? agentId]) {
    _eventSpeedBoost = 2.4;
    if (agentId != null) {
      _handles.agentDashes[agentId]?.excite(1.0);
    }
  }

  /// Advances all 3D world animations and camera flight by [dt] seconds.
  void update(double dt) {
    final clampedDt = dt.clamp(0.0, 0.05);
    _time += clampedDt;
    _eventSpeedBoost = approach(_eventSpeedBoost, 0.0, 2.2, clampedDt);

    director.update(clampedDt);

    // 1. Plaza core crystal rotation & hover.
    if (_handles.plazaCore case final core?) {
      core.position = vm.Vector3(0, 3.6 + math.sin(_time * 1.6) * 0.28, 0);
      core.rotation = vm.Quaternion.euler(_time * 0.6, _time * 0.35, 0);
    }
    for (final ring in _handles.pulseRings) {
      final pulseScale = 1.0 + math.sin(_time * 2.2) * 0.06 + _eventSpeedBoost * 0.08;
      ring.scale = vm.Vector3.all(pulseScale);
      ring.rotation = vm.Quaternion.euler(_time * 0.5, 0.35, _time * 0.25);
    }

    // 2. Orbiting Flutter devices around Multi-Platform Plaza.
    for (var i = 0; i < _handles.orbitDevices.length; i++) {
      final dev = _handles.orbitDevices[i];
      final angle = _time * 0.32 + i * (2 * math.pi / 3);
      dev.position = vm.Vector3(
        math.cos(angle) * 5.2,
        2.7 + math.sin(_time * 1.4 + i) * 0.25,
        math.sin(angle) * 5.2,
      );
      dev.rotation = vm.Quaternion.euler(-angle + math.pi * 0.5, 0, 0);
    }

    // 3. Event Highway packets gliding continuously (+ boost on live ADK events).
    final highwayPhase = _time * (1.0 + _eventSpeedBoost);
    for (var i = 0; i < _handles.eventPackets.length; i++) {
      final pkt = _handles.eventPackets[i];
      final laneZ = ((i % 3) - 1) * 1.35;
      final t = ((highwayPhase * 0.22 + i / _handles.eventPackets.length) % 1.0);
      final x = -8.4 + t * 16.8;
      pkt.position = vm.Vector3(x, 3.25 + math.sin(_time * 3.0 + i) * 0.1, laneZ);
    }

    // 4. LoopAgent critic beacon orbiting the torus.
    if (_handles.loopBeacon case final beacon?) {
      final a = _time * 1.6;
      beacon.position = vm.Vector3(
        -4.8 + math.cos(a) * 2.3,
        2.6,
        2.6 + math.sin(a) * 2.3,
      );
    }

    // 5. DAG nodes subtle vertical breathing pulse.
    for (var i = 0; i < _handles.dagNodes.length; i++) {
      final n = _handles.dagNodes[i];
      final s = 1.0 + math.sin(_time * 2.4 - i * 0.7) * 0.12;
      n.scale = vm.Vector3.all(s);
    }

    // 6. FunctionTool core rotation.
    if (_handles.functionGear case final gear?) {
      gear.rotation = vm.Quaternion.euler(_time * 0.7, _time * 0.4, 0);
    }

    // 7. MCP beacon pulse.
    if (_handles.mcpBeacon case final mcp?) {
      mcp.position = vm.Vector3(
        5.5,
        5.4 + math.sin(_time * 2.1) * 0.3,
        -4.5,
      );
    }

    // 8. A2A JSON-RPC packets traveling back and forth between hubs.
    final a2aTargets = [vm.Vector3(-4.0, 1.6, 6.0), vm.Vector3(3.8, 1.6, 5.2)];
    for (var i = 0; i < _handles.a2aPackets.length; i++) {
      final pkt = _handles.a2aPackets[i];
      final start = vm.Vector3(-3.0, 1.6, -2.5);
      final end = a2aTargets[i];
      final pingPong = 0.5 - 0.5 * math.cos(_time * 1.5 + i * math.pi * 0.7);
      pkt.position = start + (end - start) * pingPong;
    }

    // 9. Trade-off Seesaw gentle rocking + floating Q&A orbs + all Dash mascots.
    if (_handles.seesawBeam case final beam?) {
      final tilt = math.sin(_time * 0.9) * 0.11;
      beam.rotation = vm.Quaternion.euler(0, 0, tilt);
    }
    for (var i = 0; i < _handles.finaleOrbs.length; i++) {
      final orb = _handles.finaleOrbs[i];
      final angle = _time * 0.45 + i * (2 * math.pi / _handles.finaleOrbs.length);
      orb.position = vm.Vector3(
        math.cos(angle) * 5.2,
        4.4 + math.sin(_time * 1.7 + i) * 0.55,
        math.sin(angle) * 5.2,
      );
    }

    // Desk figurine gentle idle flap.
    desk.deskDash.animate(_time, flapSpeed: 4.5, flapAmp: 0.25, bobAmp: 0.04);

    // Plaza Dash gets excited whenever live ADK events pulse.
    _handles.plazaDash?.animate(
      _time,
      phase: 0.8,
      flapSpeed: 6.5 + _eventSpeedBoost * 4.5,
      flapAmp: 0.4 + _eventSpeedBoost * 0.14,
      bobAmp: 0.1 + _eventSpeedBoost * 0.08,
    );

    // Seesaw Dashes balancing on the beam.
    for (var i = 0; i < _handles.seesawDashes.length; i++) {
      _handles.seesawDashes[i].animate(
        _time,
        phase: i * 1.7,
        flapSpeed: 7.2,
        flapAmp: 0.5,
        bobAmp: 0.05,
      );
    }

    // Friendly villager Dashes around courtyards & plaza edges.
    for (var i = 0; i < _handles.villageDashes.length; i++) {
      _handles.villageDashes[i].animate(
        _time,
        dt: clampedDt,
        phase: i * 1.3,
        flapSpeed: 4.8,
        flapAmp: 0.25,
        bobAmp: 0.03,
      );
    }

    // Roaming walkers, joggers, sky flyers, workout gym, and playful Dash pairs.
    dashLife.update(_time, clampedDt);
    cityTraffic.update(_time);
    _handles.ferrisWheelRotor?.rotation = vm.Quaternion.euler(0, 0, _time * 0.14);

    // All named ADK agent Dashes (jump & glow when excited by live events).
    var idx = 0;
    for (final dash in _handles.agentDashes.values) {
      dash.animate(
        _time,
        dt: clampedDt,
        phase: idx * 0.9,
        flapSpeed: 5.5,
        flapAmp: 0.35,
        bobAmp: 0.05,
      );
      idx++;
    }

    // Flying Guide Dash smoothly travels to the active district perch.
    if (_handles.guideDash case final guide?) {
      final target = dashPerchFor(activeDistrict);
      final delta = target - _guidePos;
      final dist = delta.length;
      _guidePos = vm.Vector3(
        approach(_guidePos.x, target.x, 2.4, clampedDt),
        approach(_guidePos.y, target.y, 2.4, clampedDt),
        approach(_guidePos.z, target.z, 2.4, clampedDt),
      );
      if (dist > 0.3) {
        final desiredYaw = math.atan2(delta.x, delta.z);
        _guideYaw = approach(_guideYaw, desiredYaw, 5.0, clampedDt);
      } else {
        // Look back gently toward the viewer when perched.
        final toCam = director.camera.position - _guidePos;
        final desiredYaw = math.atan2(toCam.x, toCam.z);
        _guideYaw = approach(_guideYaw, desiredYaw, 2.5, clampedDt);
      }
      guide.root.position = vm.Vector3(
        _guidePos.x,
        _guidePos.y + math.sin(_time * 2.2) * 0.24,
        _guidePos.z,
      );
      guide.root.rotation = vm.Quaternion.euler(_guideYaw, 0, 0);
      final flyingBoost = (dist / 8.0).clamp(0.0, 1.0);
      guide.animate(
        _time,
        flapSpeed: 8.5 + flyingBoost * 6.0,
        flapAmp: 0.55 + flyingBoost * 0.2,
        bobAmp: 0.06,
      );
    }
  }
}
