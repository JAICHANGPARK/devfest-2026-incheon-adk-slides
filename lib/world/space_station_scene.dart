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

/// Cel-shaded ink outline & rim-halo material paired with negative-scale
/// inverted-hull meshes (`scale: vm.Vector3.all(-1.0)`).
class _ToonOutlineMaterial extends UnlitMaterial {
  _ToonOutlineMaterial(Color color) {
    displayReferred = true;
    baseColorFactor = vm.Vector4(color.r, color.g, color.b, 1.0);
  }
}

/// Orbital flight phase for the Cartoon Dash Rocket Ship.
enum SpaceFlightMode { hidden, ascending, orbitDocked, descending }

/// High-orbit 3D Spaceship Command Bridge floating above a stylized **Cartoon /
/// Cel-Shaded** Planet Earth, Moon, Ringed Planet, nebula ribbons, 4-point
/// comic star sparkles, and shooting stars at `origin = (0, 520, -40)`.
class SpaceStationScene {
  SpaceStationScene(Scene scene, CityPbrAssets pbr) {
    _build(scene, pbr);
  }

  /// World-space origin of the orbital command bridge high above Songdo.
  static final vm.Vector3 origin = vm.Vector3(0.0, 520.0, -40.0);

  /// World-space launch pad altitude above Songdo where Dash's rocket blasts off.
  static final vm.Vector3 rocketLaunchStart = vm.Vector3(8.0, 18.0, -14.0);

  /// Orbital parking spot outside the Command Bridge panoramic window.
  static final vm.Vector3 rocketOrbitPark = origin + vm.Vector3(-6.2, 3.0, -13.5);

  static const double screenW = 3.20;
  static const double screenH = 1.80; // 16:9 wide orbital monitor
  static const double fov0 = 32.0;

  /// World-space center of the 16:9 `adk web` command monitor.
  static final vm.Vector3 screenMid = origin + vm.Vector3(0.0, 2.42, -2.55);

  /// Unit normal pointing outward (`+Z`) toward the bridge crew & camera.
  static final vm.Vector3 screenFacing = vm.Vector3(0.0, 0.0, 1.0);

  /// Interior overview shot framing the bridge, `adk web` monitor, Dash crew,
  /// and Cartoon Earth + Moon through the panoramic forward viewport.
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

  /// Computes the Dash Rocket Ship's world-space position, rotation, and thruster
  /// intensity along the ascent (`!descending`) or re-entry (`descending`) arc.
  static ({vm.Vector3 position, vm.Quaternion rotation, double thrust})
  computeRocketPose(double progress, {bool descending = false}) {
    final p = progress.clamp(0.0, 1.0);
    if (descending) {
      final descentStart = origin + vm.Vector3(-2.4, 1.8, 6.5);
      final descentMid = vm.Vector3(-10.0, 240.0, 32.0);
      final songdoApproach = vm.Vector3(-4.0, 32.0, 16.0);
      final descentFinish = vm.Vector3(-26.0, 24.0, -18.0);

      vm.Vector3 pos;
      double rotX;
      double rotY;
      double rotZ;
      double thrust;

      if (p <= 0.24) {
        final u = smoothstep(0.0, 1.0, p / 0.24);
        pos = vm.Vector3(
          _lerp(rocketOrbitPark.x, descentStart.x, u),
          _lerp(rocketOrbitPark.y, descentStart.y, u),
          _lerp(rocketOrbitPark.z, descentStart.z, u),
        );
        rotX = _lerp(0.20, 1.05, u);
        rotY = _lerp(0.55, -0.35, u);
        rotZ = _lerp(-0.18, 0.12, u);
        thrust = _lerp(0.35, 0.72, u);
      } else if (p <= 0.78) {
        final v = smoothstep(0.0, 1.0, (p - 0.24) / 0.54);
        final omt = 1.0 - v;
        pos = descentStart * (omt * omt) +
            descentMid * (2.0 * omt * v) +
            songdoApproach * (v * v);
        rotX = _lerp(1.15, 0.75, v);
        rotY = _lerp(-0.35, -0.45, v);
        rotZ = _lerp(0.12, 0.08, v);
        thrust = _lerp(0.72, 0.55, v);
      } else {
        final w = smoothstep(0.0, 1.0, (p - 0.78) / 0.22);
        pos = vm.Vector3(
          _lerp(songdoApproach.x, descentFinish.x, w),
          _lerp(songdoApproach.y, descentFinish.y, w),
          _lerp(songdoApproach.z, descentFinish.z, w),
        );
        rotX = _lerp(0.75, 0.25, w);
        rotY = _lerp(-0.45, -0.75, w);
        rotZ = _lerp(0.08, 0.14, w);
        thrust = _lerp(0.55, 0.30, w);
      }

      return (
        position: pos,
        rotation: vm.Quaternion.euler(rotY, rotX, rotZ),
        thrust: thrust,
      );
    }

    final midArc = vm.Vector3(18.0, 265.0, -24.0);
    final approachPt = origin + vm.Vector3(3.2, 2.2, 6.5);

    vm.Vector3 pos;
    double rotX;
    double rotY;
    double rotZ;
    double thrust;

    if (p <= 0.74) {
      final u = smoothstep(0.0, 1.0, p / 0.74);
      final omt = 1.0 - u;
      pos = rocketLaunchStart * (omt * omt) +
          midArc * (2.0 * omt * u) +
          approachPt * (u * u);
      rotX = -0.18;
      rotY = 0.42 + u * 0.25;
      rotZ = -0.14;
      thrust = 1.0;
    } else {
      final v = smoothstep(0.0, 1.0, (p - 0.74) / 0.26);
      pos = vm.Vector3(
        _lerp(approachPt.x, rocketOrbitPark.x, v),
        _lerp(approachPt.y, rocketOrbitPark.y, v),
        _lerp(approachPt.z, rocketOrbitPark.z, v),
      );
      rotX = _lerp(-0.18, 0.20, v);
      rotY = _lerp(0.67, 0.55, v);
      rotZ = _lerp(-0.14, -0.18, v);
      thrust = _lerp(1.0, 0.26, v);
    }

    return (
      position: pos,
      rotation: vm.Quaternion.euler(rotY, rotX, rotZ),
      thrust: thrust,
    );
  }

