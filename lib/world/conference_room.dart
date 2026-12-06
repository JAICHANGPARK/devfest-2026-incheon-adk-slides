import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'dash_mascot.dart';
import 'desk_scene.dart';
import 'flutter_phone_app.dart';
import 'glb_catalog.dart';
import 'math_helpers.dart';
import 'pbr_materials.dart';
import 'shapes.dart';
import 'shot.dart';
import 'songdo_plan.dart';

/// Standalone glass-fronted 3D ADK Conference Hall in Songdo where team Dashes
/// gather around a long oak table facing a glowing 16:9 presentation monitor.
///
/// Pages 10-13 smoothly fly into this hall, pause to frame the meeting table
/// and Dash team, zoom into the 16:9 wall monitor (`01 Agent`), and cross-fade
/// seamlessly into the crisp interactive 2D `AdkDeepDiveSlide`.
class ConferenceRoomScene {
  ConferenceRoomScene(Scene scene, CityPbrAssets pbr) {
    _build(scene, pbr);
  }

  static final vm.Vector3 origin = SongdoPlan.conferenceHallCenter;

  static const double screenW = 4.64;
  static const double screenH = 2.61;
  static final vm.Vector3 _screenLocalPos = vm.Vector3(0.0, 3.05, -4.46);
  static final vm.Vector3 screenMid = origin + _screenLocalPos;

  static const double fov0 = 34.0;
  static const double _doorwayFov = 42.0;

  final UnlitMaterial _monitorMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  /// Presenter Dash (index 0) and 6 seated/perched meeting team Dashes (1..6).
  final List<DashInstance> conferenceDashes = <DashInstance>[];
  final List<Node> _glbSwapNodes = <Node>[];
  late final Node _roomRoot;
  Texture2D? _entryMonitorTexture;
  Texture2D? _exitMonitorTexture;
  bool _glbsLoaded = false;
  bool _baked = false;

  /// Framing locked squarely on the 16:9 conference room monitor (`progress = 1.0`).
  static Shot get monitorLockShot => computeEntryShot(1.0);

  /// Switches the conference room monitor GPU texture between the entry page
  /// (`01 Agent`, pages `0..2`) and the exit page (`04 Runner · Event`, page `3`).
  void showMonitorPage(int deepDivePage) {
    final target =
        deepDivePage >= 4 ? _exitMonitorTexture : _entryMonitorTexture;
    if (target != null) {
      _monitorMaterial.baseColorTexture = target;
    }
  }

  /// Evaluates a smooth exit flight pulling straight out from the north
  /// conference monitor through the open south doorway (`p <= 0.45`) and arcing
  /// gracefully over the west side of the building into [destShot].
  static Shot computeExitShot(double progress, Shot destShot) {
    final p = progress.clamp(0.0, 1.0);
    final startEye = monitorLockShot.eye;
    final doorwayOutEye = origin + vm.Vector3(0.4, 4.1, 12.2);

    if (p <= 0.45) {
      final u = smoothstep(0.0, 1.0, p / 0.45);
      final eye = startEye * (1.0 - u) + doorwayOutEye * u;
      final fov = fov0 + (44.0 - fov0) * u;
      return Shot(eye, screenMid, fovDegrees: fov, drift: 0.0);
    }

    final v = smoothstep(0.0, 1.0, (p - 0.45) / 0.55);
    final inv = 1.0 - v;
    final controlEye = vm.Vector3(-44.5, 16.5, 32.0);
    final eye =
        doorwayOutEye * (inv * inv) +
        controlEye * (2.0 * inv * v) +
        destShot.eye * (v * v);
    final target = screenMid * (1.0 - v) + destShot.target * v;
    final fov = 44.0 + (destShot.fovDegrees - 44.0) * v;
    return Shot(eye, target, fovDegrees: fov, drift: 0.0);
  }

