import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'dash_mascot.dart';
import 'flutter_phone_app.dart';
import 'glb_catalog.dart';
import 'math_helpers.dart';
import 'pbr_materials.dart';
import 'shapes.dart';
import 'shot.dart';
import 'songdo_plan.dart';

/// Standalone glass-fronted 3D On-Premise ADK Data Center room on Songdo's
/// west avenue (`SongdoPlan.dataCenterOrigin`), housing glowing server racks,
/// overhead cable trays, perched `gemma_dash`, and a hinged 16:9 operator
/// laptop that physically opens as the camera enters (`0° -> 108°`) and zooms
/// seamlessly into the full-screen Local Gemma 4 + Web Search studio app.
class DataCenterRoomScene {
  DataCenterRoomScene(Scene scene, CityPbrAssets pbr) {
    _build(scene, pbr);
  }

  static final vm.Vector3 origin = SongdoPlan.dataCenterOrigin;

  static const double _roomW = 11.2;
  static const double _roomH = 4.6;
  static const double _roomD = 9.6;

  static const double _deskTopY = 1.02;
  static const double _deskZ = -1.55;
  static const double screenW = 1.28;
  static const double screenH = 0.72; // 16:9
  static const double _lidOpenAngle = -0.14;
  static const double _lidClosedAngle = math.pi * 0.5;
  static const double _lidCenterOffsetY = screenH * 0.5 + 0.024;

  static final vm.Vector3 _hingeLocal = vm.Vector3(
    0.0,
    _deskTopY + 0.038,
    _deskZ - 0.25,
  );
  static final vm.Vector3 _screenLocal =
      _hingeLocal +
      vm.Quaternion.euler(0, _lidOpenAngle, 0)
          .rotated(vm.Vector3(0, _lidCenterOffsetY, 0));

  /// World-space center of the opened 16:9 Data Center operator screen.
  static final vm.Vector3 screenMid = origin + _screenLocal;

  /// Unit normal pointing outward (+Z tilted slightly up) from the opened screen.
  static final vm.Vector3 screenFacing =
      vm.Quaternion.euler(0, _lidOpenAngle, 0)
          .rotated(vm.Vector3(0, 0, 1))
          .normalized();

  static const double fov0 = 30.0;

  final UnlitMaterial _screenMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final List<PhysicallyBasedMaterial> _rackLedMats = <PhysicallyBasedMaterial>[];
  final List<(String id, vm.Vector3 pos, double rotY)> _rackPlacements =
      <(String, vm.Vector3, double)>[];
  final List<Node> _primitiveShellSwapNodes = <Node>[];
  late final Node _roomRoot;
  late final Node _lidPivot;
  late final DashInstance deskDash;
  bool _glbsLoaded = false;
  bool _baked = false;
  double _targetLidOpen = 0.0;
  double _currentLidOpen = 0.0;

  /// Current normalized lid opening (`0.0` closed -> `1.0` open `108°`).
  double get lidOpenProgress => _currentLidOpen;

  /// Interior overview shot framing the glowing server racks and opening laptop
  /// cleanly on the right side of the frame (clear of the left HUD card).
  static Shot get roomOverviewShot => Shot.rightFramed(
    eye: origin + vm.Vector3(0.4, 2.30, 3.85),
    subject: origin + vm.Vector3(0.0, 1.48, _deskZ),
    fov: 44.0,
    rightBias: 0.38,
  );

  /// Shot locked squarely onto the opened 16:9 operator laptop screen.
  static Shot get laptopLockShot {
    final d0 = (screenH * 0.5) / math.tan(fov0 * math.pi / 360.0);
    return Shot(
      screenMid + screenFacing * d0,
      screenMid,
      fovDegrees: fov0,
      drift: 0.0,
    );
  }

  /// Smooth 2-phase curve entering the Data Center through the open South glass
  /// portal from [fromShot] into [roomOverviewShot].
  static Shot computeEntryShot(double progress, Shot fromShot) {
    final p = progress.clamp(0.0, 1.0);
    final portalEye = origin + vm.Vector3(0.5, 2.65, 9.4);
    final portalTarget = origin + vm.Vector3(0.0, 1.60, _deskZ);
    final endShot = roomOverviewShot;

    if (p <= 0.52) {
      final u = smoothstep(0.0, 1.0, p / 0.52);
      final inv = 1.0 - u;
      final controlEye =
          (fromShot.eye + portalEye) * 0.5 + vm.Vector3(-4.0, 4.5, 6.0);
      final eye =
          fromShot.eye * (inv * inv) +
          controlEye * (2.0 * inv * u) +
          portalEye * (u * u);
      final target = fromShot.target * (1.0 - u) + portalTarget * u;
      final fov = fromShot.fovDegrees + (44.0 - fromShot.fovDegrees) * u;
      return Shot(eye, target, fovDegrees: fov, drift: 0.0);
    }

    final v = smoothstep(0.0, 1.0, (p - 0.52) / 0.48);
    final eye = portalEye * (1.0 - v) + endShot.eye * v;
    final target = portalTarget * (1.0 - v) + endShot.target * v;
    final fov = 44.0 + (endShot.fovDegrees - 44.0) * v;
    return Shot(eye, target, fovDegrees: fov, drift: 0.0);
  }

