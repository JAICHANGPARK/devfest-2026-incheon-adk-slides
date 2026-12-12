import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'boiler_steam_system.dart';
import 'city_models.dart';
import 'city_traffic.dart';
import 'conference_room.dart';
import 'dash_life.dart';
import 'dash_mascot.dart';
import 'data_center_room.dart';
import 'day_cycle.dart';
import 'desk_scene.dart';
import 'districts.dart';
import 'drone_show.dart';
import 'fireworks_system.dart';
import 'flight.dart';
import 'flutter_phone_app.dart';
import 'glb_catalog.dart';
import 'math_helpers.dart';
import 'pbr_materials.dart';
import 'shot.dart';
import 'snowfall_system.dart';
import 'space_station_scene.dart';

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
    scene.add(dayCycle.starsRoot);
    scene.add(droneShow.root);
    scene.add(fireworks.root);
    scene.add(snowfall.root);
    scene.add(boilerSteam.root);
    desk = DeskScene(scene, pbrAssets);
    conferenceRoom = ConferenceRoomScene(scene, pbrAssets);
    dataCenterRoom = DataCenterRoomScene(scene, pbrAssets);
    spaceStation = SpaceStationScene(scene, pbrAssets);
    dayCycle.applyToScene(scene, _currentDayProgress);
  }

  final Scene scene = Scene();
  final CameraDirector director;
  final CityPbrAssets pbrAssets = CityPbrAssets();
  final GlbCatalog glbCatalog = GlbCatalog();
  final CityModelAssets cityModels = CityModelAssets();
  final CityTrafficSystem cityTraffic = CityTrafficSystem();
  final DayCycleController dayCycle = DayCycleController();
  final DroneShowSystem droneShow = DroneShowSystem();
  final FireworksSystem fireworks = FireworksSystem();
  final SnowfallSystem snowfall = SnowfallSystem();
  final BoilerSteamSystem boilerSteam = BoilerSteamSystem();
  late final CityAnimationHandles _handles;
  late final DashLifeSystem dashLife;
  late final DeskScene desk;
  late final ConferenceRoomScene conferenceRoom;
  late final DataCenterRoomScene dataCenterRoom;
  late final SpaceStationScene spaceStation;

  static final Shot beforePhoneZoomShot = Shot.rightFramed(
    eye: vm.Vector3(-29.59, 2.38, 10.29),
    subject: vm.Vector3(-27.98, 2.12, 3.07),
    fov: 42,
    rightBias: 0.34,
  );

  static final Shot entryPhoneZoomShot = Shot.rightFramed(
    eye: vm.Vector3(-35.8, 3.85, 11.2),
    subject: vm.Vector3(-35.8, 3.45, 0.21),
    fov: 42,
    rightBias: 0.34,
  );

  GradientSkySource? _skySource;
  SkyEnvironment? _skyEnvironment;
  double _time = 0.0;
  double _eventSpeedBoost = 0.0;
  double _targetDayProgress = 0.0;
  double _currentDayProgress = 0.0;
  double _entryPhoneTapPulse = 0.0;
  DistrictId activeDistrict = DistrictId.overview;
  SpaceFlightMode _spaceFlightMode = SpaceFlightMode.padReady;
  bool _mobileWebQualityApplied = false;
  late vm.Vector3 _guidePos = dashPerchFor(DistrictId.overview);
  double _guideYaw = 0.2;

  /// Reduces shadow/MSAA/bloom overhead on mobile WebKit/Chromium browsers so
  /// 3D scenes stay within mobile GPU & Safari Jetsam memory limits.
  void applyMobileWebQuality(bool isMobileWeb) {
    if (!kIsWeb || !isMobileWeb || _mobileWebQualityApplied) return;
    _mobileWebQualityApplied = true;
    scene.antiAliasingMode = AntiAliasingMode.none;
    final light = scene.directionalLight;
    if (light != null) {
      light.shadowCascadeCount = 1;
      light.shadowMapResolution = 512;
    }
    scene.postProcess.bloom.enabled = false;
  }

  /// Current smoothed time-of-day progress (`0.0` morning -> `1.0` night).
  double get dayProgress => _currentDayProgress;

  /// Whether a live interactive [WidgetComponent] is mounted on the 3D phone.
  bool get hasInteractiveEntryPhone => _handles.entryPhoneWidgetComponent != null;

  /// Whether a live interactive [WidgetComponent] is mounted on the Before 3D phone.
  bool get hasInteractiveBeforePhone =>
      _handles.beforePhoneWidgetComponent != null;

  /// Replaces the fallback static phone texture on `after_app_screen` with a
  /// live interactive [WidgetComponent] using `WidgetInput.automatic`.
  void attachEntryPhoneWidget(
    Widget child, {
    Size logicalSize = const Size(392, 536),
    double worldHeight = 5.24,
  }) {
    final screenNode = _handles.entryPhoneScreenNode;
    if (screenNode == null) return;
    _handles.entryPhoneWidgetComponent = _attachPhoneWidget(
      screenNode,
      child,
      logicalSize: logicalSize,
      worldHeight: worldHeight,
    );
  }

  /// Mounts a live interactive [WidgetComponent] on `before_phone_screen` so
  /// the Before handset displays real HTTP/JSON chatbot exchanges.
  void attachBeforePhoneWidget(
    Widget child, {
    Size logicalSize = const Size(300, 470),
    double worldHeight = 3.05,
  }) {
    final screenNode = _handles.beforePhoneScreenNode;
    if (screenNode == null) return;
    _handles.beforePhoneWidgetComponent = _attachPhoneWidget(
      screenNode,
      child,
      logicalSize: logicalSize,
      worldHeight: worldHeight,
    );
  }

  WidgetComponent _attachPhoneWidget(
    Node screenNode,
    Widget child, {
    required Size logicalSize,
    required double worldHeight,
  }) {
    for (final existing in screenNode.getComponents<MeshComponent>().toList()) {
      screenNode.removeComponent(existing);
    }
    for (final existing in screenNode.getComponents<WidgetComponent>().toList()) {
      screenNode.removeComponent(existing);
    }
    final worldWidth = worldHeight * (logicalSize.width / logicalSize.height);
    final screenMaterial = UnlitMaterial()
      ..alphaMode = AlphaMode.blend
      ..displayReferred = true
      ..doubleSided = true;
    final component = WidgetComponent(
      child: child,
      size: logicalSize,
      worldHeight: worldHeight,
      geometry: FlutterPhoneAppDisplay.buildScreenQuad(worldWidth, worldHeight),
      material: screenMaterial,
      pixelRatio: kIsWeb ? 1.5 : 2.0,
      displayReferred: true,
      input: WidgetInput.automatic,
      update: kIsWeb
          ? const WidgetUpdatePolicy.interval(Duration(milliseconds: 50))
          : WidgetUpdatePolicy.everyFrame,
    );
    screenNode.addComponent(component);
    return component;
  }

  Future<void> _safeInitStep(String label, Future<void> Function() task) async {
    try {
      await task();
    } catch (error) {
      debugPrint('World3D: $label skipped ($error)');
    }
  }

  /// Loads HDRI sky environment IBL, PBR textures, laptop texture, instanced
  /// trees & props, gym equipment, and `dash.glb`.
  Future<void> initTextures() async {
    dayCycle.initStars();
    droneShow.init();
    fireworks.init();
    snowfall.init();
    boilerSteam.init(_handles.boilerSteamSources);
    boilerSteam.update(0.016, spaceFactor: 0.0, nightFactor: 0.0);

    final steps = <(String, Future<void> Function())>[
      ('sky', _loadSkyEnvironment),
      ('desk_slide', desk.bakeSlideTexture),
      ('conference_monitor', conferenceRoom.bakeMonitorTexture),
      ('data_center_laptop', dataCenterRoom.bakeLaptopScreenTexture),
      ('space_station', spaceStation.initTextures),
      (
        'entry_phone',
        () => _handles.entryPhoneApp != null && !hasInteractiveEntryPhone
            ? _handles.entryPhoneApp!.syncTextureIfNeeded(force: true)
            : Future<void>.value(),
      ),
      (
        'tools_display',
        () => _handles.toolsPipelineDisplay?.syncTextureIfNeeded(force: true) ??
            Future<void>.value(),
      ),
      (
        'eval_board',
        () => _handles.evalBoardDisplay?.syncTextureIfNeeded(force: true) ??
            Future<void>.value(),
      ),
      (
        'plaza_screens',
        () => _handles.plazaDeviceScreens?.bakeAll() ?? Future<void>.value(),
      ),
      ('pbr_textures', pbrAssets.loadTextures),
      ('city_models', () => cityModels.populate(scene, _handles, glbCatalog)),
      ('city_traffic', () => cityTraffic.init(cityModels, glbCatalog)),
      ('data_center_glb', () => dataCenterRoom.loadGlbAssets(glbCatalog)),
      ('desk_glb', () => desk.loadGlbAssets(glbCatalog)),
      ('conference_glb', () => conferenceRoom.loadGlbAssets(glbCatalog)),
      ('gym_props', () => dashLife.attachGymProps(cityModels)),
      ('official_dashes', _loadOfficialDashes),
    ];

    if (!kIsWeb) {
      await Future.wait<void>(<Future<void>>[
        for (final (label, task) in steps) _safeInitStep(label, task),
      ]);
      return;
    }

    // Batch texture/GLB loading on Web so Page 1 stays responsive on mobile
    // Safari (`dart2js`) without a 17-way parallel RAM/main-thread spike.
    const batchSize = 3;
    for (var i = 0; i < steps.length; i += batchSize) {
      final end = math.min(i + batchSize, steps.length);
      await Future.wait<void>(<Future<void>>[
        for (var j = i; j < end; j++) _safeInitStep(steps[j].$1, steps[j].$2),
      ]);
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> _loadSkyEnvironment() async {
    try {
      final s = DayCycleController.sample(_currentDayProgress);
      final sky = GradientSkySource(
        zenithColor: s.zenith,
        horizonColor: s.horizon,
        groundColor: s.ground,
        sunDirection: s.sunDirection,
        sunColor: s.sunDiskColor,
        sunSharpness: s.sunSharpness,
      );
      _skySource = sky;
      _skyEnvironment = SkyEnvironment(
        sky,
        refresh: SkyEnvironmentRefresh.manual,
        faceResolution: 64,
        equirectWidth: 256,
      );
      scene.skybox = Skybox(sky);
      scene.skyEnvironment = _skyEnvironment;
      scene.environmentIntensity = s.environmentIntensity;
    } catch (error) {
      debugPrint('World3D: failed to configure dynamic sky ($error)');
    }
  }

  Future<void> _loadOfficialDashes() async {
    final template = await DashMascot.loadOfficialTemplate();
    if (template != null) {
      var phase = 0.0;
      desk.deskDash.attachOfficialModel(template, phase: phase);
      phase += 0.5;
      dataCenterRoom.deskDash.attachOfficialModel(template, phase: phase);
      phase += 0.5;
      spaceStation.captainDash.attachOfficialModel(template, phase: phase);
      phase += 0.5;
      spaceStation.pilotDash.attachOfficialModel(template, phase: phase);
      phase += 0.5;
      spaceStation.rocketDash.attachOfficialModel(template, phase: phase);
      for (final d in desk.cafeDashes) {
        phase += 0.8;
        d.attachOfficialModel(template, phase: phase);
      }
      for (final d in conferenceRoom.conferenceDashes) {
        phase += 0.7;
        d.attachOfficialModel(template, phase: phase);
      }
      for (final dash in _handles.allCityDashes) {
        phase += 0.7;
        dash.attachOfficialModel(template, phase: phase);
      }
      if (_handles.agentDashes['entry_dash'] case final entryDash?) {
        disableNodeRaycast(entryDash.root);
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
      if (district == DistrictId.spaceStation) {
        _spaceFlightMode = director.camera.position.y < 200.0
            ? SpaceFlightMode.ascending
            : SpaceFlightMode.orbitDocked;
      } else if (director.camera.position.y > 200.0) {
        _spaceFlightMode = SpaceFlightMode.descending;
      } else {
        _spaceFlightMode = SpaceFlightMode.padReady;
      }
    }
  }

  @override
  void setDayProgress(double progress) {
    _targetDayProgress = progress.clamp(0.0, 1.0);
  }

  @override
  void setLaptopLidClose(double progress) {
    desk.setLidCloseTarget(progress);
  }

  @override
  void setDataCenterLidOpen(double progress) {
    dataCenterRoom.setLidOpenTarget(progress);
  }

  @override
  void setConferenceMonitorPage(int page) {
    conferenceRoom.showMonitorPage(page);
  }

  void _configureScene() {
    scene.antiAliasingMode = AntiAliasingMode.auto;
    scene.toneMapping = ToneMappingMode.pbrNeutral;
    scene.exposure = 0.96;

    // Height-aware horizon fog taking atmospheric sky color toward the sun.
    scene.fog
      ..enabled = true
      ..mode = FogMode.exponential
      ..color = linRgb(const Color(0xFFD5E1EE))
      ..density = 0.00095
      ..heightFalloff = 0.035
      ..height = 0.0
      ..skyColorInfluence = 0.85
      ..sunInScatter = 0.28
      ..sunInScatterExponent = 10.0;

    // Crisp contact grounding (desktop): shadows stay sharp near feet & curbs.
    scene.ambientOcclusion
      ..enabled = !kIsWeb
      ..method = AmbientOcclusionMethod.groundTruth
      ..intensity = 1.22
      ..radius = 0.58
      ..power = 1.45
      ..halfResolution = true;

    scene.screenSpaceReflections
      ..enabled = !kIsWeb
      ..intensity = 0.48
      ..maxSteps = 48;

    // Photographic daylight color balance (no artificial neon bloom).
    scene.postProcess.bloom
      ..enabled = !kIsWeb
      ..threshold = 1.75
      ..intensity = 0.03
      ..scatter = 0.65;
    scene.postProcess.colorGrading
      ..enabled = true
      ..saturation = 1.05
      ..contrast = 1.08;

    // Warm morning directional sunlight with PCSS contact-hardening shadows.
    scene.directionalLight = DirectionalLight(
      direction: vm.Vector3(-0.52, -0.78, 0.34).normalized(),
      color: linRgb(const Color(0xFFFFF5E6)),
      intensity: 3.15,
      castsShadow: true,
      cacheStaticShadows: false,
      shadowMaxDistance: 220.0,
      shadowCascadeCount: kIsWeb ? 2 : 3,
      shadowMapResolution: kIsWeb ? 1024 : 2048,
      shadowFilter: kIsWeb
          ? DirectionalShadowFilter.rotatedPoisson
          : DirectionalShadowFilter.pcss,
      angularRadius: 0.0047,
      shadowSoftness: 0.025,
      contactShadows: !kIsWeb,
      contactShadowDistance: 0.35,
      shadowDepthBias: 0.025,
      shadowNormalBias: 0.035,
    );
  }

  /// Pulses the Event Highway and excites the specific 3D Dash [agentId]
  /// whenever `adk_dart` emits a runtime event or workflow node transition.
  void triggerAgentPulse([String? agentId]) {
    _eventSpeedBoost = 2.4;
    if (agentId == 'gemma_dash') {
      dataCenterRoom.deskDash.excite(1.0);
    }
    if (agentId != null) {
      _handles.agentDashes[agentId]?.excite(1.0);
    }
  }

  /// Syncs external interactive counter taps onto the 3D Flutter phone screen
  /// in Section 01 and triggers `entry_dash` to react visibly.
  void syncEntryPhoneCounter(int newCount) {
    _entryPhoneTapPulse = 1.0;
    _handles.agentDashes['entry_dash']?.excite(1.0);
    if (!hasInteractiveEntryPhone) {
      _handles.entryPhoneApp?.setCount(newCount);
      unawaited(_handles.entryPhoneApp?.syncTextureIfNeeded(force: true));
    }
  }

  /// Advances all 3D world animations and camera flight by [dt] seconds.
  void update(double dt) {
    final clampedDt = dt.clamp(0.0, 0.05);
    _time += clampedDt;
    _eventSpeedBoost = approach(_eventSpeedBoost, 0.0, 2.2, clampedDt);
    _currentDayProgress = approach(
      _currentDayProgress,
      _targetDayProgress,
      2.6,
      clampedDt,
    );

    director.update(clampedDt);
    if (!director.inFlight) {
      _spaceFlightMode = activeDistrict == DistrictId.spaceStation
          ? SpaceFlightMode.orbitDocked
          : SpaceFlightMode.padReady;
    }

    final spaceFactor = smoothstep(95.0, 360.0, director.camera.position.y);
    dayCycle.applyToScene(
      scene,
      _currentDayProgress,
      skySource: _skySource,
      skyEnvironment: _skyEnvironment,
      time: _time,
      spaceFactor: spaceFactor,
    );
    final atmo = DayCycleController.sample(_currentDayProgress);
    cityModels.setNightGlow(atmo.nightFactor);
    pbrAssets.setNightGlow(atmo.nightFactor);
    desk.setNightGlow(atmo.nightFactor);
    for (final mat in _handles.nightGlowMaterials) {
      mat.emissiveStrength = 0.35 + 2.8 * atmo.nightFactor;
    }
    for (var i = 0; i < _handles.holidayTwinkleMaterials.length; i++) {
      final twinkle = 0.68 + 0.32 * math.sin(_time * 2.8 + i * 1.45);
      _handles.holidayTwinkleMaterials[i].emissiveStrength =
          (0.7 + 2.6 * atmo.nightFactor) * twinkle;
    }
    for (var i = 0; i < _handles.holidayStars.length; i++) {
      _handles.holidayStars[i].rotation = vm.Quaternion.euler(
        _time * 0.9 + i * 0.7,
        0,
        0,
      );
    }
    snowfall.update(clampedDt, spaceFactor: spaceFactor);
    boilerSteam.update(
      clampedDt,
      spaceFactor: spaceFactor,
      nightFactor: atmo.nightFactor,
    );
    for (var i = 0; i < _handles.hvacFanRotors.length; i++) {
      _handles.hvacFanRotors[i].rotation = vm.Quaternion.euler(
        _time * 5.2 + i * 0.9,
        0,
        0,
      );
    }
    final beaconBlink = ((_time * 0.72) % 1.0) < 0.28 ? 1.0 : 0.12;
    for (final mat in _handles.aviationBeaconMaterials) {
      mat.emissiveStrength = (0.4 + 2.8 * atmo.nightFactor) * beaconBlink;
    }
    final lampAlpha = (0.02 + 0.24 * atmo.nightFactor) * (1.0 - spaceFactor);
    for (final mat in _handles.streetLampHaloMaterials) {
      mat.baseColorFactor = vm.Vector4(1.0, 0.80, 0.42, lampAlpha);
    }
    droneShow.update(
      clampedDt,
      intensity: smoothstep(0.85, 0.94, _currentDayProgress) * (1.0 - spaceFactor),
    );
    fireworks.update(
      clampedDt,
      intensity: atmo.fireworkIntensity * (1.0 - spaceFactor),
    );
    desk.updateLid(clampedDt);
    dataCenterRoom.update(_time, clampedDt);
    spaceStation.update(
      clampedDt,
      time: _time,
      flightMode: _spaceFlightMode,
      flightProgress: director.curveProgress ?? 1.0,
      cameraY: director.camera.position.y,
    );
    for (var i = 0; i < _handles.windTurbineRotors.length; i++) {
      _handles.windTurbineRotors[i].rotation = vm.Quaternion.euler(
        0,
        0,
        _time * 0.65 + i * 1.1,
      );
    }
    if (_handles.cartoonCloudsRoot case final clouds?) {
      clouds
        ..visible = atmo.nightFactor < 0.72 && spaceFactor < 0.35
        ..position = vm.Vector3(math.sin(_time * 0.06) * 2.5, 0.0, 0.0);
    }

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

    // 3. Courier Dashes sprinting Stream<Event> parcels across Event Highway (+ boost on live events).
    final highwayPhase = _time * (1.0 + _eventSpeedBoost);
    for (var i = 0; i < _handles.highwayCouriers.length; i++) {
      final courier = _handles.highwayCouriers[i];
      final laneZ = (i - 1) * 1.35;
      final t = (highwayPhase * 0.16 + i / 3.0) % 1.0;
      final x = -6.8 + t * 14.2;
      final delivering = t > 0.86;
      final hop = delivering
          ? math.sin(((t - 0.86) / 0.14) * math.pi) * 0.42
          : 0.0;
      courier.motionMode = delivering ? DashMotionMode.jump : DashMotionMode.run;
      courier.motionSpeed = 1.2 + _eventSpeedBoost * 0.4;
      courier.pitch = delivering ? 0.0 : 0.12;
      courier.root.position = vm.Vector3(x, 2.74 + hop, laneZ);
      courier.root.rotation = vm.Quaternion.euler(math.pi * 0.5, 0, 0);
      courier.animate(
        _time,
        dt: clampedDt,
        phase: i * 1.2,
        flapSpeed: 8.5 + _eventSpeedBoost * 3.0,
        flapAmp: 0.36,
      );
    }

    // 4. LoopAgent runner Dash circling the iteration torus ring.
    if (_handles.loopRunnerDash case final runner?) {
      final a = _time * 1.35;
      final yaw = math.atan2(-math.sin(a), math.cos(a));
      runner.motionMode = DashMotionMode.run;
      runner.motionSpeed = 1.25;
      runner.roll = 0.14;
      runner.pitch = 0.08;
      runner.root.position = vm.Vector3(
        -5.2 + math.cos(a) * 2.5,
        1.52,
        3.2 + math.sin(a) * 2.5,
      );
      runner.root.rotation = vm.Quaternion.euler(yaw, 0, 0);
      runner.animate(_time, dt: clampedDt, flapSpeed: 8.0, flapAmp: 0.32);
    }

    // 5. DAG nodes subtle vertical breathing pulse.
    for (var i = 0; i < _handles.dagNodes.length; i++) {
      final n = _handles.dagNodes[i];
      final s = 1.0 + math.sin(_time * 2.4 - i * 0.7) * 0.12;
      n.scale = vm.Vector3.all(s);
    }

    // 6. FunctionTool core rotation & live 3-stage Tool Calling pipeline orbs.
    if (_handles.functionGear case final gear?) {
      gear.rotation = vm.Quaternion.euler(_time * 0.7, _time * 0.4, 0);
    }
    if (_handles.toolsPipelineDisplay case final pipeline?) {
      final isViewingTools =
          activeDistrict == DistrictId.toolsFoundry ||
          activeDistrict == DistrictId.overview;
      final res = pipeline.step(clampedDt, active: isViewingTools);
      final callOrb = _handles.toolCallOrb;
      final respOrb = _handles.toolResponseOrb;
      if (isViewingTools) {
        final p = res.stageProgress;
        final agentPos = vm.Vector3(3.8, 1.55, 1.0);
        final runnerPos = vm.Vector3(0.2, 1.75, -0.2);
        final toolPos = vm.Vector3(-4.0, 1.85, 0.0);
        if (res.stage == 0) {
          final pos = agentPos + (runnerPos - agentPos) * p
            ..y += math.sin(p * math.pi) * 0.75;
          callOrb
            ?..position = pos
            ..visible = true;
          respOrb?.visible = false;
        } else if (res.stage == 1) {
          final pos = runnerPos + (toolPos - runnerPos) * p
            ..y += math.sin(p * math.pi) * 0.75;
          callOrb
            ?..position = pos
            ..visible = true;
          respOrb?.visible = false;
        } else {
          final pos = p < 0.5
              ? toolPos + (runnerPos - toolPos) * (p * 2.0)
              : runnerPos + (agentPos - runnerPos) * ((p - 0.5) * 2.0);
          pos.y += math.sin(p * math.pi) * 0.85;
          callOrb?.visible = false;
          respOrb
            ?..position = pos
            ..visible = true;
        }
      } else {
        callOrb?.visible = false;
        respOrb?.visible = false;
      }
      unawaited(pipeline.syncTextureIfNeeded());
    }

    // 6b. ADK Eval Lab live scoreboard & 5-run floating evaluation orbs.
    if (_handles.evalBoardDisplay case final evalBoard?) {
      final isViewingEval =
          activeDistrict == DistrictId.evalLab ||
          activeDistrict == DistrictId.overview;
      evalBoard.step(clampedDt, active: isViewingEval);
      unawaited(evalBoard.syncTextureIfNeeded());
    }
    for (var i = 0; i < _handles.evalRunOrbs.length; i++) {
      final orb = _handles.evalRunOrbs[i];
      final cur = orb.position;
      orb.position = vm.Vector3(
        cur.x,
        1.65 + math.sin(_time * 2.3 + i * 0.85) * 0.22,
        cur.z,
      );
      orb.rotation = vm.Quaternion.euler(_time * 1.1 + i * 0.5, 0, 0);
    }

    // 7. MCP beacon pulse.
    if (_handles.mcpBeacon case final mcp?) {
      mcp.position = vm.Vector3(
        6.1,
        5.4 + math.sin(_time * 2.1) * 0.3,
        -4.8,
      );
    }

    // 8. A2A flying messenger Dashes ferrying AgentCards back and forth.
    final a2aTargets = [vm.Vector3(-4.0, 2.1, 5.2), vm.Vector3(3.8, 2.1, 4.8)];
    for (var i = 0; i < _handles.a2aCouriers.length; i++) {
      final courier = _handles.a2aCouriers[i];
      final start = vm.Vector3(-3.0, 2.1, -2.5);
      final end = a2aTargets[i];
      final phase = _time * 1.15 + i * math.pi * 0.7;
      final pingPong = 0.5 - 0.5 * math.cos(phase);
      final goingOut = math.sin(phase) >= 0;
      final arcY = math.sin(pingPong * math.pi) * 1.15;
      final pos = start + (end - start) * pingPong + vm.Vector3(0, arcY, 0);
      final dir = goingOut ? (end - start) : (start - end);
      final yaw = math.atan2(dir.x, dir.z);

      courier.motionMode = DashMotionMode.fly;
      courier.motionSpeed = 1.15;
      courier.pitch = 0.18;
      courier.roll = math.sin(phase * 2.0) * 0.14;
      courier.root.position = pos;
      courier.root.rotation = vm.Quaternion.euler(yaw, 0, 0);
      courier.animate(_time, dt: clampedDt, flapSpeed: 10.5, flapAmp: 0.52);
    }

    // 9. Trade-off Seesaw gentle rocking + flying celebration Dashes.
    if (_handles.seesawBeam case final beam?) {
      final tilt = math.sin(_time * 0.9) * 0.11;
      beam.rotation = vm.Quaternion.euler(0, 0, tilt);
    }
    for (var i = 0; i < _handles.finaleDashes.length; i++) {
      final flyer = _handles.finaleDashes[i];
      final angle = _time * 0.55 + i * (2 * math.pi / _handles.finaleDashes.length);
      final yaw = math.atan2(-math.sin(angle), math.cos(angle));
      flyer.motionMode = DashMotionMode.fly;
      flyer.motionSpeed = 1.1;
      flyer.pitch = 0.16;
      flyer.roll = 0.18;
      flyer.root.position = vm.Vector3(
        math.cos(angle) * 5.4,
        4.6 + math.sin(_time * 1.8 + i) * 0.45,
        math.sin(angle) * 5.4,
      );
      flyer.root.rotation = vm.Quaternion.euler(yaw, 0, 0);
      flyer.animate(_time, dt: clampedDt, flapSpeed: 10.0, flapAmp: 0.5);
    }

    // Desk figurine & rooftop cafe Dash guests gentle idle flap (+ joyful wave at closing).
    desk.deskDash.animate(
      _time,
      flapSpeed: 4.5 + desk.lidCloseProgress * 4.5,
      flapAmp: 0.25 + desk.lidCloseProgress * 0.12,
      bobAmp: 0.04 + desk.lidCloseProgress * 0.05,
    );
    for (var i = 0; i < desk.cafeDashes.length; i++) {
      desk.cafeDashes[i].animate(
        _time,
        dt: clampedDt,
        phase: 0.6 + i * 1.4,
        flapSpeed: 4.8,
        flapAmp: 0.26,
        bobAmp: 0.04,
      );
    }

    // ADK Conference Hall presenter & seated team Dashes.
    for (var i = 0; i < conferenceRoom.conferenceDashes.length; i++) {
      final isPresenter = i == 0;
      conferenceRoom.conferenceDashes[i].animate(
        _time,
        dt: clampedDt,
        phase: 0.4 + i * 0.95,
        flapSpeed: isPresenter ? 6.2 : 4.4,
        flapAmp: isPresenter ? 0.34 : 0.22,
        bobAmp: isPresenter ? 0.06 : 0.03,
      );
    }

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
    cityTraffic.update(clampedDt, _time);
    _handles.ferrisWheelRotor?.rotation = vm.Quaternion.euler(0, 0, _time * 0.14);

    // Entry Gate: animated HTTP packet round-trips + live Flutter Counter tap Dash.
    for (var p = 0; p < _handles.entryHttpPackets.length; p++) {
      final t = (_time * 0.48 + p / _handles.entryHttpPackets.length) % 1.0;
      final px = 4.35 + (2.25 - 4.35) * t;
      final pz = 1.65 + (-1.35 - 1.65) * t;
      final py = 1.55 + math.sin(t * math.pi) * 0.95 + t * 0.55;
      final pkt = _handles.entryHttpPackets[p];
      pkt.position = vm.Vector3(px, py, pz);
      pkt.rotation = vm.Quaternion.euler(t * 2.2, t * 1.4, 0);
    }

    if (hasInteractiveEntryPhone) {
      _entryPhoneTapPulse = (_entryPhoneTapPulse - clampedDt * 2.2).clamp(0.0, 1.0);
      final press = math.sin(_entryPhoneTapPulse * math.pi);
      final hopY = press * 0.55 + math.sin(_time * 2.4).abs() * 0.06;
      final isJumping = _entryPhoneTapPulse > 0.15;
      if (_handles.entryFabButton case final fab?) {
        fab.position = vm.Vector3(-5.75, 0.76 - press * 0.10, 0.65);
      }
      if (_handles.agentDashes['entry_dash'] case final entryDash?) {
        entryDash.motionMode = isJumping ? DashMotionMode.jump : DashMotionMode.idle;
        entryDash.motionSpeed = isJumping ? 1.4 : 1.0;
        entryDash.pitch = press * 0.18;
        entryDash.root.position = vm.Vector3(
          -5.75,
          0.88 + hopY - press * 0.10,
          0.65,
        );
        entryDash.animate(
          _time,
          dt: clampedDt,
          flapSpeed: isJumping ? 10.5 : 5.2,
          flapAmp: isJumping ? 0.52 : 0.30,
          bobAmp: 0.0,
        );
      }
    } else if (_handles.entryPhoneApp case final phoneApp?) {
      final isViewingEntry =
          activeDistrict == DistrictId.entryGate ||
          activeDistrict == DistrictId.overview;
      final tap = phoneApp.step(clampedDt, active: isViewingEntry);
      if (_handles.entryFabButton case final fab?) {
        fab.position = vm.Vector3(-5.75, 0.76 - tap.buttonPress * 0.10, 0.65);
      }
      if (_handles.agentDashes['entry_dash'] case final entryDash?) {
        if (tap.didIncrement) {
          entryDash.excite(0.55);
        }
        entryDash.motionMode =
            tap.isJumping ? DashMotionMode.jump : DashMotionMode.idle;
        entryDash.motionSpeed = tap.isJumping ? 1.4 : 1.0;
        entryDash.pitch = tap.buttonPress * 0.18;
        entryDash.root.position = vm.Vector3(
          -5.75,
          0.88 + tap.dashHopY - tap.buttonPress * 0.10,
          0.65,
        );
        entryDash.animate(
          _time,
          dt: clampedDt,
          flapSpeed: tap.isJumping ? 10.5 : 5.2,
          flapAmp: tap.isJumping ? 0.52 : 0.30,
          bobAmp: 0.0,
        );
      }
      unawaited(phoneApp.syncTextureIfNeeded());
    }

    // All named ADK agent Dashes (jump & glow when excited by live events).
    var idx = 0;
    for (final entry in _handles.agentDashes.entries) {
      if (entry.key == 'entry_dash') {
        idx++;
        continue;
      }
      entry.value.animate(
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
