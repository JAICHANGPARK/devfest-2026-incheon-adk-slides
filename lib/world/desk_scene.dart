import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart' show Color, Size;
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../talk/intro_slides.dart';
import '../theme/deck_theme.dart';
import 'dash_mascot.dart';
import 'glb_catalog.dart';
import 'math_helpers.dart';
import 'pbr_materials.dart';
import 'shapes.dart';
import 'shot.dart';
import 'songdo_plan.dart';

/// Persistent 3-story Rooftop Cafe & Terrace (`ADK Rooftop Cafe`) situated
/// south of Central Park, topped with the presenter table and glowing 3D laptop.
///
/// The presentation opens locked squarely on the laptop's 16:9 screen showing
/// the 2D opening deck, then pulls back along a logarithmic curve into the
/// skyline while keeping the rooftop cafe and laptop continuously visible.
class DeskScene {
  DeskScene(Scene scene, CityPbrAssets pbr) {
    _build(scene, pbr);
  }

  /// World-space center of the rooftop terrace deck (`local y = 0`).
  static final vm.Vector3 deckOrigin = SongdoPlan.cafeDeckOrigin;

  static const double _buildingW = 8.4;
  static const double _buildingD = 6.8;
  static const double _tableTopY = 0.96;
  static const double _screenW = 1.04;
  static const double _screenH = 0.585; // 16:9
  static const double _lidTiltX = -0.14;
  static const double _lidOpenAngle = _lidTiltX;
  static const double _lidClosedAngle = math.pi * 0.5;
  static const double _lidCenterOffsetY = _screenH * 0.5 + 0.0225;

  static const double _fov0 = 30.0;
  static const double _fov1 = 48.0;
  static final vm.Vector3 _endEye = vm.Vector3(12.0, 80.0, 124.0);
  static final vm.Vector3 _endTarget = vm.Vector3(10.0, 2.0, 12.0);

  /// Hinge pivot and world-space center of the 16:9 laptop screen plus outward normal.
  static final vm.Vector3 _hingeLocal = vm.Vector3(0, _tableTopY + 0.038, -0.205);
  static final vm.Vector3 _screenLocal =
      _hingeLocal +
      vm.Quaternion.euler(0, _lidOpenAngle, 0)
          .rotated(vm.Vector3(0, _lidCenterOffsetY, 0));
  static final vm.Vector3 screenMid = deckOrigin + _screenLocal;
  static final vm.Vector3 screenFacing =
      vm.Quaternion.euler(0, _lidOpenAngle, 0).rotated(vm.Vector3(0, 0, 1)).normalized();

  late final Node _lidPivot;
  late final UnlitMaterial _screenMaterial;
  late final PhysicallyBasedMaterial _warmWindowGlowMat;
  late final PhysicallyBasedMaterial _pergolaBulbMat;
  late final PhysicallyBasedMaterial _lidEmblemMat;
  late final PointLight _cafeLampLight;
  late final DashInstance deskDash;
  late final Node _deckRoot;
  final List<Node> _glbSwapNodes = <Node>[];
  bool _glbsLoaded = false;

  /// Animated Dash guests lounging and working on the rooftop cafe terrace.
  final List<DashInstance> cafeDashes = <DashInstance>[];
  bool _baked = false;
  double _targetLidClose = 0.0;
  double _currentLidClose = 0.0;

  /// Current normalized lid closure (`0.0` open -> `1.0` closed).
  double get lidCloseProgress => _currentLidClose;

  /// Framing locked squarely on the 16:9 laptop screen (`progress = 0.0`).
  static Shot get screenLockShot => computeRevealShot(0.0);

  /// Destination aerial city framing (`progress = 1.0`) keeping the cafe visible.
  static Shot get revealEndShot => computeRevealShot(1.0);

  /// Finale framing back on the rooftop presenter table facing north over Songdo
  /// skyline & fireworks as the laptop lid closes to conclude the talk.
  static Shot get closingLaptopShot => Shot(
    deckOrigin + vm.Vector3(0.42, 1.48, 2.05),
    deckOrigin + vm.Vector3(-0.12, 1.66, -0.45),
    fovDegrees: 44.0,
    drift: 0.04,
  );

  /// Evaluates the logarithmic pull-back camera shot for [progress] in `[0, 1]`.
  static Shot computeRevealShot(double progress) {
    final e = smoothstep(0.0, 1.0, progress.clamp(0.0, 1.0));
    final d0 = (_screenH * 0.5) / math.tan(_fov0 * math.pi / 360.0);
    final away = _endEye - screenMid;
    final far = away.length;
    final awayDir = far > 1e-6 ? away / far : screenFacing;

    final w = smoothstep(0.15, 0.9, e);
    final dir = (screenFacing * (1.0 - w) + awayDir * w)..normalize();
    final dist = d0 * math.pow(far / d0, e);
    final eye = screenMid + dir * dist;
    final target = screenMid + (_endTarget - screenMid) * smoothstep(0.4, 1.0, e);
    final fov = _fov0 + (_fov1 - _fov0) * smoothstep(0.3, 1.0, e);

    return Shot(
      eye,
      target,
      fovDegrees: fov,
      drift: 0.3 * smoothstep(0.7, 1.0, e),
    );
  }

  void _build(Scene scene, CityPbrAssets pbr) {
    final root = Node(name: 'rooftop_desk')..position = deckOrigin.clone();
    _deckRoot = root;
    scene.add(root);

    _buildCafeBuildingShell(root, pbr);
    _buildTerraceDeckAndRailing(root);
    _buildPresenterTableAndLaptop(root);
    _buildCafePergolaAndLounge(root);
    _buildCafeDashes(root);
    _buildHolidayCorner(root);
  }