  /// Evaluates a continuous 2-phase curved flight starting seamlessly from Page 9's
  /// aerial city overview (`DeskScene.revealEndShot`), descending to the open
  /// glass south entrance (`doorwayEye`), and gliding straight through the
  /// meeting aisle into the glowing north monitor (`endEye`).
  static Shot computeEntryShot(double progress) {
    final p = progress.clamp(0.0, 1.0);
    final d0 = (screenH * 0.5) / math.tan(fov0 * math.pi / 360.0);

    final startShot = DeskScene.revealEndShot;
    final doorwayEye = origin + vm.Vector3(0.5, 3.35, 8.2);
    final endEye = screenMid + vm.Vector3(0.0, 0.0, d0);

    if (p <= 0.58) {
      final u = smoothstep(0.0, 1.0, p / 0.58);
      final inv = 1.0 - u;
      final controlEye = vm.Vector3(-18.0, 32.0, 64.0);
      final eye =
          startShot.eye * (inv * inv) +
          controlEye * (2.0 * inv * u) +
          doorwayEye * (u * u);
      final target = startShot.target * (1.0 - u) + screenMid * u;
      final fov =
          startShot.fovDegrees + (_doorwayFov - startShot.fovDegrees) * u;
      return Shot(eye, target, fovDegrees: fov, drift: 0.0);
    }

    final v = smoothstep(0.0, 1.0, (p - 0.58) / 0.42);
    final eye = doorwayEye * (1.0 - v) + endEye * v;
    final fov = _doorwayFov + (fov0 - _doorwayFov) * v;
    return Shot(eye, screenMid, fovDegrees: fov, drift: 0.0);
  }

