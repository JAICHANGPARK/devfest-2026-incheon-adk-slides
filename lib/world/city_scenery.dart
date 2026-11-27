import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'dash_mascot.dart';
import 'districts.dart';
import 'math_helpers.dart';
import 'pbr_materials.dart';
import 'shapes.dart';

/// Constructs the surrounding **ADK Agents City & Village** using real
/// Poly Haven CC0 PBR facades, architectural trim (base plinth, corner
/// pilasters, cornice, parapet, gravel roof & HVAC/water tanks), textured
/// asphalt boulevards, a 360-degree skyline, trees, street lamps, and villagers.
void buildAgentsCityScenery(
  Scene scene,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final root = Node(name: 'agents_city_scenery');
  scene.add(root);

  _buildStreetsAndBoulevards(root, pbr);
  _buildPlazaParkProps(root);
  _buildAgentVillage(root, handles, pbr);
  _buildCityBlocksAndOffices(root, pbr);
  _buildDistantSkyline(root, pbr);
  _buildTreesAndLamps(root);
  _buildHarborBoats(root);
}

// ─────────────────────────────────────────────────────────────────────────────
// Exclusion Zones (District pads + Camera Sweep Corridors)
// ─────────────────────────────────────────────────────────────────────────────

bool _isProtectedZone(double x, double z, double pad) {
  if (x.abs() < 8.5 + pad && z > 8.0 && z < 47.0) return true;
  if (math.sqrt(x * x + z * z) < 13.8 + pad) return true;

  final boxes = <(double x0, double x1, double z0, double z1)>[
    (-32.5, -14.0, 8.0, 29.5),
    (-27.0, -5.0, -22.5, -3.5),
    (0.0, 24.5, -33.5, -9.5),
    (15.5, 35.5, -11.5, 11.5),
    (9.0, 35.5, 9.0, 38.5),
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
// Textured Asphalt Boulevards & Raised Sidewalks (zero coplanar overlaps)
// ─────────────────────────────────────────────────────────────────────────────

void _buildStreetsAndBoulevards(Node root, CityPbrAssets pbr) {
  final curbMat = WorldShapes.darkSlab(const Color(0xFFD5DCE4), roughness: 0.78);
  final stripeMat = WorldShapes.darkSlab(const Color(0xFFF1F5F9), roughness: 0.65);

  // Outer Plaza Road Ring (segments positioned cleanly above y = 0.02, outside plaza_base_outer 8.6m).
  const ringSegments = 36;
  const ringRadius = 11.0;
  final segLen = 2 * math.pi * ringRadius / ringSegments + 0.16;
  for (var i = 0; i < ringSegments; i++) {
    final a = i * (2 * math.pi / ringSegments);
    final rx = math.cos(a) * ringRadius;
    final rz = math.sin(a) * ringRadius;
    final tangentYaw = -a;
    final yStagger = 0.024 + (i % 2) * 0.002;
    root.add(
      WorldShapes.meshNode(
        name: 'plaza_ring_asphalt_$i',
        geometry: tiledFlatRect(2.6, segLen, tileW: 2.6, tileD: 2.6),
        material: pbr.asphalt,
        position: vm.Vector3(rx, yStagger, rz),
        rotY: tangentYaw,
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // Concentric concrete curb outside the road ring (starts at 12.4m so lamps sit cleanly above it).
  root.add(
    WorldShapes.meshNode(
      name: 'plaza_outer_curb',
      geometry: TorusGeometry(radius: 12.6, tubeRadius: 0.14, radialSegments: 48),
      material: curbMat,
      position: vm.Vector3(0, 0.06, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Radial asphalt streets leading from Central Plaza roundabout to every district.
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
    final roadLen = (len - 13.0).clamp(4.0, len);
    final dirX = end.x / len;
    final dirZ = end.z / len;
    final midDist = 11.8 + roadLen * 0.5;
    final midX = dirX * midDist;
    final midZ = dirZ * midDist;
    final yaw = math.atan2(end.x, end.z);
    final yRoad = 0.048 + i * 0.004;

    // Raised concrete sidewalk edges left & right (no central face overlap).
    for (final side in [-1.0, 1.0]) {
      final offset = side * 1.45;
      root.add(
        WorldShapes.meshNode(
          name: 'street_curb_${i}_${side > 0 ? 'L' : 'R'}',
          geometry: CuboidGeometry(vm.Vector3(0.38, 0.06, roadLen)),
          material: curbMat,
          position: vm.Vector3(
            midX + math.cos(yaw) * offset,
            yRoad + 0.015,
            midZ - math.sin(yaw) * offset,
          ),
          rotY: yaw,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Textured PBR asphalt street deck.
    root.add(
      WorldShapes.meshNode(
        name: 'street_asphalt_$i',
        geometry: tiledFlatRect(2.5, roadLen, tileW: 3.5, tileD: 3.5),
        material: pbr.asphalt,
        position: vm.Vector3(midX, yRoad, midZ),
        rotY: yaw,
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Crisp dashed center lane markings.
    final dashes = (roadLen / 3.8).floor();
    for (var s = 1; s < dashes; s++) {
      final d = 12.2 + s * (roadLen / dashes);
      root.add(
        WorldShapes.meshNode(
          name: 'street_dash_${i}_$s',
          geometry: CuboidGeometry(vm.Vector3(0.14, 0.012, 1.1)),
          material: stripeMat,
          position: vm.Vector3(dirX * d, yRoad + 0.012, dirZ * d),
          rotY: yaw,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Plaza Park Benches & Planter Shrubs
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
        geometry: CuboidGeometry(vm.Vector3(1.05, 0.14, 0.34)),
        material: ironMat,
        position: vm.Vector3(x, 0.49, z),
        rotY: facing,
      ),
    );

    final pAngle = angle + 0.22;
    root.add(
      WorldShapes.meshNode(
        name: 'plaza_shrub_$i',
        geometry: SphereGeometry(radius: 0.34, segments: 12, rings: 8),
        material: shrubMat,
        position: vm.Vector3(math.cos(pAngle) * 7.6, 0.64, math.sin(pAngle) * 7.6),
        scale: vm.Vector3(1.2, 0.85, 1.2),
      ),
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
  final cottages = <(double x, double z, double w, double h, double d, double yaw, int facadeIdx, Color roof)>[
    (-37.0, 4.0, 4.4, 3.2, 3.8, 0.25, 2, const Color(0xFFA94D32)),
    (-38.5, 12.5, 4.0, 3.0, 4.4, 0.05, 3, const Color(0xFF2E6B5E)),
    (-37.0, 21.0, 4.5, 3.4, 3.8, -0.2, 4, const Color(0xFF9E5A28)),
    (-35.0, 31.0, 4.2, 3.0, 3.8, 0.35, 1, const Color(0xFF3B495B)),
    (-29.5, 37.5, 4.6, 3.2, 4.0, 0.6, 2, const Color(0xFFA94D32)),
    (-13.5, 12.0, 3.6, 2.8, 3.4, -0.45, 3, const Color(0xFF28558A)),
    (39.0, -14.0, 4.4, 3.2, 3.8, -0.35, 2, const Color(0xFF9E5A28)),
    (40.0, -5.0, 4.6, 3.5, 4.2, 0.0, 3, const Color(0xFF2E6B5E)),
    (39.0, 5.0, 4.0, 3.0, 3.6, 0.25, 4, const Color(0xFFA94D32)),
    (39.5, 15.0, 4.4, 3.1, 3.8, -0.25, 1, const Color(0xFF3B495B)),
    (38.0, 26.0, 4.5, 3.3, 3.8, 0.4, 2, const Color(0xFF28558A)),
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
    // Ground plinth base.
    house.add(
      WorldShapes.meshNode(
        name: 'vh_${i}_plinth',
        geometry: CuboidGeometry(vm.Vector3(w + 0.34, 0.55, d + 0.34)),
        material: plinthMat,
        position: vm.Vector3(0, 0.275, 0),
      ),
    );
    // Real textured facade shaft sitting cleanly on plinth (`y = 0.55`).
    house.add(
      WorldShapes.meshNode(
        name: 'vh_${i}_facade',
        geometry: tiledFacadeBox(w, h, d, tileW: 9.0, tileH: 13.0),
        material: pbr.facades[fIdx % pbr.facades.length],
        position: vm.Vector3(0, 0.55, 0),
      ),
    );
    // Corner pilasters framing the facade cleanly.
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
    // Overhanging roof eaves + pitched wedge roof.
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
    // Front entrance door.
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

  // Friendly villager Dashes around courtyards & plaza edges.
  final citizens = <(String, vm.Vector3, double, Color)>[
    ('villager_plaza_east', vm.Vector3(9.0, 0.02, 5.4), -1.1, DeckPalette.emerald),
    ('villager_plaza_west', vm.Vector3(-9.2, 0.02, -3.5), 1.2, DeckPalette.amber),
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
// Photorealistic Mid-Rise City Blocks (PBR Facades + Architectural Trim Kit)
// ─────────────────────────────────────────────────────────────────────────────

void _buildCityBlocksAndOffices(Node root, CityPbrAssets pbr) {
  final blocks = <(double x, double z, double w, double h, double d, double yaw, int facadeIdx)>[
    // Northwest Tech Quarter (behind Event Highway)
    (-32.0, -14.0, 6.2, 8.2, 5.4, 0.12, 1),
    (-34.5, -25.0, 7.2, 12.6, 6.2, 0.0, 0),
    (-26.0, -32.5, 6.8, 10.4, 5.8, -0.08, 3),
    (-16.0, -34.5, 7.6, 13.8, 6.2, 0.04, 0),
    (-6.5, -33.0, 6.2, 9.6, 5.4, 0.0, 2),
    // Northeast Orchestration Skyline (behind DAG Control Tower)
    (6.0, -39.5, 7.4, 14.4, 6.2, 0.0, 0),
    (16.8, -40.5, 8.2, 16.5, 6.6, -0.04, 1),
    (27.5, -36.5, 7.0, 12.0, 6.0, 0.14, 4),
    (34.5, -26.5, 6.4, 10.2, 5.8, 0.06, 0),
    (29.0, -18.5, 5.6, 7.8, 5.0, -0.12, 3),
    // Mid-City Connector Studios (between districts)
    (-9.0, -6.5, 4.4, 5.4, 3.8, 0.18, 2),
    (12.5, 4.5, 4.8, 6.2, 4.2, -0.18, 4),
    (13.0, -5.5, 4.6, 5.8, 4.0, 0.14, 1),
  ];

  for (var i = 0; i < blocks.length; i++) {
    final (x, z, w, h, d, yaw, facadeIdx) = blocks[i];
    if (_isProtectedZone(x, z, math.max(w, d) * 0.52)) continue;

    final facadeMat = pbr.facades[facadeIdx % pbr.facades.length];
    final isGlass = facadeIdx == 0;
    _addRealisticBuilding(
      root,
      name: 'city_block_$i',
      position: vm.Vector3(x, 0, z),
      yaw: yaw,
      w: w,
      h: h,
      d: d,
      facadeMat: facadeMat,
      isGlass: isGlass,
      seed: i + 1,
      castShadow: true,
    );
  }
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
    isGlass ? const Color(0xFF3E4247) : const Color(0xFF55585D),
    roughness: 0.82,
  );
  final gravelMat = WorldShapes.darkSlab(const Color(0xFF77746E), roughness: 0.92);
  final hvacMat = WorldShapes.darkSlab(const Color(0xFFA3A5A6), roughness: 0.65);
  final darkMetalMat = WorldShapes.darkSlab(const Color(0xFF2E3236), roughness: 0.45);

  final bldg = Node(
    name: name,
    localTransform: trs(position, rotY: yaw),
  );

  const groundFloorH = 2.4;
  const ledgeH = 0.2;
  final upperY = groundFloorH + ledgeH;
  final upperH = math.max(2.6, h - upperY);

  // 1. Stone/dark-metal ground floor lobby + projecting belt course ledge.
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
      name: '${name}_ledge',
      geometry: CuboidGeometry(vm.Vector3(w + 0.38, ledgeH, d + 0.38)),
      material: ledgeMat,
      position: vm.Vector3(0, groundFloorH + ledgeH * 0.5, 0),
      shadowMode: shadow,
    ),
  );

  // 2. Real PBR tiled-window facade rising above belt course ledge (`y = upperY`).
  bldg.add(
    WorldShapes.meshNode(
      name: '${name}_facade',
      geometry: tiledFacadeBox(w, upperH, d),
      material: facadeMat,
      position: vm.Vector3(0, upperY, 0),
      shadowMode: shadow,
    ),
  );

  // 3. Corner pilasters running vertically from ledge to roof cornice.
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

  // 4. Roof cornice, 4-sided raised parapet wall, and gravel roof deck.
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

  // 5. Rooftop HVAC air handler + stair penthouse / water tank on larger buildings.
  if (w >= 5.2 && d >= 4.8) {
    final roofTop = roofY + 0.46;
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
      // Stair bulkhead with dark steel roof door.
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
      // Cylindrical rooftop water tank on four steel legs.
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
          geometry: CylinderGeometry(
            bottomRadius: 0.62,
            topRadius: 0.62,
            height: 1.05,
            radialSegments: 14,
          ),
          material: hvacMat,
          position: vm.Vector3(tx, roofTop + 1.375, tz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }

  root.add(bldg);
}

// ─────────────────────────────────────────────────────────────────────────────
// 360-Degree Horizon Skyline Ring (PBR Facades, zero shadow cost)
// ─────────────────────────────────────────────────────────────────────────────

void _buildDistantSkyline(Node root, CityPbrAssets pbr) {
  final capMat = WorldShapes.darkSlab(const Color(0xFFB8B4AC), roughness: 0.75);

  const count = 28;
  for (var i = 0; i < count; i++) {
    final angle = i * (2 * math.pi / count) + 0.11;
    final x = math.cos(angle) * (54.0 + (i % 3) * 5.0);
    final z = math.sin(angle) * (54.0 + (i % 3) * 5.0);
    if (z > 32 && x.abs() < 16) continue;

    final h = 13.0 + ((i * 7) % 16).toDouble();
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
// Stylized Multi-Cluster Trees & Architectural Street Lamps
// ─────────────────────────────────────────────────────────────────────────────

void _buildTreesAndLamps(Node root) {
  final trunkMat = WorldShapes.darkSlab(const Color(0xFF704E32), roughness: 0.88);
  final foliageMats = [
    WorldShapes.darkSlab(const Color(0xFF4F825E), roughness: 0.85),
    WorldShapes.darkSlab(const Color(0xFF63946F), roughness: 0.85),
    WorldShapes.darkSlab(const Color(0xFF3E6C4D), roughness: 0.85),
  ];

  final treeSpots = <vm.Vector2>[
    for (var i = 0; i < 16; i++)
      vm.Vector2(
        math.cos(i * math.pi / 8 + 0.2) * 14.8,
        math.sin(i * math.pi / 8 + 0.2) * 14.8,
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
          topRadius: 0.10,
          height: 1.5,
          radialSegments: 10,
        ),
        material: trunkMat,
        position: vm.Vector3(0, 0.77, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final (k, dx, dy, dz, r) in [
      (0, 0.0, 1.95, 0.0, 0.86),
      (1, 0.36, 2.35, -0.22, 0.62),
      (2, -0.32, 2.10, 0.25, 0.58),
    ]) {
      tree.add(
        WorldShapes.meshNode(
          name: 'tree_canopy_${idx}_$k',
          geometry: SphereGeometry(radius: r, segments: 12, rings: 10),
          material: foliageMats[(idx + k) % foliageMats.length],
          position: vm.Vector3(dx, dy, dz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    root.add(tree);
    idx++;
  }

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
    final x = math.cos(angle) * 12.6;
    final z = math.sin(angle) * 12.6;

    final lamp = Node(
      name: 'street_lamp_$i',
      localTransform: trs(vm.Vector3(x, 0, z), rotY: -angle),
    );
    // Start base cleanly above curb surface (`y = 0.08`) to avoid overlap.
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
        position: vm.Vector3(0, 1.33, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    lamp.add(
      WorldShapes.meshNode(
        name: 'lamp_globe_$i',
        geometry: SphereGeometry(radius: 0.18, segments: 10, rings: 8),
        material: globeMat,
        position: vm.Vector3(0, 2.66, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(lamp);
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
