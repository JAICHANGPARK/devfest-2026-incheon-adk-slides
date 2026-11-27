import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'dash_mascot.dart';
import 'districts.dart';
import 'math_helpers.dart';
import 'shapes.dart';

/// Constructs the surrounding **ADK Agents City & Village** architecture:
/// paved boulevards, crosswalks, cozy Agent Village studios, mid-rise offices
/// with window bands, a 360-degree horizon skyline, boulevard trees, street
/// lamps, harbor boats, and friendly villager Dashes.
void buildAgentsCityScenery(Scene scene, CityAnimationHandles handles) {
  final root = Node(name: 'agents_city_scenery');
  scene.add(root);

  _buildStreetsAndBoulevards(root);
  _buildPlazaParkProps(root);
  _buildAgentVillage(root, handles);
  _buildCityBlocksAndOffices(root);
  _buildDistantSkyline(root);
  _buildTreesAndLamps(root);
  _buildHarborBoats(root);
}

// ─────────────────────────────────────────────────────────────────────────────
// Exclusion Zones (District pads + Camera Sweep Corridors)
// ─────────────────────────────────────────────────────────────────────────────

bool _isProtectedZone(double x, double z, double pad) {
  // 1. Rooftop Desk Reveal corridor: from (0, 14, 36) sweeping back to (0, 26, 44).
  if (x.abs() < 8.5 + pad && z > 8.0 && z < 47.0) return true;

  // 2. Central Flutter Plaza + circular boulevard ring.
  if (math.sqrt(x * x + z * z) < 13.8 + pad) return true;

  // 3. Individual District Pads & immediate Camera Frontage.
  final boxes = <(double x0, double x1, double z0, double z1)>[
    // 01 Entry Gate (-24, 14) + cameras at (-29, 29) & (-15.5, 24.5)
    (-32.5, -14.0, 8.0, 29.5),
    // 02 Event Highway (-16, -18) + cameras at (-25, -4) & (-8, -5.5)
    (-27.0, -5.0, -22.5, -3.5),
    // 03 Orchestration Junction (12, -24) + front cameras at z ~ -16..-9
    (0.0, 24.5, -33.5, -9.5),
    // 04 Tools Foundry (28, -4) + camera at (16.5, 10.5)
    (15.5, 35.5, -11.5, 11.5),
    // 05 Protocol Bridges Harbor (22, 22) + cameras at (14, 36) & (11, 37.5)
    (9.0, 35.5, 9.0, 38.5),
    // 07 Trade-Off Seesaw (-18, 28) + camera at (-8.5, 41.5)
    (-27.0, -7.5, 19.5, 42.5),
  ];

  for (final (x0, x1, z0, z1) in boxes) {
    if (x >= x0 - pad && x <= x1 + pad && z >= z0 - pad && z <= z1 + pad) {
      return true;
    }
  }
  return false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Streets, Sidewalks & Crosswalks (staggered Y layers to prevent z-fighting)
// ─────────────────────────────────────────────────────────────────────────────

void _buildStreetsAndBoulevards(Node root) {
  final asphaltMat = WorldShapes.darkSlab(const Color(0xFF475569), roughness: 0.88);
  final curbMat = WorldShapes.darkSlab(const Color(0xFFDCE4ED), roughness: 0.78);
  final stripeMat = WorldShapes.darkSlab(const Color(0xFFF8FAFC), roughness: 0.65);

  // Outer Plaza Sidewalk Belt & Ring Boulevard (radius 9.2..12.6).
  root.add(
    WorldShapes.meshNode(
      name: 'plaza_sidewalk_ring',
      geometry: CylinderGeometry(
        bottomRadius: 12.8,
        topRadius: 12.8,
        height: 0.04,
        radialSegments: 48,
      ),
      material: curbMat,
      position: vm.Vector3(0, 0.02, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'plaza_road_ring',
      geometry: TorusGeometry(radius: 10.9, tubeRadius: 1.2, radialSegments: 48),
      material: asphaltMat,
      position: vm.Vector3(0, -1.04, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Radial asphalt streets leading smoothly from Central Plaza to every district.
  final targets = <vm.Vector3>[
    vm.Vector3(-24, 0, 14),
    vm.Vector3(-16, 0, -18),
    vm.Vector3(12, 0, -24),
    vm.Vector3(28, 0, -4),
    vm.Vector3(22, 0, 22),
    vm.Vector3(-18, 0, 28),
  ];
  for (var i = 0; i < targets.length; i++) {
    final end = targets[i];
    final len = math.sqrt(end.x * end.x + end.z * end.z);
    final yaw = math.atan2(end.x, end.z);
    final midX = end.x * 0.5;
    final midZ = end.z * 0.5;
    final yBase = 0.045 + i * 0.004;

    // Sidewalk ribbon slightly wider and 6mm beneath road deck.
    root.add(
      WorldShapes.meshNode(
        name: 'street_curb_$i',
        geometry: CuboidGeometry(vm.Vector3(3.1, 0.03, len - 2.0)),
        material: curbMat,
        position: vm.Vector3(midX, yBase - 0.008, midZ),
        rotY: yaw,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    // Asphalt roadbed.
    root.add(
      WorldShapes.meshNode(
        name: 'street_road_$i',
        geometry: CuboidGeometry(vm.Vector3(2.2, 0.035, len - 2.2)),
        material: asphaltMat,
        position: vm.Vector3(midX, yBase, midZ),
        rotY: yaw,
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Crisp dashed center divider stripes.
    final steps = (len / 4.2).floor();
    for (var s = 2; s < steps - 1; s++) {
      final frac = s / steps;
      final sx = end.x * frac;
      final sz = end.z * frac;
      root.add(
        WorldShapes.meshNode(
          name: 'street_dash_${i}_$s',
          geometry: CuboidGeometry(vm.Vector3(0.14, 0.015, 1.1)),
          material: stripeMat,
          position: vm.Vector3(sx, yBase + 0.022, sz),
          rotY: yaw,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Plaza Park Benches & Planter Boxes
// ─────────────────────────────────────────────────────────────────────────────

void _buildPlazaParkProps(Node root) {
  final benchWood = WorldShapes.darkSlab(const Color(0xFFB47B48), roughness: 0.68);
  final ironMat = WorldShapes.darkSlab(const Color(0xFF334155), roughness: 0.45);
  final shrubMat = WorldShapes.darkSlab(const Color(0xFF558B65), roughness: 0.85);

  for (var i = 0; i < 6; i++) {
    final angle = i * (math.pi / 3) + 0.35;
    final r = 7.4;
    final x = math.cos(angle) * r;
    final z = math.sin(angle) * r;
    final facing = math.atan2(-x, -z);

    // Park bench facing the plaza core.
    root.add(
      WorldShapes.meshNode(
        name: 'plaza_bench_seat_$i',
        geometry: CuboidGeometry(vm.Vector3(1.25, 0.10, 0.46)),
        material: benchWood,
        position: vm.Vector3(x, 0.56, z),
        rotY: facing,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'plaza_bench_leg_$i',
        geometry: CuboidGeometry(vm.Vector3(1.05, 0.16, 0.34)),
        material: ironMat,
        position: vm.Vector3(x, 0.45, z),
        rotY: facing,
      ),
    );

    // Small clipped hedge planter beside bench.
    final pAngle = angle + 0.22;
    root.add(
      WorldShapes.meshNode(
        name: 'plaza_shrub_$i',
        geometry: SphereGeometry(radius: 0.34, segments: 12, rings: 8),
        material: shrubMat,
        position: vm.Vector3(math.cos(pAngle) * 7.6, 0.62, math.sin(pAngle) * 7.6),
        scale: vm.Vector3(1.2, 0.85, 1.2),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Cozy Agent Village (Pitched-Roof Cottages & Studios + Villager Dashes)
// ─────────────────────────────────────────────────────────────────────────────

void _buildAgentVillage(Node root, CityAnimationHandles handles) {
  final cottages = <(double x, double z, double w, double h, double d, double yaw, Color wall, Color roof)>[
    // West Village Courtyard near Entry Gate & Trade-Off Park
    (-37.0, 4.0, 4.2, 2.8, 3.6, 0.25, const Color(0xFFF6EFE6), const Color(0xFFB45309)),
    (-38.5, 12.5, 3.8, 2.5, 4.4, 0.05, const Color(0xFFF3F6FA), const Color(0xFF0F766E)),
    (-37.0, 21.0, 4.4, 3.0, 3.8, -0.2, const Color(0xFFF8F1E5), const Color(0xFFC2410C)),
    (-35.0, 31.0, 4.0, 2.6, 3.6, 0.35, const Color(0xFFEAF2F8), const Color(0xFF334155)),
    (-29.5, 37.5, 4.6, 2.8, 3.8, 0.6, const Color(0xFFF6EFE6), const Color(0xFFB45309)),
    (-13.5, 12.0, 3.4, 2.4, 3.2, -0.45, const Color(0xFFF8FAFC), const Color(0xFF0B63CE)),
    // East Maker Village near Tools Foundry & Harbor
    (39.0, -14.0, 4.2, 2.8, 3.8, -0.35, const Color(0xFFF6EFE6), const Color(0xFFC2410C)),
    (40.0, -5.0, 4.6, 3.1, 4.0, 0.0, const Color(0xFFF3F6FA), const Color(0xFF0F766E)),
    (39.0, 5.0, 3.8, 2.5, 3.6, 0.25, const Color(0xFFF8F1E5), const Color(0xFFB45309)),
    (39.5, 15.0, 4.2, 2.7, 3.8, -0.25, const Color(0xFFEAF2F8), const Color(0xFF334155)),
    (38.0, 26.0, 4.4, 2.9, 3.6, 0.4, const Color(0xFFF6EFE6), const Color(0xFF0B63CE)),
  ];

  final glassMat = WorldShapes.pbr(
    const Color(0xFF33526E),
    metallic: 0.35,
    roughness: 0.22,
  );
  final trimMat = WorldShapes.darkSlab(const Color(0xFFCBD5E1), roughness: 0.72);

  for (var i = 0; i < cottages.length; i++) {
    final (x, z, w, h, d, yaw, wallColor, roofColor) = cottages[i];
    if (_isProtectedZone(x, z, math.max(w, d) * 0.5)) continue;

    final house = Node(
      name: 'village_house_$i',
      localTransform: trs(vm.Vector3(x, 0, z), rotY: yaw),
    );
    // Stone foundation plinth.
    house.add(
      WorldShapes.meshNode(
        name: 'vh_${i}_plinth',
        geometry: CuboidGeometry(vm.Vector3(w + 0.4, 0.32, d + 0.4)),
        material: trimMat,
        position: vm.Vector3(0, 0.16, 0),
      ),
    );
    // Cottage main body.
    house.add(
      WorldShapes.meshNode(
        name: 'vh_${i}_body',
        geometry: CuboidGeometry(vm.Vector3(w, h, d)),
        material: WorldShapes.darkSlab(wallColor, roughness: 0.85),
        position: vm.Vector3(0, 0.32 + h * 0.5, 0),
      ),
    );
    // Pitched wedge roof.
    house.add(
      WorldShapes.meshNode(
        name: 'vh_${i}_roof',
        geometry: WedgeGeometry(vm.Vector3(w + 0.5, h * 0.55, d + 0.5)),
        material: WorldShapes.pbr(roofColor, metallic: 0.04, roughness: 0.62),
        position: vm.Vector3(0, 0.32 + h + h * 0.275, 0),
      ),
    );
    // Window band slightly proud of wall faces (zero coplanar overlap).
    house.add(
      WorldShapes.meshNode(
        name: 'vh_${i}_windows',
        geometry: CuboidGeometry(vm.Vector3(w + 0.08, h * 0.28, d * 0.62)),
        material: glassMat,
        position: vm.Vector3(0, 0.32 + h * 0.55, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    // Cozy front door canopy.
    house.add(
      WorldShapes.meshNode(
        name: 'vh_${i}_door',
        geometry: CuboidGeometry(vm.Vector3(0.85, 1.35, 0.14)),
        material: WorldShapes.darkSlab(const Color(0xFF475569)),
        position: vm.Vector3(0, 0.99, d * 0.5 + 0.06),
      ),
    );
    root.add(house);
  }

  // Friendly Village Citizen Dashes mingling around courtyards & plaza edges.
  final citizens = <(String, vm.Vector3, double, Color)>[
    ('villager_plaza_east', vm.Vector3(9.4, 0.04, 5.6), -1.1, DeckPalette.emerald),
    ('villager_plaza_west', vm.Vector3(-9.8, 0.04, -3.5), 1.2, DeckPalette.amber),
    ('villager_entry_courtyard', vm.Vector3(-33.5, 0.0, 9.2), 1.4, DeckPalette.cyan),
    ('villager_foundry_courtyard', vm.Vector3(35.8, 0.0, -7.8), -1.3, DeckPalette.indigo),
    ('villager_park_south', vm.Vector3(-11.2, 0.0, 21.5), 2.3, DeckPalette.magenta),
  ];
  for (var i = 0; i < citizens.length; i++) {
    final (name, pos, rotY, badgeColor) = citizens[i];
    final dash = DashMascot.create(
      name: name,
      position: pos,
      rotY: rotY,
      scale: 1.05,
      scarfColor: badgeColor,
      withHalo: false,
      phaseOffset: i * 1.1,
    );
    root.add(dash.root);
    handles.villageDashes.add(dash);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Architectural Mid-Rise City Blocks (Offices, Agent Labs & Facade Windows)
// ─────────────────────────────────────────────────────────────────────────────

void _buildCityBlocksAndOffices(Node root) {
  final glassMat = WorldShapes.pbr(
    const Color(0xFF2E5475),
    metallic: 0.45,
    roughness: 0.18,
  );
  final roofTrimMat = WorldShapes.darkSlab(const Color(0xFFCBD5E1), roughness: 0.72);
  final roofDeckMat = WorldShapes.darkSlab(const Color(0xFF94A3B8), roughness: 0.85);

  final blocks = <(double x, double z, double w, double h, double d, double yaw, Color wall, Color accent)>[
    // Northwest Tech Quarter (behind Event Highway)
    (-32.0, -14.0, 5.2, 7.4, 4.8, 0.15, const Color(0xFFF1F5F9), DeckPalette.cyan),
    (-34.0, -25.0, 6.2, 10.6, 5.4, 0.0, const Color(0xFFE8EEF5), DeckPalette.indigo),
    (-26.0, -32.0, 5.8, 8.8, 5.2, -0.1, const Color(0xFFF8FAFC), DeckPalette.emerald),
    (-16.0, -34.0, 6.6, 11.4, 5.6, 0.05, const Color(0xFFEDE8E0), DeckPalette.amber),
    (-7.0, -33.0, 5.2, 8.2, 4.6, 0.0, const Color(0xFFF1F5F9), DeckPalette.cyan),
    // Northeast Orchestration Skyline (behind DAG Control Tower)
    (6.0, -39.0, 6.4, 12.2, 5.6, 0.0, const Color(0xFFE6ECF3), DeckPalette.indigo),
    (16.5, -40.0, 7.0, 14.0, 5.8, -0.05, const Color(0xFFF3F6FA), DeckPalette.cyan),
    (27.0, -36.0, 6.2, 10.4, 5.4, 0.18, const Color(0xFFF1EAE1), DeckPalette.emerald),
    (34.0, -26.0, 5.6, 9.2, 5.2, 0.08, const Color(0xFFF8FAFC), DeckPalette.amber),
    (29.0, -18.5, 4.8, 6.8, 4.4, -0.15, const Color(0xFFE8EEF5), DeckPalette.cyan),
    // Mid-City Connector Studios (between districts)
    (-9.0, -6.5, 3.8, 4.8, 3.4, 0.2, const Color(0xFFF6F8FB), DeckPalette.cyan),
    (12.5, 4.5, 4.2, 5.6, 3.8, -0.2, const Color(0xFFEFF4F9), DeckPalette.emerald),
    (13.0, -5.5, 4.0, 5.2, 3.6, 0.15, const Color(0xFFF6F2EB), DeckPalette.indigo),
  ];

  for (var i = 0; i < blocks.length; i++) {
    final (x, z, w, h, d, yaw, wallColor, accent) = blocks[i];
    if (_isProtectedZone(x, z, math.max(w, d) * 0.5)) continue;

    final bldg = Node(
      name: 'city_block_$i',
      localTransform: trs(vm.Vector3(x, 0, z), rotY: yaw),
    );

    // Podium base.
    bldg.add(
      WorldShapes.meshNode(
        name: 'cb_${i}_podium',
        geometry: CuboidGeometry(vm.Vector3(w + 0.5, 0.7, d + 0.5)),
        material: roofTrimMat,
        position: vm.Vector3(0, 0.35, 0),
      ),
    );
    // Main tower shaft.
    bldg.add(
      WorldShapes.meshNode(
        name: 'cb_${i}_shaft',
        geometry: CuboidGeometry(vm.Vector3(w, h, d)),
        material: WorldShapes.darkSlab(wallColor, roughness: 0.78),
        position: vm.Vector3(0, 0.7 + h * 0.5, 0),
      ),
    );

    // Horizontal curtain-wall window bands slightly proud of shaft walls.
    final floors = (h / 2.1).floor().clamp(2, 6);
    for (var f = 0; f < floors; f++) {
      final fy = 1.6 + f * ((h - 1.4) / floors);
      bldg.add(
        WorldShapes.meshNode(
          name: 'cb_${i}_win_$f',
          geometry: CuboidGeometry(vm.Vector3(w + 0.08, 0.65, d + 0.08)),
          material: glassMat,
          position: vm.Vector3(0, fy, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Architectural roof cornice & penthouse mechanical box.
    bldg.add(
      WorldShapes.meshNode(
        name: 'cb_${i}_cornice',
        geometry: CuboidGeometry(vm.Vector3(w + 0.28, 0.24, d + 0.28)),
        material: WorldShapes.pbr(accent, metallic: 0.06, roughness: 0.48),
        position: vm.Vector3(0, 0.7 + h + 0.12, 0),
      ),
    );
    bldg.add(
      WorldShapes.meshNode(
        name: 'cb_${i}_penthouse',
        geometry: CuboidGeometry(vm.Vector3(w * 0.52, 0.9, d * 0.52)),
        material: roofDeckMat,
        position: vm.Vector3(0, 0.7 + h + 0.68, 0),
      ),
    );
    root.add(bldg);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 360-Degree Horizon Skyline Ring (Zero shadow cost, pure silhouette depth)
// ─────────────────────────────────────────────────────────────────────────────

void _buildDistantSkyline(Node root) {
  final towerMaterials = [
    WorldShapes.darkSlab(const Color(0xFFD5DFEA), roughness: 0.85),
    WorldShapes.darkSlab(const Color(0xFFC7D3E1), roughness: 0.85),
    WorldShapes.darkSlab(const Color(0xFFE2E8F0), roughness: 0.85),
  ];

  const count = 28;
  for (var i = 0; i < count; i++) {
    final angle = i * (2 * math.pi / count) + 0.11;
    // Keep front-south camera reveal sweep clear.
    final x = math.cos(angle) * (52.0 + (i % 3) * 5.0);
    final z = math.sin(angle) * (52.0 + (i % 3) * 5.0);
    if (z > 32 && x.abs() < 16) continue;

    final h = 11.0 + ((i * 7) % 15).toDouble();
    final w = 4.6 + (i % 3) * 1.3;
    final d = 4.4 + ((i + 1) % 3) * 1.2;

    root.add(
      WorldShapes.meshNode(
        name: 'skyline_tower_$i',
        geometry: CuboidGeometry(vm.Vector3(w, h, d)),
        material: towerMaterials[i % towerMaterials.length],
        position: vm.Vector3(x, h * 0.5, z),
        rotY: angle,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'skyline_cap_$i',
        geometry: CuboidGeometry(vm.Vector3(w * 0.7, 1.4, d * 0.7)),
        material: towerMaterials[(i + 1) % towerMaterials.length],
        position: vm.Vector3(x, h + 0.7, z),
        rotY: angle,
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stylized Architectural Trees & Boulevard Street Lamps
// ─────────────────────────────────────────────────────────────────────────────

void _buildTreesAndLamps(Node root) {
  final trunkMat = WorldShapes.darkSlab(const Color(0xFF7C5638), roughness: 0.85);
  final foliageMats = [
    WorldShapes.darkSlab(const Color(0xFF558B65), roughness: 0.82),
    WorldShapes.darkSlab(const Color(0xFF6B9E78), roughness: 0.82),
    WorldShapes.darkSlab(const Color(0xFF427355), roughness: 0.82),
  ];

  // Deterministic boulevard & park tree ring + courtyard clusters.
  final treeSpots = <vm.Vector2>[
    for (var i = 0; i < 16; i++)
      vm.Vector2(
        math.cos(i * math.pi / 8 + 0.2) * 14.5,
        math.sin(i * math.pi / 8 + 0.2) * 14.5,
      ),
    vm.Vector2(-32.5, 3.5),
    vm.Vector2(-34.0, 22.5),
    vm.Vector2(-31.0, 32.5),
    vm.Vector2(-11.0, 38.5),
    vm.Vector2(-12.5, -10.5),
    vm.Vector2(-28.5, -9.0),
    vm.Vector2(-30.0, -20.5),
    vm.Vector2(3.5, -35.5),
    vm.Vector2(21.5, -35.5),
    vm.Vector2(36.0, -10.0),
    vm.Vector2(36.5, 1.5),
    vm.Vector2(36.0, 11.5),
    vm.Vector2(35.5, 23.0),
    vm.Vector2(14.5, -1.5),
    vm.Vector2(13.5, 7.5),
  ];

  var idx = 0;
  for (final p in treeSpots) {
    if (_isProtectedZone(p.x, p.y, 1.1)) continue;
    final treeScale = 0.85 + (idx % 4) * 0.14;
    final tree = Node(
      name: 'city_tree_$idx',
      localTransform: trs(
        vm.Vector3(p.x, 0, p.y),
        scale: vm.Vector3.all(treeScale),
      ),
    );
    tree.add(
      WorldShapes.meshNode(
        name: 'tree_trunk_$idx',
        geometry: CylinderGeometry(
          bottomRadius: 0.18,
          topRadius: 0.11,
          height: 1.5,
          radialSegments: 10,
        ),
        material: trunkMat,
        position: vm.Vector3(0, 0.75, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    tree.add(
      WorldShapes.meshNode(
        name: 'tree_canopy_${idx}_a',
        geometry: SphereGeometry(radius: 0.85, segments: 12, rings: 10),
        material: foliageMats[idx % foliageMats.length],
        position: vm.Vector3(0, 1.85, 0),
        scale: vm.Vector3(1.0, 1.1, 1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    tree.add(
      WorldShapes.meshNode(
        name: 'tree_canopy_${idx}_b',
        geometry: SphereGeometry(radius: 0.62, segments: 10, rings: 8),
        material: foliageMats[(idx + 1) % foliageMats.length],
        position: vm.Vector3(0.35, 2.3, -0.2),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(tree);
    idx++;
  }

  // Slender architectural street lamps around the Plaza roundabout.
  final poleMat = WorldShapes.darkSlab(const Color(0xFF334155), roughness: 0.45);
  final globeMat = WorldShapes.pbr(
    const Color(0xFFFFF8E6),
    metallic: 0.0,
    roughness: 0.3,
    emissive: const Color(0xFFFFF2CC),
    emissiveStrength: 0.12,
  );
  for (var i = 0; i < 8; i++) {
    final angle = i * (math.pi / 4) + 0.18;
    final x = math.cos(angle) * 12.2;
    final z = math.sin(angle) * 12.2;
    if (_isProtectedZone(x, z, 0.5) && math.sqrt(x * x + z * z) > 13.0) continue;

    final lamp = Node(
      name: 'street_lamp_$i',
      localTransform: trs(vm.Vector3(x, 0, z), rotY: -angle),
    );
    lamp.add(
      WorldShapes.meshNode(
        name: 'lamp_post_$i',
        geometry: CylinderGeometry(
          bottomRadius: 0.07,
          topRadius: 0.045,
          height: 2.5,
          radialSegments: 8,
        ),
        material: poleMat,
        position: vm.Vector3(0, 1.25, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    lamp.add(
      WorldShapes.meshNode(
        name: 'lamp_globe_$i',
        geometry: SphereGeometry(radius: 0.18, segments: 10, rings: 8),
        material: globeMat,
        position: vm.Vector3(0, 2.58, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(lamp);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Harbor Boats & Buoys near Protocol Bridges (22, 0, 22)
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