  /// Smooth zoom from [roomOverviewShot] directly onto the opened laptop screen.
  static Shot computeLaptopZoomShot(double progress) {
    final u = smoothstep(0.0, 1.0, progress.clamp(0.0, 1.0));
    final start = roomOverviewShot;
    final end = laptopLockShot;
    final eye = start.eye * (1.0 - u) + end.eye * u;
    final target = start.target * (1.0 - u) + end.target * u;
    final fov = start.fovDegrees + (end.fovDegrees - start.fovDegrees) * u;
    return Shot(eye, target, fovDegrees: fov, drift: 0.0);
  }

  /// Smooth exit curve pulling back out of the South glass doorway (`p <= 0.45`)
  /// and arcing gracefully over Songdo avenues toward [destShot].
  static Shot computeExitShot(double progress, Shot destShot) {
    final p = progress.clamp(0.0, 1.0);
    final startEye = laptopLockShot.eye;
    final doorwayOutEye = origin + vm.Vector3(0.5, 3.4, 11.5);

    if (p <= 0.45) {
      final u = smoothstep(0.0, 1.0, p / 0.45);
      final eye = startEye * (1.0 - u) + doorwayOutEye * u;
      final fov = fov0 + (44.0 - fov0) * u;
      return Shot(eye, screenMid, fovDegrees: fov, drift: 0.0);
    }

    final v = smoothstep(0.0, 1.0, (p - 0.45) / 0.55);
    final inv = 1.0 - v;
    final controlEye = vm.Vector3(-24.0, 18.0, -10.0);
    final eye =
        doorwayOutEye * (inv * inv) +
        controlEye * (2.0 * inv * v) +
        destShot.eye * (v * v);
    final target = screenMid * (1.0 - v) + destShot.target * v;
    final fov = 44.0 + (destShot.fovDegrees - 44.0) * v;
    return Shot(eye, target, fovDegrees: fov, drift: 0.0);
  }