  /// Smooth 4-stage rocket-chase orbital launch from Songdo (`fromShot`) up
  /// alongside the Dash Rocket Ship and into the spaceship command bridge (`bridgeOverviewShot`).
  static Shot computeEntryShot(double progress, Shot fromShot) {
    final p = progress.clamp(0.0, 1.0);
    final portalEye = origin + vm.Vector3(0.8, 3.0, 15.5);
    final portalTarget = origin + vm.Vector3(0.0, 2.2, -6.0);
    final endShot = bridgeOverviewShot;

    Shot chaseShotAt(double prog) {
      final r = computeRocketPose(prog).position;
      final t = ((prog - 0.18) / 0.54).clamp(0.0, 1.0);
      final offset = vm.Vector3(
        _lerp(7.8, 6.2, t),
        _lerp(1.0, 1.8, t),
        _lerp(11.6, 9.8, t),
      );
      final fov = prog < 0.45
          ? _lerp(48.0, 55.0, ((prog - 0.18) / 0.27).clamp(0.0, 1.0))
          : _lerp(55.0, 49.0, ((prog - 0.45) / 0.27).clamp(0.0, 1.0));
      return Shot(
        r + offset,
        r + vm.Vector3(0.0, _lerp(0.5, 0.4, t), 0.0),
        fovDegrees: fov,
        drift: 0.0,
      );
    }

    if (p <= 0.18) {
      final u = smoothstep(0.0, 1.0, p / 0.18);
      final targetChase = chaseShotAt(0.18);
      return Shot(
        vm.Vector3(
          _lerp(fromShot.eye.x, targetChase.eye.x, u),
          _lerp(fromShot.eye.y, targetChase.eye.y, u),
          _lerp(fromShot.eye.z, targetChase.eye.z, u),
        ),
        vm.Vector3(
          _lerp(fromShot.target.x, targetChase.target.x, u),
          _lerp(fromShot.target.y, targetChase.target.y, u),
          _lerp(fromShot.target.z, targetChase.target.z, u),
        ),
        fovDegrees: _lerp(fromShot.fovDegrees, 48.0, u),
        drift: 0.0,
      );
    }

    if (p <= 0.72) {
      return chaseShotAt(p);
    }

    if (p <= 0.88) {
      final v = smoothstep(0.0, 1.0, (p - 0.72) / 0.16);
      final startChase = chaseShotAt(0.72);
      return Shot(
        vm.Vector3(
          _lerp(startChase.eye.x, portalEye.x, v),
          _lerp(startChase.eye.y, portalEye.y, v),
          _lerp(startChase.eye.z, portalEye.z, v),
        ),
        vm.Vector3(
          _lerp(startChase.target.x, portalTarget.x, v),
          _lerp(startChase.target.y, portalTarget.y, v),
          _lerp(startChase.target.z, portalTarget.z, v),
        ),
        fovDegrees: _lerp(startChase.fovDegrees, 48.0, v),
        drift: 0.0,
      );
    }

    final w = smoothstep(0.0, 1.0, (p - 0.88) / 0.12);
    return Shot(
      vm.Vector3(
        _lerp(portalEye.x, endShot.eye.x, w),
        _lerp(portalEye.y, endShot.eye.y, w),
        _lerp(portalEye.z, endShot.eye.z, w),
      ),
      vm.Vector3(
        _lerp(portalTarget.x, endShot.target.x, w),
        _lerp(portalTarget.y, endShot.target.y, w),
        _lerp(portalTarget.z, endShot.target.z, w),
      ),
      fovDegrees: _lerp(48.0, endShot.fovDegrees, w),
      drift: 0.0,
    );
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

  /// Smooth orbital descent synchronized with the Dash Spaceship's nose-forward
  /// atmospheric re-entry glide back down to Songdo's evening sky.
  static Shot computeExitShot(double progress, Shot nextShot) {
    final p = progress.clamp(0.0, 1.0);
    final start = monitorLockShot;
    final portalEye = origin + vm.Vector3(0.8, 3.0, 15.5);
    final portalTarget = origin + vm.Vector3(-0.8, 2.0, -2.0);

    Shot reEntryChaseAt(double prog) {
      final r = computeRocketPose(prog, descending: true).position;
      final u = ((prog - 0.24) / 0.54).clamp(0.0, 1.0);
      final offset = vm.Vector3(
        _lerp(6.8, 7.6, u),
        _lerp(3.2, 4.0, u),
        _lerp(11.0, 12.2, u),
      );
      final fov = prog < 0.50
          ? _lerp(50.0, 54.0, ((prog - 0.24) / 0.26).clamp(0.0, 1.0))
          : _lerp(54.0, 48.0, ((prog - 0.50) / 0.28).clamp(0.0, 1.0));
      return Shot(
        r + offset,
        r + vm.Vector3(0.0, -0.4, 0.0),
        fovDegrees: fov,
        drift: 0.0,
      );
    }

    if (p <= 0.24) {
      final u = smoothstep(0.0, 1.0, p / 0.24);
      final endStart = reEntryChaseAt(0.24);
      final midEye = portalEye * 0.55 + endStart.eye * 0.45;
      final midTarget = portalTarget * 0.55 + endStart.target * 0.45;
      return Shot(
        start.eye * (1.0 - u) + midEye * u,
        start.target * (1.0 - u) + midTarget * u,
        fovDegrees: _lerp(start.fovDegrees, 50.0, u),
        drift: 0.0,
      );
    }

    if (p <= 0.78) {
      return reEntryChaseAt(p);
    }

    final w = smoothstep(0.0, 1.0, (p - 0.78) / 0.22);
    final chaseEnd = reEntryChaseAt(0.78);
    return Shot(
      chaseEnd.eye * (1.0 - w) + nextShot.eye * w,
      chaseEnd.target * (1.0 - w) + nextShot.target * w,
      fovDegrees: _lerp(chaseEnd.fovDegrees, nextShot.fovDegrees, w),
      drift: 0.0,
    );
  }

  static const Color _comicInk = Color(0xFF090D1C);

  final UnlitMaterial _monitorMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final UnlitMaterial _earthMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final UnlitMaterial _earthCloudsMaterial = UnlitMaterial()
    ..alphaMode = AlphaMode.blend
    ..baseColorFactor = vm.Vector4(1, 1, 1, 0.94);

  final UnlitMaterial _moonMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final UnlitMaterial _ringPlanetMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final UnlitMaterial _rocketHullMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final List<PhysicallyBasedMaterial> _pulseLedMats =
      <PhysicallyBasedMaterial>[];
  final List<Node> _sparkleStars = <Node>[];
  final List<Node> _shootingStars = <Node>[];
  final List<Node> _rocketExhaustPuffs = <Node>[];

  late final Node _root;
  late final Node _rocketRoot;
  late final Node _rocketFlameNode;
  late final Node _earthNode;
  late final Node _earthCloudsNode;
  late final Node _moonNode;
  late final Node _ringedPlanetNode;
  late final DashInstance captainDash;
  late final DashInstance pilotDash;
  late final DashInstance rocketDash;
  bool _texturesBaked = false;

  void _build(Scene scene, CityPbrAssets pbr) {
    _root = Node(name: 'orbital_space_station')..position = origin;
    scene.add(_root);
    _buildDashRocket(scene);

    final inkMat = _ToonOutlineMaterial(_comicInk);
    final atmoCyanHalo = _ToonOutlineMaterial(const Color(0xFF38BDF8));

    // 1. Comic Starfield, 4-point Sparkles, Nebula Ribbons & Shooting Stars.
    _root.add(_buildOrbitalStars());
    _buildComicSparklesAndNebula();
    _buildShootingStars();

    // 2. Cartoon Cel-Shaded Planet Earth (4 layered spheres).
    final earthCenter = vm.Vector3(0.0, -24.0, -48.0);
    _earthNode = WorldShapes.meshNode(
      name: 'orbital_cartoon_earth',
      geometry: SphereGeometry(radius: 22.0, segments: 36, rings: 26),
      material: _earthMaterial,
      position: earthCenter,
      shadowMode: ShadowCastingMode.off,
    );
    _root.add(_earthNode);

    _earthCloudsNode = WorldShapes.meshNode(
      name: 'orbital_cartoon_earth_clouds',
      geometry: SphereGeometry(radius: 22.55, segments: 36, rings: 26),
      material: _earthCloudsMaterial,
      position: earthCenter,
      shadowMode: ShadowCastingMode.off,
    );
    _root.add(_earthCloudsNode);

    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_cartoon_earth_halo',
        geometry: SphereGeometry(radius: 23.15, segments: 32, rings: 22),
        material: atmoCyanHalo,
        position: earthCenter,
        scale: vm.Vector3.all(-1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_cartoon_earth_ink',
        geometry: SphereGeometry(radius: 23.65, segments: 32, rings: 22),
        material: inkMat,
        position: earthCenter,
        scale: vm.Vector3.all(-1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 3. Cartoon Cel-Shaded Moon + Black Ink Outline.
    final moonCenter = vm.Vector3(22.0, 9.5, -42.0);
    _moonNode = WorldShapes.meshNode(
      name: 'orbital_cartoon_moon',
      geometry: SphereGeometry(radius: 3.1, segments: 24, rings: 18),
      material: _moonMaterial,
      position: moonCenter,
      shadowMode: ShadowCastingMode.off,
    );
    _root.add(_moonNode);
    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_cartoon_moon_ink',
        geometry: SphereGeometry(radius: 3.28, segments: 24, rings: 18),
        material: inkMat,
        position: moonCenter,
        scale: vm.Vector3.all(-1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 4. Stylized Cartoon Ringed Planet on the opposite side of the viewport.
    final planetCenter = vm.Vector3(-27.0, 12.5, -52.0);
    _ringedPlanetNode = WorldShapes.meshNode(
      name: 'orbital_cartoon_ringed_planet',
      geometry: SphereGeometry(radius: 3.6, segments: 24, rings: 18),
      material: _ringPlanetMaterial,
      position: planetCenter,
      shadowMode: ShadowCastingMode.off,
    );
    _root.add(_ringedPlanetNode);
    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_cartoon_ringed_planet_ink',
        geometry: SphereGeometry(radius: 3.82, segments: 24, rings: 18),
        material: inkMat,
        position: planetCenter,
        scale: vm.Vector3.all(-1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    final ringColorMat = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.133, 0.827, 0.933, 1.0);
    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_cartoon_planet_ring',
        geometry: TorusGeometry(radius: 5.5, tubeRadius: 0.34, radialSegments: 36),
        material: ringColorMat,
        position: planetCenter,
        rotX: 0.36,
        rotZ: -0.28,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_cartoon_planet_ring_ink',
        geometry: TorusGeometry(radius: 5.5, tubeRadius: 0.44, radialSegments: 36),
        material: inkMat,
        position: planetCenter,
        rotX: 0.36,
        rotZ: -0.28,
        scale: vm.Vector3.all(-1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 5. Spaceship Command Bridge Hull (Cohesive Pop-Art Comic Trim).
    final deckDark = WorldShapes.pbr(
      const Color(0xFF10192E),
      metallic: 0.60,
      roughness: 0.38,
    );
    final hullSlate = WorldShapes.pbr(
      const Color(0xFF1C2944),
      metallic: 0.56,
      roughness: 0.38,
    );
    final consoleSlate = WorldShapes.pbr(
      const Color(0xFF162138),
      metallic: 0.64,
      roughness: 0.32,
    );
    final cyanGlow = WorldShapes.glow(DeckPalette.cyan, strength: 2.4);
    final indigoGlow = WorldShapes.glow(DeckPalette.indigo, strength: 2.0);
    final emeraldGlow = WorldShapes.glow(DeckPalette.emerald, strength: 2.2);
    final popYellow = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.992, 0.878, 0.278, 1.0);
    final popCoral = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.984, 0.443, 0.522, 1.0);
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

    // Forward lower bulkhead sill + pop-art comic stripe trim.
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
        geometry: CuboidGeometry(vm.Vector3(12.8, 0.08, 0.10)),
        material: popYellow,
        position: vm.Vector3(0.0, 1.36, -5.66),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_forward_sill_coral',
        geometry: CuboidGeometry(vm.Vector3(12.4, 0.05, 0.08)),
        material: popCoral,
        position: vm.Vector3(0.0, 1.18, -5.62),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 6. Central Command Console & 16:9 Main `adk web` Monitor with Comic Ink Frame.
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
        name: 'bridge_monitor_ink_outline',
        geometry: CuboidGeometry(vm.Vector3(screenW + 0.28, screenH + 0.26, 0.14)),
        material: inkMat,
        position: vm.Vector3(0.0, 2.42, -2.63),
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

    // Flanking holographic telemetry wings with comic ink frames.
    for (final side in [-1.0, 1.0]) {
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_holo_wing_ink_$side',
          geometry: CuboidGeometry(vm.Vector3(1.65, 1.02, 0.07)),
          material: inkMat,
          position: vm.Vector3(side * 3.15, 2.15, -2.16),
          rotY: -side * 0.34,
          shadowMode: ShadowCastingMode.off,
        ),
      );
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
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_side_console_trim_$side',
          geometry: CuboidGeometry(vm.Vector3(1.48, 0.08, 0.88)),
          material: side < 0 ? popYellow : popCoral,
          position: vm.Vector3(side * 3.2, 0.96, -1.75),
          rotY: -side * 0.28,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      final btnColors = <Material>[popYellow, popCoral, cyanGlow, emeraldGlow];
      for (var b = 0; b < 4; b++) {
        _root.add(
          WorldShapes.meshNode(
            name: 'bridge_console_btn_${side}_$b',
            geometry: CuboidGeometry(vm.Vector3(0.22, 0.05, 0.16)),
            material: btnColors[b],
            position: vm.Vector3(
              side * 3.2 + (b - 1.5) * 0.30,
              1.02,
              -1.72,
            ),
            rotY: -side * 0.28,
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
    }

    // 7. Crew Dash Mascots inside the bridge.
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

  void _buildDashRocket(Scene scene) {
    _rocketRoot = Node(name: 'dash_rocket_ship')
      ..position = rocketLaunchStart
      ..visible = false;
    scene.add(_rocketRoot);

    final inkMat = _ToonOutlineMaterial(_comicInk);
    final coralRed = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.984, 0.443, 0.522, 1.0);
    final cyanAccent = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.220, 0.741, 0.973, 1.0);
    final popYellow = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.992, 0.878, 0.278, 1.0);
    final amberFlame = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.996, 0.745, 0.212, 1.0);
    final creamCore = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(1.0, 0.985, 0.91, 1.0);
    final canopyGlass = UnlitMaterial()
      ..alphaMode = AlphaMode.blend
      ..baseColorFactor = vm.Vector4(0.55, 0.92, 1.0, 0.26);
    final glintWhite = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0);
    final nozzleDark = WorldShapes.pbr(
      const Color(0xFF1E293B),
      metallic: 0.45,
      roughness: 0.42,
    );

    // 1. Curvy Retro-Anime Fuselage + Inverted-Hull Comic Ink Outline (negative X only).
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_fuselage',
        geometry: SphereGeometry(radius: 1.0, segments: 28, rings: 20),
        material: _rocketHullMaterial,
        scale: vm.Vector3(1.06, 2.35, 1.06),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_fuselage_ink',
        geometry: SphereGeometry(radius: 1.0, segments: 24, rings: 16),
        material: inkMat,
        scale: vm.Vector3(-1.12, 2.41, 1.12),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 2. Nose Antenna Spire + Pop-Yellow Beacon Orb.
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_nose_antenna',
        geometry: CylinderGeometry(
          bottomRadius: 0.14,
          topRadius: 0.03,
          height: 0.65,
          radialSegments: 14,
        ),
        material: coralRed,
        position: vm.Vector3(0.0, 2.45, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_nose_tip',
        geometry: SphereGeometry(radius: 0.15, segments: 12, rings: 10),
        material: popYellow,
        position: vm.Vector3(0.0, 2.82, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_nose_tip_ink',
        geometry: SphereGeometry(radius: 0.19, segments: 12, rings: 10),
        material: inkMat,
        position: vm.Vector3(0.0, 2.82, 0.0),
        scale: vm.Vector3(-1.0, 1.0, 1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 3. 3 Swept Webtoon Tail Fins (WedgeGeometry) + Wingtip Booster Pods (CapsuleGeometry).
    for (var i = 0; i < 3; i++) {
      final angle = i * (2.0 * math.pi / 3.0) + math.pi / 6.0;
      final finArm = Node(name: 'rocket_fin_arm_$i')
        ..rotation = vm.Quaternion.euler(angle, 0.0, 0.0);
      finArm.add(
        WorldShapes.meshNode(
          name: 'rocket_fin_$i',
          geometry: WedgeGeometry(vm.Vector3(0.16, 1.45, 1.10)),
          material: i == 0 ? cyanAccent : coralRed,
          position: vm.Vector3(0.0, -1.35, 1.12),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      finArm.add(
        WorldShapes.meshNode(
          name: 'rocket_fin_ink_$i',
          geometry: WedgeGeometry(vm.Vector3(0.24, 1.54, 1.18)),
          material: inkMat,
          position: vm.Vector3(0.0, -1.35, 1.12),
          scale: vm.Vector3(-1.0, 1.0, 1.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      finArm.add(
        WorldShapes.meshNode(
          name: 'rocket_wingtip_pod_$i',
          geometry: CapsuleGeometry(
            radius: 0.16,
            height: 0.72,
            radialSegments: 14,
            capRings: 6,
          ),
          material: popYellow,
          position: vm.Vector3(0.0, -1.65, 1.66),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      finArm.add(
        WorldShapes.meshNode(
          name: 'rocket_wingtip_pod_ink_$i',
          geometry: CapsuleGeometry(
            radius: 0.16,
            height: 0.72,
            radialSegments: 12,
            capRings: 5,
          ),
          material: inkMat,
          position: vm.Vector3(0.0, -1.65, 1.66),
          scale: vm.Vector3(-1.16, 1.06, 1.16),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _rocketRoot.add(finArm);
    }

    // 4. Iconic Bubble Cockpit Porthole on +Z front with Dash inside.
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_cockpit_ink_ring',
        geometry: TorusGeometry(radius: 0.84, tubeRadius: 0.06, radialSegments: 24),
        material: inkMat,
        position: vm.Vector3(0.0, 0.52, 0.76),
        rotX: math.pi / 2.0,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_cockpit_gold_bezel',
        geometry: TorusGeometry(radius: 0.76, tubeRadius: 0.09, radialSegments: 24),
        material: popYellow,
        position: vm.Vector3(0.0, 0.52, 0.76),
        rotX: math.pi / 2.0,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_cockpit_cyan_collar',
        geometry: TorusGeometry(radius: 0.68, tubeRadius: 0.05, radialSegments: 24),
        material: cyanAccent,
        position: vm.Vector3(0.0, 0.52, 0.80),
        rotX: math.pi / 2.0,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_cockpit_canopy',
        geometry: SphereGeometry(radius: 0.74, segments: 20, rings: 14),
        material: canopyGlass,
        position: vm.Vector3(0.0, 0.52, 0.76),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_cockpit_glint',
        geometry: SphereGeometry(radius: 0.18, segments: 12, rings: 8),
        material: glintWhite,
        position: vm.Vector3(-0.26, 0.82, 1.34),
        scale: vm.Vector3(1.5, 0.7, 0.4),
        rotZ: 0.35,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    rocketDash = DashMascot.create(
      name: 'space_rocket_dash',
      position: vm.Vector3(0.0, 0.08, 0.82),
      rotY: 0.0,
      scale: 0.70,
      scarfColor: const Color(0xFFFDE047),
    );
    _rocketRoot.add(rocketDash.root);

    // 5. Flared Booster Nozzle Bell & Layered Cartoon Teardrop Flame.
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_nozzle',
        geometry: CylinderGeometry(
          bottomRadius: 0.62,
          topRadius: 0.46,
          height: 0.48,
          radialSegments: 18,
        ),
        material: nozzleDark,
        position: vm.Vector3(0.0, -2.18, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_nozzle_ink',
        geometry: CylinderGeometry(
          bottomRadius: 0.62,
          topRadius: 0.46,
          height: 0.48,
          radialSegments: 18,
        ),
        material: inkMat,
        position: vm.Vector3(0.0, -2.18, 0.0),
        scale: vm.Vector3(-1.08, 1.04, 1.08),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketFlameNode = Node(name: 'rocket_thruster_flame')
      ..position = vm.Vector3(0.0, -2.28, 0.0);
    _rocketFlameNode.add(
      WorldShapes.meshNode(
        name: 'rocket_flame_outer',
        geometry: SphereGeometry(radius: 0.52, segments: 14, rings: 12),
        material: coralRed,
        position: vm.Vector3(0.0, -1.05, 0.0),
        scale: vm.Vector3(1.0, 2.2, 1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketFlameNode.add(
      WorldShapes.meshNode(
        name: 'rocket_flame_mid',
        geometry: SphereGeometry(radius: 0.36, segments: 12, rings: 10),
        material: amberFlame,
        position: vm.Vector3(0.0, -0.82, 0.0),
        scale: vm.Vector3(1.0, 1.85, 1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketFlameNode.add(
      WorldShapes.meshNode(
        name: 'rocket_flame_inner',
        geometry: SphereGeometry(radius: 0.22, segments: 10, rings: 8),
        material: creamCore,
        position: vm.Vector3(0.0, -0.58, 0.0),
        scale: vm.Vector3(1.0, 1.35, 1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(_rocketFlameNode);

    // 6. 8 Chunky Cartoon Exhaust Cloud Puffs trailing behind -Y.
    final puffWhite = UnlitMaterial()
      ..alphaMode = AlphaMode.blend
      ..baseColorFactor = vm.Vector4(0.97, 0.98, 1.0, 0.88);
    final puffCyan = UnlitMaterial()
      ..alphaMode = AlphaMode.blend
      ..baseColorFactor = vm.Vector4(0.60, 0.91, 1.0, 0.80);
    for (var i = 0; i < 8; i++) {
      final puff = WorldShapes.meshNode(
        name: 'rocket_exhaust_puff_$i',
        geometry: SphereGeometry(radius: 0.46, segments: 10, rings: 8),
        material: i.isEven ? puffWhite : puffCyan,
        position: vm.Vector3(0.0, -3.2 - i * 0.72, 0.0),
        shadowMode: ShadowCastingMode.off,
      );
      _rocketRoot.add(puff);
      _rocketExhaustPuffs.add(puff);
    }
  }

  Node _buildOrbitalStars() {
    final starMat = UnlitMaterial()..baseColorFactor = vm.Vector4(2.8, 3.0, 3.4, 1.0);
    final mesh = InstancedMesh(
      geometry: SphereGeometry(radius: 0.26, segments: 5, rings: 4),
      material: starMat,
      cullInstances: false,
      sortTransparentInstances: false,
    );
    final palette = <vm.Vector4>[
      vm.Vector4(1.0, 1.0, 1.0, 1.0),
      vm.Vector4(0.49, 0.83, 0.99, 1.0),
      vm.Vector4(0.99, 0.88, 0.28, 1.0),
      vm.Vector4(0.98, 0.66, 0.83, 1.0),
    ];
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
      mesh.addInstance(
        trs(pos, scale: vm.Vector3.all(sc)),
        color: palette[i % palette.length],
      );
    }
    return Node(name: 'orbital_starfield')
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(mesh));
  }

  void _buildComicSparklesAndNebula() {
    final sparkleGold = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.992, 0.878, 0.278, 1.0);
    final sparkleCyan = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.490, 0.827, 0.988, 1.0);

    final sparkleSpots = <vm.Vector3>[
      vm.Vector3(-18.0, 16.0, -46.0),
      vm.Vector3(14.0, 17.5, -45.0),
      vm.Vector3(-8.5, 11.5, -42.0),
      vm.Vector3(28.0, 14.0, -49.0),
      vm.Vector3(-32.0, 5.0, -48.0),
      vm.Vector3(8.0, 6.0, -41.0),
      vm.Vector3(-14.0, 21.0, -54.0),
      vm.Vector3(20.0, 2.5, -46.0),
      vm.Vector3(-23.0, 19.0, -52.0),
      vm.Vector3(4.5, 19.5, -48.0),
    ];

    for (var i = 0; i < sparkleSpots.length; i++) {
      final parent = Node(name: 'comic_sparkle_$i')
        ..position = sparkleSpots[i];
      final mat = i.isEven ? sparkleGold : sparkleCyan;
      parent.add(
        WorldShapes.meshNode(
          name: 'sparkle_v_$i',
          geometry: CuboidGeometry(vm.Vector3(0.22, 1.45, 0.14)),
          material: mat,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      parent.add(
        WorldShapes.meshNode(
          name: 'sparkle_h_$i',
          geometry: CuboidGeometry(vm.Vector3(1.45, 0.22, 0.14)),
          material: mat,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _root.add(parent);
      _sparkleStars.add(parent);
    }

    // Flat graphic translucent nebula ribbons deep in the backdrop.
    final nebulaSpecs = <(vm.Vector3 pos, double rotZ, Color col, vm.Vector3 size)>[
      (vm.Vector3(-18.0, 14.0, -76.0), 0.24, const Color(0xFF8B5CF6), vm.Vector3(42.0, 5.2, 0.2)),
      (vm.Vector3(16.0, 10.0, -79.0), -0.18, const Color(0xFFEC4899), vm.Vector3(38.0, 4.4, 0.2)),
      (vm.Vector3(0.0, 20.0, -82.0), 0.12, const Color(0xFF06B6D4), vm.Vector3(46.0, 3.8, 0.2)),
    ];
    for (var i = 0; i < nebulaSpecs.length; i++) {
      final (pos, rz, col, size) = nebulaSpecs[i];
      final nebMat = UnlitMaterial()
        ..alphaMode = AlphaMode.blend
        ..baseColorFactor = vm.Vector4(col.r, col.g, col.b, 0.22);
      _root.add(
        WorldShapes.meshNode(
          name: 'comic_nebula_$i',
          geometry: CuboidGeometry(size),
          material: nebMat,
          position: pos,
          rotZ: rz,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }

  void _buildShootingStars() {
    final cometGold = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.992, 0.910, 0.420, 1.0);
    final cometCyan = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.490, 0.880, 1.0, 1.0);
    for (var i = 0; i < 3; i++) {
      final comet = WorldShapes.meshNode(
        name: 'comic_shooting_star_$i',
        geometry: CuboidGeometry(vm.Vector3(3.6, 0.16, 0.16)),
        material: i.isEven ? cometCyan : cometGold,
        position: vm.Vector3(-40.0, 18.0, -56.0),
        rotZ: -0.35,
        shadowMode: ShadowCastingMode.off,
      );
      _root.add(comet);
      _shootingStars.add(comet);
    }
  }

  /// Advances Cartoon Earth & Cloud rotation, sparkles, shooting stars, Dash crew,
  /// and the Dash Rocket Ship ascent/orbit/re-entry animation.
  void update(
    double dt, {
    required double time,
    SpaceFlightMode flightMode = SpaceFlightMode.hidden,
    double flightProgress = 0.0,
    double cameraY = 0.0,
  }) {
    _root.visible = cameraY > 75.0 || flightMode == SpaceFlightMode.orbitDocked;

    _earthNode.rotation = vm.Quaternion.euler(time * 0.028, 0.14, 0.08);
    _earthCloudsNode.rotation = vm.Quaternion.euler(time * 0.052, 0.10, 0.04);
    _moonNode.rotation = vm.Quaternion.euler(time * 0.04, 0.0, 0.0);
    _ringedPlanetNode.rotation = vm.Quaternion.euler(time * 0.045, 0.0, 0.18);

    for (var i = 0; i < _sparkleStars.length; i++) {
      final pulse = 0.72 + 0.38 * math.sin(time * 3.0 + i * 0.9);
      _sparkleStars[i].scale = vm.Vector3.all(pulse);
    }

    for (var i = 0; i < _shootingStars.length; i++) {
      final cycle = (time * 0.22 + i * 0.37) % 1.0;
      if (cycle < 0.28) {
        final u = cycle / 0.28;
        final x = -34.0 + u * 68.0;
        final y = (16.0 - i * 4.5) - u * 16.0;
        _shootingStars[i]
          ..visible = true
          ..position = vm.Vector3(x, y, -54.0 - i * 3.0);
      } else {
        _shootingStars[i].visible = false;
      }
    }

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

    _updateRocket(
      dt,
      time: time,
      flightMode: flightMode,
      flightProgress: flightProgress,
    );
  }

  void _updateRocket(
    double dt, {
    required double time,
    required SpaceFlightMode flightMode,
    required double flightProgress,
  }) {
    if (flightMode == SpaceFlightMode.hidden) {
      _rocketRoot.visible = false;
      return;
    }

    _rocketRoot.visible = true;

    if (flightMode == SpaceFlightMode.orbitDocked) {
      final bob = math.sin(time * 1.4) * 0.28;
      _rocketRoot
        ..position = rocketOrbitPark + vm.Vector3(0.0, bob, 0.0)
        ..rotation = vm.Quaternion.euler(
          0.55 + math.sin(time * 0.7) * 0.05,
          0.20,
          -0.18 + math.cos(time * 0.8) * 0.04,
        );
      final idlePulse = 0.28 + 0.07 * math.sin(time * 9.0);
      _rocketFlameNode.scale = vm.Vector3(0.65, idlePulse, 0.65);
      for (final puff in _rocketExhaustPuffs) {
        puff.visible = false;
      }
      rocketDash.animate(
        time,
        dt: dt,
        phase: 0.9,
        flapSpeed: 4.2,
        flapAmp: 0.24,
        bobAmp: 0.03,
      );
      return;
    }

    final descending = flightMode == SpaceFlightMode.descending;
    final pose = computeRocketPose(flightProgress, descending: descending);
    _rocketRoot
      ..position = pose.position
      ..rotation = pose.rotation;

    final flicker = 0.85 + 0.30 * math.sin(time * 28.0);
    final flameLen = (0.45 + pose.thrust * 0.85) * flicker;
    _rocketFlameNode.scale = vm.Vector3(
      0.85 + 0.15 * pose.thrust,
      flameLen,
      0.85 + 0.15 * pose.thrust,
    );

    for (var i = 0; i < _rocketExhaustPuffs.length; i++) {
      final cycle = (time * 2.8 + i / _rocketExhaustPuffs.length) % 1.0;
      final puff = _rocketExhaustPuffs[i];
      puff
        ..visible = true
        ..position = vm.Vector3(
          math.sin(time * 7.0 + i * 1.7) * 0.24 * cycle,
          -3.1 - cycle * 5.2,
          math.cos(time * 6.0 + i * 1.3) * 0.24 * cycle,
        )
        ..scale = vm.Vector3.all((0.55 + cycle * 0.95) * (1.0 - cycle * 0.35));
    }

    rocketDash.excite(0.85);
    rocketDash.animate(
      time,
      dt: dt,
      phase: 0.2,
      flapSpeed: 9.5,
      flapAmp: 0.42,
      bobAmp: 0.04,
    );
  }

  /// Bakes the procedural Cartoon Planet Earth, Clouds, Moon, Ringed Planet, and
  /// `adk web` preview textures.
  Future<void> initTextures() async {
    if (_texturesBaked) return;
    _texturesBaked = true;
    try {
      await Future.wait<void>([
        _bakeCanvasTexture(1024, 512, paintCartoonEarth, _earthMaterial, opaque: true),
        _bakeCanvasTexture(1024, 512, paintCartoonClouds, _earthCloudsMaterial, opaque: false),
        _bakeCanvasTexture(512, 256, paintCartoonMoon, _moonMaterial, opaque: true),
        _bakeCanvasTexture(256, 128, paintCartoonRingedPlanet, _ringPlanetMaterial, opaque: true),
        _bakeCanvasTexture(512, 512, paintCartoonRocketHull, _rocketHullMaterial, opaque: true),
        _bakeMonitorTexture(),
      ]);
    } catch (_) {
      // Safe no-op in headless unit test environments without GPU texture support.
    }
  }

  Future<void> _bakeCanvasTexture(
    int width,
    int height,
    void Function(Canvas canvas, Size size) painter,
    UnlitMaterial targetMaterial, {
    required bool opaque,
  }) async {
    final recorder = ui.PictureRecorder();
    final size = Size(width.toDouble(), height.toDouble());
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, size.width, size.height));
    painter(canvas, size);
    final pic = recorder.endRecording();
    final img = await pic.toImage(width, height);
    pic.dispose();
    try {
      final tex = await Texture2D.fromImage(
        img,
        opaque: opaque,
        sampling: const TextureSampling(
          mipmaps: false,
          addressMode: gpu.SamplerAddressMode.clampToEdge,
        ),
      );
      targetMaterial.baseColorTexture = tex;
    } finally {
      img.dispose();
    }
  }

  /// Paints a bold 3-step cel-shaded Cartoon Planet Earth texture with inked coastlines.
  static void paintCartoonEarth(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;

    // 3-step hard-edged cel ocean (sunlit sky-cyan -> cerulean -> indigo night side).
    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFF0284C7));
    c.drawRect(
      Rect.fromLTWH(0, 0, w * 0.42, h),
      Paint()..color = const Color(0xFF0EA5E9),
    );
    c.drawRect(
      Rect.fromLTWH(w * 0.72, 0, w * 0.28, h),
      Paint()..color = const Color(0xFF1E1B4B),
    );

    // Bold comic continents with emerald fill + crisp dark-navy ink outlines.
    final landFill = Paint()..color = const Color(0xFF22C55E);
    final landLit = Paint()..color = const Color(0xFF4ADE80);
    final landInk = Paint()
      ..color = const Color(0xFF0B1F3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5;

    final continents = <Rect>[
      Rect.fromLTWH(w * 0.10, h * 0.18, w * 0.24, h * 0.28),
      Rect.fromLTWH(w * 0.24, h * 0.52, w * 0.14, h * 0.28),
      Rect.fromLTWH(w * 0.45, h * 0.16, w * 0.30, h * 0.34),
      Rect.fromLTWH(w * 0.66, h * 0.54, w * 0.18, h * 0.22),
      Rect.fromLTWH(w * 0.80, h * 0.22, w * 0.14, h * 0.24),
    ];

    for (var i = 0; i < continents.length; i++) {
      final r = continents[i];
      c.drawOval(r, landFill);
      if (i < 2) {
        c.drawOval(
          Rect.fromLTWH(r.left + 8, r.top + 6, r.width * 0.58, r.height * 0.58),
          landLit,
        );
      }
      c.drawOval(r, landInk);
    }

    // Crisp cel polar ice caps.
    final icePaint = Paint()..color = const Color(0xFFF0F9FF);
    c.drawRect(Rect.fromLTWH(0, 0, w, h * 0.08), icePaint);
    c.drawRect(Rect.fromLTWH(0, h * 0.92, w, h * 0.08), icePaint);

    // Comic city lights on the indigo night side.
    final cityYellow = Paint()..color = const Color(0xFFFDE047);
    final cityOrange = Paint()..color = const Color(0xFFFB923C);
    const nightDots = <Offset>[
      Offset(0.76, 0.30),
      Offset(0.79, 0.33),
      Offset(0.84, 0.28),
      Offset(0.88, 0.35),
      Offset(0.74, 0.62),
      Offset(0.81, 0.65),
      Offset(0.92, 0.44),
    ];
    for (var i = 0; i < nightDots.length; i++) {
      final pt = Offset(nightDots[i].dx * w, nightDots[i].dy * h);
      c.drawRect(
        Rect.fromCenter(center: pt, width: 7.0, height: 7.0),
        i.isEven ? cityYellow : cityOrange,
      );
    }
  }

  /// Paints chunky, inked cartoon cloud clusters on a transparent background.
  static void paintCartoonClouds(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;
    final white = Paint()..color = const Color(0xFFFFFFFF);
    final shadowBlue = Paint()..color = const Color(0xFF93C5FD);
    final ink = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    const clusters = <(double cx, double cy, double rx, double ry)>[
      (0.18, 0.30, 72, 22),
      (0.42, 0.22, 86, 26),
      (0.64, 0.44, 78, 24),
      (0.84, 0.32, 68, 20),
      (0.28, 0.66, 82, 24),
      (0.56, 0.74, 74, 22),
      (0.86, 0.68, 66, 20),
    ];
    for (final (cx, cy, rx, ry) in clusters) {
      final center = Offset(cx * w, cy * h);
      final base = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(base.left, base.top + ry * 0.55, base.width, base.height * 0.8),
          Radius.circular(ry),
        ),
        shadowBlue,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(base, Radius.circular(ry)),
        white,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(base, Radius.circular(ry)),
        ink,
      );
    }
  }

  /// Paints a bold 2-tone cel-shaded Cartoon Moon texture with inked craters.
  static void paintCartoonMoon(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;

    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFFEF3C7));
    c.drawRect(
      Rect.fromLTWH(w * 0.56, 0, w * 0.44, h),
      Paint()..color = const Color(0xFF4F46E5),
    );

    final craterLitShadow = Paint()..color = const Color(0xFFFDE68A);
    final craterDarkShadow = Paint()..color = const Color(0xFF312E81);
    final craterInk = Paint()
      ..color = const Color(0xFF1E1B4B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    const craters = <(double cx, double cy, double r)>[
      (0.20, 0.34, 24),
      (0.36, 0.62, 18),
      (0.46, 0.28, 15),
      (0.68, 0.42, 26),
      (0.82, 0.66, 20),
      (0.76, 0.24, 14),
    ];
    for (final (cx, cy, r) in craters) {
      final pos = Offset(cx * w, cy * h);
      c.drawCircle(pos, r, cx < 0.55 ? craterLitShadow : craterDarkShadow);
      c.drawCircle(pos, r, craterInk);
    }
  }

  /// Paints a 2-tone cel-shaded Cartoon Coral/Magenta Ringed Planet texture.
  static void paintCartoonRingedPlanet(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;
    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFFB7185));
    c.drawRect(
      Rect.fromLTWH(w * 0.58, 0, w * 0.42, h),
      Paint()..color = const Color(0xFF4C1D95),
    );
    final stripe = Paint()..color = const Color(0xFFFDA4AF);
    c.drawRect(Rect.fromLTWH(0, h * 0.26, w * 0.58, h * 0.14), stripe);
    c.drawRect(Rect.fromLTWH(0, h * 0.62, w * 0.58, h * 0.10), stripe);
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

  /// Paints a 3-step cel-shaded retro-anime rocket hull texture with coral nose,
  /// cyan/pop-yellow racing stripes, comic ink seams, and cartoon rivets.
  static void paintCartoonRocketHull(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;

    // 3-step cel-shaded ivory/cream hull with pastel lavender-blue shadow side.
    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFF8EFE2));
    c.drawRect(
      Rect.fromLTWH(0, 0, w * 0.36, h),
      Paint()..color = const Color(0xFFFFFBF2),
    );
    c.drawRect(
      Rect.fromLTWH(w * 0.68, 0, w * 0.32, h),
      Paint()..color = const Color(0xFFC8D6F0),
    );

    // Bold coral-red nose cap (top 24%) + dark comic ink seam.
    c.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.24),
      Paint()..color = const Color(0xFFFB7185),
    );
    c.drawRect(
      Rect.fromLTWH(0, 0, w * 0.34, h * 0.24),
      Paint()..color = const Color(0xFFFDA4AF),
    );
    final ink = Paint()
      ..color = const Color(0xFF090D1C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0;
    c.drawLine(Offset(0, h * 0.24), Offset(w, h * 0.24), ink);

    // Bold cyan + pop-yellow racing waist bands (58%..72%).
    c.drawRect(
      Rect.fromLTWH(0, h * 0.58, w, h * 0.08),
      Paint()..color = const Color(0xFF38BDF8),
    );
    c.drawRect(
      Rect.fromLTWH(0, h * 0.66, w, h * 0.06),
      Paint()..color = const Color(0xFFFDE047),
    );
    c.drawLine(Offset(0, h * 0.58), Offset(w, h * 0.58), ink);
    c.drawLine(Offset(0, h * 0.66), Offset(w, h * 0.66), ink);
    c.drawLine(Offset(0, h * 0.72), Offset(w, h * 0.72), ink);

    // Bold coral-red + deep-navy aft skirt (78%..100%).
    c.drawRect(
      Rect.fromLTWH(0, h * 0.78, w, h * 0.14),
      Paint()..color = const Color(0xFFFB7185),
    );
    c.drawRect(
      Rect.fromLTWH(0, h * 0.92, w, h * 0.08),
      Paint()..color = const Color(0xFF1E293B),
    );
    c.drawLine(Offset(0, h * 0.78), Offset(w, h * 0.78), ink);

    // Vertical panel seams & cartoon rivet dots.
    final seam = Paint()
      ..color = const Color(0xFF090D1C).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    final rivet = Paint()..color = const Color(0xFF090D1C);
    for (var col = 1; col <= 4; col++) {
      final x = w * (col / 5.0);
      c.drawLine(Offset(x, h * 0.24), Offset(x, h * 0.78), seam);
      for (final ry in [0.30, 0.42, 0.52, 0.75]) {
        c.drawCircle(Offset(x - 10, h * ry), 3.5, rivet);
        c.drawCircle(Offset(x + 10, h * ry), 3.5, rivet);
      }
    }
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}