  void _build(Scene scene, CityPbrAssets pbr) {
    final root = Node(name: 'district_conference_hall')..position = origin;
    _roomRoot = root;
    scene.add(root);

    final stonePadMat = WorldShapes.darkSlab(const Color(0xFFE1E8F0));
    final plasterWallMat = WorldShapes.darkSlab(
      const Color(0xFFF3F6FA),
      roughness: 0.82,
    );
    final trimSlateMat = WorldShapes.darkSlab(
      const Color(0xFF334155),
      metallic: 0.35,
      roughness: 0.42,
    );
    final oakMat = WorldShapes.darkSlab(
      const Color(0xFFC99D70),
      roughness: 0.64,
    );
    final deepOakMat = WorldShapes.darkSlab(
      const Color(0xFF9C7148),
      roughness: 0.68,
    );
    final ceilingStripMat = WorldShapes.pbr(
      const Color(0xFFFFFBEB),
      roughness: 0.25,
      emissive: const Color(0xFFFFE7BA),
      emissiveStrength: 1.8,
    );

    // 1. Stone plaza pad & tiled surround.
    root.add(
      WorldShapes.meshNode(
        name: 'conf_plaza_pad',
        geometry: CuboidGeometry(vm.Vector3(14.8, 0.36, 12.6)),
        material: stonePadMat,
        position: vm.Vector3(0, 0.18, 0),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'conf_plaza_tiles',
        geometry: tiledFlatRect(14.5, 12.3, tileW: 3.6, tileD: 3.6),
        material: pbr.plazaTiles,
        position: vm.Vector3(0, 0.372, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 2. Interior warm oak floor (`y = 0.44` top surface).
    root.add(
      WorldShapes.meshNode(
        name: 'conf_oak_floor',
        geometry: CuboidGeometry(vm.Vector3(12.8, 0.08, 10.6)),
        material: oakMat,
        position: vm.Vector3(0, 0.40, 0),
      ),
    );

    // 3. Left, Right, and North architectural walls.
    root.add(
      WorldShapes.meshNode(
        name: 'conf_wall_north',
        geometry: CuboidGeometry(vm.Vector3(13.28, 6.0, 0.28)),
        material: plasterWallMat,
        position: vm.Vector3(0, 3.36, -5.4),
      ),
    );
    for (final sideX in [-6.5, 6.5]) {
      root.add(
        WorldShapes.meshNode(
          name: 'conf_wall_side_$sideX',
          geometry: CuboidGeometry(vm.Vector3(0.28, 6.0, 10.8)),
          material: plasterWallMat,
          position: vm.Vector3(sideX, 3.36, 0),
        ),
      );
      // Horizontal glass-window mullions along side walls.
      root.add(
        WorldShapes.meshNode(
          name: 'conf_window_accent_$sideX',
          geometry: CuboidGeometry(vm.Vector3(0.32, 0.16, 8.2)),
          material: trimSlateMat,
          position: vm.Vector3(sideX, 2.2, 0.2),
        ),
      );
    }

    // Acoustic vertical wood-slat accent behind north monitor.
    for (var i = -7; i <= 7; i++) {
      root.add(
        WorldShapes.meshNode(
          name: 'conf_slat_$i',
          geometry: CuboidGeometry(vm.Vector3(0.14, 5.2, 0.10)),
          material: deepOakMat,
          position: vm.Vector3(i * 0.62, 3.05, -5.21),
        ),
      );
    }

    // 4. Roof canopy, exterior cyan ADK LAB fascia trim, and ceiling strip lights.
    root.add(
      WorldShapes.meshNode(
        name: 'conf_roof_slab',
        geometry: CuboidGeometry(vm.Vector3(14.0, 0.34, 11.8)),
        material: plasterWallMat,
        position: vm.Vector3(0, 6.42, 0),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'conf_roof_fascia',
        geometry: CuboidGeometry(vm.Vector3(14.12, 0.22, 11.92)),
        material: WorldShapes.glow(DeckPalette.cyan, strength: 1.8),
        position: vm.Vector3(0, 6.62, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final stripX in [-2.8, 2.8]) {
      root.add(
        WorldShapes.meshNode(
          name: 'conf_ceiling_strip_$stripX',
          geometry: CuboidGeometry(vm.Vector3(0.22, 0.08, 7.6)),
          material: ceilingStripMat,
          position: vm.Vector3(stripX, 6.22, 0.2),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Open South glass-framed portal (`x = -4.95..+4.95` unobstructed for camera flight).
    for (final sideX in [-6.35, -4.95, 4.95, 6.35]) {
      root.add(
        WorldShapes.meshNode(
          name: 'conf_south_mullion_$sideX',
          geometry: CuboidGeometry(vm.Vector3(0.18, 6.0, 0.22)),
          material: trimSlateMat,
          position: vm.Vector3(sideX, 3.36, 5.32),
        ),
      );
    }
    root.add(
      WorldShapes.meshNode(
        name: 'conf_south_transom',
        geometry: CuboidGeometry(vm.Vector3(10.0, 0.85, 0.10)),
        material: WorldShapes.pbr(
          const Color(0xFFBAE6FD),
          metallic: 0.15,
          roughness: 0.14,
          alpha: 0.32,
        ),
        position: vm.Vector3(0, 5.82, 5.32),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Warm interior ceiling PointLight illuminating the table and monitor area.
    final roomLight = PointLight(
      color: linRgb(const Color(0xFFFFF4E0)),
      intensity: 18.0,
      range: 18.0,
    );
    root.add(
      Node(
        name: 'conf_interior_light',
        localTransform: trs(vm.Vector3(0.0, 5.2, 0.5)),
      )..addComponent(PointLightComponent(roomLight)),
    );

    // 5. Wall-mounted 16:9 Conference Monitor displaying 01 Agent slide.
    root.add(
      WorldShapes.meshNode(
        name: 'conf_monitor_bezel',
        geometry: CuboidGeometry(vm.Vector3(4.96, 2.86, 0.14)),
        material: trimSlateMat,
        position: _screenLocalPos + vm.Vector3(0, 0, -0.09),
      ),
    );
    root.add(
      Node(
        name: 'conf_monitor_screen',
        localTransform: trs(_screenLocalPos),
        mesh: Mesh(
          FlutterPhoneAppDisplay.buildScreenQuad(screenW, screenH),
          _monitorMaterial,
        ),
      )..shadowCastingMode = ShadowCastingMode.off,
    );

    // 6. Long Oak Conference Table centered along North-South aisle (`z = -1.4..+3.2`).
    root.add(
      WorldShapes.meshNode(
        name: 'conf_table_top',
        geometry: CuboidGeometry(vm.Vector3(2.15, 0.12, 4.6)),
        material: oakMat,
        position: vm.Vector3(0, 1.05, 0.9),
      ),
    );
    for (final (lx, lz) in [
      (-0.85, -0.95),
      (0.85, -0.95),
      (-0.85, 2.75),
      (0.85, 2.75),
    ]) {
      root.add(
        WorldShapes.meshNode(
          name: 'conf_table_leg_${lx}_$lz',
          geometry: CuboidGeometry(vm.Vector3(0.10, 0.58, 0.10)),
          material: trimSlateMat,
          position: vm.Vector3(lx, 0.72, lz),
        ),
      );
    }

    // Miniature meeting laptops and coffee cups along the conference table.
    for (final lz in [-0.2, 1.0, 2.1]) {
      for (final side in [-1.0, 1.0]) {
        final laptopX = side * 0.62;
        root.add(
          WorldShapes.meshNode(
            name: 'conf_laptop_base_${side}_$lz',
            geometry: CuboidGeometry(vm.Vector3(0.42, 0.03, 0.30)),
            material: trimSlateMat,
            position: vm.Vector3(laptopX, 1.125, lz),
            rotY: side * 0.3,
            shadowMode: ShadowCastingMode.off,
          ),
        );
        root.add(
          WorldShapes.meshNode(
            name: 'conf_laptop_lid_${side}_$lz',
            geometry: CuboidGeometry(vm.Vector3(0.42, 0.26, 0.03)),
            material: WorldShapes.pbr(
              const Color(0xFFBAE6FD),
              metallic: 0.1,
              roughness: 0.25,
            ),
            position: vm.Vector3(laptopX - side * 0.10, 1.24, lz - 0.10),
            rotY: side * 0.3,
            rotX: -0.25,
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
      final cupNode = WorldShapes.meshNode(
        name: 'conf_cup_$lz',
        geometry: CylinderGeometry(
          bottomRadius: 0.07,
          topRadius: 0.08,
          height: 0.14,
          radialSegments: 10,
        ),
        material: plasterWallMat,
        position: vm.Vector3(lz == 1.0 ? 0.12 : -0.10, 1.18, lz + 0.22),
        shadowMode: ShadowCastingMode.off,
      );
      _glbSwapNodes.add(cupNode);
      root.add(cupNode);
    }

    // 7. Presenter Dash (index 0) beside the monitor + 6 Team Dashes around table.
    final presenterDash = DashMascot.create(
      name: 'conf_presenter_dash',
      position: vm.Vector3(2.85, 0.44, -3.1),
      rotY: -0.55,
      scale: 1.25,
      scarfColor: DeckPalette.cyan,
      withHalo: false,
      phaseOffset: 0.2,
    );
    root.add(presenterDash.root);
    conferenceDashes.add(presenterDash);

    const seatSpecs = <(double, double, Color, double)>[
      (1.78, -0.2, DeckPalette.cyan, math.pi - 0.65),
      (1.78, 1.0, DeckPalette.indigo, math.pi - 0.55),
      (1.78, 2.2, DeckPalette.emerald, math.pi - 0.45),
      (-1.78, -0.2, DeckPalette.amber, -math.pi + 0.65),
      (-1.78, 1.0, DeckPalette.magenta, -math.pi + 0.55),
      (-1.78, 2.2, DeckPalette.cyan, -math.pi + 0.45),
    ];

    for (var i = 0; i < seatSpecs.length; i++) {
      final (sx, sz, scarf, yaw) = seatSpecs[i];
      final stoolNode = WorldShapes.meshNode(
        name: 'conf_stool_$i',
        geometry: CylinderGeometry(
          bottomRadius: 0.34,
          topRadius: 0.36,
          height: 0.34,
          radialSegments: 14,
        ),
        material: trimSlateMat,
        position: vm.Vector3(sx, 0.61, sz),
      );
      _glbSwapNodes.add(stoolNode);
      root.add(stoolNode);
      final dash = DashMascot.create(
        name: 'conf_team_dash_$i',
        position: vm.Vector3(sx, 0.78, sz),
        rotY: yaw,
        scale: 1.08,
        scarfColor: scarf,
        withHalo: false,
        phaseOffset: 0.5 + i * 0.7,
      );
      root.add(dash.root);
      conferenceDashes.add(dash);
    }

    _buildChristmasDecor(root);
  }

  void _buildChristmasDecor(Node root) {
    final trunkMat = WorldShapes.darkSlab(const Color(0xFF6B4226), roughness: 0.85);
    final pineMat = WorldShapes.pbr(const Color(0xFF14532D), roughness: 0.76);
    final pineLightMat = WorldShapes.pbr(const Color(0xFF166534), roughness: 0.72);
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
    final greenGlow = WorldShapes.pbr(
      const Color(0xFF22C55E),
      metallic: 0.25,
      roughness: 0.26,
      emissive: const Color(0xFF16A34A),
      emissiveStrength: 1.4,
    );
    final cyanGlow = WorldShapes.pbr(
      const Color(0xFF38BDF8),
      metallic: 0.28,
      roughness: 0.22,
      emissive: const Color(0xFF0EA5E9),
      emissiveStrength: 1.45,
    );
    final ornaments = <PhysicallyBasedMaterial>[goldGlow, redGlow, greenGlow, cyanGlow];
    final cobaltMat = WorldShapes.pbr(const Color(0xFF2563EB), roughness: 0.42);

    // 1. Exterior Snow Blanket atop Conference Hall Roof
    root.add(
      WorldShapes.meshNode(
        name: 'conf_roof_snow',
        geometry: CuboidGeometry(vm.Vector3(13.8, 0.24, 11.6)),
        material: snowMat,
        position: vm.Vector3(0, 6.76, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 2. Twin Indoor Christmas Trees flanking the presentation wall
    for (var idx = 0; idx < 2; idx++) {
      final sideX = idx == 0 ? -4.65 : 4.65;
      final tree = Node(
        name: 'conf_xmas_tree_$idx',
        localTransform: trs(vm.Vector3(sideX, 0.44, -3.95)),
      );
      tree.add(
        WorldShapes.meshNode(
          name: 'conf_tree_trunk_$idx',
          geometry: CylinderGeometry(bottomRadius: 0.20, topRadius: 0.16, height: 0.56, radialSegments: 10),
          material: trunkMat,
          position: vm.Vector3(0, 0.28, 0),
        ),
      );
      for (var t = 0; t < 4; t++) {
        final r = 0.95 * (1.0 - t * 0.22);
        final h = 0.92 - t * 0.08;
        final y = 0.78 + t * 0.62;
        tree.add(
          WorldShapes.meshNode(
            name: 'conf_tree_tier_${idx}_$t',
            geometry: CylinderGeometry(bottomRadius: r, topRadius: r * 0.14, height: h, radialSegments: 16),
            material: t.isEven ? pineMat : pineLightMat,
            position: vm.Vector3(0, y, 0),
          ),
        );
        tree.add(
          WorldShapes.meshNode(
            name: 'conf_tree_snow_${idx}_$t',
            geometry: TorusGeometry(radius: r * 0.93, tubeRadius: 0.045, radialSegments: 18),
            material: snowMat,
            position: vm.Vector3(0, y - h * 0.42, 0),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
      for (var b = 0; b < 14; b++) {
        final u = (b + 0.5) / 14.0;
        final a = b * 1.9 + idx * 1.1;
        final r = 0.90 * (1.0 - u * 0.80);
        tree.add(
          WorldShapes.meshNode(
            name: 'conf_tree_bauble_${idx}_$b',
            geometry: SphereGeometry(radius: 0.085, segments: 8, rings: 6),
            material: ornaments[(b + idx) % ornaments.length],
            position: vm.Vector3(math.cos(a) * r, 0.54 + u * 2.38, math.sin(a) * r),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
      tree.add(
        WorldShapes.meshNode(
          name: 'conf_tree_star_$idx',
          geometry: CuboidGeometry(vm.Vector3(0.32, 0.32, 0.10)),
          material: goldGlow,
          position: vm.Vector3(0, 3.36, 0),
          rotZ: math.pi * 0.25,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      for (final (g, gx, gz, sz, mat) in <(int, double, double, double, PhysicallyBasedMaterial)>[
        (0, -0.45, 0.45, 0.36, redGlow),
        (1, 0.46, 0.38, 0.30, greenGlow),
        (2, 0.02, -0.52, 0.32, cobaltMat),
      ]) {
        tree.add(
          WorldShapes.meshNode(
            name: 'conf_tree_gift_${idx}_$g',
            geometry: CuboidGeometry(vm.Vector3(sz, sz * 0.8, sz)),
            material: mat,
            position: vm.Vector3(gx, sz * 0.4, gz),
            rotY: g * 0.45 + idx * 0.3,
          ),
        );
      }
      _glbSwapNodes.add(tree);
      root.add(tree);
    }

    // 3. 4 Festive Wall Wreaths (2 flanking north monitor, 2 on side walls)
    void addWreath(String name, vm.Vector3 pos, double rotY) {
      final w = Node(name: name, localTransform: trs(pos, rotY: rotY));
      w.add(
        WorldShapes.meshNode(
          name: '${name}_ring',
          geometry: TorusGeometry(radius: 0.46, tubeRadius: 0.11, radialSegments: 22),
          material: pineMat,
          position: vm.Vector3.zero(),
          rotX: math.pi * 0.5,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      w.add(
        WorldShapes.meshNode(
          name: '${name}_bow',
          geometry: CuboidGeometry(vm.Vector3(0.34, 0.16, 0.10)),
          material: redGlow,
          position: vm.Vector3(0, 0.48, 0.06),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      for (var i = 0; i < 8; i++) {
        final a = i * (math.pi * 2.0 / 8.0);
        w.add(
          WorldShapes.meshNode(
            name: '${name}_berry_$i',
            geometry: SphereGeometry(radius: 0.06, segments: 6, rings: 5),
            material: i.isEven ? goldGlow : redGlow,
            position: vm.Vector3(math.cos(a) * 0.46, math.sin(a) * 0.46, 0.09),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
      root.add(w);
    }

    addWreath('conf_wreath_nw', vm.Vector3(-3.75, 3.45, -5.20), 0.0);
    addWreath('conf_wreath_ne', vm.Vector3(3.75, 3.45, -5.20), 0.0);
    addWreath('conf_wreath_w', vm.Vector3(-6.32, 3.35, 0.4), math.pi * 0.5);
    addWreath('conf_wreath_e', vm.Vector3(6.32, 3.35, 0.4), -math.pi * 0.5);

    // 4. Warm-Gold & Ruby Fairy-Light Garlands (North wall arc + side walls)
    for (var i = 0; i < 15; i++) {
      final u = i / 14.0;
      final x = -5.6 + u * 11.2;
      final y = 5.25 - math.sin(u * math.pi) * 0.45;
      root.add(
        WorldShapes.meshNode(
          name: 'conf_north_fairy_$i',
          geometry: SphereGeometry(radius: 0.08, segments: 6, rings: 5),
          material: i.isEven ? goldGlow : redGlow,
          position: vm.Vector3(x, y, -5.12),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    for (final sideX in [-6.22, 6.22]) {
      for (var i = 0; i < 11; i++) {
        final u = i / 10.0;
        final z = -4.2 + u * 8.4;
        final y = 4.90 - (i.isEven ? 0.14 : 0.0);
        root.add(
          WorldShapes.meshNode(
            name: 'conf_side_fairy_${sideX}_$i',
            geometry: SphereGeometry(radius: 0.075, segments: 6, rings: 5),
            material: ornaments[i % 2],
            position: vm.Vector3(sideX, y, z),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
    }

    // 5. Low Oak Table Holiday Centerpieces (height <= 0.20m, zero monitor occlusion)
    for (final (idx, cz) in const <(int, double)>[(0, 0.35), (1, 1.55)]) {
      root.add(
        WorldShapes.meshNode(
          name: 'conf_table_wreath_$idx',
          geometry: TorusGeometry(radius: 0.18, tubeRadius: 0.045, radialSegments: 14),
          material: pineMat,
          position: vm.Vector3(0.0, 1.13, cz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      root.add(
        WorldShapes.meshNode(
          name: 'conf_table_candle_$idx',
          geometry: CylinderGeometry(bottomRadius: 0.05, topRadius: 0.05, height: 0.14, radialSegments: 10),
          material: goldGlow,
          position: vm.Vector3(0.0, 1.18, cz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }

  /// Replaces primitive meeting stools and cups with sculpted `.glb` office
  /// chairs, coffee cups, and corner potted plants from [GlbCatalog].
  Future<void> loadGlbAssets(GlbCatalog catalog) async {
    if (_glbsLoaded) return;
    _glbsLoaded = true;

    final container = Node(name: 'conf_glb_furniture');
    final tasks = <Future<void>>[];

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

    // 1. 6 Sculpted office chairs beneath seated Team Dashes.
    const seatCoords = <(double, double, double)>[
      (1.78, -0.2, -math.pi * 0.5),
      (1.78, 1.0, -math.pi * 0.5),
      (1.78, 2.2, -math.pi * 0.5),
      (-1.78, -0.2, math.pi * 0.5),
      (-1.78, 1.0, math.pi * 0.5),
      (-1.78, 2.2, math.pi * 0.5),
    ];
    for (var i = 0; i < seatCoords.length; i++) {
      final (sx, sz, rotY) = seatCoords[i];
      tasks.add(
        catalog
            .instantiate(
              'assets/models/furn_chair_desk.glb',
              name: 'conf_chair_mesh_$i',
              position: vm.Vector3(-0.07, 0.0, 0.06),
              castShadow: false,
            )
            .then((inner) {
              if (inner == null) return;
              container.add(
                Node(
                  name: 'conf_chair_glb_$i',
                  localTransform: trs(
                    vm.Vector3(sx, 0.44, sz),
                    rotY: rotY,
                    scale: vm.Vector3.all(1.45),
                  ),
                )..add(inner),
              );
            }),
      );
    }

    // 2. Sculpted coffee cups on the conference oak table (`y = 1.11`).
    for (final lz in [-0.2, 1.0, 2.1]) {
      mount(
        'assets/models/food_cup_coffee.glb',
        name: 'conf_cup_glb_$lz',
        position: vm.Vector3(lz == 1.0 ? 0.12 : -0.10, 1.11, lz + 0.22),
        rotY: lz * 0.6,
        scale: 0.56,
      );
    }

    // 3. Potted greenery in the 4 interior corners (`floor y = 0.44`).
    for (final (px, pz) in [
      (-5.6, -4.2),
      (5.6, -4.2),
      (-5.6, 4.2),
      (5.6, 4.2),
    ]) {
      mount(
        'assets/models/furn_potted_plant.glb',
        name: 'conf_plant_${px}_$pz',
        position: vm.Vector3(px, 0.44, pz),
        rotY: px * 0.3,
        scale: 2.2,
      );
    }

    // 4. Sculpted custom Christmas trees flanking the presentation wall.
    for (var idx = 0; idx < 2; idx++) {
      mount(
        'assets/models/custom_christmas_tree.glb',
        name: 'conf_xmas_tree_glb_$idx',
        position: vm.Vector3(idx == 0 ? -4.65 : 4.65, 0.44, -3.95),
        rotY: idx * 0.8,
        scale: 3.45,
      );
    }

    await Future.wait<void>(tasks);

    if (container.children.isNotEmpty) {
      for (final oldNode in _glbSwapNodes) {
        oldNode.detach();
      }
      _glbSwapNodes.clear();
      _roomRoot.add(container);
    }
  }

  /// Pre-bakes both the `01 Agent` (page 0) and `04 Runner · Event` (page 3)
  /// conference monitor textures so both room entry and exit match 2D slides.
  Future<void> bakeMonitorTexture() async {
    if (_baked) return;
    _baked = true;
    final (entryTex, exitTex) = await (_bakePage(0), _bakePage(3)).wait;
    _entryMonitorTexture = entryTex;
    _exitMonitorTexture = exitTex;
    _monitorMaterial.baseColorTexture = entryTex;
  }

  Future<Texture2D> _bakePage(int page) async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      const ui.Rect.fromLTWH(0, 0, 1600, 900),
    );
    paintMonitorPreview(canvas, const Size(1600, 900), page: page);
    final picture = recorder.endRecording();
    final image = await picture.toImage(1600, 900);
    picture.dispose();
    try {
      return await Texture2D.fromImage(
        image,
        opaque: true,
        sampling: const TextureSampling(
          mipmaps: false,
          addressMode: gpu.SamplerAddressMode.clampToEdge,
        ),
      );
    } finally {
      image.dispose();
    }
  }

  /// Paints the crisp 1600x900 deep-dive preview card (`page == 0` Agent or
  /// `page == 3` Runner · Event) matching `AdkDeepDiveSlide` into [size].
  static void paintMonitorPreview(Canvas canvas, Size size, {int page = 0}) {
    final w = size.width;
    final h = size.height;
    final isRunner = page >= 3;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    // Top stepper tabs.
    const tabs = <String>[
      '01 Agent',
      '02 Tool',
      '03 Session · Memory',
      '04 Runner · Event',
    ];
    final activeTab = isRunner ? 3 : 0;
    for (var i = 0; i < tabs.length; i++) {
      final active = i == activeTab;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(80.0 + i * 310.0, 48, 286, 48),
        const Radius.circular(10),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = active ? const Color(0xFF0B63CE) : const Color(0xFFF3F4F6),
      );
      _drawText(
        canvas,
        tabs[i],
        Offset(104.0 + i * 310.0, 59),
        TextStyle(
          color: active ? const Color(0xFFFFFFFF) : const Color(0xFF4B5563),
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    canvas.drawLine(
      const Offset(80, 120),
      Offset(w - 80, 120),
      Paint()
        ..color = const Color(0xFFE5E7EB)
        ..strokeWidth = 2,
    );

    final heading = isRunner
        ? 'Runner · Event · 설계도(Agent)를 돌리는 실행 엔진'
        : 'Agent · LLM 판단과 실행 흐름의 기본 단위';
    final sub = isRunner
        ? 'Agent가 "설계도(레시피)"라면, Runner는 Session · Memory · Tool을 연결해 실제로 실행·저장하는 "엔진"입니다.'
        : '하나의 거대한 프롬프트에 모든 로직을 넣지 않고, 역할별 에이전트 트리로 설계합니다.';
    final points = isRunner
        ? const <(String, String)>[
            (
              '왜 agent.run() 대신 Runner를 쓰나요?',
              '에이전트 로직과 저장소를 분리해 개발 InMemory -> 운영 DB/Memory로 코드 수정 없이 교체.',
            ),
            (
              'yield -> commit -> next 실행 루프 자동화',
              'LLM 추론 -> Tool 실행 -> stateDelta 세션 커밋까지 Runner가 순서대로 책임집니다.',
            ),
            (
              'UI와의 단일 접점: Stream<Event>',
              'runner.runAsync() 스트림만 구독하면 생각·툴 호출·답변을 Flutter UI에 실시간 표시.',
            ),
          ]
        : const <(String, String)>[
            (
              'LlmAgent (LLM 기반 에이전트)',
              'model · instruction · tools만 선언하면 응답과 Tool 반복을 처리합니다.',
            ),
            (
              'Workflow Agent (정해진 순서대로 실행)',
              'Sequential · Parallel · Loop · Workflow DAG가 실행 순서를 보장합니다.',
            ),
            (
              '위임 & AgentTool 재사용',
              'subAgents 간 컨텍스트를 위임하거나 하위 에이전트를 Tool처럼 호출합니다.',
            ),
          ];
    final codeTitle = isRunner ? 'adk_runner_engine.dart' : 'adk_agent_tree.dart';
    final codeBody = isRunner
        ? '''final runner = Runner(
  appName: 'devfest_app',
  agent: planner,
  sessionService: sessionService,
  memoryService: memoryService,
);
await for (final e in runner.runAsync(
  userId: 'u1', sessionId: session.id,
  newMessage: Content.userText('요약해줘'),
)) { renderStreamEvent(e); }'''
        : '''final planner = SequentialAgent(
  name: 'release_planner',
  subAgents: [
    Agent(
      name: 'researcher',
      model: Gemini(...),
      tools: [docsTool],
    ),
    Agent(name: 'reviewer'),
  ],
);''';

    _drawText(
      canvas,
      heading,
      const Offset(80, 146),
      const TextStyle(
        color: Color(0xFF111827),
        fontSize: 44,
        fontWeight: FontWeight.w800,
      ),
    );
    _drawText(
      canvas,
      sub,
      const Offset(80, 212),
      const TextStyle(
        color: Color(0xFF4B5563),
        fontSize: 24,
        fontWeight: FontWeight.w500,
      ),
    );

    for (var i = 0; i < points.length; i++) {
      final top = 285.0 + i * 165.0;
      final card = RRect.fromRectAndRadius(
        Rect.fromLTWH(80, top, 700, 142),
        const Radius.circular(14),
      );
      canvas.drawRRect(
        card,
        Paint()..color = const Color(0xFFF8FAFC),
      );
      canvas.drawRRect(
        card,
        Paint()
          ..color = i == 0 ? const Color(0xFF0B63CE) : const Color(0xFFD1D5DB)
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == 0 ? 2.4 : 1.5,
      );
      _drawText(
        canvas,
        points[i].$1,
        Offset(108, top + 24),
        const TextStyle(
          color: Color(0xFF111827),
          fontSize: 25,
          fontWeight: FontWeight.w700,
        ),
        maxWidth: 644,
      );
      _drawText(
        canvas,
        points[i].$2,
        Offset(108, top + 70),
        const TextStyle(
          color: Color(0xFF4B5563),
          fontSize: 20,
          fontWeight: FontWeight.w500,
        ),
        maxWidth: 644,
      );
    }

    // Right dark code block preview.
    final codeRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(820, 285, 700, 475),
      const Radius.circular(16),
    );
    canvas.drawRRect(
      codeRect,
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.drawRect(
      const Rect.fromLTWH(820, 285, 700, 56),
      Paint()..color = const Color(0xFF1E293B),
    );
    _drawText(
      canvas,
      codeTitle,
      const Offset(852, 300),
      const TextStyle(
        color: Color(0xFF93C5FD),
        fontSize: 21,
        fontWeight: FontWeight.w700,
      ),
    );
    _drawText(
      canvas,
      codeBody,
      const Offset(852, 372),
      const TextStyle(
        color: Color(0xFFE2E8F0),
        fontSize: 23,
        height: 1.55,
        fontWeight: FontWeight.w500,
      ),
      maxWidth: 640,
    );
  }

  static void _drawText(
    Canvas canvas,
    String text,
    Offset topLeft,
    TextStyle style, {
    double maxWidth = 1200,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    tp.paint(canvas, topLeft);
    tp.dispose();
  }
}
