import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'city_models.dart';
import 'dash_mascot.dart';
import 'districts.dart';
import 'math_helpers.dart';
import 'pbr_materials.dart';
import 'shapes.dart';

/// Constructs **ADK Agents City & Village** on a sunlit green park landscape:
/// orthogonal PBR asphalt boulevards with white zebra crosswalks and traffic
/// lights, stone park paths, an outdoor Dash workout park, dense storefronts
/// with colorful awnings, a 3-tier stepped skyline landmark tower, a rotating
/// northeast Ferris wheel, rolling green horizon hills, and 110+ sculpted trees.
void buildAgentsCityScenery(
  Scene scene,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final root = Node(name: 'agents_city_scenery');
  scene.add(root);

  _buildStreetsAndCrosswalks(root, pbr);
  _buildParkWalksAndGymPad(root, pbr);
  _buildPlazaParkProps(handles);
  _buildAgentVillage(root, handles, pbr);
  _buildCityBlocksAndOffices(root, pbr);
  _buildDistantSkyline(root, pbr);
  _buildHorizonAndFerrisWheel(root, handles);
  _buildTreesAndLamps(handles);
  _buildHarborBoats(root);
}

// ─────────────────────────────────────────────────────────────────────────────
// Exclusion Zones (District pads + Camera Sweep Corridors)
// ─────────────────────────────────────────────────────────────────────────────

