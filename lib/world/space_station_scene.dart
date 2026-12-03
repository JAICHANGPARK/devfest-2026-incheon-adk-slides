import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'dash_mascot.dart';
import 'flutter_phone_app.dart';
import 'math_helpers.dart';
import 'pbr_materials.dart';
import 'shapes.dart';
import 'shot.dart';

/// High-orbit 3D Spaceship Command Bridge floating above Planet Earth at
/// `origin = (0, 210, -40)`, housing the panoramic viewport overlooking Earth,
/// Dash crew mascots, glowing holographic telemetry consoles, and the wide
/// 16:9 `adk web` Orbital Monitor.
class SpaceStationScene {
  SpaceStationScene(Scene scene, CityPbrAssets pbr) {
    _build(scene, pbr);
  }

  /// World-space origin of the orbital command bridge high above Songdo.
  static final vm.Vector3 origin = vm.Vector3(0.0, 210.0, -40.0);

  static const double screenW = 3.20;
  static const double screenH = 1.80; // 16:9 wide orbital monitor
  static const double fov0 = 32.0;

  /// World-space center of the 16:9 `adk web` command monitor.
  static final vm.Vector3 screenMid = origin + vm.Vector3(0.0, 2.42, -2.55);

  /// Unit normal pointing outward (`+Z`) toward the bridge crew & camera.
  static final vm.Vector3 screenFacing = vm.Vector3(0.0, 0.0, 1.0);

  /// Interior overview shot framing the bridge, `adk web` monitor, Dash crew,
  /// and Planet Earth through the panoramic forward viewport.
  static Shot get bridgeOverviewShot => Shot.rightFramed(
    eye: origin + vm.Vector3(0.45, 2.55, 5.15),
    subject: origin + vm.Vector3(0.0, 2.28, -2.55),
    fov: 46.0,
    rightBias: 0.36,
  );

  /// Shot locked squarely onto the 16:9 orbital `adk web` monitor.
  static Shot get monitorLockShot {
    final d0 = (screenH * 0.5) / math.tan(fov0 * math.pi / 360.0);
    return Shot(
      screenMid + screenFacing * d0,
      screenMid,
      fovDegrees: fov0,
      drift: 0.0,
    );
  }

  /// Smooth 3-stage orbital launch from Songdo (`fromShot`) up through Earth's
  /// atmosphere and into the spaceship command bridge (`bridgeOverviewShot`).
  static Shot computeEntryShot(double progress, Shot fromShot) {
    final p = progress.clamp(0.0, 1.0);
    final highClimbEye = vm.Vector3(22.0, 125.0, 40.0);
    final highClimbTarget = vm.Vector3(0.0, 35.0, -35.0);
    final portalEye = origin + vm.Vector3(0.8, 3.0, 14.5);
    final portalTarget = origin + vm.Vector3(0.0, 2.2, -6.0);
    final endShot = bridgeOverviewShot;

    if (p <= 0.46) {
      final u = smoothstep(0.0, 1.0, p / 0.46);
      final eye = vm.Vector3(
        _lerp(fromShot.eye.x, highClimbEye.x, u),
        _lerp(fromShot.eye.y, highClimbEye.y, u),
        _lerp(fromShot.eye.z, highClimbEye.z, u),
      );
      final target = vm.Vector3(
        _lerp(fromShot.target.x, highClimbTarget.x, u),
        _lerp(fromShot.target.y, highClimbTarget.y, u),
        _lerp(fromShot.target.z, highClimbTarget.z, u),
      );
      final fov = _lerp(fromShot.fovDegrees, 54.0, u);
      return Shot(eye, target, fovDegrees: fov, drift: 0.0);
    }

    if (p <= 0.78) {
      final v = smoothstep(0.0, 1.0, (p - 0.46) / 0.32);
      final eye = vm.Vector3(
        _lerp(highClimbEye.x, portalEye.x, v),
        _lerp(highClimbEye.y, portalEye.y, v),
        _lerp(highClimbEye.z, portalEye.z, v),
      );
      final target = vm.Vector3(
        _lerp(highClimbTarget.x, portalTarget.x, v),
        _lerp(highClimbTarget.y, portalTarget.y, v),
        _lerp(highClimbTarget.z, portalTarget.z, v),
      );
      final fov = _lerp(54.0, 48.0, v);
      return Shot(eye, target, fovDegrees: fov, drift: 0.0);
    }

    final w = smoothstep(0.0, 1.0, (p - 0.78) / 0.22);
    final eye = vm.Vector3(
      _lerp(portalEye.x, endShot.eye.x, w),
      _lerp(portalEye.y, endShot.eye.y, w),
      _lerp(portalEye.z, endShot.eye.z, w),
    );
    final target = vm.Vector3(
      _lerp(portalTarget.x, endShot.target.x, w),
      _lerp(portalTarget.y, endShot.target.y, w),
      _lerp(portalTarget.z, endShot.target.z, w),
    );
    final fov = _lerp(48.0, endShot.fovDegrees, w);
    return Shot(eye, target, fovDegrees: fov, drift: 0.0);
  }