  void _buildCafeBuildingShell(Node root, CityPbrAssets pbr) {
    final w = _buildingW;
    final d = _buildingD;
    final baseY = -deckOrigin.y; // world ground y = 0.0 -> local y = -8.8

    final baseMat = WorldShapes.darkSlab(const Color(0xFF333B46), roughness: 0.72);
    final shopGlassMat = WorldShapes.pbr(const Color(0xFF1F3042), metallic: 0.52, roughness: 0.16);
    _warmWindowGlowMat = WorldShapes.pbr(
      const Color(0xFFFDE68A),
      roughness: 0.35,
      emissive: const Color(0xFFF59E0B),
      emissiveStrength: 0.32,
    );
    final warmWindowGlow = _warmWindowGlowMat;
    final trimMat = WorldShapes.darkSlab(const Color(0xFFC8BEAF), roughness: 0.70);
    final ledgeMat = WorldShapes.darkSlab(const Color(0xFFB7B0A3), roughness: 0.64);
    final signBgMat = WorldShapes.darkSlab(const Color(0xFF1E293B), roughness: 0.48);

    // Sidewalk apron on ground level around the building.
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_sidewalk_apron',
        geometry: tiledFlatRect(w + 2.0, d + 2.0, tileW: 3.0, tileD: 3.0),
        material: pbr.pavement,
        position: vm.Vector3(0, baseY + SongdoPlan.sidewalkY + 0.008, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Ground floor cafe storefront (h = 2.75m).
    const gfH = 2.75;
    const ledgeH = 0.22;
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_ground_lobby',
        geometry: CuboidGeometry(vm.Vector3(w + 0.24, gfH, d + 0.24)),
        material: baseMat,
        position: vm.Vector3(0, baseY + gfH * 0.5, 0),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_shop_glass_z',
        geometry: CuboidGeometry(vm.Vector3(w * 0.78, 1.65, d + 0.30)),
        material: shopGlassMat,
        position: vm.Vector3(0, baseY + 1.24, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_shop_glass_x',
        geometry: CuboidGeometry(vm.Vector3(w + 0.30, 1.65, d * 0.68)),
        material: shopGlassMat,
        position: vm.Vector3(0, baseY + 1.24, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    // Warm sunlit interior cafe window backing strip on north & south.
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_warm_interior',
        geometry: CuboidGeometry(vm.Vector3(w * 0.44, 0.95, d + 0.32)),
        material: warmWindowGlow,
        position: vm.Vector3(0, baseY + 1.25, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Striped teal/cream cafe cloth awnings on both North (-Z) and South (+Z) facades.
    final awningTeal = WorldShapes.darkSlab(const Color(0xFF0F766E), roughness: 0.7);
    final awningCream = WorldShapes.darkSlab(const Color(0xFFF8FAFC), roughness: 0.7);
    const awningSegs = 9;
    final segW = (w * 0.76) / awningSegs;
    for (final (prefix, zPos, yaw) in [
      ('n', -d * 0.5 - 0.38, math.pi),
      ('s', d * 0.5 + 0.38, 0.0),
    ]) {
      final awningGroup = Node(
        name: 'cafe_awning_$prefix',
        localTransform: trs(vm.Vector3(0, baseY + 2.22, zPos), rotY: yaw),
      );
      for (var s = 0; s < awningSegs; s++) {
        awningGroup.add(
          WorldShapes.meshNode(
            name: 'cafe_awning_${prefix}_$s',
            geometry: WedgeGeometry(vm.Vector3(segW - 0.015, 0.36, 0.66)),
            material: s.isEven ? awningTeal : awningCream,
            position: vm.Vector3(-w * 0.38 + (s + 0.5) * segW, 0, 0),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
      root.add(awningGroup);
    }

    // Cafe sign marquee & sidewalk A-frame menu board at ground level.
    for (final zSign in [-1.0, 1.0]) {
      root.add(
        WorldShapes.meshNode(
          name: 'cafe_sign_$zSign',
          geometry: CuboidGeometry(vm.Vector3(2.8, 0.44, 0.12)),
          material: signBgMat,
          position: vm.Vector3(0, baseY + 2.52, zSign * (d * 0.5 + 0.24)),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_a_frame_board',
        geometry: CuboidGeometry(vm.Vector3(0.46, 0.72, 0.34)),
        material: WorldShapes.pbr(const Color(0xFF1E293B), roughness: 0.65),
        position: vm.Vector3(-2.6, baseY + 0.36, -d * 0.5 - 0.58),
        rotY: 0.25,
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Mid stone belt course.
    final midY = baseY + gfH;
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_mid_ledge',
        geometry: CuboidGeometry(vm.Vector3(w + 0.42, ledgeH, d + 0.42)),
        material: ledgeMat,
        position: vm.Vector3(0, midY + ledgeH * 0.5, 0),
      ),
    );

    // Upper 2 stories (`facadeClad`) up to local y = -0.34.
    final upperBottom = midY + ledgeH; // -5.83
    final corniceBottom = -0.34;
    final upperH = corniceBottom - upperBottom; // 5.49
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_upper_facade',
        geometry: tiledFacadeBox(w, upperH, d),
        material: pbr.facadeClad,
        position: vm.Vector3(0, upperBottom, 0),
      ),
    );
    for (final sx in [-1.0, 1.0]) {
      for (final sz in [-1.0, 1.0]) {
        root.add(
          WorldShapes.meshNode(
            name: 'cafe_pilaster_${sx}_$sz',
            geometry: CuboidGeometry(vm.Vector3(0.38, upperH, 0.38)),
            material: trimMat,
            position: vm.Vector3(
              sx * (w * 0.5 - 0.04),
              upperBottom + upperH * 0.5,
              sz * (d * 0.5 - 0.04),
            ),
          ),
        );
      }
    }

    // Projecting limestone roof cornice right beneath the rooftop terrace deck.
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_roof_cornice',
        geometry: CuboidGeometry(vm.Vector3(w + 0.48, 0.24, d + 0.48)),
        material: ledgeMat,
        position: vm.Vector3(0, -0.22, 0),
      ),
    );
  }

  void _buildTerraceDeckAndRailing(Node root) {
    final deckWoodMat = WorldShapes.darkSlab(const Color(0xFFA9794E), roughness: 0.72);
    final copingMat = WorldShapes.darkSlab(const Color(0xFFE6ECF3), roughness: 0.80);
    final steelMat = WorldShapes.pbr(const Color(0xFF334155), metallic: 0.55, roughness: 0.38);
    final glassRailMat = WorldShapes.pbr(
      const Color(0xFFBAE6FD),
      metallic: 0.15,
      roughness: 0.12,
      alpha: 0.26,
    );

    final deckW = _buildingW - 0.16;
    final deckD = _buildingD - 0.16;

    // Stone perimeter slab & warm teak terrace floorboards (`top = local y 0.0`).
    root.add(
      WorldShapes.meshNode(
        name: 'terrace_stone_base',
        geometry: CuboidGeometry(vm.Vector3(_buildingW + 0.06, 0.12, _buildingD + 0.06)),
        material: copingMat,
        position: vm.Vector3(0, -0.07, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'terrace_teak_deck',
        geometry: CuboidGeometry(vm.Vector3(deckW, 0.10, deckD)),
        material: deckWoodMat,
        position: vm.Vector3(0, -0.05, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 4-sided glass balustrade + dark steel handrail & stanchions (height 0.78m).
    const railH = 0.78;
    final rx = deckW * 0.5 - 0.08;
    final rz = deckD * 0.5 - 0.08;

    for (final s in [-1.0, 1.0]) {
      // North & South rails + glass
      root.add(
        WorldShapes.meshNode(
          name: 'rail_top_z_$s',
          geometry: CuboidGeometry(vm.Vector3(deckW - 0.12, 0.055, 0.07)),
          material: steelMat,
          position: vm.Vector3(0, railH, s * rz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      root.add(
        WorldShapes.meshNode(
          name: 'rail_glass_z_$s',
          geometry: CuboidGeometry(vm.Vector3(deckW - 0.24, railH - 0.10, 0.025)),
          material: glassRailMat,
          position: vm.Vector3(0, railH * 0.5, s * rz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      // East & West rails + glass
      root.add(
        WorldShapes.meshNode(
          name: 'rail_top_x_$s',
          geometry: CuboidGeometry(vm.Vector3(0.07, 0.055, deckD - 0.12)),
          material: steelMat,
          position: vm.Vector3(s * rx, railH, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      root.add(
        WorldShapes.meshNode(
          name: 'rail_glass_x_$s',
          geometry: CuboidGeometry(vm.Vector3(0.025, railH - 0.10, deckD - 0.24)),
          material: glassRailMat,
          position: vm.Vector3(s * rx, railH * 0.5, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Stanchion posts around the perimeter.
    for (var ix = -2; ix <= 2; ix++) {
      final px = ix * (rx * 0.5);
      for (final sz in [-1.0, 1.0]) {
        root.add(
          WorldShapes.meshNode(
            name: 'post_z_${ix}_$sz',
            geometry: CuboidGeometry(vm.Vector3(0.06, railH, 0.06)),
            material: steelMat,
            position: vm.Vector3(px, railH * 0.5, sz * rz),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
    }
    for (final iz in [-1.0, 0.0, 1.0]) {
      final pz = iz * (rz * 0.5);
      for (final sx in [-1.0, 1.0]) {
        root.add(
          WorldShapes.meshNode(
            name: 'post_x_${iz}_$sx',
            geometry: CuboidGeometry(vm.Vector3(0.06, railH, 0.06)),
            material: steelMat,
            position: vm.Vector3(sx * rx, railH * 0.5, pz),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
    }
  }

  void _buildPresenterTableAndLaptop(Node root) {
    final woodMat = WorldShapes.pbr(const Color(0xFFB88454), metallic: 0.0, roughness: 0.62);
    final darkSteel = WorldShapes.pbr(const Color(0xFF334155), metallic: 0.45, roughness: 0.42);
    final laptopMetal = WorldShapes.pbr(const Color(0xFFE2E8F0), metallic: 0.72, roughness: 0.24);
    final chairMat = WorldShapes.darkSlab(const Color(0xFF475569), roughness: 0.68);
    final warmCushion = WorldShapes.darkSlab(const Color(0xFFD97706), roughness: 0.78);

    // Presenter table (`2.1 x 0.07 x 1.15`, top at `_tableTopY = 0.96`).
    root.add(
      WorldShapes.meshNode(
        name: 'desk_top',
        geometry: CuboidGeometry(vm.Vector3(2.1, 0.07, 1.15)),
        material: woodMat,
        position: vm.Vector3(0, _tableTopY - 0.035, 0),
      ),
    );
    for (final (lx, lz) in [(-0.92, -0.46), (0.92, -0.46), (-0.92, 0.46), (0.92, 0.46)]) {
      root.add(
        WorldShapes.meshNode(
          name: 'desk_leg_${lx}_$lz',
          geometry: CuboidGeometry(vm.Vector3(0.07, _tableTopY - 0.07, 0.07)),
          material: darkSteel,
          position: vm.Vector3(lx, (_tableTopY - 0.07) * 0.5, lz),
        ),
      );
    }

    // Flanking presenter terrace chairs at `x = ±1.35` (clear of center reveal line).
    for (final sx in [-1.0, 1.0]) {
      final cx = sx * 1.32;
      final chair = Node(
        name: 'desk_chair_$sx',
        localTransform: trs(vm.Vector3(cx, 0, 0.05), rotY: -sx * 1.25),
      );
      _glbSwapNodes.add(chair);
      chair.add(
        WorldShapes.meshNode(
          name: 'chair_seat_$sx',
          geometry: CuboidGeometry(vm.Vector3(0.50, 0.06, 0.50)),
          material: warmCushion,
          position: vm.Vector3(0, 0.48, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      chair.add(
        WorldShapes.meshNode(
          name: 'chair_back_$sx',
          geometry: CuboidGeometry(vm.Vector3(0.50, 0.44, 0.06)),
          material: chairMat,
          position: vm.Vector3(0, 0.72, -0.22),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      chair.add(
        WorldShapes.meshNode(
          name: 'chair_pedestal_$sx',
          geometry: CylinderGeometry(bottomRadius: 0.18, topRadius: 0.05, height: 0.46, radialSegments: 12),
          material: darkSteel,
          position: vm.Vector3(0, 0.23, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      root.add(chair);
    }

    // Latte mug + espresso coaster + notebook + presenter clicker on the table.
    final mugNode = WorldShapes.meshNode(
      name: 'coffee_mug',
      geometry: CylinderGeometry(bottomRadius: 0.065, topRadius: 0.07, height: 0.14, radialSegments: 20),
      material: WorldShapes.pbr(const Color(0xFFF8FAFC), roughness: 0.22),
      position: vm.Vector3(-0.74, _tableTopY + 0.07, 0.18),
    );
    final coffeeSurfaceNode = WorldShapes.meshNode(
      name: 'coffee_surface',
      geometry: CylinderGeometry(bottomRadius: 0.058, topRadius: 0.058, height: 0.01, radialSegments: 16),
      material: WorldShapes.darkSlab(const Color(0xFF5C3A21), roughness: 0.35),
      position: vm.Vector3(-0.74, _tableTopY + 0.138, 0.18),
      shadowMode: ShadowCastingMode.off,
    );
    _glbSwapNodes.addAll(<Node>[mugNode, coffeeSurfaceNode]);
    root.add(mugNode);
    root.add(coffeeSurfaceNode);
    root.add(
      WorldShapes.meshNode(
        name: 'notebook',
        geometry: CuboidGeometry(vm.Vector3(0.28, 0.022, 0.36)),
        material: WorldShapes.pbr(const Color(0xFF1E3A5F), roughness: 0.7),
        position: vm.Vector3(0.76, _tableTopY + 0.011, 0.10),
        rotY: -0.22,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'clicker',
        geometry: CuboidGeometry(vm.Vector3(0.055, 0.022, 0.18)),
        material: darkSteel,
        position: vm.Vector3(0.52, _tableTopY + 0.011, 0.32),
        rotY: 0.18,
      ),
    );

    // Mini Dash desk figurine perched beside the laptop.
    deskDash = DashMascot.create(
      name: 'desk_dash',
      position: vm.Vector3(-0.76, _tableTopY, -0.22),
      rotY: 0.38,
      scale: 0.27,
      withHalo: false,
    );
    root.add(deskDash.root);

    // Hero brushed-aluminum 16:9 laptop.
    root.add(
      WorldShapes.meshNode(
        name: 'laptop_base',
        geometry: CuboidGeometry(vm.Vector3(_screenW + 0.05, 0.026, 0.66)),
        material: laptopMetal,
        position: vm.Vector3(0, _tableTopY + 0.013, 0.11),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'laptop_keyboard',
        geometry: CuboidGeometry(vm.Vector3(_screenW - 0.08, 0.006, 0.34)),
        material: darkSteel,
        position: vm.Vector3(0, _tableTopY + 0.028, 0.02),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'laptop_trackpad',
        geometry: CuboidGeometry(vm.Vector3(0.26, 0.004, 0.16)),
        material: WorldShapes.pbr(const Color(0xFFCBD5E1), metallic: 0.4, roughness: 0.35),
        position: vm.Vector3(0, _tableTopY + 0.027, 0.28),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Laptop hinge barrel + hinged lid + upright 16:9 screen quad facing +Z.
    root.add(
      WorldShapes.meshNode(
        name: 'laptop_hinge',
        geometry: CylinderGeometry(
          bottomRadius: 0.015,
          topRadius: 0.015,
          height: _screenW - 0.14,
          radialSegments: 12,
        ),
        material: darkSteel,
        position: _hingeLocal,
        rotZ: math.pi * 0.5,
      ),
    );

    _lidPivot = Node(
      name: 'laptop_lid',
      localTransform: trs(_hingeLocal, rotX: _lidOpenAngle),
    );
    _lidPivot.add(
      WorldShapes.meshNode(
        name: 'laptop_lid_shell',
        geometry: CuboidGeometry(vm.Vector3(_screenW + 0.05, _screenH + 0.045, 0.02)),
        material: laptopMetal,
        position: vm.Vector3(0, _lidCenterOffsetY, -0.013),
      ),
    );

    _lidEmblemMat = WorldShapes.pbr(
      DeckPalette.cyan,
      metallic: 0.45,
      roughness: 0.25,
      emissive: DeckPalette.cyan,
      emissiveStrength: 0.4,
    );
    _lidPivot.add(
      WorldShapes.meshNode(
        name: 'laptop_lid_emblem',
        geometry: CuboidGeometry(vm.Vector3(0.11, 0.11, 0.005)),
        material: _lidEmblemMat,
        position: vm.Vector3(0, _lidCenterOffsetY, -0.025),
        rotZ: math.pi * 0.25,
        shadowMode: ShadowCastingMode.off,
      ),
    );

    _screenMaterial = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(1, 1, 1, 1);
    _lidPivot.add(
      Node(
        name: 'laptop_screen',
        localTransform: trs(vm.Vector3(0, _lidCenterOffsetY, 0.0)),
        mesh: Mesh(_buildScreenQuad(_screenW, _screenH), _screenMaterial),
      )..shadowCastingMode = ShadowCastingMode.off,
    );
    root.add(_lidPivot);

    // Warm overhead rooftop cafe lamp that brightens during evening/night scenes.
    _cafeLampLight = PointLight(
      color: linRgb(const Color(0xFFFFCF8B)),
      intensity: 0.0,
      range: 14.0,
    );
    root.add(
      Node(
        name: 'cafe_night_lamp',
        localTransform: trs(vm.Vector3(0.35, 2.25, 0.35)),
      )..addComponent(PointLightComponent(_cafeLampLight)),
    );
  }

  void _buildCafePergolaAndLounge(Node root) {
    final cedarMat = WorldShapes.darkSlab(const Color(0xFF8C5A32), roughness: 0.72);
    final counterMat = WorldShapes.darkSlab(const Color(0xFF28323F), roughness: 0.55);
    final stoneTopMat = WorldShapes.darkSlab(const Color(0xFFE2E8F0), roughness: 0.45);
    final stairwellMat = WorldShapes.darkSlab(const Color(0xFFD5DCE4), roughness: 0.78);
    final foliageMat = WorldShapes.darkSlab(const Color(0xFF3F8F46), roughness: 0.85);
    final planterMat = WorldShapes.darkSlab(const Color(0xFF7C4D2B), roughness: 0.76);
    final espressoChrome = WorldShapes.pbr(const Color(0xFFCBD5E1), metallic: 0.78, roughness: 0.22);
    _pergolaBulbMat = WorldShapes.pbr(
      const Color(0xFFFEF08A),
      roughness: 0.25,
      emissive: const Color(0xFFFBBF24),
      emissiveStrength: 1.1,
    );
    final bulbMat = _pergolaBulbMat;

    // 1. East side (+X): Stairwell access penthouse (`local x = +3.0, z = +1.9`).
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_stairwell_box',
        geometry: CuboidGeometry(vm.Vector3(1.6, 1.85, 1.65)),
        material: stairwellMat,
        position: vm.Vector3(3.05, 0.925, 1.95),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_stairwell_cap',
        geometry: CuboidGeometry(vm.Vector3(1.75, 0.14, 1.8)),
        material: counterMat,
        position: vm.Vector3(3.05, 1.90, 1.95),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 2. East side (+X): Rooftop Espresso Bar Counter + Cedar Pergola (`x = +2.2..3.7, z = -2.6..+0.7`).
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_bar_counter',
        geometry: CuboidGeometry(vm.Vector3(0.95, 1.02, 2.55)),
        material: counterMat,
        position: vm.Vector3(3.12, 0.51, -1.05),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_bar_stone_top',
        geometry: CuboidGeometry(vm.Vector3(1.06, 0.08, 2.66)),
        material: stoneTopMat,
        position: vm.Vector3(3.12, 1.05, -1.05),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    // Espresso machine & pastry cloche on bar top.
    final espressoNode = WorldShapes.meshNode(
      name: 'cafe_espresso_machine',
      geometry: CuboidGeometry(vm.Vector3(0.42, 0.42, 0.56)),
      material: espressoChrome,
      position: vm.Vector3(3.18, 1.30, -1.45),
    );
    _glbSwapNodes.add(espressoNode);
    root.add(espressoNode);
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_pastry_dome',
        geometry: SphereGeometry(radius: 0.18, segments: 12, rings: 8),
        material: WorldShapes.pbr(const Color(0xFFE0F2FE), alpha: 0.45, roughness: 0.15),
        position: vm.Vector3(3.10, 1.24, -0.45),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Cedar pergola frame + warm Edison light bulbs over the espresso bar.
    const pergolaH = 2.42;
    for (final (px, pz) in [(2.25, -2.55), (3.72, -2.55), (2.25, 0.55), (3.72, 0.55)]) {
      root.add(
        WorldShapes.meshNode(
          name: 'pergola_post_${px}_$pz',
          geometry: CuboidGeometry(vm.Vector3(0.11, pergolaH, 0.11)),
          material: cedarMat,
          position: vm.Vector3(px, pergolaH * 0.5, pz),
        ),
      );
    }
    for (final px in [2.25, 3.72]) {
      root.add(
        WorldShapes.meshNode(
          name: 'pergola_beam_x_$px',
          geometry: CuboidGeometry(vm.Vector3(0.12, 0.14, 3.40)),
          material: cedarMat,
          position: vm.Vector3(px, pergolaH, -1.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    for (var s = 0; s < 6; s++) {
      final sz = -2.45 + s * 0.58;
      root.add(
        WorldShapes.meshNode(
          name: 'pergola_slat_$s',
          geometry: CuboidGeometry(vm.Vector3(1.82, 0.10, 0.08)),
          material: cedarMat,
          position: vm.Vector3(2.98, pergolaH + 0.10, sz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      root.add(
        WorldShapes.meshNode(
          name: 'pergola_bulb_$s',
          geometry: SphereGeometry(radius: 0.055, segments: 8, rings: 6),
          material: bulbMat,
          position: vm.Vector3(2.58 + (s.isEven ? 0.0 : 0.45), pergolaH - 0.10, sz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // 3. West side (-X): Outdoor bistro lounge + striped patio umbrella.
    final bistroX = -2.75;
    final bistroZ = -0.85;
    final bistroTop = WorldShapes.meshNode(
      name: 'bistro_table_top',
      geometry: CylinderGeometry(bottomRadius: 0.54, topRadius: 0.54, height: 0.06, radialSegments: 20),
      material: stoneTopMat,
      position: vm.Vector3(bistroX, 0.74, bistroZ),
    );
    final bistroLeg = WorldShapes.meshNode(
      name: 'bistro_table_leg',
      geometry: CylinderGeometry(bottomRadius: 0.22, topRadius: 0.04, height: 0.71, radialSegments: 14),
      material: counterMat,
      position: vm.Vector3(bistroX, 0.355, bistroZ),
      shadowMode: ShadowCastingMode.off,
    );
    _glbSwapNodes.addAll(<Node>[bistroTop, bistroLeg]);
    root.add(bistroTop);
    root.add(bistroLeg);
    // Patio parasol umbrella rising above the bistro table.
    final pPole = WorldShapes.meshNode(
      name: 'parasol_pole',
      geometry: CylinderGeometry(bottomRadius: 0.032, topRadius: 0.028, height: 2.38, radialSegments: 10),
      material: counterMat,
      position: vm.Vector3(bistroX, 1.19, bistroZ),
      shadowMode: ShadowCastingMode.off,
    );
    final pCanopy = WorldShapes.meshNode(
      name: 'parasol_canopy',
      geometry: CylinderGeometry(
        bottomRadius: 1.28,
        topRadius: 0.08,
        height: 0.48,
        radialSegments: 16,
      ),
      material: WorldShapes.pbr(DeckPalette.coral, roughness: 0.65),
      position: vm.Vector3(bistroX, 2.38, bistroZ),
    );
    final pTrim = WorldShapes.meshNode(
      name: 'parasol_trim',
      geometry: CylinderGeometry(bottomRadius: 1.29, topRadius: 1.27, height: 0.08, radialSegments: 16),
      material: WorldShapes.pbr(const Color(0xFFF8FAFC), roughness: 0.65),
      position: vm.Vector3(bistroX, 2.13, bistroZ),
      shadowMode: ShadowCastingMode.off,
    );
    _glbSwapNodes.addAll(<Node>[pPole, pCanopy, pTrim]);
    root.add(pPole);
    root.add(pCanopy);
    root.add(pTrim);

    // 4. Planter boxes with greenery framing the rooftop terrace corners.
    for (final (idx, px, pz) in [
      (0, -3.55, -2.75),
      (1, -1.95, -2.85),
      (2, -3.55, 2.65),
      (3, 1.65, -2.85),
    ]) {
      root.add(
        WorldShapes.meshNode(
          name: 'terrace_planter_$idx',
          geometry: CuboidGeometry(vm.Vector3(0.85, 0.42, 0.46)),
          material: planterMat,
          position: vm.Vector3(px, 0.21, pz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      final shrubA = WorldShapes.meshNode(
        name: 'terrace_shrub_${idx}_a',
        geometry: SphereGeometry(radius: 0.26, segments: 10, rings: 8),
        material: foliageMat,
        position: vm.Vector3(px - 0.16, 0.56, pz),
        shadowMode: ShadowCastingMode.off,
      );
      final shrubB = WorldShapes.meshNode(
        name: 'terrace_shrub_${idx}_b',
        geometry: SphereGeometry(radius: 0.22, segments: 10, rings: 8),
        material: foliageMat,
        position: vm.Vector3(px + 0.18, 0.52, pz),
        shadowMode: ShadowCastingMode.off,
      );
      _glbSwapNodes.addAll(<Node>[shrubA, shrubB]);
      root.add(shrubA);
      root.add(shrubB);
    }
  }

  void _buildCafeDashes(Node root) {
    final barista = DashMascot.create(
      name: 'cafe_dash_barista',
      position: vm.Vector3(2.25, 0.02, -1.05),
      rotY: -math.pi * 0.55,
      scale: 0.72,
      scarfColor: DeckPalette.emerald,
      withHalo: false,
      phaseOffset: 0.6,
    );
    final guest = DashMascot.create(
      name: 'cafe_dash_guest',
      position: vm.Vector3(-2.05, 0.02, -1.75),
      rotY: math.pi * 0.85,
      scale: 0.74,
      scarfColor: DeckPalette.amber,
      withHalo: false,
      phaseOffset: 2.1,
    );
    for (final d in [barista, guest]) {
      root.add(d.root);
      cafeDashes.add(d);
    }
  }

  void _buildHolidayCorner(Node root) {
    final trunkMat = WorldShapes.darkSlab(const Color(0xFF6B4226), roughness: 0.85);
    final pineMat = WorldShapes.pbr(const Color(0xFF14532D), roughness: 0.76);
    final snowMat = WorldShapes.pbr(const Color(0xFFF8FAFC), roughness: 0.45);
    final goldGlow = WorldShapes.pbr(
      const Color(0xFFFBBF24),
      metallic: 0.35,
      roughness: 0.22,
      emissive: const Color(0xFFF59E0B),
      emissiveStrength: 1.4,
    );
    final redGlow = WorldShapes.pbr(
      const Color(0xFFEF4444),
      metallic: 0.25,
      roughness: 0.24,
      emissive: const Color(0xFFDC2626),
      emissiveStrength: 1.4,
    );
    final cyanGlow = WorldShapes.pbr(
      const Color(0xFF38BDF8),
      metallic: 0.28,
      roughness: 0.22,
      emissive: const Color(0xFF0EA5E9),
      emissiveStrength: 1.4,
    );
    final greenMat = WorldShapes.pbr(const Color(0xFF16A34A), roughness: 0.42);
    final baubles = <PhysicallyBasedMaterial>[goldGlow, redGlow, cyanGlow];

    // 1. Cozy 1.75m rooftop terrace Christmas tree + gift boxes in front-east corner
    final cornerTree = Node(
      name: 'cafe_holiday_tree',
      localTransform: trs(vm.Vector3(2.65, 0.0, 2.05)),
    );
    cornerTree.add(
      WorldShapes.meshNode(
        name: 'cafe_tree_trunk',
        geometry: CylinderGeometry(bottomRadius: 0.11, topRadius: 0.09, height: 0.28, radialSegments: 10),
        material: trunkMat,
        position: vm.Vector3(0, 0.14, 0),
      ),
    );
    for (var t = 0; t < 3; t++) {
      final r = 0.56 - t * 0.14;
      final h = 0.56 - t * 0.06;
      final y = 0.48 + t * 0.40;
      cornerTree.add(
        WorldShapes.meshNode(
          name: 'cafe_tree_tier_$t',
          geometry: CylinderGeometry(bottomRadius: r, topRadius: r * 0.14, height: h, radialSegments: 14),
          material: pineMat,
          position: vm.Vector3(0, y, 0),
        ),
      );
      cornerTree.add(
        WorldShapes.meshNode(
          name: 'cafe_tree_snow_$t',
          geometry: TorusGeometry(radius: r * 0.92, tubeRadius: 0.025, radialSegments: 16),
          material: snowMat,
          position: vm.Vector3(0, y - h * 0.42, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    for (var b = 0; b < 9; b++) {
      final u = (b + 0.5) / 9.0;
      final a = b * 2.1;
      final r = (0.50 * (1.0 - u * 0.72)).clamp(0.12, 0.52);
      cornerTree.add(
        WorldShapes.meshNode(
          name: 'cafe_tree_bauble_$b',
          geometry: SphereGeometry(radius: 0.045, segments: 6, rings: 5),
          material: baubles[b % baubles.length],
          position: vm.Vector3(math.cos(a) * r, 0.36 + u * 1.15, math.sin(a) * r),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    cornerTree.add(
      WorldShapes.meshNode(
        name: 'cafe_tree_star',
        geometry: CuboidGeometry(vm.Vector3(0.18, 0.18, 0.06)),
        material: goldGlow,
        position: vm.Vector3(0, 1.72, 0),
        rotZ: math.pi * 0.25,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final (idx, gx, gz, sz, mat) in <(int, double, double, double, PhysicallyBasedMaterial)>[
      (0, -0.34, 0.30, 0.26, redGlow),
      (1, 0.34, 0.26, 0.22, greenMat),
      (2, 0.04, -0.38, 0.24, goldGlow),
    ]) {
      cornerTree.add(
        WorldShapes.meshNode(
          name: 'cafe_tree_gift_$idx',
          geometry: CuboidGeometry(vm.Vector3(sz, sz * 0.8, sz)),
          material: mat,
          position: vm.Vector3(gx, sz * 0.4, gz),
          rotY: idx * 0.5,
        ),
      );
    }
    _glbSwapNodes.add(cornerTree);
    root.add(cornerTree);

    // 2. Tiny 0.26m desktop mini Christmas tree & miniature gift beside presenter laptop
    final deskTree = Node(
      name: 'desk_mini_xmas_tree',
      localTransform: trs(vm.Vector3(0.84, _tableTopY, -0.32)),
    );
    deskTree.add(
      WorldShapes.meshNode(
        name: 'desk_tree_cone',
        geometry: CylinderGeometry(bottomRadius: 0.085, topRadius: 0.012, height: 0.24, radialSegments: 12),
        material: pineMat,
        position: vm.Vector3(0, 0.12, 0),
      ),
    );
    deskTree.add(
      WorldShapes.meshNode(
        name: 'desk_tree_star',
        geometry: CuboidGeometry(vm.Vector3(0.045, 0.045, 0.02)),
        material: goldGlow,
        position: vm.Vector3(0, 0.26, 0),
        rotZ: math.pi * 0.25,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    deskTree.add(
      WorldShapes.meshNode(
        name: 'desk_mini_gift',
        geometry: CuboidGeometry(vm.Vector3(0.075, 0.06, 0.075)),
        material: redGlow,
        position: vm.Vector3(-0.10, 0.03, 0.06),
        rotY: 0.35,
      ),
    );
    _glbSwapNodes.add(deskTree);
    root.add(deskTree);

    // 3. Snow ledges along rooftop coping edges, planter snow caps & corner snowdrifts
    for (final sx in [-4.12, 4.12]) {
      root.add(
        WorldShapes.meshNode(
          name: 'cafe_coping_snow_x_$sx',
          geometry: CuboidGeometry(vm.Vector3(0.22, 0.10, _buildingD - 0.12)),
          material: snowMat,
          position: vm.Vector3(sx, 0.04, 0.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    root.add(
      WorldShapes.meshNode(
        name: 'cafe_coping_snow_z_north',
        geometry: CuboidGeometry(vm.Vector3(_buildingW - 0.12, 0.10, 0.22)),
        material: snowMat,
        position: vm.Vector3(0.0, 0.04, -3.32),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final (idx, px, pz) in const <(int, double, double)>[
      (0, -3.55, -2.75),
      (1, -1.95, -2.85),
      (2, -3.55, 2.65),
      (3, 1.65, -2.85),
    ]) {
      root.add(
        WorldShapes.meshNode(
          name: 'cafe_planter_snow_$idx',
          geometry: CuboidGeometry(vm.Vector3(0.88, 0.08, 0.48)),
          material: snowMat,
          position: vm.Vector3(px, 0.46, pz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    for (final (idx, dx, dz, rx, rz) in const <(int, double, double, double, double)>[
      (0, 2.20, 2.35, 0.48, 0.36),
      (1, 3.10, 1.75, 0.44, 0.34),
    ]) {
      final drift = WorldShapes.meshNode(
        name: 'cafe_snow_drift_$idx',
        geometry: SphereGeometry(radius: 1.0, segments: 10, rings: 7),
        material: snowMat,
        position: vm.Vector3(dx, 0.02, dz),
        shadowMode: ShadowCastingMode.off,
      )..scale = vm.Vector3(rx, 0.14, rz);
      root.add(drift);
    }
  }

  /// Sets the target normalized closure (`0.0` open -> `1.0` flat closed) of
  /// the rooftop laptop lid. When [immediate] is true, snaps immediately.
  void setLidCloseTarget(double progress, {bool immediate = false}) {
    _targetLidClose = progress.clamp(0.0, 1.0);
    if (immediate) {
      _currentLidClose = _targetLidClose;
      _applyLidTransform();
    }
  }

  /// Smoothly animates the hinged laptop lid and dims the screen while closing.
  void updateLid(double dt) {
    _currentLidClose = approach(_currentLidClose, _targetLidClose, 8.5, dt);
    _applyLidTransform();
  }

  void _applyLidTransform() {
    final angle =
        _lidOpenAngle + (_lidClosedAngle - _lidOpenAngle) * _currentLidClose;
    _lidPivot.localTransform = trs(_hingeLocal, rotX: angle);

    final dim = 1.0 - 0.94 * smoothstep(0.35, 0.85, _currentLidClose);
    _screenMaterial.baseColorFactor = vm.Vector4(dim, dim, dim, 1.0);
    _lidEmblemMat.emissiveStrength = 0.4 + 1.8 * _currentLidClose;
  }

  /// Adjusts rooftop Edison string bulbs, lobby glow, and presenter table lamp
  /// for the current [nightFactor] (`0.0` daylight -> `1.0` evening/night).
  void setNightGlow(double nightFactor) {
    final n = nightFactor.clamp(0.0, 1.0);
    _pergolaBulbMat.emissiveStrength = 0.7 + 3.5 * n;
    _warmWindowGlowMat.emissiveStrength = 0.25 + 2.15 * n;
    _cafeLampLight.intensity = 16.0 * n;
  }

  /// Replaces placeholder cafe chairs, mug, espresso machine, parasol, and
  /// shrubs with sculpted `.glb` models from [GlbCatalog].
  Future<void> loadGlbAssets(GlbCatalog catalog) async {
    if (_glbsLoaded) return;
    _glbsLoaded = true;

    final container = Node(name: 'cafe_glb_props');
    final tasks = <Future<void>>[];

    void mountCenteredChair(
      String name,
      vm.Vector3 pos,
      double rotY,
      double scale,
    ) {
      tasks.add(
        catalog
            .instantiate(
              'assets/models/furn_chair_cafe.glb',
              name: '${name}_mesh',
              position: vm.Vector3(-0.10, 0.0, 0.10),
              castShadow: false,
            )
            .then((inner) {
              if (inner == null) return;
              container.add(
                Node(
                  name: name,
                  localTransform: trs(
                    pos,
                    rotY: rotY,
                    scale: vm.Vector3.all(scale),
                  ),
                )..add(inner),
              );
            }),
      );
    }

    void mount(
      String asset, {
      required String name,
      required vm.Vector3 position,
      double rotY = 0.0,
      double scale = 1.0,
      bool castShadow = false,
    }) {
      tasks.add(
        catalog
            .instantiate(
              asset,
              name: name,
              position: position,
              rotY: rotY,
              scale: scale,
              castShadow: castShadow,
            )
            .then((n) {
              if (n != null) container.add(n);
            }),
      );
    }

    // 1. Flanking presenter terrace chairs (`furn_chair_cafe.glb`).
    for (final sx in [-1.0, 1.0]) {
      mountCenteredChair(
        'cafe_presenter_chair_glb_$sx',
        vm.Vector3(sx * 1.32, 0.0, 0.05),
        -sx * 1.25,
        1.9,
      );
    }

    // 2. Coffee cup & croissant on the presenter table (`y = _tableTopY = 0.96`).
    mount(
      'assets/models/food_cup_coffee.glb',
      name: 'cafe_presenter_cup_glb',
      position: vm.Vector3(-0.74, _tableTopY, 0.18),
      rotY: 0.35,
      scale: 0.56,
    );
    mount(
      'assets/models/food_croissant.glb',
      name: 'cafe_presenter_croissant_glb',
      position: vm.Vector3(-0.54, _tableTopY, 0.25),
      rotY: -0.45,
      scale: 0.36,
    );

    // 3. Sculpted espresso machine on the bar stone counter (`y = 1.09`).
    mount(
      'assets/models/furn_coffee_machine.glb',
      name: 'cafe_espresso_glb',
      position: vm.Vector3(3.02, 1.09, -1.25),
      rotY: -math.pi * 0.5,
      scale: 2.2,
    );

    // 4. West bistro round table, patio parasol & two lounge chairs.
    tasks.add(
      catalog
          .instantiate(
            'assets/models/furn_table_round.glb',
            name: 'cafe_bistro_table_mesh',
            position: vm.Vector3(-0.35, 0.27, 0.40),
            castShadow: true,
          )
          .then((inner) {
            if (inner == null) return;
            container.add(
              Node(
                name: 'cafe_bistro_table_glb',
                localTransform: trs(
                  vm.Vector3(-2.75, 0.0, -0.85),
                  scale: vm.Vector3.all(1.95),
                ),
              )..add(inner),
            );
          }),
    );
    mount(
      'assets/models/prop_parasol.glb',
      name: 'cafe_parasol_glb',
      position: vm.Vector3(-2.75, 0.0, -0.85),
      rotY: 0.3,
      scale: 6.0,
      castShadow: true,
    );
    mount(
      'assets/models/custom_christmas_tree.glb',
      name: 'cafe_holiday_tree_glb',
      position: vm.Vector3(2.65, 0.0, 2.05),
      rotY: 0.45,
      scale: 1.75,
    );
    mount(
      'assets/models/custom_christmas_tree.glb',
      name: 'desk_mini_xmas_tree_glb',
      position: vm.Vector3(0.84, _tableTopY, -0.32),
      rotY: -0.35,
      scale: 0.26,
    );
    mountCenteredChair(
      'cafe_bistro_chair_l',
      vm.Vector3(-3.45, 0.0, -0.85),
      math.pi * 0.5,
      1.85,
    );
    mountCenteredChair(
      'cafe_bistro_chair_r',
      vm.Vector3(-2.05, 0.0, -0.85),
      -math.pi * 0.5,
      1.85,
    );

    // 5. Potted foliage & small plants atop the 4 terrace planter boxes (`y = 0.42`).
    for (final (idx, px, pz) in [
      (0, -3.55, -2.75),
      (1, -1.95, -2.85),
      (2, -3.55, 2.65),
      (3, 1.65, -2.85),
    ]) {
      mount(
        'assets/models/furn_potted_plant.glb',
        name: 'cafe_planter_tall_$idx',
        position: vm.Vector3(px - 0.16, 0.42, pz),
        rotY: idx * 0.8,
        scale: 1.55,
      );
      mount(
        'assets/models/furn_plant_small.glb',
        name: 'cafe_planter_small_$idx',
        position: vm.Vector3(px + 0.18, 0.42, pz),
        rotY: -idx * 0.6,
        scale: 2.2,
      );
    }

    await Future.wait<void>(tasks);

    if (container.children.isNotEmpty) {
      for (final oldNode in _glbSwapNodes) {
        oldNode.detach();
      }
      _glbSwapNodes.clear();
      _deckRoot.add(container);
    }
  }

  /// Renders the final 2D intro slide onto a 1600x900 GPU texture and binds it
  /// to the 3D laptop screen so the 2D->3D zoom-out transition is seamless.
  Future<void> bakeSlideTexture() async {
    if (_baked) return;
    _baked = true;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      const ui.Rect.fromLTWH(0, 0, 1600, 900),
    );
    IntroSlides.paint(
      canvas,
      const Size(1600, 900),
      IntroSlides.count - 1,
      999.0,
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(1600, 900);
    picture.dispose();
    try {
      final texture = await Texture2D.fromImage(
        image,
        opaque: true,
        sampling: const TextureSampling(
          mipmaps: false,
          addressMode: gpu.SamplerAddressMode.clampToEdge,
        ),
      );
      _screenMaterial.baseColorTexture = texture;
    } finally {
      image.dispose();
    }
  }

  /// Builds a +Z facing quad with upright UVs matching `flutter_scene`'s
  /// camera basis (screen-left = +X, screen-right = -X when looking -Z).
  static MeshGeometry _buildScreenQuad(double w, double h) {
    final hw = w * 0.5;
    final hh = h * 0.5;
    final positions = Float32List.fromList([
      hw, -hh, 0.0, // bottom-left on screen
      -hw, -hh, 0.0, // bottom-right on screen
      -hw, hh, 0.0, // top-right on screen
      hw, hh, 0.0, // top-left on screen
    ]);
    final normals = Float32List.fromList([
      0, 0, 1,
      0, 0, 1,
      0, 0, 1,
      0, 0, 1,
    ]);
    final texCoords = Float32List.fromList([
      0, 1,
      1, 1,
      1, 0,
      0, 0,
    ]);
    return MeshGeometry.fromArrays(
      positions: positions,
      normals: normals,
      texCoords: texCoords,
      indices: const [0, 3, 1, 3, 2, 1],
    );
  }
}