bool _isProtectedZone(double x, double z, double pad) {
  // Keep front overview & rooftop laptop reveal corridor completely clear.
  if (x.abs() < 8.5 + pad && z > 10.5 && z < 56.0) return true;
  if (math.sqrt(x * x + z * z) < 12.8 + pad) return true;

  final boxes = <(double x0, double x1, double z0, double z1)>[
    (-32.5, -14.0, 8.0, 29.5), // Entry Gate
    (-27.0, -5.0, -22.5, -3.5), // Event Highway
    (0.0, 24.5, -33.5, -9.5), // Orchestration Junction
    (15.5, 35.5, -11.5, 11.5), // Tools Foundry
    (9.0, 35.5, 9.0, 38.5), // Protocol Bridges
    (-27.0, -7.5, 19.5, 42.5), // Trade-off Seesaw
  ];

  for (final (x0, x1, z0, z1) in boxes) {
    if (x >= x0 - pad && x <= x1 + pad && z >= z0 - pad && z <= z1 + pad) {
      return true;
    }
  }
  return false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Orthogonal Asphalt Street Grid, Zebra Crosswalks & Traffic Signals
// ─────────────────────────────────────────────────────────────────────────────

void _buildStreetsAndCrosswalks(Node root, CityPbrAssets pbr) {
  final curbMat = WorldShapes.darkSlab(const Color(0xFFD5DCE4), roughness: 0.78);
  final yellowLineMat = WorldShapes.darkSlab(const Color(0xFFF59E0B), roughness: 0.52);
  final zebraMat = WorldShapes.darkSlab(const Color(0xFFF8FAFC), roughness: 0.56);

  void addAvenueSegment(
    String id,
    double cx,
    double cz,
    double len,
    double yaw, {
    double width = 5.4,
    double yLevel = 0.038,
    double? centerLineLen,
  }) {
    final sidewalkW = width + 1.6;
    // Place sidewalk curb strictly BELOW the asphalt sheet (`yLevel + 0.004`)
    // so the dark asphalt surface is never buried by the curb cuboid.
    root.add(
      WorldShapes.meshNode(
        name: '${id}_sidewalk',
        geometry: CuboidGeometry(vm.Vector3(sidewalkW, 0.024, len + 1.6)),
        material: curbMat,
        position: vm.Vector3(cx, yLevel - 0.015, cz),
        rotY: yaw,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: '${id}_asphalt',
        geometry: tiledFlatRect(width, len, tileW: 4.5, tileD: 4.5),
        material: pbr.asphalt,
        position: vm.Vector3(cx, yLevel + 0.004, cz),
        rotY: yaw,
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Korean double yellow centerline (`중앙선`) & shoulder stripes stop cleanly
    // before corner crosswalks and intersection boxes.
    final lineLen = centerLineLen ?? math.max(1.0, len - 6.4);
    final rightX = math.cos(yaw);
    final rightZ = -math.sin(yaw);
    for (final cOff in [-0.11, 0.11]) {
      root.add(
        WorldShapes.meshNode(
          name: '${id}_yellow_$cOff',
          geometry: CuboidGeometry(vm.Vector3(0.08, 0.008, lineLen)),
          material: yellowLineMat,
          position: vm.Vector3(
            cx + rightX * cOff,
            yLevel + 0.008,
            cz + rightZ * cOff,
          ),
          rotY: yaw,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    final edgeOffset = width * 0.5 - 0.14;
    for (final side in [-1.0, 1.0]) {
      root.add(
        WorldShapes.meshNode(
          name: '${id}_edge_$side',
          geometry: CuboidGeometry(vm.Vector3(0.09, 0.008, lineLen)),
          material: zebraMat,
          position: vm.Vector3(
            cx + rightX * (side * edgeOffset),
            yLevel + 0.008,
            cz + rightZ * (side * edgeOffset),
          ),
          rotY: yaw,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }

  void addZebraCrossing(
    String id,
    double cx,
    double cz,
    double yaw,
    double yLevel, {
    double width = 4.9,
  }) {
    final g = Node(
      name: id,
      localTransform: trs(vm.Vector3(cx, yLevel + 0.011, cz), rotY: yaw),
    );
    const stripes = 6;
    final step = (width * 0.86) / stripes;
    for (var s = 0; s < stripes; s++) {
      final sx = -width * 0.43 + (s + 0.5) * step;
      g.add(
        WorldShapes.meshNode(
          name: '${id}_bar_$s',
          geometry: CuboidGeometry(vm.Vector3(0.38, 0.009, 1.55)),
          material: zebraMat,
          position: vm.Vector3(sx, 0, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    root.add(g);
  }

  void addStopLine(
    String id,
    double cx,
    double cz,
    double yaw,
    double yLevel,
  ) {
    root.add(
      WorldShapes.meshNode(
        name: id,
        geometry: CuboidGeometry(vm.Vector3(2.35, 0.009, 0.24)),
        material: zebraMat,
        position: vm.Vector3(cx, yLevel + 0.011, cz),
        rotY: yaw,
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // 1. Central Park Ring Boulevard (`x = -11.6..11.6`, `z = -12.6..12.2`)
  addAvenueSegment(
    'inner_north',
    0.0,
    -12.6,
    28.6,
    math.pi * 0.5,
    width: 5.4,
    yLevel: 0.036,
    centerLineLen: 11.2,
  );
  addAvenueSegment(
    'inner_south',
    0.0,
    12.2,
    28.6,
    math.pi * 0.5,
    width: 5.4,
    yLevel: 0.038,
    centerLineLen: 11.2,
  );
  addAvenueSegment(
    'inner_west',
    -11.6,
    -0.2,
    25.0,
    0.0,
    width: 5.4,
    yLevel: 0.040,
    centerLineLen: 12.2,
  );
  addAvenueSegment(
    'inner_east',
    11.6,
    -0.2,
    25.0,
    0.0,
    width: 5.4,
    yLevel: 0.042,
    centerLineLen: 12.2,
  );

  // Corner-only zebra crosswalks aligned cleanly across every intersection approach
  for (final (cx, cz, yaw) in [
    (-7.6, -12.6, math.pi * 0.5),
    (7.6, -12.6, math.pi * 0.5),
    (-7.6, 12.2, math.pi * 0.5),
    (7.6, 12.2, math.pi * 0.5),
    (-11.6, -8.4, 0.0),
    (11.6, -8.4, 0.0),
    (-11.6, 8.0, 0.0),
    (11.6, 8.0, 0.0),
  ]) {
    addZebraCrossing('cross_c_${cx}_$cz', cx, cz, yaw, 0.044);
  }
  // White stop lines right before each corner crosswalk on the right-hand lane
  addStopLine('stop_n_eb', 6.1, -11.22, math.pi * 0.5, 0.045);
  addStopLine('stop_n_wb', -6.1, -13.98, math.pi * 0.5, 0.045);
  addStopLine('stop_s_wb', -6.1, 10.82, math.pi * 0.5, 0.045);
  addStopLine('stop_s_eb', 6.1, 13.58, math.pi * 0.5, 0.045);
  addStopLine('stop_e_sb', 10.22, 6.5, 0.0, 0.045);
  addStopLine('stop_e_nb', 12.98, -6.9, 0.0, 0.045);
  addStopLine('stop_w_nb', -10.22, -6.9, 0.0, 0.045);
  addStopLine('stop_w_sb', -12.98, 6.5, 0.0, 0.045);

  // 2. Outer Metropolitan Ring Boulevard (`x = -36.5..38.5`, `z = -36.5..36.5`)
  addAvenueSegment(
    'outer_north',
    1.0,
    -36.5,
    80.4,
    math.pi * 0.5,
    width: 5.4,
    yLevel: 0.026,
    centerLineLen: 68.0,
  );
  addAvenueSegment(
    'outer_south',
    1.0,
    36.5,
    80.4,
    math.pi * 0.5,
    width: 5.4,
    yLevel: 0.028,
    centerLineLen: 68.0,
  );
  addAvenueSegment(
    'outer_west',
    -36.5,
    0.0,
    74.0,
    0.0,
    width: 5.4,
    yLevel: 0.030,
    centerLineLen: 62.0,
  );
  addAvenueSegment(
    'outer_east',
    38.5,
    0.0,
    74.0,
    0.0,
    width: 5.4,
    yLevel: 0.031,
    centerLineLen: 62.0,
  );

  // Clean outer south signalized crosswalks aligned with the outer pedestrian signals
  addZebraCrossing('cross_outer_sw', -11.6, 36.5, math.pi * 0.5, 0.032);
  addZebraCrossing('cross_outer_se', 11.6, 36.5, math.pi * 0.5, 0.032);

  // 3. Connector Cross-Avenues (cleanly clear of all 7 district pads)
  addAvenueSegment('conn_west_ave', -24.0, 2.8, 22.8, math.pi * 0.5, width: 4.0, yLevel: 0.033);
  addAvenueSegment('conn_north_ctr', -2.8, -24.5, 22.0, 0.0, width: 4.0, yLevel: 0.033);
  addAvenueSegment('conn_east_ave', 25.0, 11.2, 24.8, math.pi * 0.5, width: 4.0, yLevel: 0.034);
  addAvenueSegment('conn_south_east', 10.6, 24.4, 21.8, 0.0, width: 4.0, yLevel: 0.035);
}

// ─────────────────────────────────────────────────────────────────────────────
// Central Park Walkways & East Park Outdoor Dash Gym
// ─────────────────────────────────────────────────────────────────────────────

void _buildParkWalksAndGymPad(Node root, CityPbrAssets pbr) {
  final curbMat = WorldShapes.darkSlab(const Color(0xFFD5DCE4), roughness: 0.78);
  final rubberMat = WorldShapes.darkSlab(const Color(0xFF282D35), roughness: 0.88);
  final oakMat = WorldShapes.darkSlab(const Color(0xFFA87D52), roughness: 0.65);
  final rackSteelMat = WorldShapes.darkSlab(const Color(0xFF334155), metallic: 0.7, roughness: 0.35);

  // Cardinal sandy-stone walkways linking Central Plaza to the 4 crosswalks
  for (final (id, x, z, w, d) in [
    ('walk_n', 0.0, -9.2, 2.2, 2.6),
    ('walk_s', 0.0, 9.0, 2.2, 2.4),
    ('walk_w', -8.8, 0.0, 2.8, 2.2),
    ('walk_e', 8.8, 0.0, 2.8, 2.2),
  ]) {
    root.add(
      WorldShapes.meshNode(
        name: id,
        geometry: tiledFlatRect(w, d, tileW: 2.2, tileD: 2.2),
        material: pbr.plazaTiles,
        position: vm.Vector3(x, 0.022, z),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // East Park Outdoor Dash Workout Pad (at 20.2, 0, 5.4: clear of Tools Foundry & Protocol Bridges)
  final gym = Node(
    name: 'dash_outdoor_gym',
    localTransform: trs(vm.Vector3(20.2, 0, 5.4), rotY: -0.18),
  );
  gym.add(
    WorldShapes.meshNode(
      name: 'gym_apron_curb',
      geometry: CuboidGeometry(vm.Vector3(5.6, 0.08, 4.4)),
      material: curbMat,
      position: vm.Vector3(0, 0.04, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  gym.add(
    WorldShapes.meshNode(
      name: 'gym_rubber_mat',
      geometry: CuboidGeometry(vm.Vector3(4.6, 0.05, 3.2)),
      material: rubberMat,
      position: vm.Vector3(0, 0.10, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  gym.add(
    WorldShapes.meshNode(
      name: 'gym_oak_platform',
      geometry: CuboidGeometry(vm.Vector3(1.85, 0.06, 1.45)),
      material: oakMat,
      position: vm.Vector3(-0.7, 0.145, 0.0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  for (final sx in [-0.65, 0.65]) {
    gym.add(
      WorldShapes.meshNode(
        name: 'gym_rack_post_$sx',
        geometry: CuboidGeometry(vm.Vector3(0.08, 0.56, 0.34)),
        material: rackSteelMat,
        position: vm.Vector3(1.55 + sx, 0.41, -1.05),
      ),
    );
  }
  gym.add(
    WorldShapes.meshNode(
      name: 'gym_rack_rail',
      geometry: CuboidGeometry(vm.Vector3(1.48, 0.06, 0.30)),
      material: rackSteelMat,
      position: vm.Vector3(1.55, 0.58, -1.05),
    ),
  );
  root.add(gym);
}

// ─────────────────────────────────────────────────────────────────────────────
// Park Benches & Shrubs (Instanced GLB props)
// ─────────────────────────────────────────────────────────────────────────────

void _buildPlazaParkProps(CityAnimationHandles handles) {
  for (var i = 0; i < 6; i++) {
    final angle = i * (math.pi / 3) + 0.35;
    const r = 7.45;
    final x = math.cos(angle) * r;
    final z = math.sin(angle) * r;
    final facing = math.atan2(-x, -z);
    handles.benchPlacements.add(
      PropPlacement(vm.Vector3(x, 0.41, z), rotY: facing, scale: 0.88),
    );
    for (final sOffset in [-0.20, 0.22]) {
      final pAngle = angle + sOffset;
      handles.bushPlacements.add(
        PropPlacement(
          vm.Vector3(math.cos(pAngle) * 7.65, 0.40, math.sin(pAngle) * 7.65),
          rotY: pAngle,
          scale: 0.72 + (i % 2) * 0.12,
        ),
      );
    }
  }

  // Park benches inside the Central Park grass lawns & East Gym
  for (final (x, z, rotY) in <(double, double, double)>[
    (-6.8, 9.6, math.pi),
    (6.8, 9.6, math.pi),
    (-6.8, -9.6, 0.0),
    (6.8, -9.6, 0.0),
    (-9.6, 4.5, math.pi * 0.5),
    (9.6, -4.5, -math.pi * 0.5),
    (20.2, 8.2, math.pi),
  ]) {
    handles.benchPlacements.add(
      PropPlacement(vm.Vector3(x, 0.0, z), rotY: rotY, scale: 0.90),
    );
  }

  // Border shrubs dotting the park lawn corners & village yards
  final shrubCoords = <(double, double, double)>[
    (-9.0, 9.2, 0.90),
    (-4.2, 9.4, 0.82),
    (4.2, 9.4, 0.82),
    (9.0, 9.2, 0.90),
    (-9.0, -9.2, 0.86),
    (9.0, -9.2, 0.88),
    (-8.8, 5.2, 0.78),
    (8.8, -5.2, 0.78),
    (-32.2, 11.2, 0.92),
    (-32.2, 22.8, 0.92),
    (34.2, -4.5, 0.90),
    (34.2, 11.5, 0.90),
    (17.0, 4.2, 0.82),
    (23.5, 4.2, 0.85),
    (17.2, 7.6, 0.80),
  ];
  for (var i = 0; i < shrubCoords.length; i++) {
    final (x, z, sc) = shrubCoords[i];
    handles.bushPlacements.add(
      PropPlacement(vm.Vector3(x, 0.0, z), rotY: i * 1.3, scale: sc),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Cozy Agent Village (PBR Masonry Facades + Base Trim + Pitched Roofs)
// ─────────────────────────────────────────────────────────────────────────────

void _buildAgentVillage(
  Node root,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final cottages =
      <(double x, double z, double w, double h, double d, double yaw, int facadeIdx, Color roof)>[
        (-42.5, 4.5, 4.4, 3.2, 3.8, 0.0, 2, const Color(0xFFA94D32)),
        (-43.0, 12.5, 4.0, 3.0, 4.4, 0.0, 3, const Color(0xFF2E6B5E)),
        (-42.5, 21.0, 4.5, 3.4, 3.8, 0.0, 4, const Color(0xFF9E5A28)),
        (-42.0, 30.0, 4.2, 3.0, 3.8, 0.0, 1, const Color(0xFF3B495B)),
        (-29.5, 43.0, 4.6, 3.2, 4.0, 0.0, 2, const Color(0xFFA94D32)),
        (-13.5, 8.2, 3.4, 2.7, 3.2, 0.0, 3, const Color(0xFF28558A)),
        (43.5, -14.0, 4.4, 3.2, 3.8, 0.0, 2, const Color(0xFF9E5A28)),
        (44.0, -5.0, 4.6, 3.5, 4.2, 0.0, 3, const Color(0xFF2E6B5E)),
        (43.5, 5.0, 4.0, 3.0, 3.6, 0.0, 4, const Color(0xFFA94D32)),
        (44.0, 15.0, 4.4, 3.1, 3.8, 0.0, 1, const Color(0xFF3B495B)),
        (43.0, 26.0, 4.5, 3.3, 3.8, 0.0, 2, const Color(0xFF28558A)),
      ];

  final plinthMat = WorldShapes.darkSlab(const Color(0xFF6B7075), roughness: 0.85);
  final cornerMat = WorldShapes.darkSlab(const Color(0xFFC2BBAE), roughness: 0.72);
  final doorMat = WorldShapes.darkSlab(const Color(0xFF3A414A), roughness: 0.55);

  for (var i = 0; i < cottages.length; i++) {
    final (x, z, w, h, d, yaw, fIdx, roofColor) = cottages[i];
    if (_isProtectedZone(x, z, math.max(w, d) * 0.5)) continue;

    final house = Node(
      name: 'village_house_$i',
      localTransform: trs(vm.Vector3(x, 0, z), rotY: yaw),
    );
    house.add(
      WorldShapes.meshNode(
        name: 'vh_${i}_plinth',
        geometry: CuboidGeometry(vm.Vector3(w + 0.34, 0.55, d + 0.34)),
        material: plinthMat,
        position: vm.Vector3(0, 0.275, 0),
      ),
    );
    house.add(
      WorldShapes.meshNode(
        name: 'vh_${i}_facade',
        geometry: tiledFacadeBox(w, h, d, tileW: 9.0, tileH: 13.0),
        material: pbr.facades[fIdx % pbr.facades.length],
        position: vm.Vector3(0, 0.55, 0),
      ),
    );
    for (final sx in [-1.0, 1.0]) {
      for (final sz in [-1.0, 1.0]) {
        house.add(
          WorldShapes.meshNode(
            name: 'vh_${i}_pil_${sx}_$sz',
            geometry: CuboidGeometry(vm.Vector3(0.24, h, 0.24)),
            material: cornerMat,
            position: vm.Vector3(
              sx * (w * 0.5 - 0.02),
              0.55 + h * 0.5,
              sz * (d * 0.5 - 0.02),
            ),
          ),
        );
      }
    }
    house.add(
      WorldShapes.meshNode(
        name: 'vh_${i}_eaves',
        geometry: CuboidGeometry(vm.Vector3(w + 0.44, 0.16, d + 0.44)),
        material: cornerMat,
        position: vm.Vector3(0, 0.55 + h + 0.08, 0),
      ),
    );
    house.add(
      WorldShapes.meshNode(
        name: 'vh_${i}_roof',
        geometry: WedgeGeometry(vm.Vector3(w + 0.38, h * 0.48, d + 0.38)),
        material: WorldShapes.pbr(roofColor, metallic: 0.04, roughness: 0.62),
        position: vm.Vector3(0, 0.55 + h + 0.16 + h * 0.24, 0),
      ),
    );
    house.add(
      WorldShapes.meshNode(
        name: 'vh_${i}_door',
        geometry: CuboidGeometry(vm.Vector3(0.95, 1.5, 0.14)),
        material: doorMat,
        position: vm.Vector3(0, 1.05, d * 0.5 + 0.08),
      ),
    );
    root.add(house);
  }

  final citizens = <(String, vm.Vector3, double, Color)>[
    ('villager_plaza_east', vm.Vector3(6.8, 0.02, 5.2), -1.1, DeckPalette.emerald),
    ('villager_plaza_west', vm.Vector3(-6.8, 0.02, -3.5), 1.2, DeckPalette.amber),
    ('villager_entry_courtyard', vm.Vector3(-39.5, 0.0, 9.2), 1.4, DeckPalette.cyan),
    ('villager_foundry_courtyard', vm.Vector3(41.2, 0.0, -7.8), -1.3, DeckPalette.indigo),
  ];
  for (var i = 0; i < citizens.length; i++) {
    final (name, pos, rotY, badgeColor) = citizens[i];
    final dash = DashMascot.create(
      name: name,
      position: pos,
      rotY: rotY,
      scale: 1.04,
      scarfColor: badgeColor,
      withHalo: false,
      phaseOffset: i * 1.1,
    );
    root.add(dash.root);
    handles.villageDashes.add(dash);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Orthogonal City Blocks, Ground-Floor Storefronts & Stepped Skyline Tower
// ─────────────────────────────────────────────────────────────────────────────

void _buildCityBlocksAndOffices(Node root, CityPbrAssets pbr) {
  final blocks = <(double x, double z, double w, double h, double d, int facadeIdx, bool awning)>[
    // Northwest Tech Quarter (aligned along North Inner & Outer Avenues)
    (-31.0, -10.5, 5.8, 8.6, 5.2, 2, true),
    (-29.5, -28.5, 7.2, 13.4, 6.2, 0, false),
    (-21.0, -30.0, 6.8, 11.2, 5.8, 3, true),
    (-12.5, -29.5, 7.0, 14.2, 6.0, 0, false),
    (-12.2, -43.0, 7.4, 15.8, 6.4, 1, false),
    (-22.5, -43.5, 7.2, 14.0, 6.2, 4, true),
    // Northeast Business & Studio Blocks
    (6.2, -42.5, 7.4, 15.4, 6.2, 0, false),
    (16.8, -43.5, 8.2, 18.2, 6.8, 2, true),
    (28.5, -42.0, 7.6, 13.8, 6.4, 4, true),
    (29.5, -28.0, 6.8, 12.6, 6.0, 0, false),
    (31.5, -18.5, 5.8, 9.2, 5.4, 3, true),
    // Inner Boulevard Framing Corners (zero intersection with Park Ring or districts)
    (-19.5, -5.5, 5.2, 7.4, 4.6, 2, true),
    (-27.5, -4.5, 5.4, 8.2, 4.8, 1, true),
    (17.5, -17.5, 4.8, 7.6, 4.4, 4, true),
    (17.8, 16.2, 5.2, 6.8, 4.6, 2, true),
    // South Framing Corners along Outer South Ave (left/right outside camera aisle)
    (-29.5, 42.5, 6.4, 10.6, 5.6, 3, true),
    (-17.5, 43.0, 6.8, 12.2, 5.8, 0, false),
    (16.5, 42.5, 6.8, 11.4, 5.8, 4, true),
    (28.5, 42.5, 7.2, 13.0, 6.2, 2, true),
  ];

  for (var i = 0; i < blocks.length; i++) {
    // Slots replaced by dedicated Songdo signature landmarks:
    // 3 -> Gyeongwonjae Hanok, 5 -> G-Tower, 7 -> Songdo Convensia, 10 -> Tri-bowl.
    if (i == 3 || i == 5 || i == 7 || i == 10) continue;
    final (x, z, w, h, d, facadeIdx, hasAwning) = blocks[i];
    if (_isProtectedZone(x, z, math.max(w, d) * 0.52)) continue;

    final facadeMat = pbr.facades[facadeIdx % pbr.facades.length];
    final isGlass = facadeIdx == 0;
    _addRealisticBuilding(
      root,
      name: 'city_block_$i',
      position: vm.Vector3(x, 0, z),
      yaw: 0.0,
      w: w,
      h: h,
      d: d,
      facadeMat: facadeMat,
      isGlass: isGlass,
      hasAwning: hasAwning,
      hasBillboard: i % 4 == 1,
      seed: i + 1,
      castShadow: true,
      pbr: pbr,
    );
  }

  // Authentic Incheon Songdo landmarks matching the DevFest Incheon cityscape:
  _addPoscoSongdoTower(root, pbr);
  _addGTower(root, pbr);
  _addSongdoConvensia(root, pbr);
  _addGyeongwonjaeHanok(root, pbr);
  _addTriBowl(root, pbr);
  _addSongdoCanal(root, pbr);
}

/// POSCO Tower-Songdo silhouette (`~30m` tapered silver-blue glass skyscraper).
void _addPoscoSongdoTower(Node root, CityPbrAssets pbr) {
  final tower = Node(
    name: 'songdo_posco_tower',
    localTransform: trs(vm.Vector3(-2.5, 0, -45.5)),
  );
  final podiumMat = WorldShapes.darkSlab(const Color(0xFFE2E8F0), roughness: 0.65);
  final glassMat = pbr.facadeGlass;
  final crownMat = WorldShapes.pbr(const Color(0xFF93C5FD), metallic: 0.62, roughness: 0.22);

  tower.add(
    WorldShapes.meshNode(
      name: 'posco_apron',
      geometry: tiledFlatRect(12.0, 10.0, tileW: 3.0, tileD: 3.0),
      material: pbr.pavement,
      position: vm.Vector3(0, 0.025, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  tower.add(
    WorldShapes.meshNode(
      name: 'posco_podium',
      geometry: tiledFacadeBox(9.2, 4.2, 7.6),
      material: pbr.facadeStone,
      position: vm.Vector3(0, 0, 0),
    ),
  );
  tower.add(
    WorldShapes.meshNode(
      name: 'posco_shaft_low',
      geometry: tiledFacadeBox(7.8, 12.0, 6.2),
      material: glassMat,
      position: vm.Vector3(0, 4.2, 0),
    ),
  );
  tower.add(
    WorldShapes.meshNode(
      name: 'posco_belt',
      geometry: CuboidGeometry(vm.Vector3(8.0, 0.35, 6.4)),
      material: podiumMat,
      position: vm.Vector3(0, 16.35, 0),
    ),
  );
  tower.add(
    WorldShapes.meshNode(
      name: 'posco_shaft_high',
      geometry: tiledFacadeBox(6.2, 10.5, 5.0),
      material: glassMat,
      position: vm.Vector3(0, 16.5, 0),
    ),
  );
  // Slanted diamond crown + beacon mast
  tower.add(
    WorldShapes.meshNode(
      name: 'posco_crown',
      geometry: WedgeGeometry(vm.Vector3(5.6, 3.2, 4.6)),
      material: crownMat,
      position: vm.Vector3(0, 28.6, 0),
    ),
  );
  tower.add(
    WorldShapes.meshNode(
      name: 'posco_spire',
      geometry: CylinderGeometry(bottomRadius: 0.16, topRadius: 0.04, height: 3.0, radialSegments: 10),
      material: podiumMat,
      position: vm.Vector3(0, 31.4, 0),
    ),
  );
  root.add(tower);
}

/// Songdo G-Tower (`x = -23.0, z = -43.5`) with its signature hollow mid-tower cutout.
void _addGTower(Node root, CityPbrAssets pbr) {
  final gt = Node(
    name: 'songdo_g_tower',
    localTransform: trs(vm.Vector3(-23.0, 0, -43.5)),
  );
  final glassMat = pbr.facadeGlass;
  final steelTrim = WorldShapes.darkSlab(const Color(0xFF475569), metallic: 0.5, roughness: 0.35);

  gt.add(
    WorldShapes.meshNode(
      name: 'gt_apron',
      geometry: tiledFlatRect(11.4, 8.6, tileW: 3.0, tileD: 3.0),
      material: pbr.pavement,
      position: vm.Vector3(0, 0.025, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  // Lower base block (`y = 0..7.2`)
  gt.add(
    WorldShapes.meshNode(
      name: 'gt_base',
      geometry: tiledFacadeBox(9.0, 7.2, 5.6),
      material: glassMat,
      position: vm.Vector3(0, 0, 0),
    ),
  );
  // Left & right twin columns framing the signature hollow sky-garden cutout (`y = 7.2..14.0`)
  gt.add(
    WorldShapes.meshNode(
      name: 'gt_col_left',
      geometry: tiledFacadeBox(2.9, 6.8, 5.4),
      material: glassMat,
      position: vm.Vector3(-3.05, 7.2, 0),
    ),
  );
  gt.add(
    WorldShapes.meshNode(
      name: 'gt_col_right',
      geometry: tiledFacadeBox(3.1, 6.8, 5.4),
      material: glassMat,
      position: vm.Vector3(2.95, 7.2, 0),
    ),
  );
  // Sky-garden green strip inside the cutout
  gt.add(
    WorldShapes.meshNode(
      name: 'gt_skygarden',
      geometry: CuboidGeometry(vm.Vector3(3.1, 0.25, 4.6)),
      material: WorldShapes.darkSlab(const Color(0xFF4D8B55), roughness: 0.85),
      position: vm.Vector3(-0.05, 7.32, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  // Cantilevered upper observatory bridge (`y = 14.0..20.2`)
  gt.add(
    WorldShapes.meshNode(
      name: 'gt_crown',
      geometry: tiledFacadeBox(10.2, 6.2, 5.8),
      material: glassMat,
      position: vm.Vector3(-0.4, 14.0, 0),
    ),
  );
  gt.add(
    WorldShapes.meshNode(
      name: 'gt_roof_cap',
      geometry: CuboidGeometry(vm.Vector3(10.5, 0.36, 6.1)),
      material: steelTrim,
      position: vm.Vector3(-0.4, 20.38, 0),
    ),
  );
  root.add(gt);
}

/// Songdo Convensia (`x = +16.8, z = -43.5`), DevFest Incheon host venue with 5 sculpted wave peaks.
void _addSongdoConvensia(Node root, CityPbrAssets pbr) {
  final conv = Node(
    name: 'songdo_convensia',
    localTransform: trs(vm.Vector3(16.8, 0, -43.5)),
  );
  final hallGlass = WorldShapes.pbr(const Color(0xFF2B4358), metallic: 0.55, roughness: 0.18);
  final shellWhite = WorldShapes.darkSlab(const Color(0xFFF1F5F9), roughness: 0.42);
  final shellShade = WorldShapes.darkSlab(const Color(0xFFE2E8F0), roughness: 0.48);

  conv.add(
    WorldShapes.meshNode(
      name: 'conv_apron',
      geometry: tiledFlatRect(15.6, 10.6, tileW: 3.0, tileD: 3.0),
      material: pbr.pavement,
      position: vm.Vector3(0, 0.025, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  conv.add(
    WorldShapes.meshNode(
      name: 'conv_hall',
      geometry: CuboidGeometry(vm.Vector3(13.2, 4.2, 7.8)),
      material: hallGlass,
      position: vm.Vector3(0, 2.1, 0),
    ),
  );
  // 5 dramatic undulating white wave-shell bays along the roofline
  for (var b = 0; b < 5; b++) {
    final bx = -5.0 + b * 2.5;
    final peakH = (b.isEven ? 3.2 : 2.3);
    conv.add(
      WorldShapes.meshNode(
        name: 'conv_wave_$b',
        geometry: WedgeGeometry(vm.Vector3(2.45, peakH, 8.6)),
        material: b.isEven ? shellWhite : shellShade,
        position: vm.Vector3(bx, 4.2 + peakH * 0.5, 0),
        rotY: math.pi * 0.5,
      ),
    );
  }
  root.add(conv);
}

/// Gyeongwonjae Hanok Hotel (`x = -12.8, z = -29.5`) near Central Park.
void _addGyeongwonjaeHanok(Node root, CityPbrAssets pbr) {
  final hanok = Node(
    name: 'songdo_gyeongwonjae',
    localTransform: trs(vm.Vector3(-12.8, 0, -29.5)),
  );
  final courtStone = pbr.plazaTiles;
  final timberMat = WorldShapes.darkSlab(const Color(0xFF6B3E26), roughness: 0.72);
  final plasterMat = WorldShapes.darkSlab(const Color(0xFFF3EFE6), roughness: 0.82);
  final giwaMat = WorldShapes.darkSlab(const Color(0xFF28303B), roughness: 0.62);

  hanok.add(
    WorldShapes.meshNode(
      name: 'hanok_courtyard',
      geometry: tiledFlatRect(9.2, 7.6, tileW: 2.5, tileD: 2.5),
      material: courtStone,
      position: vm.Vector3(0, 0.03, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  // Perimeter low hanok courtyard wall (`담장`)
  hanok.add(
    WorldShapes.meshNode(
      name: 'hanok_wall_s',
      geometry: CuboidGeometry(vm.Vector3(8.8, 0.85, 0.24)),
      material: plasterMat,
      position: vm.Vector3(0, 0.425, 3.6),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  for (final (id, px, pz, w, d, rot) in [
    ('main', 0.0, -1.6, 5.8, 2.8, 0.0),
    ('west', -3.0, 1.0, 2.4, 3.6, 0.0),
    ('east', 3.0, 1.0, 2.4, 3.6, 0.0),
  ]) {
    final wing = Node(
      name: 'hanok_$id',
      localTransform: trs(vm.Vector3(px, 0, pz), rotY: rot),
    );
    wing.add(
      WorldShapes.meshNode(
        name: 'hw_${id}_base',
        geometry: CuboidGeometry(vm.Vector3(w + 0.3, 0.4, d + 0.3)),
        material: timberMat,
        position: vm.Vector3(0, 0.2, 0),
      ),
    );
    wing.add(
      WorldShapes.meshNode(
        name: 'hw_${id}_body',
        geometry: CuboidGeometry(vm.Vector3(w, 2.1, d)),
        material: plasterMat,
        position: vm.Vector3(0, 1.45, 0),
      ),
    );
    wing.add(
      WorldShapes.meshNode(
        name: 'hw_${id}_roof',
        geometry: WedgeGeometry(vm.Vector3(w + 0.85, 1.55, d + 0.85)),
        material: giwaMat,
        position: vm.Vector3(0, 3.25, 0),
      ),
    );
    hanok.add(wing);
  }
  root.add(hanok);
}

/// Songdo Tri-bowl (`x = +29.8, z = -19.0`): 3 sculpted inverted cones on a water pool.
void _addTriBowl(Node root, CityPbrAssets pbr) {
  final tb = Node(
    name: 'songdo_tribowl',
    localTransform: trs(vm.Vector3(29.8, 0, -19.0)),
  );
  final poolMat = WorldShapes.pbr(
    const Color(0xFF0EA5E9),
    metallic: 0.25,
    roughness: 0.14,
  );
  final deckMat = WorldShapes.darkSlab(const Color(0xFFE2E8F0), roughness: 0.72);
  final bowlMat = WorldShapes.pbr(const Color(0xFFF1F5F9), metallic: 0.48, roughness: 0.26);

  tb.add(
    WorldShapes.meshNode(
      name: 'tb_deck_rim',
      geometry: CuboidGeometry(vm.Vector3(8.4, 0.14, 7.6)),
      material: deckMat,
      position: vm.Vector3(0, 0.07, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  tb.add(
    WorldShapes.meshNode(
      name: 'tb_water_pool',
      geometry: CuboidGeometry(vm.Vector3(7.6, 0.08, 6.8)),
      material: poolMat,
      position: vm.Vector3(0, 0.15, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  for (final (idx, bx, bz, topR) in [
    (0, -1.7, -1.1, 1.75),
    (1, 1.8, -0.8, 1.65),
    (2, 0.0, 1.5, 1.85),
  ]) {
    tb.add(
      WorldShapes.meshNode(
        name: 'tb_bowl_$idx',
        geometry: CylinderGeometry(
          bottomRadius: 0.62,
          topRadius: topR,
          height: 2.35,
          radialSegments: 22,
        ),
        material: bowlMat,
        position: vm.Vector3(bx, 1.32, bz),
      ),
    );
  }
  root.add(tb);
}

/// Songdo Central Park Canal flowing southeast into Protocol Bridges harbor,
/// crossed cleanly by a white arched bridge on `conn_south_east` (`x = 10.6`).
void _addSongdoCanal(Node root, CityPbrAssets pbr) {
  final waterMat = WorldShapes.pbr(
    const Color(0xFF38BDF8),
    metallic: 0.28,
    roughness: 0.14,
  );
  final stoneEdge = WorldShapes.darkSlab(const Color(0xFFD5DCE4), roughness: 0.78);
  final archWhite = WorldShapes.darkSlab(const Color(0xFFF8FAFC), roughness: 0.45);

  // Waterfront canal segment (`x = 4.0..17.6, z = 17.6`) clear of Central Park, Rooftop Cafe, and Harbor
  root.add(
    WorldShapes.meshNode(
      name: 'songdo_canal_curb',
      geometry: CuboidGeometry(vm.Vector3(14.2, 0.05, 3.3)),
      material: stoneEdge,
      position: vm.Vector3(10.8, 0.025, 17.6),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'songdo_canal_water',
      geometry: CuboidGeometry(vm.Vector3(13.8, 0.06, 2.7)),
      material: waterMat,
      position: vm.Vector3(10.8, 0.055, 17.6),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  // Raised bridge deck + upright Songdo arch trusses crossing `conn_south_east` (`x = 10.6`) over the canal
  root.add(
    WorldShapes.meshNode(
      name: 'canal_bridge_deck',
      geometry: CuboidGeometry(vm.Vector3(4.3, 0.14, 3.6)),
      material: stoneEdge,
      position: vm.Vector3(10.6, 0.10, 17.6),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'canal_bridge_road',
      geometry: tiledFlatRect(3.8, 3.6, tileW: 3.8, tileD: 3.6),
      material: pbr.asphalt,
      position: vm.Vector3(10.6, 0.175, 17.6),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  const archPts = <(double z, double y)>[
    (15.85, 0.18),
    (16.55, 1.15),
    (17.60, 1.52),
    (18.65, 1.15),
    (19.35, 0.18),
  ];
  for (final xSide in [-2.05, 2.05]) {
    for (var s = 0; s < archPts.length - 1; s++) {
      final (z0, y0) = archPts[s];
      final (z1, y1) = archPts[s + 1];
      root.add(
        WorldShapes.beam(
          name: 'canal_arch_${xSide}_$s',
          start: vm.Vector3(10.6 + xSide, y0, z0),
          end: vm.Vector3(10.6 + xSide, y1, z1),
          thickness: 0.15,
          material: archWhite,
        ),
      );
    }
  }
  // Floating Songdo water taxi on east stretch
  root.add(
    WorldShapes.meshNode(
      name: 'canal_water_taxi',
      geometry: CuboidGeometry(vm.Vector3(1.5, 0.36, 0.68)),
      material: WorldShapes.pbr(const Color(0xFFF8FAFC), roughness: 0.35),
      position: vm.Vector3(14.8, 0.24, 17.6),
      rotY: 0.08,
      shadowMode: ShadowCastingMode.off,
    ),
  );
}

void _addRealisticBuilding(
  Node root, {
  required String name,
  required vm.Vector3 position,
  required double yaw,
  required double w,
  required double h,
  required double d,
  required Material facadeMat,
  required bool isGlass,
  required int seed,
  required bool castShadow,
  bool hasAwning = false,
  bool hasBillboard = false,
  CityPbrAssets? pbr,
}) {
  final shadow = castShadow ? ShadowCastingMode.on : ShadowCastingMode.off;
  final trimMat = WorldShapes.darkSlab(
    isGlass ? const Color(0xFF3A4048) : const Color(0xFFC2BBAE),
    metallic: isGlass ? 0.45 : 0.04,
    roughness: isGlass ? 0.35 : 0.72,
  );
  final ledgeMat = WorldShapes.darkSlab(
    isGlass ? const Color(0xFF4A5058) : const Color(0xFFB3AC9F),
    metallic: isGlass ? 0.35 : 0.04,
    roughness: 0.65,
  );
  final baseMat = WorldShapes.darkSlab(
    isGlass ? const Color(0xFF282E36) : const Color(0xFF494D54),
    roughness: 0.78,
  );
  final shopGlassMat = WorldShapes.pbr(const Color(0xFF1F2D3D), metallic: 0.5, roughness: 0.16);
  final gravelMat = WorldShapes.darkSlab(const Color(0xFF77746E), roughness: 0.92);
  final hvacMat = WorldShapes.darkSlab(const Color(0xFFA3A5A6), roughness: 0.65);
  final darkMetalMat = WorldShapes.darkSlab(const Color(0xFF2E3236), roughness: 0.45);

  final bldg = Node(
    name: name,
    localTransform: trs(position, rotY: yaw),
  );

  // Sidewalk concrete apron around building footprint
  if (pbr != null) {
    bldg.add(
      WorldShapes.meshNode(
        name: '${name}_sidewalk_apron',
        geometry: tiledFlatRect(w + 1.4, d + 1.4, tileW: 3.0, tileD: 3.0),
        material: pbr.pavement,
        position: vm.Vector3(0, 0.025, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  const groundFloorH = 2.45;
  const ledgeH = 0.22;
  final upperY = groundFloorH + ledgeH;
  final upperH = math.max(2.6, h - upperY);

  // 1. Dark ground floor lobby + glazed street-facing retail windows
  bldg.add(
    WorldShapes.meshNode(
      name: '${name}_lobby',
      geometry: CuboidGeometry(vm.Vector3(w + 0.24, groundFloorH, d + 0.24)),
      material: baseMat,
      position: vm.Vector3(0, groundFloorH * 0.5, 0),
      shadowMode: shadow,
    ),
  );
  bldg.add(
    WorldShapes.meshNode(
      name: '${name}_shop_window',
      geometry: CuboidGeometry(vm.Vector3(w * 0.76, 1.55, d + 0.30)),
      material: shopGlassMat,
      position: vm.Vector3(0, 1.15, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Colorful striped ground-floor cloth awning facing +Z street
  if (hasAwning) {
    final awningPalette = [
      const Color(0xFF2563EB),
      const Color(0xFFC2410C),
      const Color(0xFF0F766E),
      const Color(0xFF1D4ED8),
    ];
    final stripeA = WorldShapes.darkSlab(awningPalette[seed % awningPalette.length], roughness: 0.7);
    final stripeB = WorldShapes.darkSlab(const Color(0xFFF8FAFC), roughness: 0.7);
    const segs = 7;
    final segW = (w * 0.78) / segs;
    for (var s = 0; s < segs; s++) {
      bldg.add(
        WorldShapes.meshNode(
          name: '${name}_awning_$s',
          geometry: WedgeGeometry(vm.Vector3(segW - 0.01, 0.34, 0.62)),
          material: s.isEven ? stripeA : stripeB,
          position: vm.Vector3(-w * 0.39 + (s + 0.5) * segW, 2.12, d * 0.5 + 0.38),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }

  bldg.add(
    WorldShapes.meshNode(
      name: '${name}_ledge',
      geometry: CuboidGeometry(vm.Vector3(w + 0.38, ledgeH, d + 0.38)),
      material: ledgeMat,
      position: vm.Vector3(0, groundFloorH + ledgeH * 0.5, 0),
      shadowMode: shadow,
    ),
  );

  // 2. Real PBR tiled-window facade above ledge
  bldg.add(
    WorldShapes.meshNode(
      name: '${name}_facade',
      geometry: tiledFacadeBox(w, upperH, d),
      material: facadeMat,
      position: vm.Vector3(0, upperY, 0),
      shadowMode: shadow,
    ),
  );

  // 3. Corner pilasters
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      bldg.add(
        WorldShapes.meshNode(
          name: '${name}_corner_${sx}_$sz',
          geometry: CuboidGeometry(vm.Vector3(0.36, upperH, 0.36)),
          material: trimMat,
          position: vm.Vector3(
            sx * (w * 0.5 - 0.04),
            upperY + upperH * 0.5,
            sz * (d * 0.5 - 0.04),
          ),
          shadowMode: shadow,
        ),
      );
    }
  }

  // 4. Roof cornice, gravel deck, 4-sided raised parapet wall
  final roofY = upperY + upperH;
  bldg.add(
    WorldShapes.meshNode(
      name: '${name}_cornice',
      geometry: CuboidGeometry(vm.Vector3(w + 0.44, 0.32, d + 0.44)),
      material: ledgeMat,
      position: vm.Vector3(0, roofY + 0.16, 0),
      shadowMode: shadow,
    ),
  );
  bldg.add(
    WorldShapes.meshNode(
      name: '${name}_gravel',
      geometry: CuboidGeometry(vm.Vector3(w - 0.1, 0.14, d - 0.1)),
      material: gravelMat,
      position: vm.Vector3(0, roofY + 0.39, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  for (final s in [-1.0, 1.0]) {
    bldg.add(
      WorldShapes.meshNode(
        name: '${name}_parapet_z_$s',
        geometry: CuboidGeometry(vm.Vector3(w + 0.44, 0.54, 0.2)),
        material: trimMat,
        position: vm.Vector3(0, roofY + 0.59, s * (d * 0.5 + 0.1)),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    bldg.add(
      WorldShapes.meshNode(
        name: '${name}_parapet_x_$s',
        geometry: CuboidGeometry(vm.Vector3(0.2, 0.54, d)),
        material: trimMat,
        position: vm.Vector3(s * (w * 0.5 + 0.1), roofY + 0.59, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // 5. Rooftop HVAC + water tank / stair penthouse + optional city billboard
  final roofTop = roofY + 0.46;
  if (w >= 5.2 && d >= 4.8) {
    final sideSign = seed.isEven ? 1.0 : -1.0;
    final hx = sideSign * (w * 0.22);
    final hz = -d * 0.18;
    bldg.add(
      WorldShapes.meshNode(
        name: '${name}_hvac',
        geometry: CuboidGeometry(vm.Vector3(1.8, 0.95, 1.2)),
        material: hvacMat,
        position: vm.Vector3(hx, roofTop + 0.475, hz),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    bldg.add(
      WorldShapes.meshNode(
        name: '${name}_hvac_fan',
        geometry: CuboidGeometry(vm.Vector3(0.7, 0.12, 0.7)),
        material: darkMetalMat,
        position: vm.Vector3(hx + 0.35, roofTop + 1.01, hz),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    final tx = -sideSign * (w * 0.22);
    final tz = d * 0.18;
    if (seed % 3 == 0) {
      bldg.add(
        WorldShapes.meshNode(
          name: '${name}_stairbox',
          geometry: CuboidGeometry(vm.Vector3(1.6, 1.45, 1.5)),
          material: trimMat,
          position: vm.Vector3(tx, roofTop + 0.725, tz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    } else {
      for (final lx in [-0.42, 0.42]) {
        for (final lz in [-0.42, 0.42]) {
          bldg.add(
            WorldShapes.meshNode(
              name: '${name}_tank_leg_${lx}_$lz',
              geometry: CuboidGeometry(vm.Vector3(0.1, 0.85, 0.1)),
              material: darkMetalMat,
              position: vm.Vector3(tx + lx, roofTop + 0.425, tz + lz),
              shadowMode: ShadowCastingMode.off,
            ),
          );
        }
      }
      bldg.add(
        WorldShapes.meshNode(
          name: '${name}_tank',
          geometry: CylinderGeometry(bottomRadius: 0.62, topRadius: 0.62, height: 1.05, radialSegments: 14),
          material: hvacMat,
          position: vm.Vector3(tx, roofTop + 1.375, tz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }

  if (hasBillboard) {
    final bbAccents = [DeckPalette.cyan, DeckPalette.amber, DeckPalette.indigo, DeckPalette.emerald];
    bldg.add(
      WorldShapes.meshNode(
        name: '${name}_billboard_frame',
        geometry: CuboidGeometry(vm.Vector3(w * 0.66, 1.45, 0.20)),
        material: darkMetalMat,
        position: vm.Vector3(0, roofTop + 1.15, d * 0.34),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    bldg.add(
      WorldShapes.meshNode(
        name: '${name}_billboard_face',
        geometry: CuboidGeometry(vm.Vector3(w * 0.60, 1.22, 0.24)),
        material: WorldShapes.pbr(bbAccents[seed % bbAccents.length], roughness: 0.42),
        position: vm.Vector3(0, roofTop + 1.15, d * 0.34),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  root.add(bldg);
}

// ─────────────────────────────────────────────────────────────────────────────
// 360-Degree Horizon Skyline Ring
// ─────────────────────────────────────────────────────────────────────────────

void _buildDistantSkyline(Node root, CityPbrAssets pbr) {
  final capMat = WorldShapes.darkSlab(const Color(0xFFB8B4AC), roughness: 0.75);

  const count = 30;
  for (var i = 0; i < count; i++) {
    final angle = i * (2 * math.pi / count) + 0.11;
    final x = math.cos(angle) * (58.0 + (i % 3) * 5.0);
    final z = math.sin(angle) * (58.0 + (i % 3) * 5.0);
    if (z > 28 && x.abs() < 16) continue;

    final h = 14.0 + ((i * 7) % 16).toDouble();
    final w = 6.2 + (i % 3) * 1.4;
    final d = 5.6 + ((i + 1) % 3) * 1.3;
    final mat = pbr.facades[i % pbr.facades.length];

    root.add(
      WorldShapes.meshNode(
        name: 'skyline_tower_$i',
        geometry: tiledFacadeBox(w, h, d),
        material: mat,
        position: vm.Vector3(x, 0, z),
        rotY: angle,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'skyline_cap_$i',
        geometry: CuboidGeometry(vm.Vector3(w + 0.3, 0.5, d + 0.3)),
        material: capMat,
        position: vm.Vector3(x, h + 0.25, z),
        rotY: angle,
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Rolling Green Horizon Hills + Giant Rotating Northeast Ferris Wheel
// ─────────────────────────────────────────────────────────────────────────────

void _buildHorizonAndFerrisWheel(Node root, CityAnimationHandles handles) {
  final hillMats = [
    WorldShapes.darkSlab(const Color(0xFF4F7950), roughness: 0.94),
    WorldShapes.darkSlab(const Color(0xFF5D855A), roughness: 0.94),
    WorldShapes.darkSlab(const Color(0xFF436A47), roughness: 0.94),
  ];

  // Soft distant meadow hills wrapping the horizon cleanly beyond skyscrapers
  for (var i = 0; i < 18; i++) {
    final a = i * (2 * math.pi / 18) + 0.15;
    final r = 104.0 + (i % 3) * 14.0;
    final hx = math.cos(a) * r;
    final hz = math.sin(a) * r;
    if (hz > 50 && hx.abs() < 26) continue;
    final rx = 24.0 + (i % 3) * 8.0;
    final ry = 10.0 + (i % 4) * 3.5;
    final rz = 18.0 + ((i + 1) % 3) * 7.0;
    root.add(
      WorldShapes.meshNode(
        name: 'horizon_hill_$i',
        geometry: SphereGeometry(radius: 1.0, segments: 18, rings: 10),
        material: hillMats[i % hillMats.length],
        position: vm.Vector3(hx, -2.5, hz),
        rotY: a,
        scale: vm.Vector3(rx, ry, rz),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // Giant Rotating Ferris Wheel on the Northeast Skyline (like reference city skyline)
  final wheelBase = Node(
    name: 'skyline_ferris_wheel',
    localTransform: trs(vm.Vector3(48.0, 0, -48.0), rotY: -0.62),
  );
  final steelWhite = WorldShapes.darkSlab(const Color(0xFFF1F5F9), metallic: 0.25, roughness: 0.4);
  final steelDark = WorldShapes.darkSlab(const Color(0xFF334155), metallic: 0.55, roughness: 0.38);

  const hubY = 16.5;
  const wheelR = 13.5;

  // Twin A-frame support legs
  for (final sz in [-1.5, 1.5]) {
    for (final side in [-1.0, 1.0]) {
      wheelBase.add(
        WorldShapes.beam(
          name: 'ferris_leg_${sz}_$side',
          start: vm.Vector3(side * 6.8, 0.0, sz * 1.3),
          end: vm.Vector3(0.0, hubY, sz),
          thickness: 0.42,
          material: steelWhite,
        ),
      );
    }
  }
  wheelBase.add(
    WorldShapes.meshNode(
      name: 'ferris_axle',
      geometry: CylinderGeometry(bottomRadius: 0.55, topRadius: 0.55, height: 3.4, radialSegments: 14),
      material: steelDark,
      position: vm.Vector3(0, hubY, 0),
      rotX: math.pi * 0.5,
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Rotating wheel rotor + rims + 16 spokes + 16 colorful cabins
  final rotor = Node(name: 'ferris_rotor')..position = vm.Vector3(0, hubY, 0);
  for (final sz in [-0.85, 0.85]) {
    rotor.add(
      WorldShapes.meshNode(
        name: 'ferris_rim_$sz',
        geometry: TorusGeometry(radius: wheelR, tubeRadius: 0.22, radialSegments: 48),
        material: steelWhite,
        position: vm.Vector3(0, 0, sz),
        rotX: math.pi * 0.5,
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  final gondolaColors = [
    DeckPalette.cyan,
    DeckPalette.amber,
    DeckPalette.coral,
    DeckPalette.emerald,
  ];
  const spokes = 16;
  for (var s = 0; s < spokes; s++) {
    final a = s * (2 * math.pi / spokes);
    final px = math.cos(a) * wheelR;
    final py = math.sin(a) * wheelR;
    for (final sz in [-0.85, 0.85]) {
      rotor.add(
        WorldShapes.beam(
          name: 'ferris_spoke_${s}_$sz',
          start: vm.Vector3(0, 0, sz),
          end: vm.Vector3(px, py, sz),
          thickness: 0.14,
          material: steelWhite,
        ),
      );
    }
    rotor.add(
      WorldShapes.meshNode(
        name: 'ferris_gondola_$s',
        geometry: CuboidGeometry(vm.Vector3(1.15, 1.35, 1.35)),
        material: WorldShapes.pbr(gondolaColors[s % gondolaColors.length], roughness: 0.45),
        position: vm.Vector3(px, py, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  wheelBase.add(rotor);
  root.add(wheelBase);
  handles.ferrisWheelRotor = rotor;
}

// ─────────────────────────────────────────────────────────────────────────────
// 110+ Sculpted Multi-Species City Trees & Boulevard Street Lamps
// ─────────────────────────────────────────────────────────────────────────────

/// Returns `true` if world `(x, z)` lies within [pad] meters of any road,
/// sidewalk, plaza stone pad, district platform, Songdo landmark, canal, or
/// the Rooftop Cafe building / reveal sightline.
bool isBlockedForTree(double x, double z, {double pad = 1.45}) {
  // 1. Central Plaza stone pedestal (`r = 8.6`)
  if (math.sqrt(x * x + z * z) < 8.65 + pad * 0.45) return true;

  // 2. Central Park Ring & Outer Metropolitan Ring boulevards (`width 5.4 + 1.6 sidewalk = 7.0`)
  final innerRingHalf = 3.55 + pad;
  if ((z - (-12.6)).abs() < innerRingHalf && x.abs() < 14.8 + pad) return true;
  if ((z - 12.2).abs() < innerRingHalf && x.abs() < 14.8 + pad) return true;
  if ((x - (-11.6)).abs() < innerRingHalf && z >= -15.0 - pad && z <= 14.6 + pad) return true;
  if ((x - 11.6).abs() < innerRingHalf && z >= -15.0 - pad && z <= 14.6 + pad) return true;

  final outerHalf = 3.55 + pad;
  if ((z - (-36.5)).abs() < outerHalf && x >= -39.5 - pad && x <= 41.5 + pad) return true;
  if ((z - 36.5).abs() < outerHalf && x >= -39.5 - pad && x <= 41.5 + pad) return true;
  if ((x - (-36.5)).abs() < outerHalf && z.abs() < 39.5 + pad) return true;
  if ((x - 38.5).abs() < outerHalf && z.abs() < 39.5 + pad) return true;

  // 3. Connector cross-avenues (`width 4.0 + 1.6 sidewalk = 5.6`)
  final connHalf = 2.85 + pad;
  if ((z - 2.8).abs() < connHalf && x >= -36.5 && x <= -12.0) return true;
  if ((x - (-2.8)).abs() < connHalf && z >= -36.5 && z <= -12.6) return true;
  if ((z - 11.2).abs() < connHalf && x >= 12.0 && x <= 38.5) return true;
  if ((x - 10.6).abs() < connHalf && z >= 12.2 && z <= 36.5) return true;

  // 4. Rooftop Cafe building (`-1.8, 25.0`, w=8.4, d=6.8 + apron) & camera aisle
  if (x >= -7.0 - pad && x <= 3.4 + pad && z >= 20.4 - pad && z <= 29.6 + pad) {
    return true;
  }
  if (x >= -5.5 && x <= 4.5 && z >= 29.0 && z <= 46.0) return true;

  // 5. All 6 outer ADK districts, East Gym, Songdo Canal, and Landmarks
  final exclusionRects = <(double x0, double x1, double z0, double z1)>[
    (-32.5, -14.0, 8.0, 29.5), // Entry Gate
    (-26.0, -6.5, -22.5, -14.5), // Event Highway (strictly north of inner_north)
    (0.0, 24.5, -33.5, -14.5), // Orchestration Junction (strictly north of inner_north)
    (15.5, 35.5, -11.5, 11.5), // Tools Foundry & East Gym
    (9.0, 35.5, 9.0, 38.5), // Protocol Bridges
    (-27.0, -7.5, 19.5, 42.5), // Trade-off Seesaw
    (3.2, 18.2, 15.2, 20.0), // Songdo Canal
    (-8.8, 3.8, -51.0, -40.0), // POSCO Tower-Songdo
    (-29.0, -17.0, -48.5, -38.5), // G-Tower
    (8.8, 24.8, -49.2, -37.8), // Songdo Convensia
    (-17.8, -7.8, -34.0, -25.0), // Gyeongwonjae Hanok
    (25.2, 34.4, -23.2, -14.8), // Tri-bowl
    (-34.5, -24.5, -14.5, -6.5), // Northwest storefronts
    (-34.0, -17.0, -34.0, -24.5), // North blocks
    (2.0, 35.0, -47.5, -23.5), // Northeast towers
    (-31.0, -13.5, -8.5, -1.0), // Mid-west blocks
    (14.5, 22.0, -21.0, -14.0), // Mid-east block
    (-34.0, -13.5, 39.0, 47.0), // South-west framing blocks
    (12.5, 33.0, 38.5, 47.0), // South-east framing blocks
  ];
  for (final (x0, x1, z0, z1) in exclusionRects) {
    if (x >= x0 - pad && x <= x1 + pad && z >= z0 - pad && z <= z1 + pad) {
      return true;
    }
  }
  return false;
}

/// Curated, collision-free tree placements across Central Park corners, city
/// park pockets, Gyeongwonjae courtyard, residential lanes, and outer outskirts.
List<(double x, double z, CityTreeKind kind, double scale)> buildCuratedTreeSpots() {
  final spots = <(double x, double z, CityTreeKind kind, double scale)>[];

  // 1. Central Park 4 grass lawn corners (compact manicured sakura & ginkgo, `pad = 0.25`)
  const parkCorners = <(double, double, CityTreeKind, double)>[
    (-7.3, -7.6, CityTreeKind.sakura, 0.56),
    (7.3, -7.6, CityTreeKind.ginkgo, 0.56),
    (-7.3, 7.2, CityTreeKind.ginkgo, 0.56),
    (7.3, 7.2, CityTreeKind.sakura, 0.56),
  ];
  for (final (x, z, kind, sc) in parkCorners) {
    if (!isBlockedForTree(x, z, pad: 0.20)) {
      spots.add((x, z, kind, sc));
    }
  }

  // 2. City park pockets & Songdo greenway strips (strict `pad = 1.45` clearance)
  final candidates = <(double, double, CityTreeKind)>[
    // West & North Park green pockets
    (-17.8, -1.6, CityTreeKind.sakura),
    (-22.5, -1.4, CityTreeKind.zelkova),
    (-30.5, -2.0, CityTreeKind.ginkgo),
    (-19.5, 7.2, CityTreeKind.sakura),
    (-28.5, 7.0, CityTreeKind.zelkova),
    (-24.0, -24.5, CityTreeKind.ginkgo),
    (-18.5, -24.5, CityTreeKind.sakura),
    (-7.6, -18.8, CityTreeKind.zelkova),
    (-7.6, -24.0, CityTreeKind.ginkgo),
    (2.6, -18.8, CityTreeKind.sakura),
    // South & East green corridors around Cafe, Canal, and Districts
    (-8.2, 18.0, CityTreeKind.sakura),
    (5.6, 23.2, CityTreeKind.ginkgo),
    (5.6, 28.8, CityTreeKind.zelkova),
    (24.0, 15.8, CityTreeKind.sakura),
    // Gyeongwonjae & Northern Songdo Promenade green pockets
    (-17.5, -18.5, CityTreeKind.pine),
    (22.0, -14.8, CityTreeKind.pine),
    // Outer Residential Village Yards (`x < -42`, `x > 44`)
    for (var i = 0; i < 6; i++)
      (-43.5, -14.0 + i * 9.5, i.isEven ? CityTreeKind.pine : CityTreeKind.zelkova),
    for (var i = 0; i < 6; i++)
      (45.5, -18.0 + i * 9.5, i.isEven ? CityTreeKind.sakura : CityTreeKind.pine),
    // Lush Green Park Outskirts Belt wrapping horizon cleanly outside skyline (`r = 66..75`)
    for (var i = 0; i < 36; i++)
      (
        math.cos(i * (2 * math.pi / 36) + 0.08) * (66.0 + (i % 3) * 4.5),
        math.sin(i * (2 * math.pi / 36) + 0.08) * (66.0 + (i % 3) * 4.5),
        CityTreeKind.values[i % CityTreeKind.values.length],
      ),
  ];

  for (var i = 0; i < candidates.length; i++) {
    final (x, z, kind) = candidates[i];
    if (isBlockedForTree(x, z, pad: 1.45)) continue;
    spots.add((x, z, kind, 0.72 + (i % 4) * 0.08));
  }
  return spots;
}

void _buildTreesAndLamps(CityAnimationHandles handles) {
  final treeSpots = buildCuratedTreeSpots();
  for (var idx = 0; idx < treeSpots.length; idx++) {
    final (x, z, kind, treeScale) = treeSpots[idx];
    final rotY = (idx * 1.618) % (math.pi * 2);
    final shade = 0.86 + (idx % 4) * 0.05;
    handles.treePlacements.add(
      TreePlacement(
        kind,
        vm.Vector3(x, 0, z),
        rotY: rotY,
        scale: treeScale,
        shade: shade,
      ),
    );
  }

  // Street lamps along Central Park Ring (arms facing street) & Outer Ring sidewalks
  for (final (x, z, rotY) in <(double, double, double)>[
    (-6.0, -10.2, 0.0),
    (6.0, -10.2, 0.0),
    (-6.0, 9.8, math.pi),
    (6.0, 9.8, math.pi),
    (-9.2, -5.0, math.pi * 0.5),
    (-9.2, 5.0, math.pi * 0.5),
    (9.2, -5.0, -math.pi * 0.5),
    (9.2, 5.0, -math.pi * 0.5),
    // Outer avenue curbs
    (-22.0, -34.0, 0.0),
    (8.0, -34.0, 0.0),
    (26.0, -34.0, 0.0),
    (-24.0, 34.0, math.pi),
    (22.0, 34.0, math.pi),
    (-34.0, -20.0, math.pi * 0.5),
    (-34.0, 14.0, math.pi * 0.5),
    (36.0, -14.0, -math.pi * 0.5),
    (36.0, 18.0, -math.pi * 0.5),
  ]) {
    handles.lampPlacements.add(
      PropPlacement(vm.Vector3(x, 0.04, z), rotY: rotY, scale: 0.88),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Harbor Boats near Protocol Bridges (22, 0, 22)
// ─────────────────────────────────────────────────────────────────────────────

void _buildHarborBoats(Node root) {
  final hullMat = WorldShapes.darkSlab(const Color(0xFFF8FAFC), roughness: 0.45);
  final sailMats = [
    WorldShapes.pbr(DeckPalette.cyan, roughness: 0.6),
    WorldShapes.pbr(DeckPalette.amber, roughness: 0.6),
    WorldShapes.pbr(DeckPalette.emerald, roughness: 0.6),
  ];

  final boats = <(vm.Vector3, double)>[
    (vm.Vector3(16.5, 0.06, 15.5), 0.4),
    (vm.Vector3(29.0, 0.06, 13.8), -0.6),
    (vm.Vector3(30.5, 0.06, 29.0), 0.9),
  ];

  for (var i = 0; i < boats.length; i++) {
    final (pos, yaw) = boats[i];
    final boat = Node(
      name: 'harbor_boat_$i',
      localTransform: trs(pos, rotY: yaw),
    );
    boat.add(
      WorldShapes.meshNode(
        name: 'boat_hull_$i',
        geometry: CuboidGeometry(vm.Vector3(0.65, 0.24, 1.35)),
        material: hullMat,
        position: vm.Vector3(0, 0.12, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    boat.add(
      WorldShapes.meshNode(
        name: 'boat_sail_$i',
        geometry: WedgeGeometry(vm.Vector3(0.08, 1.15, 0.85)),
        material: sailMats[i % sailMats.length],
        position: vm.Vector3(0, 0.82, -0.05),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(boat);
  }
}