  /// Smooth zoom from [bridgeOverviewShot] directly onto the 16:9 `adk web` monitor.
  static Shot computeMonitorZoomShot(double progress) {
    final u = smoothstep(0.0, 1.0, progress.clamp(0.0, 1.0));
    final start = bridgeOverviewShot;
    final end = monitorLockShot;
    return Shot(
      start.eye * (1.0 - u) + end.eye * u,
      start.target * (1.0 - u) + end.target * u,
      fovDegrees: _lerp(start.fovDegrees, end.fovDegrees, u),
      drift: 0.0,
    );
  }

  /// Smooth orbital descent from the spaceship monitor back to Songdo's evening sky.
  static Shot computeExitShot(double progress, Shot nextShot) {
    final p = progress.clamp(0.0, 1.0);
    final start = monitorLockShot;
    final portalEye = origin + vm.Vector3(0.8, 3.0, 14.5);
    final portalTarget = origin + vm.Vector3(0.0, 2.2, -6.0);

    if (p <= 0.34) {
      final u = smoothstep(0.0, 1.0, p / 0.34);
      return Shot(
        start.eye * (1.0 - u) + portalEye * u,
        start.target * (1.0 - u) + portalTarget * u,
        fovDegrees: _lerp(start.fovDegrees, 50.0, u),
        drift: 0.0,
      );
    }

    final v = smoothstep(0.0, 1.0, (p - 0.34) / 0.66);
    final arcEye = vm.Vector3(
      _lerp(portalEye.x, nextShot.eye.x, v) - math.sin(v * math.pi) * 14.0,
      _lerp(portalEye.y, nextShot.eye.y, v),
      _lerp(portalEye.z, nextShot.eye.z, v) + math.sin(v * math.pi) * 18.0,
    );
    final target = portalTarget * (1.0 - v) + nextShot.target * v;
    final fov = _lerp(50.0, nextShot.fovDegrees, v);
    return Shot(arcEye, target, fovDegrees: fov, drift: 0.0);
  }

  final UnlitMaterial _monitorMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final PhysicallyBasedMaterial _earthMaterial = WorldShapes.pbr(
    const Color(0xFF1D4ED8),
    metallic: 0.04,
    roughness: 0.68,
  );

  final List<PhysicallyBasedMaterial> _pulseLedMats =
      <PhysicallyBasedMaterial>[];

  late final Node _root;
  late final Node _earthNode;
  late final Node _moonNode;
  late final DashInstance captainDash;
  late final DashInstance pilotDash;
  bool _texturesBaked = false;