  void _build(Scene scene, CityPbrAssets pbr) {
    final root = Node(name: 'district_data_center_room')..position = origin;
    _roomRoot = root;
    scene.add(root);

    final concretePadMat = WorldShapes.darkSlab(const Color(0xFFCBD5E1));
    final raisedFloorMat = WorldShapes.pbr(
      const Color(0xFF162032),
      metallic: 0.25,
      roughness: 0.48,
    );
    final darkWallMat = WorldShapes.darkSlab(
      const Color(0xFF1E293B),
      roughness: 0.72,
    );
    final exteriorShellMat = WorldShapes.darkSlab(
      const Color(0xFF334155),
      metallic: 0.42,
      roughness: 0.44,
    );
    final rackBodyMat = WorldShapes.pbr(
      const Color(0xFF0B1120),
      metallic: 0.55,
      roughness: 0.36,
    );
    final rackBezelMat = WorldShapes.pbr(
      const Color(0xFF1E293B),
      metallic: 0.35,
      roughness: 0.45,
    );
    final metalTrimMat = WorldShapes.pbr(
      const Color(0xFF94A3B8),
      metallic: 0.72,
      roughness: 0.26,
    );
    final cyanStripMat = WorldShapes.glow(DeckPalette.cyan, strength: 1.9);
    final emeraldStripMat = WorldShapes.glow(DeckPalette.emerald, strength: 2.0);
    final ceilingLightMat = WorldShapes.pbr(
      const Color(0xFFE0F2FE),
      roughness: 0.25,
      emissive: const Color(0xFFBAE6FD),
      emissiveStrength: 1.8,
    );

    // 1. Exterior concrete base apron & raised anti-static Data Center floor.
    root.add(
      WorldShapes.meshNode(
        name: 'dc_base_pad',
        geometry: CuboidGeometry(vm.Vector3(_roomW + 1.4, 0.24, _roomD + 1.4)),
        material: concretePadMat,
        position: vm.Vector3(0, 0.12, 0),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'dc_raised_floor',
        geometry: CuboidGeometry(vm.Vector3(_roomW - 0.3, 0.14, _roomD - 0.3)),
        material: raisedFloorMat,
        position: vm.Vector3(0, 0.31, 0),
      ),
    );

    // Glowing floor aisle strips guiding the eye toward the central workstation.
    for (final sx in [-1.55, 1.55]) {
      root.add(
        WorldShapes.meshNode(
          name: 'dc_aisle_strip_$sx',
          geometry: CuboidGeometry(vm.Vector3(0.08, 0.02, _roomD - 2.0)),
          material: cyanStripMat,
          position: vm.Vector3(sx, 0.39, 0.1),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // 2. Architectural walls (North, West, East) & Roof canopy.
    root.add(
      WorldShapes.meshNode(
        name: 'dc_wall_north',
        geometry: CuboidGeometry(vm.Vector3(_roomW, _roomH, 0.28)),
        material: darkWallMat,
        position: vm.Vector3(0, 0.38 + _roomH * 0.5, -_roomD * 0.5),
      ),
    );
    for (final sx in [-_roomW * 0.5, _roomW * 0.5]) {
      root.add(
        WorldShapes.meshNode(
          name: 'dc_wall_side_$sx',
          geometry: CuboidGeometry(vm.Vector3(0.28, _roomH, _roomD)),
          material: darkWallMat,
          position: vm.Vector3(sx, 0.38 + _roomH * 0.5, 0),
        ),
      );
      root.add(
        WorldShapes.meshNode(
          name: 'dc_wall_rib_$sx',
          geometry: CuboidGeometry(vm.Vector3(0.34, 0.14, _roomD * 0.72)),
          material: exteriorShellMat,
          position: vm.Vector3(sx, 2.2, 0),
        ),
      );
    }

    // Roof + exterior emerald LOCAL AI DATA CENTER fascia trim.
    root.add(
      WorldShapes.meshNode(
        name: 'dc_roof_slab',
        geometry: CuboidGeometry(vm.Vector3(_roomW + 0.8, 0.32, _roomD + 0.8)),
        material: exteriorShellMat,
        position: vm.Vector3(0, 0.38 + _roomH + 0.16, 0),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'dc_roof_fascia',
        geometry: CuboidGeometry(vm.Vector3(_roomW + 0.92, 0.18, _roomD + 0.92)),
        material: emeraldStripMat,
        position: vm.Vector3(0, 0.38 + _roomH + 0.34, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Overhead cable trays & cool LED ceiling strips.
    for (final sx in [-2.6, 2.6]) {
      final tray = WorldShapes.meshNode(
        name: 'dc_cable_tray_$sx',
        geometry: CuboidGeometry(vm.Vector3(0.56, 0.08, _roomD - 1.6)),
        material: metalTrimMat,
        position: vm.Vector3(sx, _roomH - 0.12, -0.2),
        shadowMode: ShadowCastingMode.off,
      );
      _primitiveShellSwapNodes.add(tray);
      root.add(tray);
      root.add(
        WorldShapes.meshNode(
          name: 'dc_ceiling_light_$sx',
          geometry: CuboidGeometry(vm.Vector3(0.18, 0.06, _roomD - 2.2)),
          material: ceilingLightMat,
          position: vm.Vector3(sx * 0.48, _roomH + 0.24, -0.2),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Open South glass-framed portal (`x = -3.8..+3.8` wide unobstructed aisle).
    for (final sx in [-_roomW * 0.5 + 0.15, -3.85, 3.85, _roomW * 0.5 - 0.15]) {
      root.add(
        WorldShapes.meshNode(
          name: 'dc_south_mullion_$sx',
          geometry: CuboidGeometry(vm.Vector3(0.18, _roomH, 0.22)),
          material: exteriorShellMat,
          position: vm.Vector3(sx, 0.38 + _roomH * 0.5, _roomD * 0.5 - 0.1),
        ),
      );
    }
    root.add(
      WorldShapes.meshNode(
        name: 'dc_south_transom',
        geometry: CuboidGeometry(vm.Vector3(7.8, 0.72, 0.10)),
        material: WorldShapes.pbr(
          const Color(0xFF99F6E4),
          metallic: 0.15,
          roughness: 0.14,
          alpha: 0.28,
        ),
        position: vm.Vector3(0, 0.38 + _roomH - 0.38, _roomD * 0.5 - 0.1),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 3. 10 Server Racks (4 West aisle, 4 East aisle, 2 North wall corners).
    void addServerRack(String id, vm.Vector3 pos, double rotY, int seed) {
      _rackPlacements.add((id, pos, rotY));
      final rack = Node(
        name: id,
        localTransform: trs(pos, rotY: rotY),
      );
      final chassis = WorldShapes.meshNode(
        name: '${id}_chassis',
        geometry: CuboidGeometry(vm.Vector3(1.18, 2.75, 1.05)),
        material: rackBodyMat,
        position: vm.Vector3(0, 1.375, 0),
      );
      final door = WorldShapes.meshNode(
        name: '${id}_door_frame',
        geometry: CuboidGeometry(vm.Vector3(1.04, 2.55, 0.06)),
        material: rackBezelMat,
        position: vm.Vector3(0, 1.375, 0.52),
        shadowMode: ShadowCastingMode.off,
      );
      _primitiveShellSwapNodes.addAll(<Node>[chassis, door]);
      rack.add(chassis);
      rack.add(door);
      // 3 GPU-blade LED strips aligned to `dc_server_rack.glb` (scaleY = 1.12 -> y = 1.04, 1.42, 1.80, plus switch 2.25)
      for (var blade = 0; blade < 4; blade++) {
        final ledColor = (blade + seed).isEven
            ? DeckPalette.emerald
            : DeckPalette.cyan;
        final ledMat = WorldShapes.glow(ledColor, strength: 1.5);
        _rackLedMats.add(ledMat);
        final ledY = blade < 3 ? (1.03 + blade * 0.34) * 1.12 - 0.115 : 2.01 * 1.12;
        rack.add(
          WorldShapes.meshNode(
            name: '${id}_led_$blade',
            geometry: CuboidGeometry(vm.Vector3(0.56, 0.022, 0.018)),
            material: ledMat,
            position: vm.Vector3(0, ledY, 0.485),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
      root.add(rack);
    }

    var rackIdx = 0;
    for (final zPos in [-2.8, -1.25, 0.30, 1.85]) {
      addServerRack(
        'dc_rack_w_$rackIdx',
        vm.Vector3(-4.15, 0.38, zPos),
        math.pi * 0.5,
        rackIdx,
      );
      rackIdx++;
      addServerRack(
        'dc_rack_e_$rackIdx',
        vm.Vector3(4.15, 0.38, zPos),
        -math.pi * 0.5,
        rackIdx + 1,
      );
      rackIdx++;
    }
    addServerRack(
      'dc_rack_nw',
      vm.Vector3(-3.35, 0.38, -3.95),
      0.0,
      rackIdx + 2,
    );
    addServerRack(
      'dc_rack_ne',
      vm.Vector3(3.35, 0.38, -3.95),
      0.0,
      rackIdx + 3,
    );

    // Interior cool-emerald PointLight illuminating racks and operator console.
    final roomLight = PointLight(
      color: linRgb(const Color(0xFFD1FAE5)),
      intensity: 19.0,
      range: 16.0,
    );
    root.add(
      Node(
        name: 'dc_interior_light',
        localTransform: trs(vm.Vector3(0.0, 4.0, -0.4)),
      )..addComponent(PointLightComponent(roomLight)),
    );

    // 4. Central Operator Workstation & Hinged 16:9 Gemma 4 Laptop.
    final deskTopNode = WorldShapes.meshNode(
      name: 'dc_desk_top',
      geometry: CuboidGeometry(vm.Vector3(2.6, 0.08, 1.15)),
      material: exteriorShellMat,
      position: vm.Vector3(0, _deskTopY - 0.04, _deskZ),
    );
    _primitiveShellSwapNodes.add(deskTopNode);
    root.add(deskTopNode);
    for (final (lx, lz) in [
      (-1.12, _deskZ - 0.44),
      (1.12, _deskZ - 0.44),
      (-1.12, _deskZ + 0.44),
      (1.12, _deskZ + 0.44),
    ]) {
      final legNode = WorldShapes.meshNode(
        name: 'dc_desk_leg_${lx}_$lz',
        geometry: CuboidGeometry(vm.Vector3(0.09, _deskTopY - 0.08, 0.09)),
        material: rackBodyMat,
        position: vm.Vector3(lx, (_deskTopY - 0.08) * 0.5, lz),
      );
      _primitiveShellSwapNodes.add(legNode);
      root.add(legNode);
    }

    // Operator Dash mascot (`gemma_dash`) perched beside the laptop (`z = -1.42`).
    deskDash = DashMascot.create(
      name: 'gemma_dash',
      position: vm.Vector3(-0.92, _deskTopY, _deskZ + 0.13),
      rotY: 0.35,
      scale: 0.30,
      scarfColor: DeckPalette.emerald,
      withHalo: false,
      phaseOffset: 1.1,
    );
    root.add(deskDash.root);

    // Brushed aluminum laptop base & recessed keyboard.
    root.add(
      WorldShapes.meshNode(
        name: 'dc_laptop_base',
        geometry: CuboidGeometry(vm.Vector3(screenW + 0.06, 0.028, 0.78)),
        material: metalTrimMat,
        position: vm.Vector3(0, _deskTopY + 0.014, _deskZ + 0.12),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'dc_laptop_keyboard',
        geometry: CuboidGeometry(vm.Vector3(screenW - 0.10, 0.008, 0.38)),
        material: rackBodyMat,
        position: vm.Vector3(0, _deskTopY + 0.030, _deskZ + 0.03),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'dc_laptop_hinge',
        geometry: CylinderGeometry(
          bottomRadius: 0.016,
          topRadius: 0.016,
          height: screenW - 0.16,
          radialSegments: 12,
        ),
        material: rackBodyMat,
        position: _hingeLocal,
        rotZ: math.pi * 0.5,
      ),
    );

    _lidPivot = Node(
      name: 'dc_laptop_lid',
      localTransform: trs(_hingeLocal, rotX: _lidClosedAngle),
    );
    _lidPivot.add(
      WorldShapes.meshNode(
        name: 'dc_laptop_lid_shell',
        geometry: CuboidGeometry(
          vm.Vector3(screenW + 0.06, screenH + 0.05, 0.022),
        ),
        material: metalTrimMat,
        position: vm.Vector3(0, _lidCenterOffsetY, -0.014),
      ),
    );
    _lidPivot.add(
      Node(
        name: 'dc_laptop_screen',
        localTransform: trs(vm.Vector3(0, _lidCenterOffsetY, 0.0)),
        mesh: Mesh(
          FlutterPhoneAppDisplay.buildScreenQuad(screenW, screenH),
          _screenMaterial,
        ),
      )..shadowCastingMode = ShadowCastingMode.off,
    );
    root.add(_lidPivot);
    _applyLidTransform();
    _buildChristmasDecor(root);
  }

  void _buildChristmasDecor(Node root) {
    final trunkMat = WorldShapes.darkSlab(const Color(0xFF6B4226), roughness: 0.85);
    final pineMat = WorldShapes.pbr(const Color(0xFF14532D), roughness: 0.76);
    final snowMat = WorldShapes.pbr(const Color(0xFFF6FAFF), roughness: 0.56);
    final goldGlow = WorldShapes.pbr(
      const Color(0xFFFBBF24),
      metallic: 0.35,
      roughness: 0.22,
      emissive: const Color(0xFFF59E0B),
      emissiveStrength: 1.5,
    );
    final redGlow = WorldShapes.pbr(
      const Color(0xFFEF4444),
      metallic: 0.25,
      roughness: 0.24,
      emissive: const Color(0xFFDC2626),
      emissiveStrength: 1.5,
    );
    final cyanGlow = WorldShapes.pbr(
      const Color(0xFF38BDF8),
      metallic: 0.28,
      roughness: 0.22,
      emissive: const Color(0xFF0EA5E9),
      emissiveStrength: 1.5,
    );
    final greenGlow = WorldShapes.pbr(
      const Color(0xFF22C55E),
      metallic: 0.25,
      roughness: 0.26,
      emissive: const Color(0xFF16A34A),
      emissiveStrength: 1.4,
    );
    final baubles = <PhysicallyBasedMaterial>[cyanGlow, goldGlow, redGlow, greenGlow];

    // 1. Exterior Snow Blanket atop Data Center Roof
    root.add(
      WorldShapes.meshNode(
        name: 'dc_roof_snow',
        geometry: CuboidGeometry(vm.Vector3(_roomW + 0.65, 0.24, _roomD + 0.65)),
        material: snowMat,
        position: vm.Vector3(0, 0.38 + _roomH + 0.46, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 2. Cyber-Holiday Christmas Tree in North-East Alcove (`2.55, 0.38, -2.95`)
    final tree = Node(
      name: 'dc_xmas_tree',
      localTransform: trs(vm.Vector3(2.55, 0.38, -2.95)),
    );
    tree.add(
      WorldShapes.meshNode(
        name: 'dc_tree_trunk',
        geometry: CylinderGeometry(bottomRadius: 0.16, topRadius: 0.13, height: 0.42, radialSegments: 10),
        material: trunkMat,
        position: vm.Vector3(0, 0.21, 0),
      ),
    );
    for (var t = 0; t < 4; t++) {
      final r = 0.76 * (1.0 - t * 0.22);
      final h = 0.72 - t * 0.06;
      final y = 0.60 + t * 0.48;
      tree.add(
        WorldShapes.meshNode(
          name: 'dc_tree_tier_$t',
          geometry: CylinderGeometry(bottomRadius: r, topRadius: r * 0.14, height: h, radialSegments: 14),
          material: pineMat,
          position: vm.Vector3(0, y, 0),
        ),
      );
      tree.add(
        WorldShapes.meshNode(
          name: 'dc_tree_snow_$t',
          geometry: TorusGeometry(radius: r * 0.92, tubeRadius: 0.036, radialSegments: 16),
          material: snowMat,
          position: vm.Vector3(0, y - h * 0.42, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    for (var b = 0; b < 12; b++) {
      final u = (b + 0.5) / 12.0;
      final a = b * 2.0;
      final r = 0.72 * (1.0 - u * 0.80);
      tree.add(
        WorldShapes.meshNode(
          name: 'dc_tree_bauble_$b',
          geometry: SphereGeometry(radius: 0.065, segments: 8, rings: 6),
          material: baubles[b % baubles.length],
          position: vm.Vector3(math.cos(a) * r, 0.44 + u * 1.85, math.sin(a) * r),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    tree.add(
      WorldShapes.meshNode(
        name: 'dc_tree_star',
        geometry: CuboidGeometry(vm.Vector3(0.24, 0.24, 0.08)),
        material: goldGlow,
        position: vm.Vector3(0, 2.58, 0),
        rotZ: math.pi * 0.25,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final (g, gx, gz, sz, mat) in <(int, double, double, double, PhysicallyBasedMaterial)>[
      (0, -0.34, 0.34, 0.28, redGlow),
      (1, 0.34, 0.28, 0.24, cyanGlow),
    ]) {
      tree.add(
        WorldShapes.meshNode(
          name: 'dc_tree_gift_$g',
          geometry: CuboidGeometry(vm.Vector3(sz, sz * 0.8, sz)),
          material: mat,
          position: vm.Vector3(gx, sz * 0.4, gz),
          rotY: g * 0.5,
        ),
      );
    }
    _primitiveShellSwapNodes.add(tree);
    root.add(tree);

    // 3. Hero Wall Christmas Wreath mounted cleanly in front of `dc_display_wall`
    // (`dc_display_wall` front ribs reach `z = -4.235`).
    final wreath = Node(
      name: 'dc_hero_wreath',
      localTransform: trs(vm.Vector3(0.0, 2.92, -4.14)),
    );
    wreath.add(
      WorldShapes.meshNode(
        name: 'dc_wreath_ring',
        geometry: TorusGeometry(radius: 0.44, tubeRadius: 0.095, radialSegments: 24),
        material: pineMat,
        position: vm.Vector3.zero(),
        rotX: math.pi * 0.5,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    wreath.add(
      WorldShapes.meshNode(
        name: 'dc_wreath_bow',
        geometry: CuboidGeometry(vm.Vector3(0.32, 0.15, 0.09)),
        material: redGlow,
        position: vm.Vector3(0, 0.44, 0.07),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final side in [-1.0, 1.0]) {
      wreath.add(
        WorldShapes.meshNode(
          name: 'dc_wreath_ribbon_${side.toInt()}',
          geometry: CuboidGeometry(vm.Vector3(0.08, 0.22, 0.04)),
          material: redGlow,
          position: vm.Vector3(side * 0.10, 0.29, 0.06),
          rotZ: side * 0.28,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    for (var i = 0; i < 10; i++) {
      final a = i * (math.pi * 2.0 / 10.0);
      wreath.add(
        WorldShapes.meshNode(
          name: 'dc_wreath_berry_$i',
          geometry: SphereGeometry(radius: 0.055, segments: 6, rings: 5),
          material: i.isEven ? goldGlow : redGlow,
          position: vm.Vector3(math.cos(a) * 0.44, math.sin(a) * 0.44, 0.08),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    root.add(wreath);

    // 4. Overhead Holiday Garland & String Lights (North wall arch above display + cable trays)
    vm.Vector3 northGarlandPt(int idx) {
      final u = idx / 12.0;
      return vm.Vector3(
        -4.2 + u * 8.4,
        4.26 - math.sin(u * math.pi) * 0.24,
        -4.52,
      );
    }
    for (var i = 0; i < 12; i++) {
      root.add(
        WorldShapes.beam(
          name: 'dc_north_garland_$i',
          start: northGarlandPt(i),
          end: northGarlandPt(i + 1),
          thickness: 0.06,
          material: pineMat,
        ),
      );
    }
    for (var i = 0; i < 13; i++) {
      final p = northGarlandPt(i);
      root.add(
        WorldShapes.meshNode(
          name: 'dc_north_fairy_$i',
          geometry: SphereGeometry(radius: 0.055, segments: 6, rings: 5),
          material: baubles[i % 3],
          position: vm.Vector3(p.x, p.y - 0.055, p.z + 0.03),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    for (final trayX in [-2.6, 2.6]) {
      for (var i = 0; i < 9; i++) {
        final z = -3.4 + (i / 8.0) * 6.6;
        root.add(
          WorldShapes.meshNode(
            name: 'dc_tray_fairy_${trayX}_$i',
            geometry: SphereGeometry(radius: 0.055, segments: 6, rings: 5),
            material: baubles[(i + (trayX > 0 ? 1 : 0)) % baubles.length],
            position: vm.Vector3(trayX, _roomH - 0.22, z),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
    }

    // 5. Miniature Desktop Holiday Tree + Gift opposite `gemma_dash`
    final deskTree = Node(
      name: 'dc_desk_mini_tree',
      localTransform: trs(vm.Vector3(0.94, _deskTopY, _deskZ - 0.19)),
    );
    deskTree.add(
      WorldShapes.meshNode(
        name: 'dc_desk_tree_cone',
        geometry: CylinderGeometry(bottomRadius: 0.095, topRadius: 0.012, height: 0.26, radialSegments: 12),
        material: pineMat,
        position: vm.Vector3(0, 0.13, 0),
      ),
    );
    deskTree.add(
      WorldShapes.meshNode(
        name: 'dc_desk_tree_star',
        geometry: CuboidGeometry(vm.Vector3(0.05, 0.05, 0.02)),
        material: goldGlow,
        position: vm.Vector3(0, 0.28, 0),
        rotZ: math.pi * 0.25,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    deskTree.add(
      WorldShapes.meshNode(
        name: 'dc_desk_mini_gift',
        geometry: CuboidGeometry(vm.Vector3(0.08, 0.065, 0.08)),
        material: redGlow,
        position: vm.Vector3(-0.11, 0.032, 0.06),
        rotY: 0.3,
      ),
    );
    _primitiveShellSwapNodes.add(deskTree);
    root.add(deskTree);
  }

  /// Sets target normalized lid opening (`0.0` flat closed -> `1.0` open `108°`).
  void setLidOpenTarget(double progress, {bool immediate = false}) {
    _targetLidOpen = progress.clamp(0.0, 1.0);
    if (immediate) {
      _currentLidOpen = _targetLidOpen;
      _applyLidTransform();
    }
  }

  /// Animates the operator laptop hinge, status LEDs, and `gemma_dash`.
  void update(double time, double dt) {
    _currentLidOpen = approach(_currentLidOpen, _targetLidOpen, 6.2, dt);
    _applyLidTransform();

    for (var i = 0; i < _rackLedMats.length; i++) {
      final pulse = 0.85 + 0.75 * (0.5 + 0.5 * math.sin(time * 2.8 + i * 0.65));
      _rackLedMats[i].emissiveStrength = pulse;
    }

    deskDash.animate(
      time,
      dt: dt,
      phase: 0.4,
      flapSpeed: 5.5,
      flapAmp: 0.34,
      bobAmp: 0.04,
    );
  }

  void _applyLidTransform() {
    final angle =
        _lidClosedAngle + (_lidOpenAngle - _lidClosedAngle) * _currentLidOpen;
    _lidPivot.localTransform = trs(_hingeLocal, rotX: angle);

    final glow = 0.15 + 0.85 * smoothstep(0.15, 0.65, _currentLidOpen);
    _screenMaterial.baseColorFactor = vm.Vector4(glow, glow, glow, 1.0);
  }

  /// Replaces placeholder primitive racks, desk, and cable trays with sculpted
  /// multi-material `.glb` models and furnishes walls, aisle panels & portals.
  Future<void> loadGlbAssets(GlbCatalog catalog) async {
    if (_glbsLoaded) return;
    _glbsLoaded = true;

    final container = Node(name: 'dc_glb_hardware');
    final tasks = <Future<void>>[];

    void mount(
      String asset, {
      required String name,
      required vm.Vector3 position,
      double rotY = 0.0,
      double rotX = 0.0,
      double scale = 1.0,
      vm.Vector3? scaleVec,
      bool castShadow = true,
      Color? tintFactor,
    }) {
      tasks.add(
        catalog
            .instantiate(
              asset,
              name: name,
              position: position,
              rotY: rotY,
              rotX: rotX,
              scale: scale,
              scaleVec: scaleVec,
              castShadow: castShadow,
              tintFactor: tintFactor,
            )
            .then((n) {
              if (n != null) container.add(n);
            }),
      );
    }

    // 1. 10x Sculpted 42U GPU Server Racks (`1.13 x 2.42 x 1.02` -> `1.18 x 2.71 x 1.04`).
    for (final (id, pos, rotY) in _rackPlacements) {
      mount(
        'assets/models/dc_server_rack.glb',
        name: '${id}_glb',
        position: pos,
        rotY: rotY,
        scaleVec: vm.Vector3(1.04, 1.12, 1.02),
      );
    }

    // 2. Sculpted Workstation Desk centered squarely on `(0, _deskZ)` between
    // raised floor (`y=0.38`) and `_deskTopY = 1.02` (`dc_desk.glb` raw bounds
    // `x: [-0.01, 0.724]`, `y: [0, 0.384]`, `z: [-0.38, 0.176]` -> after
    // `flutter_scene` Z-flip, local center is `(0.357, _, +0.102)`).
    const deskSx = 3.40;
    const deskSy = (_deskTopY - 0.38) / 0.384;
    const deskSz = 2.25;
    mount(
      'assets/models/dc_desk.glb',
      name: 'dc_desk_glb',
      position: vm.Vector3(-0.357 * deskSx, 0.38, _deskZ - 0.102 * deskSz),
      scaleVec: vm.Vector3(deskSx, deskSy, deskSz),
      tintFactor: const Color(0xFF475569),
    );

    // 3. Sculpted Ergonomic Chair seated physically clear in front of the desk
    // (`desk front z = -0.925`, chair center `z = -0.25` -> ~31cm clearance) and
    // angled toward the laptop while keeping `laptopLockShot` (`z = -0.46`) clear.
    mount(
      'assets/models/dc_chair.glb',
      name: 'dc_chair_glb',
      position: vm.Vector3(0.98, 0.38, -0.25),
      rotY: -2.48,
      scale: 1.45,
    );

    // 4. Sculpted Coffee Cup seated firmly on the desk front-left of the laptop.
    mount(
      'assets/models/food_cup_coffee.glb',
      name: 'dc_coffee_cup',
      position: vm.Vector3(0.86, _deskTopY, _deskZ + 0.27),
      rotY: 0.4,
      scale: 0.72,
      castShadow: false,
    );

    // 5. North Backdrop Wide Telemetry Console, Twin Monitoring Terminals & Wall Display.
    mount(
      'assets/models/dc_console_wide.glb',
      name: 'dc_north_console',
      position: vm.Vector3(0.0, 0.38, -4.15),
      scale: 2.35,
    );
    for (final sx in [-1.85, 1.85]) {
      mount(
        'assets/models/dc_terminal.glb',
        name: 'dc_north_terminal_$sx',
        position: vm.Vector3(sx, 0.38, -3.95),
        rotY: sx < 0 ? 0.22 : -0.22,
        scale: 1.85,
      );
    }
    mount(
      'assets/models/dc_display_wall.glb',
      name: 'dc_north_display_wall',
      position: vm.Vector3(0.0, 2.05, -4.55),
      scaleVec: vm.Vector3(5.8, 3.8, 2.2),
      castShadow: false,
    );
    mount(
      'assets/models/custom_christmas_tree.glb',
      name: 'dc_xmas_tree_glb',
      position: vm.Vector3(2.55, 0.38, -2.95),
      rotY: -0.3,
      scale: 2.55,
      castShadow: false,
    );
    mount(
      'assets/models/custom_christmas_tree.glb',
      name: 'dc_desk_mini_tree_glb',
      position: vm.Vector3(0.94, _deskTopY, _deskZ - 0.19),
      rotY: 0.4,
      scale: 0.34,
      castShadow: false,
    );

    // 6. Raised Anti-Static Server Aisle Floor Plates & Architectural Ribbed Wall Panels.
    for (var i = 0; i < 4; i++) {
      final fz = -2.75 + i * 1.85;
      mount(
        'assets/models/dc_floor_panel.glb',
        name: 'dc_aisle_panel_$i',
        position: vm.Vector3(0.0, 0.315, fz),
        scaleVec: vm.Vector3(2.8, 0.24, 1.8),
        castShadow: false,
      );
    }
    for (final zPanel in [-3.0, -0.9, 1.2, 3.2]) {
      mount(
        'assets/models/dc_wall_detail.glb',
        name: 'dc_wall_rib_w_$zPanel',
        position: vm.Vector3(-_roomW * 0.5 + 0.26, 0.38, zPanel),
        rotY: math.pi * 0.5,
        scaleVec: vm.Vector3(3.4, 3.6, 1.8),
        castShadow: false,
      );
      mount(
        'assets/models/dc_wall_detail.glb',
        name: 'dc_wall_rib_e_$zPanel',
        position: vm.Vector3(_roomW * 0.5 - 0.26, 0.38, zPanel),
        rotY: -math.pi * 0.5,
        scaleVec: vm.Vector3(3.4, 3.6, 1.8),
        castShadow: false,
      );
    }

    // 7. Overhead Industrial Cooling Conduits (`dc_pipe.glb` + `dc_pipe_bend.glb`).
    for (final sx in [-2.6, 2.6]) {
      mount(
        'assets/models/dc_pipe.glb',
        name: 'dc_overhead_pipe_$sx',
        position: vm.Vector3(sx, _roomH - 0.24, -4.35),
        rotX: math.pi * 0.5,
        scaleVec: vm.Vector3(1.35, 15.0, 1.35),
        castShadow: false,
      );
      mount(
        'assets/models/dc_pipe.glb',
        name: 'dc_riser_pipe_$sx',
        position: vm.Vector3(sx, 0.38, -4.45),
        scaleVec: vm.Vector3(1.35, 8.2, 1.35),
        castShadow: false,
      );
      mount(
        'assets/models/dc_pipe_bend.glb',
        name: 'dc_pipe_bend_$sx',
        position: vm.Vector3(sx, _roomH - 0.56, -4.45),
        rotY: math.pi * 0.5,
        scale: 1.35,
        castShadow: false,
      );
    }

    // 8. Potted Entrance Plants flanking the South glass doorway.
    for (final sx in [-3.45, 3.45]) {
      mount(
        'assets/models/furn_potted_plant.glb',
        name: 'dc_portal_plant_$sx',
        position: vm.Vector3(sx, 0.38, _roomD * 0.5 - 0.55),
        scale: 1.95,
      );
    }

    await Future.wait<void>(tasks);

    // Swap out the placeholder cuboids only once the real GLBs loaded cleanly.
    if (container.children.isNotEmpty) {
      for (final oldNode in _primitiveShellSwapNodes) {
        oldNode.detach();
      }
      _primitiveShellSwapNodes.clear();
      _roomRoot.add(container);
    }
  }

  /// Bakes the 1280x720 preview of `LocalLlmStudioView` onto the 3D laptop
  /// screen texture so zooming into the laptop cross-fades cleanly into 2D.
  Future<void> bakeLaptopScreenTexture() async {
    if (_baked) return;
    _baked = true;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      const ui.Rect.fromLTWH(0, 0, 1280, 720),
    );
    paintStudioPreview(canvas, const Size(1280, 720));
    final picture = recorder.endRecording();
    final image = await picture.toImage(1280, 720);
    picture.dispose();
    try {
      final tex = await Texture2D.fromImage(
        image,
        opaque: true,
        sampling: const TextureSampling(
          mipmaps: false,
          addressMode: gpu.SamplerAddressMode.clampToEdge,
        ),
      );
      _screenMaterial.baseColorTexture = tex;
    } finally {
      image.dispose();
    }
  }

  /// Paints a crisp 1280x720 preview matching `LocalLlmStudioView` onto the
  /// Data Center operator laptop screen.
  static void paintStudioPreview(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF0F172A),
    );

    // Top app bar
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, 46),
      Paint()..color = const Color(0xFF090D16),
    );
    _drawText(
      canvas,
      'ADK Local Studio · LM Studio + Gemma 4 + Web Search',
      const Offset(24, 13),
      const TextStyle(
        color: Color(0xFFE2E8F0),
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    );

    // Left dark sidebar preview
    canvas.drawRect(
      Rect.fromLTWH(0, 46, 260, h - 46),
      Paint()..color = const Color(0xFF111827),
    );
    _drawText(
      canvas,
      'LM Studio (:1234)\ngoogle/gemma-4-e4b-it\n\nTool: web_search',
      const Offset(20, 72),
      const TextStyle(
        color: Color(0xFF6EE7B7),
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w600,
      ),
    );

    // Center bright workspace preview
    canvas.drawRect(
      Rect.fromLTWH(260, 46, w - 550, h - 46),
      Paint()..color = const Color(0xFFF8FAFC),
    );
    _drawText(
      canvas,
      '웹 검색 기반 로컬 Gemma 4 요약',
      const Offset(292, 86),
      const TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 26,
        fontWeight: FontWeight.w800,
      ),
    );
    _drawText(
      canvas,
      '1. LiteLlm(baseUrl: http://localhost:1234/v1)\n2. FunctionTool(name: web_search) 실시간 호출\n3. 한국어 Markdown 스트리밍 출력',
      const Offset(292, 140),
      const TextStyle(
        color: Color(0xFF334155),
        fontSize: 18,
        height: 1.7,
        fontWeight: FontWeight.w600,
      ),
    );

    // Right trace inspector preview
    canvas.drawRect(
      Rect.fromLTWH(w - 290, 46, 290, h - 46),
      Paint()..color = const Color(0xFF0F172A),
    );
    _drawText(
      canvas,
      'Runner Event Stream\n• Thought (gemma_dash)\n• FunctionCall: web_search\n• FunctionResponse\n• FinalText (Markdown)',
      Offset(w - 266, 72),
      const TextStyle(
        color: Color(0xFF93C5FD),
        fontSize: 15.5,
        height: 1.7,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  static void _drawText(
    Canvas canvas,
    String text,
    Offset topLeft,
    TextStyle style,
  ) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 900);
    tp.paint(canvas, topLeft);
    tp.dispose();
  }
}