  void _build(Scene scene, CityPbrAssets pbr) {
    _root = Node(name: 'orbital_space_station')..position = origin;
    scene.add(_root);

    // 1. Orbital Starfield Sphere (220 stars surrounding the spaceship).
    _root.add(_buildOrbitalStars());

    // 2. Planet Earth below forward viewport + translucent cyan atmosphere rim.
    _earthNode = WorldShapes.meshNode(
      name: 'orbital_planet_earth',
      geometry: SphereGeometry(radius: 22.0, segments: 32, rings: 24),
      material: _earthMaterial,
      position: vm.Vector3(0.0, -24.0, -48.0),
      shadowMode: ShadowCastingMode.off,
    );
    _root.add(_earthNode);

    final atmoMat = UnlitMaterial()
      ..baseColorFactor = vm.Vector4(0.18, 0.58, 1.0, 0.16);
    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_earth_atmosphere',
        geometry: SphereGeometry(radius: 22.9, segments: 28, rings: 20),
        material: atmoMat,
        position: vm.Vector3(0.0, -24.0, -48.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 3. Distant Moon.
    final moonMat = WorldShapes.pbr(
      const Color(0xFFCBD5E1),
      metallic: 0.02,
      roughness: 0.88,
    );
    _moonNode = WorldShapes.meshNode(
      name: 'orbital_moon',
      geometry: SphereGeometry(radius: 2.8, segments: 18, rings: 14),
      material: moonMat,
      position: vm.Vector3(24.0, 10.0, -44.0),
      shadowMode: ShadowCastingMode.off,
    );
    _root.add(_moonNode);

    // 4. Spaceship Command Bridge Hull.
    final deckDark = WorldShapes.pbr(
      const Color(0xFF0E1628),
      metallic: 0.72,
      roughness: 0.34,
    );
    final hullSlate = WorldShapes.pbr(
      const Color(0xFF1A253C),
      metallic: 0.68,
      roughness: 0.36,
    );
    final consoleSlate = WorldShapes.pbr(
      const Color(0xFF141D31),
      metallic: 0.74,
      roughness: 0.30,
    );
    final cyanGlow = WorldShapes.glow(DeckPalette.cyan, strength: 2.4);
    final indigoGlow = WorldShapes.glow(DeckPalette.indigo, strength: 2.0);
    final emeraldGlow = WorldShapes.glow(DeckPalette.emerald, strength: 2.2);
    _pulseLedMats.addAll([cyanGlow, indigoGlow, emeraldGlow]);

    // Floor & LED walkway strips.
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_floor',
        geometry: CuboidGeometry(vm.Vector3(13.8, 0.24, 12.2)),
        material: deckDark,
        position: vm.Vector3(0.0, -0.12, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final x in [-1.65, 1.65]) {
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_walkway_led_$x',
          geometry: CuboidGeometry(vm.Vector3(0.10, 0.03, 9.8)),
          material: cyanGlow,
          position: vm.Vector3(x, 0.015, 0.4),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Ribbed ceiling arches & overhead canopy.
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_ceiling',
        geometry: CuboidGeometry(vm.Vector3(13.8, 0.26, 12.2)),
        material: hullSlate,
        position: vm.Vector3(0.0, 5.38, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final z in [-4.5, -1.5, 1.5, 4.5]) {
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_arch_beam_$z',
          geometry: CuboidGeometry(vm.Vector3(13.4, 0.24, 0.38)),
          material: hullSlate,
          position: vm.Vector3(0.0, 5.14, z),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_arch_led_$z',
          geometry: CuboidGeometry(vm.Vector3(9.4, 0.06, 0.12)),
          material: indigoGlow,
          position: vm.Vector3(0.0, 5.0, z),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Side structural bulkheads.
    for (final side in [-1.0, 1.0]) {
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_side_wall_$side',
          geometry: CuboidGeometry(vm.Vector3(0.32, 5.4, 12.0)),
          material: hullSlate,
          position: vm.Vector3(side * 6.8, 2.7, 0.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_side_strip_$side',
          geometry: CuboidGeometry(vm.Vector3(0.08, 0.10, 10.6)),
          material: cyanGlow,
          position: vm.Vector3(side * 6.6, 1.85, 0.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Forward lower bulkhead sill (leaves panoramic viewport open above y=1.35).
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_forward_sill',
        geometry: CuboidGeometry(vm.Vector3(13.6, 1.35, 0.42)),
        material: hullSlate,
        position: vm.Vector3(0.0, 0.675, -5.85),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_forward_sill_led',
        geometry: CuboidGeometry(vm.Vector3(12.8, 0.06, 0.10)),
        material: cyanGlow,
        position: vm.Vector3(0.0, 1.36, -5.66),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 5. Central Command Console & 16:9 Main `adk web` Monitor.
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_command_pedestal',
        geometry: CuboidGeometry(vm.Vector3(4.2, 1.15, 1.25)),
        material: consoleSlate,
        position: vm.Vector3(0.0, 0.575, -2.65),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_monitor_bezel',
        geometry: CuboidGeometry(vm.Vector3(screenW + 0.18, screenH + 0.16, 0.12)),
        material: hullSlate,
        position: vm.Vector3(0.0, 2.42, -2.62),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_adk_web_screen',
        geometry: FlutterPhoneAppDisplay.buildScreenQuad(screenW, screenH),
        material: _monitorMaterial,
        position: vm.Vector3(0.0, 2.42, -2.55),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Flanking holographic telemetry wings.
    for (final side in [-1.0, 1.0]) {
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_holo_wing_$side',
          geometry: CuboidGeometry(vm.Vector3(1.55, 0.92, 0.06)),
          material: side < 0 ? cyanGlow : emeraldGlow,
          position: vm.Vector3(side * 3.15, 2.15, -2.15),
          rotY: -side * 0.34,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_side_console_$side',
          geometry: CuboidGeometry(vm.Vector3(1.45, 0.96, 0.85)),
          material: consoleSlate,
          position: vm.Vector3(side * 3.2, 0.48, -1.75),
          rotY: -side * 0.28,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // 6. Crew Dash Mascots inside the bridge.
    captainDash = DashMascot.create(
      name: 'space_captain_dash',
      position: vm.Vector3(-2.15, 0.0, -1.35),
      rotY: 0.42,
      scale: 0.88,
      scarfColor: DeckPalette.cyan,
    );
    pilotDash = DashMascot.create(
      name: 'space_pilot_dash',
      position: vm.Vector3(2.25, 0.0, -1.15),
      rotY: -0.44,
      scale: 0.84,
      scarfColor: DeckPalette.emerald,
    );
    _root.add(captainDash.root);
    _root.add(pilotDash.root);
  }

  Node _buildOrbitalStars() {
    final starMat = UnlitMaterial()..baseColorFactor = vm.Vector4(2.8, 3.0, 3.4, 1.0);
    final mesh = InstancedMesh(
      geometry: SphereGeometry(radius: 0.24, segments: 5, rings: 4),
      material: starMat,
      cullInstances: false,
      sortTransparentInstances: false,
    );
    final rng = math.Random(20261203);
    for (var i = 0; i < 220; i++) {
      final theta = rng.nextDouble() * math.pi * 2.0;
      final phi = (rng.nextDouble() - 0.5) * math.pi * 0.85;
      final r = 48.0 + rng.nextDouble() * 44.0;
      final pos = vm.Vector3(
        math.cos(theta) * math.cos(phi) * r,
        math.sin(phi) * r,
        math.sin(theta) * math.cos(phi) * r,
      );
      final sc = 0.45 + rng.nextDouble() * 0.95;
      mesh.addInstance(trs(pos, scale: vm.Vector3.all(sc)));
    }
    return Node(name: 'orbital_starfield')
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(mesh));
  }

  /// Advances Planet Earth rotation, telemetry pulse, and Dash crew animation.
  void update(double dt, {required double time}) {
    _earthNode.rotation = vm.Quaternion.euler(time * 0.035, 0.14, 0.08);
    _moonNode.rotation = vm.Quaternion.euler(time * 0.05, 0.0, 0.0);
    for (var i = 0; i < _pulseLedMats.length; i++) {
      _pulseLedMats[i].emissiveStrength =
          1.7 + 0.8 * math.sin(time * 2.2 + i * 1.1);
    }
    captainDash.animate(
      time,
      dt: dt,
      phase: 0.3,
      flapSpeed: 4.8,
      flapAmp: 0.28,
      bobAmp: 0.05,
    );
    pilotDash.animate(
      time,
      dt: dt,
      phase: 1.7,
      flapSpeed: 5.2,
      flapAmp: 0.30,
      bobAmp: 0.05,
    );
  }

  /// Bakes the procedural Planet Earth texture and the 16:9 `adk web` preview texture.
  Future<void> initTextures() async {
    if (_texturesBaked) return;
    _texturesBaked = true;
    try {
      await Future.wait<void>([
        _bakeEarthTexture(),
        _bakeMonitorTexture(),
      ]);
    } catch (_) {
      // Safe no-op in headless unit test environments without GPU texture support.
    }
  }

  Future<void> _bakeEarthTexture() async {
    const w = 512;
    const h = 256;
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder, const Rect.fromLTWH(0, 0, w * 1.0, h * 1.0));

    c.drawRect(
      const Rect.fromLTWH(0, 0, w * 1.0, h * 1.0),
      Paint()..color = const Color(0xFF0A2E6E),
    );

    final landPaint = Paint()..color = const Color(0xFF1E6B52);
    final landLight = Paint()..color = const Color(0xFF2D8A68);
    c.drawOval(const Rect.fromLTWH(56, 48, 128, 72), landPaint);
    c.drawOval(const Rect.fromLTWH(92, 68, 76, 44), landLight);
    c.drawOval(const Rect.fromLTWH(232, 38, 152, 92), landPaint);
    c.drawOval(const Rect.fromLTWH(256, 60, 108, 56), landLight);
    c.drawOval(const Rect.fromLTWH(348, 138, 92, 54), landPaint);
    c.drawOval(const Rect.fromLTWH(132, 136, 68, 76), landPaint);

    // Translucent swirling cloud bands.
    final cloudPaint = Paint()..color = const Color(0x55E2E8F0);
    for (var i = 0; i < 8; i++) {
      final y = 26.0 + i * 28.0;
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH((i * 59.0) % 360.0, y, 168.0, 16.0),
          const Radius.circular(8),
        ),
        cloudPaint,
      );
    }

    // Golden city lights cluster (including Korea/East Asia).
    final cityPaint = Paint()..color = const Color(0xFFFDE047);
    const citySpots = <Offset>[
      Offset(338, 86),
      Offset(344, 88),
      Offset(325, 92),
      Offset(286, 72),
      Offset(110, 84),
      Offset(122, 90),
      Offset(162, 166),
    ];
    for (final spot in citySpots) {
      c.drawCircle(spot, 2.2, cityPaint);
    }

    final pic = recorder.endRecording();
    final img = await pic.toImage(w, h);
    pic.dispose();
    try {
      final tex = await Texture2D.fromImage(
        img,
        opaque: true,
        sampling: const TextureSampling(
          mipmaps: false,
          addressMode: gpu.SamplerAddressMode.clampToEdge,
        ),
      );
      _earthMaterial.baseColorTexture = tex;
    } finally {
      img.dispose();
    }
  }

  Future<void> _bakeMonitorTexture() async {
    const w = 1024;
    const h = 576;
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder, const Rect.fromLTWH(0, 0, w * 1.0, h * 1.0));

    c.drawRect(
      const Rect.fromLTWH(0, 0, w * 1.0, h * 1.0),
      Paint()..color = const Color(0xFF090F1E),
    );
    // Top bar
    c.drawRect(
      const Rect.fromLTWH(0, 0, w * 1.0, 56),
      Paint()..color = const Color(0xFF111B33),
    );
    _paintText(
      c,
      'adk web  |  http://127.0.0.1:8000/dev-ui',
      const Offset(24, 16),
      20,
      const Color(0xFF38BDF8),
      weight: FontWeight.w700,
    );
    _paintText(
      c,
      'app: my_agent',
      const Offset(830, 18),
      18,
      const Color(0xFF34D399),
      weight: FontWeight.w700,
    );

    // Left inspector pane
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 74, 390, 480),
        const Radius.circular(14),
      ),
      Paint()..color = const Color(0xFF111827),
    );
    _paintText(
      c,
      'Events   Trace   State',
      const Offset(42, 94),
      18,
      const Color(0xFFE2E8F0),
      weight: FontWeight.w700,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(38, 134, 354, 62),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFF1E293B),
    );
    _paintText(
      c,
      'invocation -> agent_run (142ms)',
      const Offset(52, 154),
      16,
      const Color(0xFF7DD3FC),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(38, 210, 354, 62),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFF1E293B),
    );
    _paintText(
      c,
      'FunctionTool: get_session_info',
      const Offset(52, 230),
      16,
      const Color(0xFF34D399),
    );

    // Right chat pane
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(430, 74, 574, 480),
        const Radius.circular(14),
      ),
      Paint()..color = const Color(0xFF0F172A),
    );
    _paintText(
      c,
      'User: DevFest 인천 세션 3 요약해줘',
      const Offset(454, 100),
      18,
      const Color(0xFFF8FAFC),
      weight: FontWeight.w700,
    );
    _paintText(
      c,
      'adk web /dev-ui 실시간 스트리밍 응답 연결 준비 완료',
      const Offset(454, 148),
      16,
      const Color(0xFF94A3B8),
    );

    final pic = recorder.endRecording();
    final img = await pic.toImage(w, h);
    pic.dispose();
    try {
      final tex = await Texture2D.fromImage(
        img,
        opaque: true,
        sampling: const TextureSampling(
          mipmaps: false,
          addressMode: gpu.SamplerAddressMode.clampToEdge,
        ),
      );
      _monitorMaterial.baseColorTexture = tex;
    } finally {
      img.dispose();
    }
  }

  static void _paintText(
    Canvas canvas,
    String text,
    Offset offset,
    double size,
    Color color, {
    FontWeight weight = FontWeight.w500,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}
