import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'city_models.dart';
import 'districts.dart';
import 'flutter_phone_app.dart';
import 'math_helpers.dart';
import 'pbr_materials.dart';
import 'shapes.dart';
import 'songdo_plan.dart';

/// Constructs **Incheon Songdo International City** for ADK Runtime City:
/// an orthogonal asphalt boulevard grid recessed beneath granite sidewalks
/// and raised stone curbs (InstancedMesh), synchronized intersection markings,
/// Central Park + Seawater Canal with Gyeongwonjae Hanok & Tri-bowl,
/// authentic Songdo skyline landmarks (POSCO Tower, G-Tower, Convensia),
/// commercial urban infill blocks, Incheon coastal sea, smooth distant ridge
/// mountains, rotating Northeast Ferris wheel, and 70+ species-curated trees.
void buildAgentsCityScenery(
  Scene scene,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final root = Node(name: 'agents_city_scenery');
  scene.add(root);

  _buildStreetsCurbsAndMarkings(root, pbr);
  _buildCentralParkAndGymPad(root, handles, pbr);
  _buildSongdoWaterfrontPark(root, handles, pbr);
  _buildSouthCoastalPromenade(root, handles, pbr);
  _buildPlazaParkProps(handles);
  _buildSongdoSkylineAndBlocks(root, pbr, handles);
  _buildCoastalHorizonAndFerrisWheel(root, handles);
  _buildTreesAndLamps(root, handles);
  _buildHarborBoats(root);
  _buildCartoonSkyClouds(root, handles);
  _buildCoastalWindTurbines(root, handles);
  _buildLiveIncheonBillboard(root, pbr);
  _buildDevFestCartoonBanners(root);
  _buildChristmasDecorations(root, handles);
}

// ─────────────────────────────────────────────────────────────────────────────
// Disjoint Orthogonal Streets, Granite Sidewalks, Raised Curbs & Road Markings
// ─────────────────────────────────────────────────────────────────────────────

void _buildStreetsCurbsAndMarkings(Node root, CityPbrAssets pbr) {
  final curbMat = WorldShapes.darkSlab(const Color(0xFFB5B2AA), roughness: 0.80);
  final yellowMat = WorldShapes.darkSlab(const Color(0xFFF59E0B), roughness: 0.52);
  final whiteMat = WorldShapes.darkSlab(const Color(0xFFF8FAFC), roughness: 0.56);

  // 1. Disjoint Asphalt Surface (`y = SongdoPlan.roadY = -0.05`, zero Z-fighting)
  const ewSpan = SongdoPlan.roadEastEdge - SongdoPlan.roadWestEdge;
  const ewCx = (SongdoPlan.roadEastEdge + SongdoPlan.roadWestEdge) * 0.5;
  for (final ez in SongdoPlan.ewZs) {
    root.add(
      WorldShapes.meshNode(
        name: 'road_ew_$ez',
        geometry: tiledFlatRect(ewSpan, SongdoPlan.roadWidth, tileW: 3.6, tileD: 3.6),
        material: pbr.asphalt,
        position: vm.Vector3(ewCx, SongdoPlan.roadY, ez),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // N-S avenue spans cut strictly between E-W boulevards so zero asphalt overlaps
  // and zero stub roads poke past the closed perimeter.
  final nsSpans = <(double z0, double z1)>[
    for (var i = 0; i < SongdoPlan.ewZs.length - 1; i++)
      (
        SongdoPlan.ewZs[i] + SongdoPlan.roadHalf,
        SongdoPlan.ewZs[i + 1] - SongdoPlan.roadHalf,
      ),
  ];
  for (final nx in SongdoPlan.nsXs) {
    for (var s = 0; s < nsSpans.length; s++) {
      final (z0, z1) = nsSpans[s];
      final d = z1 - z0;
      if (d <= 0.2) continue;
      root.add(
        WorldShapes.meshNode(
          name: 'road_ns_${nx}_$s',
          geometry: tiledFlatRect(SongdoPlan.roadWidth, d, tileW: 3.6, tileD: 3.6),
          material: pbr.asphalt,
          position: vm.Vector3(nx, SongdoPlan.roadY, (z0 + z1) * 0.5),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }

  // 2. Elevated Granite Sidewalks (`y = SongdoPlan.sidewalkY = +0.02`, 7cm above road)
  void addPavedSlab(String id, double x0, double z0, double x1, double z1) {
    final w = x1 - x0;
    final d = z1 - z0;
    if (w <= 0.1 || d <= 0.1) return;
    root.add(
      WorldShapes.meshNode(
        name: id,
        geometry: tiledFlatRect(w, d, tileW: 2.6, tileD: 2.6),
        material: pbr.pavement,
        position: vm.Vector3((x0 + x1) * 0.5, SongdoPlan.sidewalkY, (z0 + z1) * 0.5),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // 2a. Full-width sidewalk rings around the 9 core Songdo urban blocks
  const sw = SongdoPlan.sidewalkW;
  for (var i = 0; i < SongdoPlan.coreLots.length; i++) {
    final lot = SongdoPlan.coreLots[i];
    if (lot == SongdoPlan.southEastLot || lot == SongdoPlan.centerParkLot) {
      // Center Park & Protocol Bridges Harbor keep lawns / water inside the collar
      addPavedSlab('sw_n_$i', lot.x0 - sw, lot.z0 - sw, lot.x1 + sw, lot.z0);
      addPavedSlab('sw_s_$i', lot.x0 - sw, lot.z1, lot.x1 + sw, lot.z1 + sw);
      addPavedSlab('sw_w_$i', lot.x0 - sw, lot.z0, lot.x0, lot.z1);
      addPavedSlab('sw_e_$i', lot.x1, lot.z0, lot.x1 + sw, lot.z1);
    } else if (lot == SongdoPlan.northCenterLot) {
      // Keep north-center granite perimeter plus plaza promenade around landmarks
      addPavedSlab('sw_n_$i', lot.x0 - sw, lot.z0 - sw, lot.x1 + sw, lot.z0 + 0.5);
      addPavedSlab('sw_s_$i', lot.x0 - sw, lot.z1 - 0.5, lot.x1 + sw, lot.z1 + sw);
      addPavedSlab('sw_w_$i', lot.x0 - sw, lot.z0 + 0.5, lot.x0, lot.z1 - 0.5);
      addPavedSlab('sw_e_$i', lot.x1, lot.z0 + 0.5, lot.x1 + sw, lot.z1 - 0.5);
    } else {
      addPavedSlab('sw_lot_$i', lot.x0 - sw, lot.z0 - sw, lot.x1 + sw, lot.z1 + sw);
    }
  }

  // 2b. Paved urban granite slabs under every non-core grid cell + foothill terraces
  // (Programmatically flush to every bounding road edge so zero bare grass peeks)
  final curbs = InstancedMesh(geometry: CuboidGeometry(vm.Vector3.all(1)), material: curbMat);
  void addCurb(double x0, double z0, double x1, double z1) {
    final w = math.max(0.22, (x1 - x0).abs());
    final d = math.max(0.22, (z1 - z0).abs());
    curbs.addInstance(
      trs(
        vm.Vector3((x0 + x1) * 0.5, -0.025, (z0 + z1) * 0.5),
        scale: vm.Vector3(w, 0.14, d),
      ),
    );
  }

  for (var xi = 0; xi < SongdoPlan.nsXs.length - 1; xi++) {
    final xA = SongdoPlan.nsXs[xi];
    final xB = SongdoPlan.nsXs[xi + 1];
    for (var zi = 0; zi < SongdoPlan.ewZs.length - 1; zi++) {
      final zA = SongdoPlan.ewZs[zi];
      final zB = SongdoPlan.ewZs[zi + 1];
      final isCoreCell = xA >= SongdoPlan.outerWestX &&
          xB <= SongdoPlan.outerEastX &&
          zA >= SongdoPlan.outerNorthZ &&
          zB <= SongdoPlan.outerSouthZ;
      if (isCoreCell) continue;

      final sx0 = xA + SongdoPlan.roadHalf;
      final sx1 = xB - SongdoPlan.roadHalf;
      final sz0 = zA + SongdoPlan.roadHalf;
      final sz1 = zB - SongdoPlan.roadHalf;
      addPavedSlab('urban_cell_${xi}_$zi', sx0, sz0, sx1, sz1);
      addCurb(sx0, sz0, sx1, sz0);
      addCurb(sx0, sz1, sx1, sz1);
      addCurb(sx0, sz0, sx0, sz1);
      addCurb(sx1, sz0, sx1, sz1);
    }
  }

  // North & East Foothill Village granite terraces outside the closed ring road
  addPavedSlab('urban_foothill_north', SongdoPlan.roadWestEdge, -138.0, 146.0, SongdoPlan.roadNorthEdge);
  addPavedSlab('urban_foothill_east', SongdoPlan.roadEastEdge, SongdoPlan.roadNorthEdge, 148.0, SongdoPlan.roadSouthEdge);

  // 3. Raised Granite Curbs (`InstancedMesh`) edging every core block & outer perimeter road
  for (final lot in SongdoPlan.coreLots) {
    final cx0 = lot.x0 - sw;
    final cx1 = lot.x1 + sw;
    final cz0 = lot.z0 - sw;
    final cz1 = lot.z1 + sw;
    addCurb(cx0, cz0, cx1, cz0);
    addCurb(cx0, cz1, cx1, cz1);
    addCurb(cx0, cz0, cx0, cz1);
    addCurb(cx1, cz0, cx1, cz1);
  }
  addCurb(SongdoPlan.roadWestEdge, SongdoPlan.roadNorthEdge, SongdoPlan.roadEastEdge, SongdoPlan.roadNorthEdge);
  addCurb(SongdoPlan.roadWestEdge, SongdoPlan.roadSouthEdge, SongdoPlan.roadEastEdge, SongdoPlan.roadSouthEdge);
  addCurb(SongdoPlan.roadWestEdge, SongdoPlan.roadNorthEdge, SongdoPlan.roadWestEdge, SongdoPlan.roadSouthEdge);
  addCurb(SongdoPlan.roadEastEdge, SongdoPlan.roadNorthEdge, SongdoPlan.roadEastEdge, SongdoPlan.roadSouthEdge);
  root.add(
    Node(name: 'songdo_curbs')
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(curbs)),
  );

  // 4. Korean Road Markings (double yellow centerlines, white shoulder edges, crosswalks, stop bars)
  final yellowMarks = InstancedMesh(geometry: CuboidGeometry(vm.Vector3.all(1)), material: yellowMat);
  final whiteMarks = InstancedMesh(geometry: CuboidGeometry(vm.Vector3.all(1)), material: whiteMat);

  void addMark(InstancedMesh target, double x, double z, double w, double d) {
    target.addInstance(
      trs(
        vm.Vector3(x, SongdoPlan.roadMarkY, z),
        scale: vm.Vector3(w, 0.012, d),
      ),
    );
  }

  // Horizontal boulevard mid-block segments between intersections (`±6.2m` setback around nsXs)
  final ewMarkRanges = <(double x0, double x1)>[
    for (var i = 0; i < SongdoPlan.nsXs.length - 1; i++)
      (SongdoPlan.nsXs[i] + 6.2, SongdoPlan.nsXs[i + 1] - 6.2),
  ];
  for (final ez in SongdoPlan.ewZs) {
    for (final (x0, x1) in ewMarkRanges) {
      final len = x1 - x0;
      if (len < 1.5) continue;
      final mx = (x0 + x1) * 0.5;
      addMark(yellowMarks, mx, ez - 0.12, len, 0.09);
      addMark(yellowMarks, mx, ez + 0.12, len, 0.09);
      addMark(whiteMarks, mx, ez - (SongdoPlan.roadHalf - 0.18), len, 0.10);
      addMark(whiteMarks, mx, ez + (SongdoPlan.roadHalf - 0.18), len, 0.10);
    }
  }

  // Vertical avenue mid-block segments between intersections (`±6.2m` setback around ewZs)
  final nsMarkRanges = <(double z0, double z1)>[
    for (var i = 0; i < SongdoPlan.ewZs.length - 1; i++)
      (SongdoPlan.ewZs[i] + 6.2, SongdoPlan.ewZs[i + 1] - 6.2),
  ];
  for (final nx in SongdoPlan.nsXs) {
    for (final (z0, z1) in nsMarkRanges) {
      final len = z1 - z0;
      if (len < 1.5) continue;
      final mz = (z0 + z1) * 0.5;
      addMark(yellowMarks, nx - 0.12, mz, 0.09, len);
      addMark(yellowMarks, nx + 0.12, mz, 0.09, len);
      addMark(whiteMarks, nx - (SongdoPlan.roadHalf - 0.18), mz, 0.10, len);
      addMark(whiteMarks, nx + (SongdoPlan.roadHalf - 0.18), mz, 0.10, len);
    }
  }

  // Zebra crosswalks (`6` stripes) + right-hand stop lines at every Central Park Ring junction
  // and main Outer North/South boulevard junctions.
  void addIntersectionCrosswalks(double ix, double iz) {
    const off = SongdoPlan.roadHalf + 1.5; // 4.7m from junction center (cleanly outside asphalt box)
    const stripes = 6;
    const roadSpan = SongdoPlan.roadWidth - 0.6;
    const step = roadSpan / stripes;

    // Crosswalks across EW road on West & East legs
    for (final sx in [-off, off]) {
      for (var k = 0; k < stripes; k++) {
        final sz = iz - roadSpan * 0.5 + (k + 0.5) * step;
        addMark(whiteMarks, ix + sx, sz, 1.85, 0.42);
      }
    }
    // Crosswalks across NS road on North & South legs
    for (final sz in [-off, off]) {
      for (var k = 0; k < stripes; k++) {
        final sx = ix - roadSpan * 0.5 + (k + 0.5) * step;
        addMark(whiteMarks, sx, iz + sz, 0.42, 1.85);
      }
    }

    // Right-hand lane stop bars 1.6m behind each crosswalk
    const stopOff = off + 1.5; // 6.2m from junction center
    const l = SongdoPlan.laneOffset;
    // Approaching Eastbound on South half (`+l`): stops on West leg (`ix - stopOff`)
    addMark(whiteMarks, ix - stopOff, iz + l, 0.28, 2.75);
    // Approaching Westbound on North half (`-l`): stops on East leg (`ix + stopOff`)
    addMark(whiteMarks, ix + stopOff, iz - l, 0.28, 2.75);
    // Approaching Southbound on West half (`-l`): stops on North leg (`iz - stopOff`)
    addMark(whiteMarks, ix - l, iz - stopOff, 2.75, 0.28);
    // Approaching Northbound on East half (`+l`): stops on South leg (`iz + stopOff`)
    addMark(whiteMarks, ix + l, iz + stopOff, 2.75, 0.28);
  }

  for (final ix in [SongdoPlan.innerWestX, SongdoPlan.innerEastX]) {
    for (final iz in [SongdoPlan.innerNorthZ, SongdoPlan.innerSouthZ]) {
      addIntersectionCrosswalks(ix, iz);
    }
  }
  for (final ix in [SongdoPlan.innerWestX, SongdoPlan.innerEastX]) {
    addIntersectionCrosswalks(ix, SongdoPlan.outerNorthZ);
    addIntersectionCrosswalks(ix, SongdoPlan.outerSouthZ);
    addIntersectionCrosswalks(ix, SongdoPlan.farNorthZ);
    addIntersectionCrosswalks(ix, SongdoPlan.coastalSouthZ);
  }
  for (final ix in [SongdoPlan.outerWestX, SongdoPlan.outerEastX]) {
    addIntersectionCrosswalks(ix, SongdoPlan.farNorthZ);
    addIntersectionCrosswalks(ix, SongdoPlan.outerNorthZ);
    addIntersectionCrosswalks(ix, SongdoPlan.outerSouthZ);
    addIntersectionCrosswalks(ix, SongdoPlan.coastalSouthZ);
  }
  for (final ix in [SongdoPlan.farWestX, SongdoPlan.farEastX]) {
    addIntersectionCrosswalks(ix, SongdoPlan.outerNorthZ);
    addIntersectionCrosswalks(ix, SongdoPlan.outerSouthZ);
  }

  root.add(
    Node(name: 'road_marks_yellow')
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(yellowMarks)),
  );
  root.add(
    Node(name: 'road_marks_white')
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(whiteMarks)),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Central Park Lawn, Plaza Walkways, Bollards & East Park Outdoor Dash Gym
// ─────────────────────────────────────────────────────────────────────────────

void _buildCentralParkAndGymPad(
  Node root,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final curbMat = WorldShapes.darkSlab(const Color(0xFFD5DCE4), roughness: 0.78);
  final rubberMat = WorldShapes.darkSlab(const Color(0xFF282D35), roughness: 0.88);
  final oakMat = WorldShapes.darkSlab(const Color(0xFFA87D52), roughness: 0.65);
  final rackSteelMat = WorldShapes.darkSlab(const Color(0xFF334155), metallic: 0.7, roughness: 0.35);

  // Raised manicured lawn filling Central Park lot cleanly inside its sidewalks
  root.add(
    WorldShapes.meshNode(
      name: 'central_park_lawn',
      geometry: tiledFlatRect(SongdoPlan.centerParkLot.width, SongdoPlan.centerParkLot.depth, tileW: 5.0, tileD: 5.0),
      material: pbr.grass,
      position: vm.Vector3(0, SongdoPlan.parkLawnY, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Cardinal granite walkways linking Central Plaza to all 4 sidewalks
  for (final (id, x, z, w, d) in [
    ('walk_n', 0.0, -10.0, 2.4, 3.8),
    ('walk_s', 0.0, 10.0, 2.4, 3.8),
    ('walk_w', -10.5, 0.0, 4.8, 2.4),
    ('walk_e', 10.5, 0.0, 4.8, 2.4),
  ]) {
    root.add(
      WorldShapes.meshNode(
        name: id,
        geometry: tiledFlatRect(w, d, tileW: 2.2, tileD: 2.2),
        material: pbr.plazaTiles,
        position: vm.Vector3(x, SongdoPlan.sidewalkY + 0.004, z),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // Low dark-steel illuminated plaza bollards along North & South sidewalk fronts
  final bollardPostMat = WorldShapes.pbr(const Color(0xFF334155), metallic: 0.55, roughness: 0.42);
  final bollardCapMat = WorldShapes.pbr(
    const Color(0xFFFEF08A),
    emissive: const Color(0xFFFDE047),
    emissiveStrength: 0.35,
    roughness: 0.25,
  );
  handles.nightGlowMaterials.add(bollardCapMat);
  final posts = InstancedMesh(
    geometry: CylinderGeometry(bottomRadius: 0.10, topRadius: 0.10, height: 0.68, radialSegments: 10),
    material: bollardPostMat,
  );
  final caps = InstancedMesh(
    geometry: CylinderGeometry(bottomRadius: 0.11, topRadius: 0.11, height: 0.14, radialSegments: 10),
    material: bollardCapMat,
  );
  for (final sz in [-10.8, 10.8]) {
    for (var bx = -9.6; bx <= 9.61; bx += 3.2) {
      if (bx.abs() < 1.8) continue; // Keep cardinal walkway open
      posts.addInstance(trs(vm.Vector3(bx, 0.36, sz)));
      caps.addInstance(trs(vm.Vector3(bx, 0.74, sz)));
    }
  }
  root.add(
    Node(name: 'plaza_bollard_posts')
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(posts)),
  );
  root.add(
    Node(name: 'plaza_bollard_caps')
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(caps)),
  );

  // East Park Outdoor Dash Workout Pad (`(25.0, 0, 5.4)` inside eastCenterLot)
  final gym = Node(
    name: 'dash_outdoor_gym',
    localTransform: trs(SongdoPlan.eastGymCenter, rotY: 0.0),
  );
  gym.add(
    WorldShapes.meshNode(
      name: 'gym_apron_curb',
      geometry: CuboidGeometry(vm.Vector3(5.6, 0.08, 4.4)),
      material: curbMat,
      position: vm.Vector3(0, 0.06, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  gym.add(
    WorldShapes.meshNode(
      name: 'gym_rubber_mat',
      geometry: CuboidGeometry(vm.Vector3(4.6, 0.05, 3.2)),
      material: rubberMat,
      position: vm.Vector3(0, 0.12, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  gym.add(
    WorldShapes.meshNode(
      name: 'gym_oak_platform',
      geometry: CuboidGeometry(vm.Vector3(1.85, 0.06, 1.45)),
      material: oakMat,
      position: vm.Vector3(-0.7, 0.165, 0.0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  for (final sx in [-0.65, 0.65]) {
    gym.add(
      WorldShapes.meshNode(
        name: 'gym_rack_post_$sx',
        geometry: CuboidGeometry(vm.Vector3(0.08, 0.56, 0.34)),
        material: rackSteelMat,
        position: vm.Vector3(1.55 + sx, 0.43, -1.05),
      ),
    );
  }
  gym.add(
    WorldShapes.meshNode(
      name: 'gym_rack_rail',
      geometry: CuboidGeometry(vm.Vector3(1.48, 0.06, 0.30)),
      material: rackSteelMat,
      position: vm.Vector3(1.55, 0.60, -1.05),
    ),
  );
  root.add(gym);
}

// ─────────────────────────────────────────────────────────────────────────────
// Songdo Waterfront Park (North-Center Block: Canal, Bridge, Hanok, Tri-bowl)
// ─────────────────────────────────────────────────────────────────────────────

void _buildSongdoWaterfrontPark(
  Node root,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final waterMat = WorldShapes.pbr(
    const Color(0xFF06B6D4),
    metallic: 0.06,
    roughness: 0.18,
  );
  final stoneEdge = WorldShapes.darkSlab(const Color(0xFFD5DCE4), roughness: 0.78);
  final seawallDark = WorldShapes.darkSlab(const Color(0xFF2C3B47), roughness: 0.88);
  final archWhite = WorldShapes.darkSlab(const Color(0xFFF8FAFC), roughness: 0.42);
  final timberDeck = WorldShapes.darkSlab(const Color(0xFFA9794E), roughness: 0.70);

  // Raised manicured grass lawn across North-Center Waterfront Park block
  root.add(
    WorldShapes.meshNode(
      name: 'waterfront_park_lawn',
      geometry: tiledFlatRect(SongdoPlan.northCenterLot.width, SongdoPlan.northCenterLot.depth, tileW: 5.0, tileD: 5.0),
      material: pbr.grass,
      position: vm.Vector3(SongdoPlan.northCenterLot.cx, SongdoPlan.parkLawnY, SongdoPlan.northCenterLot.cz),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Granite lakeside path linking the arched bridge north to Gyeongwonjae & Tri-bowl
  root.add(
    WorldShapes.meshNode(
      name: 'canal_north_promenade',
      geometry: tiledFlatRect(19.6, 2.2, tileW: 2.4, tileD: 2.2),
      material: pbr.plazaTiles,
      position: vm.Vector3(0, SongdoPlan.sidewalkY + 0.004, -28.0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Continuous Songdo Seawater Canal (`x: -10.2..+10.2, z: -26.8..-21.6`)
  final c = SongdoPlan.canalRect;
  const rimT = 0.45;
  for (final (id, px, pz, w, d) in [
    ('canal_rim_n', c.cx, c.z0 + rimT * 0.5, c.width, rimT),
    ('canal_rim_s', c.cx, c.z1 - rimT * 0.5, c.width, rimT),
    ('canal_rim_w', c.x0 + rimT * 0.5, c.cz, rimT, c.depth - rimT * 2),
    ('canal_rim_e', c.x1 - rimT * 0.5, c.cz, rimT, c.depth - rimT * 2),
  ]) {
    root.add(
      WorldShapes.meshNode(
        name: id,
        geometry: CuboidGeometry(vm.Vector3(w, 0.16, d)),
        material: stoneEdge,
        position: vm.Vector3(px, 0.00, pz),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }
  root.add(
    WorldShapes.meshNode(
      name: 'songdo_canal_bed',
      geometry: CuboidGeometry(vm.Vector3(c.width - rimT, 0.04, c.depth - rimT)),
      material: seawallDark,
      position: vm.Vector3(c.cx, -0.09, c.cz),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'songdo_canal_water',
      geometry: CuboidGeometry(vm.Vector3(c.width - rimT * 2, 0.05, c.depth - rimT * 2)),
      material: waterMat,
      position: vm.Vector3(c.cx, -0.045, c.cz),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Songdo Pedestrian Arch Bridge spanning the canal at `x = 0.0`
  root.add(
    WorldShapes.meshNode(
      name: 'canal_bridge_deck',
      geometry: CuboidGeometry(vm.Vector3(3.0, 0.16, c.depth + 0.8)),
      material: stoneEdge,
      position: vm.Vector3(0.0, 0.16, c.cz),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'canal_bridge_walkway',
      geometry: CuboidGeometry(vm.Vector3(2.4, 0.04, c.depth + 0.9)),
      material: timberDeck,
      position: vm.Vector3(0.0, 0.25, c.cz),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  const archPts = <(double z, double y)>[
    (-27.0, 0.24),
    (-25.8, 1.45),
    (-24.2, 1.95),
    (-22.6, 1.45),
    (-21.4, 0.24),
  ];
  for (final xSide in [-1.42, 1.42]) {
    for (var s = 0; s < archPts.length - 1; s++) {
      final (z0, y0) = archPts[s];
      final (z1, y1) = archPts[s + 1];
      root.add(
        WorldShapes.beam(
          name: 'canal_arch_${xSide}_$s',
          start: vm.Vector3(xSide, y0, z0),
          end: vm.Vector3(xSide, y1, z1),
          thickness: 0.14,
          material: archWhite,
        ),
      );
    }
  }

  // Timber boat dock + Songdo water taxi & moon-boat
  root.add(
    WorldShapes.meshNode(
      name: 'canal_west_pier',
      geometry: CuboidGeometry(vm.Vector3(2.4, 0.14, 1.3)),
      material: timberDeck,
      position: vm.Vector3(-8.4, 0.05, -22.5),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'canal_water_taxi',
      geometry: CuboidGeometry(vm.Vector3(1.8, 0.34, 0.72)),
      material: WorldShapes.pbr(const Color(0xFFF8FAFC), roughness: 0.32),
      position: vm.Vector3(5.6, 0.16, -24.2),
      rotY: 0.06,
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'canal_moon_boat',
      geometry: SphereGeometry(radius: 0.42, segments: 12, rings: 8),
      material: WorldShapes.pbr(DeckPalette.amber, roughness: 0.35),
      position: vm.Vector3(-4.8, 0.12, -24.4),
      scale: vm.Vector3(1.3, 0.6, 0.9),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Cultural Landmarks along the north waterfront: Gyeongwonjae Hanok + Tri-bowl
  _addGyeongwonjaeHanok(root, pbr);
  _addTriBowl(root, pbr);
}

/// Gyeongwonjae Hanok Hotel (`(-4.6, 0, -33.2)`) facing South toward Songdo Canal.
void _addGyeongwonjaeHanok(Node root, CityPbrAssets pbr) {
  final hanok = Node(
    name: 'songdo_gyeongwonjae',
    localTransform: trs(SongdoPlan.hanokCenter),
  );
  final courtStone = pbr.plazaTiles;
  final timberMat = WorldShapes.darkSlab(const Color(0xFF6B3E26), roughness: 0.72);
  final plasterMat = WorldShapes.darkSlab(const Color(0xFFF3EFE6), roughness: 0.82);
  final giwaMat = WorldShapes.darkSlab(const Color(0xFF28303B), roughness: 0.62);

  hanok.add(
    WorldShapes.meshNode(
      name: 'hanok_courtyard',
      geometry: tiledFlatRect(8.4, 7.0, tileW: 2.4, tileD: 2.4),
      material: courtStone,
      position: vm.Vector3(0, 0.032, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  // Traditional Korean courtyard wall (`담장`) with central South gate opening
  for (final sx in [-2.6, 2.6]) {
    hanok.add(
      WorldShapes.meshNode(
        name: 'hanok_wall_s_$sx',
        geometry: CuboidGeometry(vm.Vector3(3.1, 0.85, 0.24)),
        material: plasterMat,
        position: vm.Vector3(sx, 0.44, 3.4),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }
  for (final (id, px, pz, w, d) in [
    ('main', 0.0, -1.6, 5.6, 2.5),
    ('west', -2.8, 0.9, 2.2, 3.4),
    ('east', 2.8, 0.9, 2.2, 3.4),
  ]) {
    final wing = Node(
      name: 'hanok_$id',
      localTransform: trs(vm.Vector3(px, 0, pz)),
    );
    wing.add(
      WorldShapes.meshNode(
        name: 'hw_${id}_base',
        geometry: CuboidGeometry(vm.Vector3(w + 0.28, 0.38, d + 0.28)),
        material: timberMat,
        position: vm.Vector3(0, 0.20, 0),
      ),
    );
    wing.add(
      WorldShapes.meshNode(
        name: 'hw_${id}_body',
        geometry: CuboidGeometry(vm.Vector3(w, 2.0, d)),
        material: plasterMat,
        position: vm.Vector3(0, 1.38, 0),
      ),
    );
    wing.add(
      WorldShapes.meshNode(
        name: 'hw_${id}_roof',
        geometry: WedgeGeometry(vm.Vector3(w + 0.80, 1.45, d + 0.80)),
        material: giwaMat,
        position: vm.Vector3(0, 3.08, 0),
      ),
    );
    hanok.add(wing);
  }
  root.add(hanok);
}

/// Songdo Tri-bowl (`(+5.6, 0, -33.0)`): 3 sculpted inverted cones on a reflecting pool.
void _addTriBowl(Node root, CityPbrAssets pbr) {
  final tb = Node(
    name: 'songdo_tribowl',
    localTransform: trs(SongdoPlan.triBowlCenter),
  );
  final poolMat = WorldShapes.pbr(
    const Color(0xFF1D6285),
    metallic: 0.25,
    roughness: 0.08,
  );
  final deckMat = WorldShapes.darkSlab(const Color(0xFFE2E8F0), roughness: 0.72);
  final bowlMat = WorldShapes.pbr(const Color(0xFFF1F5F9), metallic: 0.48, roughness: 0.26);

  tb.add(
    WorldShapes.meshNode(
      name: 'tb_deck_rim',
      geometry: CuboidGeometry(vm.Vector3(8.2, 0.14, 7.4)),
      material: deckMat,
      position: vm.Vector3(0, 0.07, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  tb.add(
    WorldShapes.meshNode(
      name: 'tb_water_pool',
      geometry: CuboidGeometry(vm.Vector3(7.4, 0.08, 6.6)),
      material: poolMat,
      position: vm.Vector3(0, 0.15, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  for (final (idx, bx, bz, topR) in [
    (0, -1.65, -1.05, 1.68),
    (1, 1.75, -0.75, 1.58),
    (2, 0.0, 1.45, 1.78),
  ]) {
    tb.add(
      WorldShapes.meshNode(
        name: 'tb_bowl_$idx',
        geometry: CylinderGeometry(
          bottomRadius: 0.58,
          topRadius: topR,
          height: 2.30,
          radialSegments: 22,
        ),
        material: bowlMat,
        position: vm.Vector3(bx, 1.32, bz),
      ),
    );
  }
  root.add(tb);
}

// ─────────────────────────────────────────────────────────────────────────────
// Songdo Southern Coastal Promenade, Boardwalk & Waterfront Park Plaza
// ─────────────────────────────────────────────────────────────────────────────

void _buildSouthCoastalPromenade(
  Node root,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final timberDeck = WorldShapes.darkSlab(const Color(0xFFB38659), roughness: 0.72);
  final seawallStone = WorldShapes.darkSlab(const Color(0xFF8B95A5), roughness: 0.78);
  final lawnMat = WorldShapes.pbr(const Color(0xFFEBF4FC), roughness: 0.62);
  final poolRimMat = WorldShapes.darkSlab(const Color(0xFFE2E8F0), roughness: 0.65);
  final amberGlow = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1.0, 0.80, 0.34, 1.0);
  final cyanGlow = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(0.22, 0.86, 0.96, 1.0);
  final bollardPost = WorldShapes.darkSlab(const Color(0xFF1E293B), roughness: 0.55);

  // 1. Full-width Coastal Timber & Granite Boardwalk (`z = 85.7..92.2`, `x = -122..148`)
  root.add(
    WorldShapes.meshNode(
      name: 'south_coastal_boardwalk',
      geometry: CuboidGeometry(vm.Vector3(270.0, 0.08, 6.5)),
      material: timberDeck,
      position: vm.Vector3(13.0, 0.0, 88.95),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'south_coastal_seawall',
      geometry: CuboidGeometry(vm.Vector3(270.0, 0.28, 0.55)),
      material: seawallStone,
      position: vm.Vector3(13.0, 0.04, 92.15),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // West Coastal Timber Boardwalk & Seawall flush against `roadWestEdge = -117.2`
  root.add(
    WorldShapes.meshNode(
      name: 'west_coastal_boardwalk',
      geometry: CuboidGeometry(vm.Vector3(4.8, 0.08, 223.7)),
      material: timberDeck,
      position: vm.Vector3(-119.6, 0.0, -26.15),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'west_coastal_seawall',
      geometry: CuboidGeometry(vm.Vector3(0.55, 0.28, 223.7)),
      material: seawallStone,
      position: vm.Vector3(-122.0, 0.04, -26.15),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  for (var bz = -126.0; bz <= 72.0; bz += 18.0) {
    root.add(
      WorldShapes.meshNode(
        name: 'west_coastal_bollard_${bz.toInt()}',
        geometry: CylinderGeometry(bottomRadius: 0.14, topRadius: 0.12, height: 0.95, radialSegments: 8),
        material: bollardPost,
        position: vm.Vector3(-121.0, 0.52, bz),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'west_coastal_bollard_cap_${bz.toInt()}',
        geometry: CylinderGeometry(bottomRadius: 0.16, topRadius: 0.16, height: 0.22, radialSegments: 8),
        material: amberGlow,
        position: vm.Vector3(-121.0, 1.04, bz),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // Illuminated harbor promenade bollards every 14m (low height `<= 1.1m`, zero sightline block)
  for (var bx = -112.0; bx <= 140.0; bx += 14.0) {
    root.add(
      WorldShapes.meshNode(
        name: 'coastal_bollard_${bx.toInt()}',
        geometry: CylinderGeometry(bottomRadius: 0.14, topRadius: 0.12, height: 0.95, radialSegments: 8),
        material: bollardPost,
        position: vm.Vector3(bx, 0.52, 91.2),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'coastal_bollard_cap_${bx.toInt()}',
        geometry: CylinderGeometry(bottomRadius: 0.16, topRadius: 0.16, height: 0.22, radialSegments: 8),
        material: (bx.abs() < 24.0) ? cyanGlow : amberGlow,
        position: vm.Vector3(bx, 1.04, 91.2),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // Scenic Central Waterfront Observation Pier jutting into Incheon South Sea
  root.add(
    WorldShapes.meshNode(
      name: 'south_waterfront_pier_deck',
      geometry: CuboidGeometry(vm.Vector3(18.0, 0.16, 8.6)),
      material: timberDeck,
      position: vm.Vector3(0.0, 0.02, 96.3),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'south_waterfront_pier_trim',
      geometry: CuboidGeometry(vm.Vector3(18.2, 0.08, 0.22)),
      material: cyanGlow,
      position: vm.Vector3(0.0, 0.12, 100.55),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // 2. Central South Waterfront Park (`x = -12.8..12.8`, `z = 47.2..79.3`)
  // Flanking manicured lawns keep the central camera corridor clear and lush.
  for (final side in [-1.0, 1.0]) {
    root.add(
      WorldShapes.meshNode(
        name: 'south_park_lawn_${side.toInt()}',
        geometry: CuboidGeometry(vm.Vector3(4.2, 0.05, 24.5)),
        material: lawnMat,
        position: vm.Vector3(side * 8.7, 0.045, 63.25),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // Low circular illuminated reflecting pool centerpiece (`(0, 0, 63.5)`, `r = 4.0m`)
  root.add(
    WorldShapes.meshNode(
      name: 'south_park_pool_rim',
      geometry: TorusGeometry(radius: 4.0, tubeRadius: 0.24, radialSegments: 36),
      material: poolRimMat,
      position: vm.Vector3(0.0, 0.22, 63.5),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'south_park_pool_water',
      geometry: CylinderGeometry(bottomRadius: 3.88, topRadius: 3.88, height: 0.10, radialSegments: 32),
      material: cyanGlow,
      position: vm.Vector3(0.0, 0.12, 63.5),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'south_park_pool_plinth',
      geometry: CylinderGeometry(bottomRadius: 0.95, topRadius: 0.72, height: 0.55, radialSegments: 18),
      material: poolRimMat,
      position: vm.Vector3(0.0, 0.34, 63.5),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Low illuminated park walkway bollards & benches framing the reflecting pool
  for (final bz in [53.0, 59.0, 68.0, 74.0]) {
    for (final side in [-1.0, 1.0]) {
      root.add(
        WorldShapes.meshNode(
          name: 'south_walk_lamp_${side.toInt()}_${bz.toInt()}',
          geometry: CylinderGeometry(bottomRadius: 0.12, topRadius: 0.10, height: 0.85, radialSegments: 8),
          material: bollardPost,
          position: vm.Vector3(side * 5.6, 0.45, bz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      root.add(
        WorldShapes.meshNode(
          name: 'south_walk_glow_${side.toInt()}_${bz.toInt()}',
          geometry: CylinderGeometry(bottomRadius: 0.14, topRadius: 0.14, height: 0.20, radialSegments: 8),
          material: amberGlow,
          position: vm.Vector3(side * 5.6, 0.92, bz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }
  for (final bz in [60.5, 66.5]) {
    for (final side in [-1.0, 1.0]) {
      handles.benchPlacements.add(
        PropPlacement(
          vm.Vector3(side * 5.8, 0.03, bz),
          rotY: side > 0 ? -math.pi * 0.5 : math.pi * 0.5,
          scale: 0.92,
        ),
      );
    }
  }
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

  // Park benches inside Central Park grass lawns, Canal promenade, and East Gym
  for (final (x, z, rotY) in <(double, double, double)>[
    (-6.0, 8.6, math.pi),
    (6.0, 8.6, math.pi),
    (-6.0, -8.6, 0.0),
    (6.0, -8.6, 0.0),
    (-9.2, 4.0, math.pi * 0.5),
    (9.2, -4.0, -math.pi * 0.5),
    (-5.5, -27.8, 0.0),
    (5.5, -27.8, 0.0),
    (SongdoPlan.eastGymCenter.x, SongdoPlan.eastGymCenter.z + 2.8, math.pi),
  ]) {
    handles.benchPlacements.add(
      PropPlacement(vm.Vector3(x, 0.015, z), rotY: rotY, scale: 0.90),
    );
  }

  // Border shrubs framing Central Park corners & Canal walkways
  final shrubCoords = <(double, double, double)>[
    (-9.4, 8.6, 0.88),
    (-4.0, 8.8, 0.80),
    (4.0, 8.8, 0.80),
    (9.4, 8.6, 0.88),
    (-9.4, -8.6, 0.86),
    (9.4, -8.6, 0.88),
    (-9.2, -21.0, 0.84),
    (9.2, -21.0, 0.84),
    (SongdoPlan.eastGymCenter.x - 3.2, SongdoPlan.eastGymCenter.z - 1.2, 0.82),
    (SongdoPlan.eastGymCenter.x + 3.2, SongdoPlan.eastGymCenter.z - 1.2, 0.82),
  ];
  for (var i = 0; i < shrubCoords.length; i++) {
    final (x, z, sc) = shrubCoords[i];
    handles.bushPlacements.add(
      PropPlacement(vm.Vector3(x, 0.015, z), rotY: i * 1.3, scale: sc),
    );
  }

  // Wildflower clusters in Central Park lawns & Canal banks (`nat_flower_*`)
  final flowerSpots = <(double, double)>[
    (-8.8, 7.6),
    (-7.6, 8.2),
    (7.6, 8.2),
    (8.8, 7.5),
    (-8.6, -7.8),
    (8.6, -7.8),
    (-4.2, 8.9),
    (4.2, 8.9),
    (-4.6, -27.4),
    (4.6, -27.4),
    (22.6, 3.2),
    (27.2, 3.2),
  ];
  for (var i = 0; i < flowerSpots.length; i++) {
    final (fx, fz) = flowerSpots[i];
    handles.glbProps.add(
      GlbPropPlacement(
        i.isEven
            ? 'assets/models/nat_flower_purple.glb'
            : 'assets/models/nat_flower_yellow.glb',
        vm.Vector3(fx, 0.095, fz),
        rotY: i * 0.9,
        scale: 1.9,
        castShadow: false,
      ),
    );
  }

  // Park trash cans beside benches & Hanok gate potted plants
  for (final (tx, tz, yaw) in <(double, double, double)>[
    (-5.1, 8.6, math.pi),
    (5.1, 8.6, math.pi),
    (-5.1, -8.6, 0.0),
    (5.1, -8.6, 0.0),
    (-4.4, -27.8, 0.0),
    (4.4, -27.8, 0.0),
  ]) {
    handles.glbProps.add(
      GlbPropPlacement(
        'assets/models/furn_trashcan.glb',
        vm.Vector3(tx, 0.015, tz),
        rotY: yaw,
        scale: 0.95,
      ),
    );
  }

  // Protective sidewalk barriers bordering South Canal overlook & East Gym
  for (final bx in [-7.5, -2.5, 2.5, 7.5]) {
    handles.glbProps.add(
      GlbPropPlacement(
        'assets/models/prop_barrier.glb',
        vm.Vector3(bx, 0.015, -20.8),
        rotY: 0.0,
        scale: 2.1,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Songdo Signature Skyline, Streetside Commercial Blocks & Urban Infill
// ─────────────────────────────────────────────────────────────────────────────

void _buildSongdoSkylineAndBlocks(
  Node root,
  CityPbrAssets pbr,
  CityAnimationHandles handles,
) {
  // 1. 3 Signature Songdo North Landmarks along Outer North Boulevard
  _addPoscoSongdoTower(root, pbr, handles);
  _addGTower(root, pbr);
  _addSongdoConvensia(root, pbr);

  // 2. Streetside Commercial Blocks aligned flush along Songdo's paved avenues
  for (var i = 0; i < SongdoPlan.streetsideBuildingRects.length; i++) {
    final r = SongdoPlan.streetsideBuildingRects[i];
    final w = r.width;
    final d = r.depth;
    final h = 10.5 + ((i * 5) % 9) * 1.4 + (r.cz < -48 ? 4.0 : 0.0);
    final facadeIdx = (i * 5 + 2) % pbr.facades.length;
    final yaw = switch (true) {
      _ when r.cz < -48 => 0.0, // Face +Z south toward POSCO/park boulevard
      _ when r.cx < -50 => math.pi * 0.5, // Face +X east toward outerWestX
      _ when r.cx > 50 => -math.pi * 0.5, // Face -X west toward outerEastX
      _ => math.pi, // South corners face -Z toward outerSouthZ
    };
    final localW = yaw.abs() > 0.5 && (yaw.abs() - math.pi).abs() > 0.5 ? d : w;
    final localD = yaw.abs() > 0.5 && (yaw.abs() - math.pi).abs() > 0.5 ? w : d;
    _addRealisticBuilding(
      root,
      handles: handles,
      name: 'songdo_block_$i',
      position: vm.Vector3(r.cx, 0, r.cz),
      yaw: yaw,
      w: localW,
      h: h,
      d: localD,
      facadeMat: pbr.facades[facadeIdx],
      isGlass: facadeIdx == 0 || facadeIdx == 5,
      hasAwning: facadeIdx != 0 && facadeIdx != 5 && i.isEven,
      hasBillboard: i % 4 == 1,
      seed: i + 11,
      castShadow: true,
    );
  }

  // 3. Dense Urban Infill Offices & Sculpted Village GLB Neighborhoods
  _buildUrbanInfill(root, pbr, handles);
}

/// Placement specification for one Songdo urban infill tower or village block.
class UrbanInfillSpec {
  const UrbanInfillSpec({
    required this.x,
    required this.z,
    required this.w,
    required this.d,
    required this.tierHs,
    required this.seed,
    required this.yaw,
    required this.isVillage,
  });

  final double x;
  final double z;
  final double w;
  final double d;
  final List<double> tierHs;
  final int seed;
  final double yaw;
  final bool isVillage;

  /// Conservative world-space footprint rectangle used for road/sidewalk checks.
  PlanRect get footprintRect {
    final effW = isVillage ? math.max(w, 11.2) : w + 0.4;
    final effD = isVillage ? math.max(d, 10.6) : d + 0.4;
    return PlanRect(
      x - effW * 0.5,
      z - effD * 0.5,
      x + effW * 0.5,
      z + effD * 0.5,
    );
  }
}

/// Computes all Songdo urban infill tower and village placements, strictly
/// filtered so zero buildings overlap any road asphalt or sidewalk corridor.
List<UrbanInfillSpec> buildUrbanInfillPlacements() {
  final candidates = <UrbanInfillSpec>[];
  var seed = 200;

  void addBlock({
    required double x,
    required double z,
    required double w,
    required double d,
    required List<double> tierHs,
    required double yaw,
    bool isVillage = false,
  }) {
    seed++;
    candidates.add(
      UrbanInfillSpec(
        x: x,
        z: z,
        w: w,
        d: d,
        tierHs: tierHs,
        seed: seed,
        yaw: yaw,
        isVillage: isVillage,
      ),
    );
  }

  // A. West Coastal Bay (`x = -102.8`, between `edgeWestX = -114` and `farWestX = -91.5`)
  for (final z in [-93.5, -69.0, -56.0, -29.5, 0.0, 29.5, 56.5, 70.0]) {
    final h1 = 11.5 + ((seed * 7) % 11);
    addBlock(
      x: -102.8,
      z: z,
      w: 9.0,
      d: 8.4,
      tierHs: (seed % 3 == 0) ? <double>[4.5, h1 + 3.5] : <double>[h1],
      yaw: math.pi * 0.5,
    );
  }

  // B. Outer West Bay (`farWestX = -91.5` .. `outerWestX = -49.0`)
  for (final z in [-93.5, -69.5, -56.0, 56.5, 70.0]) {
    for (final x in [-79.2, -61.5]) {
      // Skip `(-61.5, -56.0)` occupied by `streetsideBuildingRects[0]`.
      if (x == -61.5 && z == -56.0) continue;
      final h1 = 12.0 + ((seed * 5) % 13) + (z < -80 ? 5.0 : 0.0);
      addBlock(
        x: x,
        z: z,
        w: 9.2,
        d: 8.4,
        tierHs: (seed % 2 == 0) ? <double>[4.2, h1 + 4.0] : <double>[h1],
        yaw: x < -70 ? math.pi * 0.5 : -math.pi * 0.5,
      );
    }
  }
  for (final z in [-29.5, 0.0, 29.5]) {
    final h1 = 14.5 + ((seed * 9) % 12);
    addBlock(
      x: -78.0,
      z: z,
      w: 10.6,
      d: 9.2,
      tierHs: <double>[4.5, h1 + 5.0],
      yaw: math.pi * 0.5,
    );
  }

  // C. Core & Mid-Outer North Band (`z = -93.5`, between `farNorthZ = -81` and `horizonNorthZ = -106`)
  for (final (x, w) in const <(double, double)>[
    (-38.0, 8.6),
    (-26.8, 8.6),
    (-5.2, 8.4),
    (5.2, 8.4),
    (26.8, 8.6),
    (38.0, 8.6),
    (62.0, 9.2),
    (78.5, 9.2),
  ]) {
    final h1 = 18.0 + ((seed * 11) % 16);
    addBlock(
      x: x,
      z: -93.5,
      w: w,
      d: 8.8,
      tierHs: (seed % 2 == 0) ? <double>[h1, 5.5] : <double>[h1],
      yaw: 0.0,
    );
  }

  // D. Outer East Bay (`outerEastX = 49.0` .. `farEastX = 91.5`)
  // North-west corner of Ferris Wheel plaza (`60.0, -69.5`)
  addBlock(x: 60.0, z: -69.5, w: 8.4, d: 8.2, tierHs: const <double>[18.0, 4.5], yaw: 0.0);
  // Rear row behind `+59` streetside buildings & ADK Eval Lab
  for (final z in [-29.5, 0.0, 29.5]) {
    final h1 = 14.5 + ((seed * 7) % 12);
    addBlock(
      x: 77.5,
      z: z,
      w: 10.6,
      d: 9.2,
      tierHs: <double>[4.5, h1 + 5.0],
      yaw: -math.pi * 0.5,
    );
  }

  // E. Far East Bay (`x = 103.5` and `x = 116.0`, between `farEastX = 91.5` and `edgeEastX = 128.0`)
  for (final z in [-93.5, -69.5, -56.0, -29.5, 0.0, 29.5, 56.5, 70.0]) {
    for (final x in [103.5, 116.0]) {
      final h1 = 12.0 + ((seed * 7) % 14) + (z < -50 ? 4.0 : 0.0);
      addBlock(
        x: x,
        z: z,
        w: 9.2,
        d: 8.6,
        tierHs: (seed % 3 == 0) ? <double>[4.2, h1 + 4.5] : <double>[h1],
        yaw: -math.pi * 0.5,
      );
    }
  }

  // F. Southern Waterfront Bay (`z = 70.5`, strictly outside `|x| < 18` and `50..85`)
  for (final x in [-38.0, -26.8, 26.8, 38.0]) {
    final h1 = 11.5 + ((seed * 5) % 6);
    addBlock(x: x, z: 70.5, w: 8.8, d: 8.4, tierHs: <double>[h1], yaw: math.pi);
  }

  bool insideFoothill(double x, double z) {
    final dz = z + 18.0;
    return x * x + dz * dz <= 152.0 * 152.0;
  }

  // G. North Foothill Skyline & Cozy Village Terrace (`z = -117.5` & `-131.5`, north of `roadNorthEdge = -109.2`)
  for (var x = -110.0; x <= 128.0; x += 14.0) {
    if (!insideFoothill(x, -117.5)) continue;
    final h1 = 16.0 + ((seed * 13) % 18);
    addBlock(
      x: x,
      z: -117.5,
      w: 9.4,
      d: 8.4,
      tierHs: (seed % 2 == 0) ? <double>[h1, 5.5] : <double>[h1],
      yaw: 0.0,
    );
  }
  for (var x = -98.0; x <= 98.0; x += 14.0) {
    if (!insideFoothill(x, -131.5)) continue;
    final h1 = 8.5 + ((seed * 5) % 6);
    addBlock(
      x: x,
      z: -131.5,
      w: 8.8,
      d: 8.0,
      tierHs: <double>[h1],
      yaw: 0.0,
      isVillage: seed.isOdd,
    );
  }

  // H. Far-East Foothill Village (`x = 138.5` & `148.5`, east of `roadEastEdge = 131.2`)
  for (var z = -76.0; z <= 44.0; z += 15.0) {
    if (!insideFoothill(138.5, z)) continue;
    final h1 = 9.0 + ((seed * 7) % 7);
    addBlock(
      x: 138.5,
      z: z,
      w: 8.8,
      d: 8.4,
      tierHs: <double>[h1],
      yaw: -math.pi * 0.5,
      isVillage: seed % 3 == 0,
    );
  }
  for (final z in [-38.0, -22.0, -6.0, 10.0]) {
    if (!insideFoothill(148.5, z)) continue;
    addBlock(
      x: 148.5,
      z: z,
      w: 8.2,
      d: 8.0,
      tierHs: const <double>[8.5],
      yaw: -math.pi * 0.5,
      isVillage: true,
    );
  }

  return candidates
      .where((spec) {
        final r = spec.footprintRect;
        if (r.overlaps(SongdoPlan.launchStationRect, pad: 0.6) ||
            r.overlaps(SongdoPlan.boosterRecoveryRect, pad: 0.6)) {
          return false;
        }
        return !SongdoPlan.rectOverlapsRoadOrSidewalk(
          r.x0,
          r.z0,
          r.x1,
          r.z1,
          pad: 0.35,
        );
      })
      .toList(growable: false);
}

void _buildUrbanInfill(
  Node root,
  CityPbrAssets pbr,
  CityAnimationHandles handles,
) {
  final capMat = WorldShapes.darkSlab(const Color(0xFFEADAC2), roughness: 0.72);
  final roofHouseMat = WorldShapes.darkSlab(const Color(0xFFD6C8B6), roughness: 0.78);
  final snowMat = WorldShapes.pbr(const Color(0xFFF6FAFF), roughness: 0.56);

  const villageAssets = <String>[
    'assets/models/bldg_suburban_a.glb',
    'assets/models/bldg_suburban_b.glb',
    'assets/models/bldg_suburban_c.glb',
    'assets/models/bldg_commercial_a.glb',
    'assets/models/bldg_commercial_b.glb',
    'assets/models/bldg_commercial_c.glb',
  ];

  final clusters = buildUrbanInfillPlacements();

  for (var c = 0; c < clusters.length; c++) {
    final spec = clusters[c];
    final x = spec.x;
    final z = spec.z;
    final w = spec.w;
    final d = spec.d;
    final tiers = spec.tierHs;
    final s = spec.seed;
    final yaw = spec.yaw;
    if (spec.isVillage) {
      final asset = villageAssets[s % villageAssets.length];
      final sc = 6.2 + (s % 3) * 0.65;
      handles.glbProps.add(
        GlbPropPlacement(
          asset,
          vm.Vector3(x, 0.0, z),
          rotY: yaw + ((s % 4 == 0) ? math.pi * 0.5 : 0.0),
          scale: sc,
          castShadow: false,
        ),
      );
      continue;
    }

    final facadeIdx = s % pbr.facades.length;
    final facadeMat = pbr.facades[facadeIdx];
    var y = 0.0;
    var topW = w;
    var topD = d;
    for (var t = 0; t < tiers.length; t++) {
      final tw = w - t * 2.4;
      final td = d - t * 2.0;
      final th = tiers[t];
      root.add(
        WorldShapes.meshNode(
          name: 'infill_${c}_$t',
          geometry: tiledFacadeBox(
            tw,
            th,
            td,
            uOffset: (s % 8) / 8.0,
            vOffset: ((s + t) % 8) / 8.0,
          ),
          material: facadeMat,
          position: vm.Vector3(x, y, z),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      y += th;
      topW = tw;
      topD = td;
    }
    root.add(
      WorldShapes.meshNode(
        name: 'infill_cap_$c',
        geometry: CuboidGeometry(vm.Vector3(topW + 0.35, 0.45, topD + 0.35)),
        material: capMat,
        position: vm.Vector3(x, y + 0.225, z),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'infill_snow_$c',
        geometry: CuboidGeometry(vm.Vector3(topW + 0.16, 0.36, topD + 0.16)),
        material: snowMat,
        position: vm.Vector3(x, y + 0.62, z),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    if (s % 2 == 0) {
      root.add(
        WorldShapes.meshNode(
          name: 'infill_pent_$c',
          geometry: CuboidGeometry(vm.Vector3(topW * 0.34, 1.5, topD * 0.34)),
          material: roofHouseMat,
          position: vm.Vector3(x - topW * 0.18, y + 1.15, z + topD * 0.16),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      root.add(
        WorldShapes.meshNode(
          name: 'infill_pent_snow_$c',
          geometry: CuboidGeometry(vm.Vector3(topW * 0.35, 0.24, topD * 0.35)),
          material: snowMat,
          position: vm.Vector3(x - topW * 0.18, y + 2.00, z + topD * 0.16),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    } else {
      handles.glbProps.add(
        GlbPropPlacement(
          'assets/models/prop_roof_tank.glb',
          vm.Vector3(x + topW * 0.16, y + 0.45, z - topD * 0.14),
          rotY: (s % 4) * math.pi * 0.5,
          scale: 2.6,
          castShadow: false,
        ),
      );
    }
    if (s % 2 == 0 || s % 5 == 1) {
      final fx = x + topW * 0.22;
      final fz = z + topD * 0.20;
      final baseY = y + 0.45;
      root.add(
        WorldShapes.meshNode(
          name: 'infill_flue_$c',
          geometry: CylinderGeometry(
            bottomRadius: 0.28,
            topRadius: 0.24,
            height: 1.65,
            radialSegments: 10,
          ),
          material: roofHouseMat,
          position: vm.Vector3(fx, baseY + 0.825, fz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      handles.boilerSteamSources.add(vm.Vector3(fx, baseY + 1.72, fz));
    }
    if (y >= 22.0 && s % 3 == 0) {
      final beaconMat = WorldShapes.pbr(
        const Color(0xFFEF4444),
        emissive: const Color(0xFFEF4444),
        emissiveStrength: 1.5,
        roughness: 0.3,
      );
      handles.aviationBeaconMaterials.add(beaconMat);
      root.add(
        WorldShapes.meshNode(
          name: 'infill_beacon_$c',
          geometry: SphereGeometry(radius: 0.22, segments: 8, rings: 6),
          material: beaconMat,
          position: vm.Vector3(x - topW * 0.34, y + 0.90, z - topD * 0.34),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }
  // Register Data Center cooling/boiler roof vents & Rooftop Cafe boiler vent.
  handles.boilerSteamSources.addAll(<vm.Vector3>[
    vm.Vector3(-64.0, 8.2, -35.6),
    vm.Vector3(-58.0, 8.2, -35.6),
    vm.Vector3(2.2, 10.6, 23.4),
  ]);
}

/// POSCO Tower-Songdo silhouette (`(0, 0, -58.5)`, ~34m tapered glass skyscraper).
void _addPoscoSongdoTower(
  Node root,
  CityPbrAssets pbr,
  CityAnimationHandles handles,
) {
  final tower = Node(
    name: 'songdo_posco_tower',
    localTransform: trs(SongdoPlan.poscoCenter),
  );
  final podiumMat = WorldShapes.darkSlab(const Color(0xFFF5ECE0), roughness: 0.65);
  final glassMat = pbr.facadeGlass;
  final crownMat = WorldShapes.pbr(const Color(0xFFF6D278), metallic: 0.45, roughness: 0.24);

  tower.add(
    WorldShapes.meshNode(
      name: 'posco_podium',
      geometry: tiledFacadeBox(9.6, 4.4, 7.8),
      material: pbr.facadeStone,
      position: vm.Vector3(0, 0, 0),
    ),
  );
  tower.add(
    WorldShapes.meshNode(
      name: 'posco_shaft_low',
      geometry: tiledFacadeBox(8.0, 12.6, 6.4),
      material: glassMat,
      position: vm.Vector3(0, 4.4, 0),
    ),
  );
  tower.add(
    WorldShapes.meshNode(
      name: 'posco_belt',
      geometry: CuboidGeometry(vm.Vector3(8.2, 0.38, 6.6)),
      material: podiumMat,
      position: vm.Vector3(0, 17.18, 0),
    ),
  );
  tower.add(
    WorldShapes.meshNode(
      name: 'posco_shaft_high',
      geometry: tiledFacadeBox(6.4, 11.2, 5.2),
      material: glassMat,
      position: vm.Vector3(0, 17.35, 0),
    ),
  );
  tower.add(
    WorldShapes.meshNode(
      name: 'posco_crown',
      geometry: WedgeGeometry(vm.Vector3(5.8, 3.4, 4.8)),
      material: crownMat,
      position: vm.Vector3(0, 30.2, 0),
    ),
  );
  tower.add(
    WorldShapes.meshNode(
      name: 'posco_spire',
      geometry: CylinderGeometry(bottomRadius: 0.16, topRadius: 0.04, height: 3.4, radialSegments: 10),
      material: podiumMat,
      position: vm.Vector3(0, 33.4, 0),
    ),
  );
  final poscoBeaconMat = WorldShapes.pbr(
    const Color(0xFFEF4444),
    emissive: const Color(0xFFEF4444),
    emissiveStrength: 1.6,
    roughness: 0.3,
  );
  handles.aviationBeaconMaterials.add(poscoBeaconMat);
  tower.add(
    WorldShapes.meshNode(
      name: 'posco_beacon',
      geometry: SphereGeometry(radius: 0.20, segments: 10, rings: 8),
      material: poscoBeaconMat,
      position: vm.Vector3(0, 35.1, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(tower);
}

/// Songdo G-Tower (`(-32.5, 0, -56.5)`) with sea-green glass and hollow mid-tower cutout.
void _addGTower(Node root, CityPbrAssets pbr) {
  final gt = Node(
    name: 'songdo_g_tower',
    localTransform: trs(SongdoPlan.gTowerCenter),
  );
  final glassMat = pbr.facadeGlassGreen;
  final steelTrim = WorldShapes.darkSlab(const Color(0xFF475569), metallic: 0.5, roughness: 0.35);

  gt.add(
    WorldShapes.meshNode(
      name: 'gt_base',
      geometry: tiledFacadeBox(9.2, 7.6, 5.8),
      material: glassMat,
      position: vm.Vector3(0, 0, 0),
    ),
  );
  gt.add(
    WorldShapes.meshNode(
      name: 'gt_col_left',
      geometry: tiledFacadeBox(3.0, 7.0, 5.6),
      material: glassMat,
      position: vm.Vector3(-3.1, 7.6, 0),
    ),
  );
  gt.add(
    WorldShapes.meshNode(
      name: 'gt_col_right',
      geometry: tiledFacadeBox(3.2, 7.0, 5.6),
      material: glassMat,
      position: vm.Vector3(3.0, 7.6, 0),
    ),
  );
  gt.add(
    WorldShapes.meshNode(
      name: 'gt_skygarden',
      geometry: CuboidGeometry(vm.Vector3(3.1, 0.25, 4.8)),
      material: WorldShapes.darkSlab(const Color(0xFF4D8B55), roughness: 0.85),
      position: vm.Vector3(-0.05, 7.72, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  gt.add(
    WorldShapes.meshNode(
      name: 'gt_crown',
      geometry: tiledFacadeBox(10.6, 6.4, 6.0),
      material: glassMat,
      position: vm.Vector3(-0.4, 14.6, 0),
    ),
  );
  gt.add(
    WorldShapes.meshNode(
      name: 'gt_roof_cap',
      geometry: CuboidGeometry(vm.Vector3(10.9, 0.36, 6.3)),
      material: steelTrim,
      position: vm.Vector3(-0.4, 21.18, 0),
    ),
  );
  root.add(gt);
}

/// Songdo Convensia (`(+32.5, 0, -56.5)`), DevFest Incheon host venue with 5 wave peaks.
void _addSongdoConvensia(Node root, CityPbrAssets pbr) {
  final conv = Node(
    name: 'songdo_convensia',
    localTransform: trs(SongdoPlan.convensiaCenter),
  );
  final hallGlass = WorldShapes.pbr(const Color(0xFF2B4358), metallic: 0.55, roughness: 0.18);
  final shellWhite = WorldShapes.darkSlab(const Color(0xFFFAF5EC), roughness: 0.44);
  final shellShade = WorldShapes.darkSlab(const Color(0xFFEDE2D2), roughness: 0.50);

  conv.add(
    WorldShapes.meshNode(
      name: 'conv_hall',
      geometry: CuboidGeometry(vm.Vector3(13.8, 4.4, 8.2)),
      material: hallGlass,
      position: vm.Vector3(0, 2.2, 0),
    ),
  );
  for (var b = 0; b < 5; b++) {
    final bx = -5.2 + b * 2.6;
    final peakH = (b.isEven ? 3.4 : 2.4);
    conv.add(
      WorldShapes.meshNode(
        name: 'conv_wave_$b',
        geometry: WedgeGeometry(vm.Vector3(2.55, peakH, 9.0)),
        material: b.isEven ? shellWhite : shellShade,
        position: vm.Vector3(bx, 4.4 + peakH * 0.5, 0),
        rotY: math.pi * 0.5,
      ),
    );
  }
  root.add(conv);
}

void _addRealisticBuilding(
  Node root, {
  required CityAnimationHandles handles,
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
}) {
  final shadow = castShadow ? ShadowCastingMode.on : ShadowCastingMode.off;
  final trimMat = WorldShapes.darkSlab(
    isGlass ? const Color(0xFF434952) : const Color(0xFFEADAC2),
    metallic: isGlass ? 0.35 : 0.04,
    roughness: isGlass ? 0.38 : 0.72,
  );
  final ledgeMat = WorldShapes.darkSlab(
    isGlass ? const Color(0xFF565D67) : const Color(0xFFDCC7AA),
    metallic: isGlass ? 0.28 : 0.04,
    roughness: 0.65,
  );
  final baseMat = WorldShapes.darkSlab(
    isGlass ? const Color(0xFF31363E) : const Color(0xFF433C38),
    roughness: 0.78,
  );
  final shopGlassMat = WorldShapes.pbr(const Color(0xFF33495E), metallic: 0.18, roughness: 0.22);
  final gravelMat = WorldShapes.pbr(const Color(0xFFF3F8FD), roughness: 0.56);
  final snowCapMat = WorldShapes.pbr(const Color(0xFFFAFDFF), roughness: 0.52);
  final hvacMat = WorldShapes.darkSlab(const Color(0xFFA3A5A6), roughness: 0.65);
  final darkMetalMat = WorldShapes.darkSlab(const Color(0xFF2E3236), roughness: 0.45);

  final bldg = Node(
    name: name,
    localTransform: trs(position, rotY: yaw),
  );

  const groundFloorH = 2.45;
  const ledgeH = 0.22;
  final upperY = groundFloorH + ledgeH;
  final upperH = math.max(2.6, h - upperY);

  // 1. Dark ground floor lobby + street-facing retail glazing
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

  vm.Vector3 toWorld(double lx, double ly, double lz) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    return vm.Vector3(
      position.x + lx * c + lz * s,
      position.y + ly,
      position.z - lx * s + lz * c,
    );
  }

  if (hasAwning) {
    handles.glbProps.add(
      GlbPropPlacement(
        'assets/models/prop_awning.glb',
        toWorld(0, 1.85, d * 0.5 - 0.10),
        rotY: yaw,
        scaleVec: vm.Vector3(w * 0.85 / 0.80, 1.35, 2.8),
        castShadow: false,
      ),
    );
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

  // 2. Real PBR tiled-window facade above ledge with seeded bay offsets
  bldg.add(
    WorldShapes.meshNode(
      name: '${name}_facade',
      geometry: tiledFacadeBox(
        w,
        upperH,
        d,
        uOffset: (seed % 8) / 8.0,
        vOffset: ((seed * 3) % 8) / 8.0,
      ),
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

  // 4. Roof cornice, gravel deck, and 4-sided raised parapet wall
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
      geometry: CuboidGeometry(vm.Vector3(w - 0.1, 0.26, d - 0.1)),
      material: gravelMat,
      position: vm.Vector3(0, roofY + 0.45, 0),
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
        name: '${name}_parapet_snow_z_$s',
        geometry: CuboidGeometry(vm.Vector3(w + 0.46, 0.14, 0.24)),
        material: snowCapMat,
        position: vm.Vector3(0, roofY + 0.90, s * (d * 0.5 + 0.1)),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    bldg.add(
      WorldShapes.meshNode(
        name: '${name}_parapet_x_$s',
        geometry: CuboidGeometry(vm.Vector3(0.2, 0.54, math.max(0.4, d - 0.04))),
        material: trimMat,
        position: vm.Vector3(s * (w * 0.5 + 0.1), roofY + 0.59, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    bldg.add(
      WorldShapes.meshNode(
        name: '${name}_parapet_snow_x_$s',
        geometry: CuboidGeometry(vm.Vector3(0.24, 0.14, math.max(0.4, d - 0.06))),
        material: snowCapMat,
        position: vm.Vector3(s * (w * 0.5 + 0.1), roofY + 0.90, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // 5. Rooftop HVAC + stair penthouse / water tank + optional city rooftop sign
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
        name: '${name}_hvac_snow',
        geometry: CuboidGeometry(vm.Vector3(1.84, 0.16, 1.24)),
        material: snowCapMat,
        position: vm.Vector3(hx, roofTop + 1.00, hz),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    bldg.add(
      WorldShapes.meshNode(
        name: '${name}_hvac_fan',
        geometry: CuboidGeometry(vm.Vector3(0.7, 0.12, 0.7)),
        material: darkMetalMat,
        position: vm.Vector3(hx + 0.35, roofTop + 1.14, hz),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    final fanRotor = Node(
      name: '${name}_hvac_rotor',
      localTransform: trs(vm.Vector3(hx + 0.35, roofTop + 1.22, hz)),
    );
    for (final rotY in [0.0, math.pi * 0.5]) {
      fanRotor.add(
        WorldShapes.meshNode(
          name: '${name}_hvac_blade_$rotY',
          geometry: CuboidGeometry(vm.Vector3(0.56, 0.04, 0.10)),
          material: hvacMat,
          rotY: rotY,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    bldg.add(fanRotor);
    handles.hvacFanRotors.add(fanRotor);

    final tx = -sideSign * (w * 0.22);
    final tz = d * 0.18;
    if (seed % 2 == 0) {
      handles.glbProps.add(
        GlbPropPlacement(
          'assets/models/prop_chimney.glb',
          toWorld(tx, roofTop, tz),
          rotY: yaw,
          scale: 1.15,
          castShadow: false,
        ),
      );
      handles.boilerSteamSources.add(toWorld(tx, roofTop + 1.55, tz));
    } else {
      handles.glbProps.add(
        GlbPropPlacement(
          'assets/models/prop_roof_tank.glb',
          toWorld(tx, roofTop, tz),
          rotY: yaw,
          scale: 2.5,
          castShadow: false,
        ),
      );
      final fx = -sideSign * (w * 0.05);
      final fz = d * 0.24;
      bldg.add(
        WorldShapes.meshNode(
          name: '${name}_boiler_flue',
          geometry: CylinderGeometry(
            bottomRadius: 0.22,
            topRadius: 0.18,
            height: 1.35,
            radialSegments: 10,
          ),
          material: darkMetalMat,
          position: vm.Vector3(fx, roofTop + 0.675, fz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      bldg.add(
        WorldShapes.meshNode(
          name: '${name}_boiler_cap',
          geometry: CylinderGeometry(
            bottomRadius: 0.30,
            topRadius: 0.14,
            height: 0.14,
            radialSegments: 10,
          ),
          material: hvacMat,
          position: vm.Vector3(fx, roofTop + 1.42, fz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      handles.boilerSteamSources.add(toWorld(fx, roofTop + 1.45, fz));
    }
  }

  // Sidewalk storefront trash can + alley dumpster
  if (seed.isEven) {
    handles.glbProps.add(
      GlbPropPlacement(
        'assets/models/furn_trashcan.glb',
        toWorld(w * 0.34, 0.0, d * 0.5 + 0.68),
        rotY: yaw,
        scale: 0.95,
      ),
    );
  } else {
    handles.glbProps.add(
      GlbPropPlacement(
        'assets/models/prop_dumpster.glb',
        toWorld(-w * 0.26, 0.0, -d * 0.5 - 0.65),
        rotY: yaw + math.pi,
        scale: 1.9,
        castShadow: false,
      ),
    );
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
// Smooth Distant Incheon Mountain Ridge, West Sea Bay & Northeast Ferris Wheel
// ─────────────────────────────────────────────────────────────────────────────

void _buildCoastalHorizonAndFerrisWheel(Node root, CityAnimationHandles handles) {
  // 1. Incheon West Sea bay beyond outer west edge (`x < -118`) and coastal south bay (`z > 90`)
  final seaMat = WorldShapes.pbr(
    const Color(0xFF0EA5E9),
    metallic: 0.08,
    roughness: 0.16,
  );
  root.add(
    WorldShapes.meshNode(
      name: 'incheon_west_sea',
      geometry: CuboidGeometry(vm.Vector3(160.0, 0.08, 412.0)),
      material: seaMat,
      position: vm.Vector3(-202.2, -0.06, 6.0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'incheon_south_sea',
      geometry: CuboidGeometry(vm.Vector3(302.2, 0.08, 120.0)),
      material: seaMat,
      position: vm.Vector3(28.9, -0.06, 152.2),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // 2. Smooth vertex-colored Incheon & Cheongnyangsan ridge ring (`r = 165..245m`)
  _buildIncheonMountainRing(root);

  // 3. Giant Rotating Ferris Wheel on the Northeast Songdo Skyline (`76, 0, -68`)
  final wheelBase = Node(
    name: 'skyline_ferris_wheel',
    localTransform: trs(SongdoPlan.ferrisWheelCenter, rotY: -0.58),
  );
  final steelWhite = WorldShapes.darkSlab(const Color(0xFFF1F5F9), metallic: 0.25, roughness: 0.4);
  final steelDark = WorldShapes.darkSlab(const Color(0xFF334155), metallic: 0.55, roughness: 0.38);

  const hubY = 17.5;
  const wheelR = 14.0;

  for (final sz in [-1.5, 1.5]) {
    for (final side in [-1.0, 1.0]) {
      wheelBase.add(
        WorldShapes.beam(
          name: 'ferris_leg_${sz}_$side',
          start: vm.Vector3(side * 7.2, 0.0, sz * 1.3),
          end: vm.Vector3(0.0, hubY, sz),
          thickness: 0.44,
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

void _buildIncheonMountainRing(Node root) {
  const steps = 120;
  const rings = <(double r, double k)>[
    (162.0, 0.0),
    (176.0, 0.28),
    (194.0, 0.72),
    (212.0, 1.0),
    (234.0, 0.65),
    (256.0, 0.0),
  ];

  double ridgeHeight(double a) {
    // Open coastal gap to the South/West sea (`a` around +pi/2..+pi or cos(a) > 0.35)
    final seaFade = (1.0 - smoothstep(0.15, 0.65, math.cos(a))).clamp(0.15, 1.0);
    final base =
        18.0 +
        11.0 * (0.5 + 0.5 * math.sin(a * 3.0 + 0.4)) +
        9.0 * (0.5 + 0.5 * math.sin(a * 7.0 + 1.9)) +
        5.5 * (0.5 + 0.5 * math.sin(a * 13.0 + 2.8));
    return base * seaFade;
  }

  final pos = <double>[];
  final col = <double>[];
  final idx = <int>[];

  for (var s = 0; s <= steps; s++) {
    final a = s / steps * math.pi * 2.0;
    final peak = ridgeHeight(a);
    for (final (r, k) in rings) {
      final y = k == 0.0 ? -1.5 : peak * k + 1.8 * math.sin(a * 19.0 + r * 0.04);
      pos.addAll([math.sin(a) * r, y, math.cos(a) * r - 18.0]);
      final color = y < 10.0
          ? const Color(0xFF60777B)
          : y < 19.0
          ? const Color(0xFFA7BCCB)
          : const Color(0xFFF0F7FE);
      final lin = linColor(color, 1.0);
      col.addAll([lin.x, lin.y, lin.z, 1.0]);
    }
  }

  final n = rings.length;
  for (var s = 0; s < steps; s++) {
    for (var k = 0; k + 1 < n; k++) {
      final a = s * n + k;
      final b = (s + 1) * n + k;
      idx.addAll([a, a + 1, b + 1, a, b + 1, b]);
    }
  }

  final mountainGeo = MeshGeometry.fromArrays(
    positions: Float32List.fromList(pos),
    colors: Float32List.fromList(col),
    indices: idx,
  );
  final mountainMat = PhysicallyBasedMaterial()
    ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0)
    ..roughnessFactor = 0.96
    ..metallicFactor = 0.0;

  root.add(
    WorldShapes.meshNode(
      name: 'incheon_mountain_ridge',
      geometry: mountainGeo,
      material: mountainMat,
      shadowMode: ShadowCastingMode.off,
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Curated Multi-Species Songdo Trees & Boulevard Street Lamps
// ─────────────────────────────────────────────────────────────────────────────

/// Returns `true` if world `(x, z)` lies within [pad] meters of any road,
/// sidewalk, plaza stone pad, district platform, Songdo landmark, canal, or
/// building footprint.
bool isBlockedForTree(double x, double z, {double pad = 1.45}) =>
    SongdoPlan.isBlockedForTree(x, z, pad: pad);

/// Curated, collision-free tree placements across Central Park, Canal promenade,
/// Gyeongwonjae Hanok gardens, district pockets, ginkgo boulevards, and outskirts.
List<(double x, double z, CityTreeKind kind, double scale)> buildCuratedTreeSpots() {
  final spots = <(double x, double z, CityTreeKind kind, double scale)>[];

  // 1. Central Park 4 manicured corner lawn trees (sakura & ginkgo inside centerParkLot)
  const parkCorners = <(double, double, CityTreeKind, double)>[
    (-8.4, -7.8, CityTreeKind.sakura, 0.62),
    (8.4, -7.8, CityTreeKind.ginkgo, 0.62),
    (-8.4, 7.8, CityTreeKind.ginkgo, 0.62),
    (8.4, 7.8, CityTreeKind.sakura, 0.62),
  ];
  for (final (x, z, kind, sc) in parkCorners) {
    if (!isBlockedForTree(x, z, pad: 0.20)) {
      spots.add((x, z, kind, sc));
    }
  }

  // 2. Songdo Waterfront Park, District Pocket Parks & Outskirts Green Belt
  final candidates = <(double, double, CityTreeKind)>[
    // Waterfront Canal & Hanok courtyard edges (northCenterLot)
    (-8.6, -28.4, CityTreeKind.pine),
    (-2.2, -28.4, CityTreeKind.sakura),
    (2.4, -28.4, CityTreeKind.sakura),
    (8.4, -28.4, CityTreeKind.pine),
    (0.6, -34.2, CityTreeKind.pine),
    // South-Center Block flanking ADK Rooftop Cafe east & west garden edges
    (7.6, 22.8, CityTreeKind.sakura),
    (7.6, 28.2, CityTreeKind.ginkgo),
    (7.6, 34.4, CityTreeKind.zelkova),
    (-8.8, 22.6, CityTreeKind.ginkgo),
    (-8.8, 34.6, CityTreeKind.sakura),
    // West-Center Entry Gate pocket park corners
    (-41.8, -7.2, CityTreeKind.zelkova),
    (-41.8, 7.2, CityTreeKind.ginkgo),
    (-23.2, -7.2, CityTreeKind.sakura),
    (-23.2, 7.2, CityTreeKind.zelkova),
    // North-West Event Highway viaduct park strips
    (-39.5, -23.2, CityTreeKind.ginkgo),
    (-32.5, -23.2, CityTreeKind.zelkova),
    (-24.5, -23.2, CityTreeKind.sakura),
    (-39.5, -35.8, CityTreeKind.pine),
    (-24.5, -35.8, CityTreeKind.ginkgo),
    // South-West Trade-off Seesaw Park corners
    (-41.6, 22.4, CityTreeKind.sakura),
    (-23.4, 22.4, CityTreeKind.ginkgo),
    (-41.6, 36.6, CityTreeKind.zelkova),
    (-23.4, 36.6, CityTreeKind.pine),
    // East-Center Tools Foundry & Outdoor Gym green corners
    (24.5, -7.2, CityTreeKind.ginkgo),
    (41.6, 7.0, CityTreeKind.sakura),
    // Outer North & Outer South parkway medians (strictly clear of buildings & camera corridor)
    (-43.2, -55.0, CityTreeKind.ginkgo),
    (-17.8, -50.2, CityTreeKind.ginkgo),
    (17.8, -50.2, CityTreeKind.ginkgo),
    (43.2, -55.0, CityTreeKind.ginkgo),
    (-41.0, 62.5, CityTreeKind.zelkova),
    (-27.0, 62.5, CityTreeKind.sakura),
    (27.0, 62.5, CityTreeKind.sakura),
    (41.0, 62.5, CityTreeKind.zelkova),
    // South Waterfront Central Park manicured lawn trees & coastal edge trees
    (-9.2, 54.0, CityTreeKind.sakura),
    (-9.2, 63.5, CityTreeKind.ginkgo),
    (-9.2, 73.0, CityTreeKind.zelkova),
    (9.2, 54.0, CityTreeKind.ginkgo),
    (9.2, 63.5, CityTreeKind.sakura),
    (9.2, 73.0, CityTreeKind.zelkova),
    // North & East Foothill Forest Belt hugging the mountain foot (`r = 152..158m`)
    for (var i = 0; i < 24; i++)
      (
        math.cos(-0.2 + i * (math.pi * 1.15 / 24)) * (152.0 + (i % 2) * 4.5),
        -math.sin(-0.2 + i * (math.pi * 1.15 / 24)) * (152.0 + (i % 2) * 4.5) - 18.0,
        CityTreeKind.values[i % CityTreeKind.values.length],
      ),
    // Outer Coastal Green Belt wrapping the cityscape (`r = 122..145m`, clear of roads & infill)
    for (var i = 0; i < 36; i++)
      (
        math.cos(i * (2 * math.pi / 36) + 0.08) * (122.0 + (i % 3) * 6.0),
        math.sin(i * (2 * math.pi / 36) + 0.08) * (122.0 + (i % 3) * 6.0) - 10.0,
        CityTreeKind.values[i % CityTreeKind.values.length],
      ),
  ];

  for (var i = 0; i < candidates.length; i++) {
    final (x, z, kind) = candidates[i];
    if (isBlockedForTree(x, z, pad: 1.45)) continue;
    spots.add((x, z, kind, 0.76 + (i % 4) * 0.08));
  }
  return spots;
}

void _buildTreesAndLamps(Node root, CityAnimationHandles handles) {
  final treeSpots = buildCuratedTreeSpots();
  for (var idx = 0; idx < treeSpots.length; idx++) {
    final (x, z, kind, treeScale) = treeSpots[idx];
    final rotY = (idx * 1.618) % (math.pi * 2);
    final shade = 0.86 + (idx % 4) * 0.05;
    handles.treePlacements.add(
      TreePlacement(
        kind,
        vm.Vector3(x, SongdoPlan.parkLawnY, z),
        rotY: rotY,
        scale: treeScale,
        shade: shade,
      ),
    );
  }

  // Street lamps along Central Park Ring sidewalks (arms facing road centerline) & Outer Ring sidewalks
  for (final (x, z, rotY) in <(double, double, double)>[
    // Inner Ring (`x = ±16, z = ±15`)
    (-7.5, -11.4, 0.0),
    (7.5, -11.4, 0.0),
    (-7.5, 11.4, math.pi),
    (7.5, 11.4, math.pi),
    (-12.2, -6.5, math.pi * 0.5),
    (-12.2, 6.5, math.pi * 0.5),
    (12.2, -6.5, -math.pi * 0.5),
    (12.2, 6.5, -math.pi * 0.5),
    // Outer North & South Boulevards (`z = ±44`)
    (-32.5, -40.2, 0.0),
    (0.0, -40.2, 0.0),
    (32.5, -40.2, 0.0),
    (-32.5, 40.2, math.pi),
    (32.5, 40.2, math.pi),
    // Outer West & East Avenues (`x = -49, +49`)
    (-45.2, -29.5, math.pi * 0.5),
    (-45.2, 1.0, math.pi * 0.5),
    (-45.2, 29.5, math.pi * 0.5),
    (45.2, -29.5, -math.pi * 0.5),
    (45.2, 1.0, -math.pi * 0.5),
    (45.2, 29.5, -math.pi * 0.5),
    // Southern Waterfront Avenues (`z = 54..83`) & Northern Outer Avenues (`z = -64, -84`)
    (-12.4, 54.0, math.pi * 0.5),
    (-12.4, 70.0, math.pi * 0.5),
    (-12.4, 83.0, math.pi * 0.5),
    (12.4, 54.0, -math.pi * 0.5),
    (12.4, 70.0, -math.pi * 0.5),
    (12.4, 83.0, -math.pi * 0.5),
    (-45.4, 58.0, math.pi * 0.5),
    (-45.4, 76.0, math.pi * 0.5),
    (45.4, 58.0, -math.pi * 0.5),
    (45.4, 76.0, -math.pi * 0.5),
    (-52.6, 58.0, -math.pi * 0.5),
    (-52.6, 76.0, -math.pi * 0.5),
    (52.6, 58.0, math.pi * 0.5),
    (52.6, 76.0, math.pi * 0.5),
    (-45.4, -64.0, math.pi * 0.5),
    (-45.4, -84.0, math.pi * 0.5),
    (45.4, -64.0, -math.pi * 0.5),
    (45.4, -84.0, -math.pi * 0.5),
    // Expanded Outer Ring Boulevards (`farNorthZ -81`, `horizonNorthZ -106`, `coastalSouthZ 82.5`, `farWest/farEast ±91.5`, `edgeEast 128`)
    (-32.5, -77.2, 0.0),
    (0.0, -77.2, 0.0),
    (32.5, -77.2, 0.0),
    (-32.5, -102.2, 0.0),
    (0.0, -102.2, 0.0),
    (32.5, -102.2, 0.0),
    (-32.5, 78.7, math.pi),
    (32.5, 78.7, math.pi),
    (-87.7, -29.5, math.pi * 0.5),
    (-87.7, 29.5, math.pi * 0.5),
    (87.7, -29.5, -math.pi * 0.5),
    (87.7, 29.5, -math.pi * 0.5),
    (124.2, -56.0, -math.pi * 0.5),
    (124.2, 0.0, -math.pi * 0.5),
    (124.2, 56.0, -math.pi * 0.5),
  ]) {
    handles.lampPlacements.add(
      PropPlacement(vm.Vector3(x, SongdoPlan.sidewalkY, z), rotY: rotY, scale: 0.90),
    );
  }

  // GPU-instanced warm amber streetlamp glow halos (modulated smoothly at dusk/night).
  if (handles.lampPlacements.isNotEmpty) {
    final haloMat = UnlitMaterial()
      ..alphaMode = AlphaMode.blend
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(1.0, 0.80, 0.42, 0.04);
    handles.streetLampHaloMaterials.add(haloMat);
    final halos = InstancedMesh(
      geometry: SphereGeometry(radius: 1.0, segments: 10, rings: 8),
      material: haloMat,
      cullInstances: false,
      sortTransparentInstances: false,
    );
    for (final lamp in handles.lampPlacements) {
      const armOut = 0.65;
      final hx = lamp.pos.x + math.sin(lamp.rotY) * armOut;
      final hz = lamp.pos.z + math.cos(lamp.rotY) * armOut;
      halos.addInstance(
        trs(
          vm.Vector3(hx, lamp.pos.y + 4.15, hz),
          scale: vm.Vector3.all(0.72),
        ),
      );
    }
    root.add(
      Node(name: 'streetlamp_night_halos')
        ..shadowCastingMode = ShadowCastingMode.off
        ..addComponent(InstancedMeshComponent(halos)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Harbor Sailboats inside Protocol Bridges Basin (`(32.5, 0, 29.5)`)
// ─────────────────────────────────────────────────────────────────────────────

void _buildHarborBoats(Node root) {
  final hullMat = WorldShapes.darkSlab(const Color(0xFFF8FAFC), roughness: 0.45);
  final sailMats = [
    WorldShapes.pbr(DeckPalette.cyan, roughness: 0.6),
    WorldShapes.pbr(DeckPalette.amber, roughness: 0.6),
    WorldShapes.pbr(DeckPalette.emerald, roughness: 0.6),
  ];

  final c = SongdoPlan.protocolBridgesCenter;
  final boats = <(vm.Vector3, double)>[
    (vm.Vector3(c.x - 8.2, -0.02, c.z - 6.0), 0.35),
    (vm.Vector3(c.x + 8.0, -0.02, c.z + 0.5), -0.55),
    (vm.Vector3(c.x + 7.5, -0.02, c.z + 6.4), 0.85),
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

void _buildCartoonSkyClouds(Node root, CityAnimationHandles handles) {
  final cloudsRoot = Node(name: 'cartoon_sky_clouds');
  root.add(cloudsRoot);
  handles.cartoonCloudsRoot = cloudsRoot;

  final topMat = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0);
  final shadowMat = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(0.768, 0.843, 0.961, 1.0);

  const cloudSpots = <(double x, double y, double z, double scale)>[
    (-95.0, 44.0, -98.0, 1.25),
    (-48.0, 48.0, -118.0, 1.45),
    (12.0, 52.0, -126.0, 1.50),
    (68.0, 45.0, -112.0, 1.30),
    (112.0, 43.0, -68.0, 1.20),
    (106.0, 47.0, 28.0, 1.35),
    (-114.0, 46.0, -34.0, 1.35),
    (-108.0, 42.0, 44.0, 1.20),
    (-34.0, 54.0, 114.0, 1.40),
    (46.0, 50.0, 108.0, 1.30),
  ];

  for (var i = 0; i < cloudSpots.length; i++) {
    final (cx, cy, cz, sc) = cloudSpots[i];
    final cluster = Node(name: 'cartoon_cloud_$i')
      ..position = vm.Vector3(cx, cy, cz)
      ..scale = vm.Vector3.all(sc);

    const puffs = <(double ox, double oy, double oz, double r, bool lit)>[
      (0.0, 1.2, 0.0, 4.4, true),
      (-4.2, 0.3, 0.4, 3.2, true),
      (4.4, 0.4, -0.3, 3.4, true),
      (-2.2, -0.8, 0.2, 3.1, false),
      (2.4, -0.8, -0.2, 3.2, false),
    ];
    for (var p = 0; p < puffs.length; p++) {
      final (ox, oy, oz, r, lit) = puffs[p];
      cluster.add(
        WorldShapes.meshNode(
          name: 'cloud_${i}_puff_$p',
          geometry: SphereGeometry(radius: r, segments: 12, rings: 9),
          material: lit ? topMat : shadowMat,
          position: vm.Vector3(ox, oy, oz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    cloudsRoot.add(cluster);
  }
}

void _buildCoastalWindTurbines(Node root, CityAnimationHandles handles) {
  final towerMat = WorldShapes.pbr(
    const Color(0xFFE0F2FE),
    metallic: 0.08,
    roughness: 0.46,
  );
  final hubMat = WorldShapes.pbr(
    const Color(0xFF7DD3FC),
    metallic: 0.14,
    roughness: 0.36,
  );
  final bladeMat = WorldShapes.pbr(
    const Color(0xFFF8FAFC),
    metallic: 0.06,
    roughness: 0.40,
  );

  const spots = <(double x, double z, double height)>[
    (-132.0, -18.0, 26.0),
    (-142.0, -42.0, 30.0),
    (-148.0, -68.0, 28.0),
    (-138.0, -92.0, 25.0),
  ];

  for (var i = 0; i < spots.length; i++) {
    final (x, z, h) = spots[i];
    final base = Node(
      name: 'coastal_wind_turbine_$i',
      localTransform: trs(vm.Vector3(x, -0.1, z), rotY: 1.15),
    );
    base.add(
      WorldShapes.meshNode(
        name: 'turbine_tower_$i',
        geometry: CylinderGeometry(
          bottomRadius: 0.95,
          topRadius: 0.42,
          height: h,
          radialSegments: 12,
        ),
        material: towerMat,
        position: vm.Vector3(0, h * 0.5, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    base.add(
      WorldShapes.meshNode(
        name: 'turbine_nacelle_$i',
        geometry: CuboidGeometry(vm.Vector3(1.1, 1.0, 2.2)),
        material: hubMat,
        position: vm.Vector3(0, h, -0.2),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    final rotor = Node(name: 'turbine_rotor_$i')
      ..position = vm.Vector3(0, h, 0.95);
    for (var b = 0; b < 3; b++) {
      final angle = b * (math.pi * 2.0 / 3.0);
      final arm = Node(
        name: 'turbine_blade_arm_${i}_$b',
        localTransform: trs(vm.Vector3.zero(), rotZ: angle),
      );
      arm.add(
        WorldShapes.meshNode(
          name: 'turbine_blade_${i}_$b',
          geometry: CuboidGeometry(vm.Vector3(0.45, 9.2, 0.14)),
          material: bladeMat,
          position: vm.Vector3(0, 4.6, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      rotor.add(arm);
    }
    base.add(rotor);
    handles.windTurbineRotors.add(rotor);
    root.add(base);
  }
}

void _buildLiveIncheonBillboard(Node root, CityPbrAssets pbr) {
  final frameMat = WorldShapes.darkSlab(const Color(0xFF111827));
  final pillarMat = WorldShapes.pbr(
    const Color(0xFF334155),
    metallic: 0.35,
    roughness: 0.45,
  );
  final board = Node(
    name: 'live_incheon_billboard',
    localTransform: trs(vm.Vector3(0.0, 0.0, -34.2)),
  );
  for (final x in [-4.4, 4.4]) {
    board.add(
      WorldShapes.meshNode(
        name: 'billboard_pillar_$x',
        geometry: CylinderGeometry(
          bottomRadius: 0.24,
          topRadius: 0.20,
          height: 5.8,
          radialSegments: 10,
        ),
        material: pillarMat,
        position: vm.Vector3(x, 2.9, -0.1),
      ),
    );
  }
  board.add(
    WorldShapes.meshNode(
      name: 'live_incheon_billboard_frame',
      geometry: CuboidGeometry(vm.Vector3(11.9, 4.65, 0.24)),
      material: frameMat,
      position: vm.Vector3(0.0, 7.6, -0.12),
    ),
  );
  board.add(
    WorldShapes.meshNode(
      name: 'live_incheon_billboard_face',
      geometry: FlutterPhoneAppDisplay.buildScreenQuad(11.6, 4.4),
      material: pbr.liveIncheonBillboard,
      position: vm.Vector3(0.0, 7.6, 0.02),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(board);
}

void _buildDevFestCartoonBanners(Node root) {
  final poleMat = WorldShapes.darkSlab(const Color(0xFF0F172A));
  final banners = <(vm.Vector3 pos, Color a, Color b)>[
    (vm.Vector3(-10.5, 0.0, -19.0), const Color(0xFF22C55E), const Color(0xFFFFFFFF)),
    (vm.Vector3(10.5, 0.0, -19.0), const Color(0xFF9333EA), const Color(0xFFFFFFFF)),
    (vm.Vector3(-10.5, 0.0, -28.0), const Color(0xFFF97316), const Color(0xFFFFFFFF)),
    (vm.Vector3(10.5, 0.0, -28.0), const Color(0xFF06B6D4), const Color(0xFFFDE047)),
  ];

  for (var i = 0; i < banners.length; i++) {
    final (pos, colA, colB) = banners[i];
    final banner = Node(name: 'devfest_banner_$i')..position = pos;
    banner.add(
      WorldShapes.meshNode(
        name: 'banner_pole_$i',
        geometry: CylinderGeometry(
          bottomRadius: 0.08,
          topRadius: 0.07,
          height: 4.8,
          radialSegments: 8,
        ),
        material: poleMat,
        position: vm.Vector3(-0.42, 2.4, 0),
      ),
    );
    final matA = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(colA.r, colA.g, colA.b, 1.0);
    final matB = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(colB.r, colB.g, colB.b, 1.0);
    for (var seg = 0; seg < 4; seg++) {
      banner.add(
        WorldShapes.meshNode(
          name: 'banner_seg_${i}_$seg',
          geometry: CuboidGeometry(vm.Vector3(0.76, 0.56, 0.05)),
          material: seg.isEven ? matA : matB,
          position: vm.Vector3(0.05, 2.3 + seg * 0.58, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    root.add(banner);
  }

  // Festive colored triangular pennant bunting across the canal promenade.
  final pennantColors = <Color>[
    const Color(0xFFEF4444),
    const Color(0xFFFDE047),
    const Color(0xFF22C55E),
    const Color(0xFF38BDF8),
    const Color(0xFF9333EA),
  ];
  for (var p = 0; p < 11; p++) {
    final u = p / 10.0;
    final x = -9.5 + u * 19.0;
    final sag = math.sin(u * math.pi) * 0.65;
    final col = pennantColors[p % pennantColors.length];
    final pMat = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(col.r, col.g, col.b, 1.0);
    root.add(
      WorldShapes.meshNode(
        name: 'canal_pennant_$p',
        geometry: WedgeGeometry(vm.Vector3(0.48, 0.62, 0.05)),
        material: pMat,
        position: vm.Vector3(x, 4.35 - sag, -19.0),
        rotZ: math.pi,
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Year-End Christmas Trees, Snowmen, Gift Stacks & Twinkling Fairy Lights
// ─────────────────────────────────────────────────────────────────────────────

void _buildChristmasDecorations(Node root, CityAnimationHandles handles) {
  final holidayGroup = Node(name: 'christmas_decorations');
  root.add(holidayGroup);

  final goldTwinkle = WorldShapes.pbr(
    const Color(0xFFFBBF24),
    metallic: 0.35,
    roughness: 0.20,
    emissive: const Color(0xFFF59E0B),
    emissiveStrength: 1.4,
  );
  final redTwinkle = WorldShapes.pbr(
    const Color(0xFFEF4444),
    metallic: 0.25,
    roughness: 0.24,
    emissive: const Color(0xFFDC2626),
    emissiveStrength: 1.4,
  );
  final greenTwinkle = WorldShapes.pbr(
    const Color(0xFF22C55E),
    metallic: 0.25,
    roughness: 0.26,
    emissive: const Color(0xFF16A34A),
    emissiveStrength: 1.35,
  );
  final iceTwinkle = WorldShapes.pbr(
    const Color(0xFF38BDF8),
    metallic: 0.30,
    roughness: 0.20,
    emissive: const Color(0xFF0EA5E9),
    emissiveStrength: 1.4,
  );
  final twinkleMats = <PhysicallyBasedMaterial>[
    goldTwinkle,
    redTwinkle,
    greenTwinkle,
    iceTwinkle,
  ];
  handles.holidayTwinkleMaterials.addAll(twinkleMats);

  // 5 Hero Songdo Christmas Trees using sculpted `custom_christmas_tree.glb`
  for (final (pos, height, yaw) in <(vm.Vector3, double, double)>[
    (vm.Vector3(-9.2, 0.02, -53.8), 10.2, 0.25),
    (vm.Vector3(9.2, 0.02, -53.8), 10.2, -0.35),
    (vm.Vector3(6.8, 0.02, 26.2), 7.6, 0.50),
    (vm.Vector3(-8.4, 0.05, 58.6), 8.4, 0.15),
    (vm.Vector3(8.4, 0.05, 58.6), 8.4, -0.25),
  ]) {
    handles.glbProps.add(
      GlbPropPlacement(
        'assets/models/custom_christmas_tree.glb',
        pos,
        rotY: yaw,
        scale: height,
        castShadow: false,
      ),
    );
  }

  // 5 Sculpted Holiday Snowmen using `custom_snowman.glb`
  for (final (pos, yaw, scale) in <(vm.Vector3, double, double)>[
    (vm.Vector3(-7.1, 0.02, 6.8), 0.45, 1.12),
    (vm.Vector3(6.4, 0.05, 63.5), -0.65, 1.10),
    (vm.Vector3(-8.8, 0.02, -49.8), 0.22, 1.18),
    (vm.Vector3(-6.2, 0.02, -20.2), 0.18, 1.06),
    (vm.Vector3(-37.8, 0.02, 35.8), 0.65, 1.08),
  ]) {
    handles.glbProps.add(
      GlbPropPlacement(
        'assets/models/custom_snowman.glb',
        pos,
        rotY: yaw,
        scale: scale,
        castShadow: false,
      ),
    );
  }

  // 2 Sculpted Holiday Welcome Arches using `custom_holiday_arch.glb`
  for (final (pos, scale) in <(vm.Vector3, double)>[
    (vm.Vector3(0.0, 0.04, 51.4), 1.0),
    (vm.Vector3(0.0, 0.02, -48.8), 1.05),
  ]) {
    handles.glbProps.add(
      GlbPropPlacement(
        'assets/models/custom_holiday_arch.glb',
        pos,
        rotY: 0.0,
        scale: scale,
        castShadow: false,
      ),
    );
  }

  // 16 Twinkling Holiday Bulbs around Central Park Plaza Rim (`r = 8.15m`)
  for (var i = 0; i < 16; i++) {
    final a = i * (math.pi * 2.0 / 16.0);
    holidayGroup.add(
      WorldShapes.meshNode(
        name: 'plaza_fairy_bulb_$i',
        geometry: SphereGeometry(radius: 0.16, segments: 8, rings: 6),
        material: twinkleMats[i % twinkleMats.length],
        position: vm.Vector3(math.cos(a) * 8.15, 0.68, math.sin(a) * 8.15),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // Festive Gift Box Clusters tucked beside Central Park lawn corners
  for (final (idx, gx, gz) in const <(int, double, double)>[
    (0, 7.2, 6.8),
    (1, -7.2, -6.8),
    (2, 7.2, -6.8),
  ]) {
    _addGiftBox(
      holidayGroup,
      name: 'park_gift_${idx}_a',
      position: vm.Vector3(gx, 0.02, gz),
      size: 0.68,
      boxColor: const Color(0xFFDC2626),
      ribbonColor: const Color(0xFFFBBF24),
      yaw: 0.25 + idx * 0.4,
    );
    _addGiftBox(
      holidayGroup,
      name: 'park_gift_${idx}_b',
      position: vm.Vector3(gx + 0.65, 0.02, gz - 0.35),
      size: 0.52,
      boxColor: const Color(0xFF16A34A),
      ribbonColor: const Color(0xFFEF4444),
      yaw: -0.4 + idx * 0.3,
    );
  }

  // Fairy-light Garlands across Songdo Canal Pedestrian Arch Bridge & South Overlook
  const archPts = <(double z, double y)>[
    (-26.8, 0.48),
    (-25.8, 1.62),
    (-24.2, 2.12),
    (-22.6, 1.62),
    (-21.6, 0.48),
  ];
  for (final xSide in [-1.42, 1.42]) {
    for (var i = 0; i < archPts.length; i++) {
      final (az, ay) = archPts[i];
      holidayGroup.add(
        WorldShapes.meshNode(
          name: 'canal_arch_fairy_${xSide}_$i',
          geometry: SphereGeometry(radius: 0.14, segments: 8, rings: 6),
          material: twinkleMats[(i + (xSide > 0 ? 1 : 0)) % 2],
          position: vm.Vector3(xSide, ay, az),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }
    for (var i = 0; i <= 10; i++) {
    final x = -9.0 + i * 1.8;
    holidayGroup.add(
      WorldShapes.meshNode(
        name: 'canal_overlook_fairy_$i',
        geometry: SphereGeometry(radius: 0.13, segments: 8, rings: 6),
        material: twinkleMats[i % twinkleMats.length],
        position: vm.Vector3(x, 0.72, -20.6),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // District-scale Year-End Mini Christmas Trees, Snowmen, Gifts & Fairy Lights
  // placed at scenic corners inside each Dash district (strictly off roads & props).
  for (final (pos, height, yaw) in <(vm.Vector3, double, double)>[
    (vm.Vector3(-42.2, 0.02, -36.6), 4.2, 0.30), // Event Highway
    (vm.Vector3(22.6, 0.02, -37.2), 4.4, -0.25), // Orchestration Junction NW
    (vm.Vector3(42.2, 0.02, -22.0), 4.1, 0.42),  // Orchestration Junction SE
    (vm.Vector3(42.0, 0.02, -7.8), 4.3, -0.18),  // Tools Foundry NE
    (vm.Vector3(22.6, 0.02, 22.0), 4.0, 0.35),   // Protocol Bridges NW
    (vm.Vector3(56.0, 0.02, 22.4), 4.5, 0.15),   // ADK Eval Lab NW
    (vm.Vector3(-42.0, 0.02, -7.8), 4.2, 0.28),  // Entry Gate NW
  ]) {
    handles.glbProps.add(
      GlbPropPlacement(
        'assets/models/custom_christmas_tree.glb',
        pos,
        rotY: yaw,
        scale: height,
        castShadow: false,
      ),
    );
  }
  for (final (pos, yaw, scale) in <(vm.Vector3, double, double)>[
    (vm.Vector3(-40.2, 0.02, -35.8), 0.35, 0.98), // Event Highway
    (vm.Vector3(24.1, 0.02, -36.4), -0.40, 1.02), // Orchestration Junction NW
    (vm.Vector3(40.6, 0.02, -22.2), 0.55, 0.96),  // Orchestration Junction SE
    (vm.Vector3(40.4, 0.02, -6.9), -0.35, 1.00),  // Tools Foundry NE
    (vm.Vector3(24.2, 0.02, 22.6), 0.45, 0.98),   // Protocol Bridges NW
    (vm.Vector3(65.6, 0.02, 23.6), -0.45, 1.05),  // ADK Eval Lab NE
    (vm.Vector3(-22.8, 0.02, -7.5), -0.30, 0.98), // Entry Gate NE
  ]) {
    handles.glbProps.add(
      GlbPropPlacement(
        'assets/models/custom_snowman.glb',
        pos,
        rotY: yaw,
        scale: scale,
        castShadow: false,
      ),
    );
  }
  const districtGiftSpots = <(double x, double z, int cIdx)>[
    (-41.2, -35.4, 0),
    (23.6, -37.2, 1),
    (41.4, -22.9, 2),
    (41.2, -6.4, 0),
    (23.5, 21.4, 1),
    (56.8, 21.5, 2),
    (-41.0, -6.6, 0),
  ];
  for (var idx = 0; idx < districtGiftSpots.length; idx++) {
    final (gx, gz, cIdx) = districtGiftSpots[idx];
    _addGiftBox(
      holidayGroup,
      name: 'district_gift_${idx}_a',
      position: vm.Vector3(gx, 0.02, gz),
      size: 0.54,
      boxColor: cIdx == 0
          ? const Color(0xFFDC2626)
          : (cIdx == 1 ? const Color(0xFF16A34A) : const Color(0xFF2563EB)),
      ribbonColor: const Color(0xFFFBBF24),
      yaw: 0.25 * idx,
    );
  }
  const districtFairyBulbs = <(double x, double y, double z)>[
    // Orchestration Junction perimeter
    (22.2, 0.45, -34.0), (22.2, 0.45, -26.0), (42.8, 0.45, -34.0), (42.8, 0.45, -26.0),
    // Tools Foundry perimeter
    (22.4, 0.45, -7.2), (22.4, 0.45, 7.2), (42.6, 0.45, -4.5), (42.6, 0.45, 6.5),
    // Protocol Bridges harbor rim lights
    (22.2, 0.42, 24.5), (22.2, 0.42, 34.5), (42.8, 0.42, 24.5), (42.8, 0.42, 34.5),
    // ADK Eval Lab board flanking lights
    (56.2, 0.45, 24.5), (56.2, 0.45, 34.5), (65.8, 0.45, 24.5), (65.8, 0.45, 34.5),
  ];
  for (var i = 0; i < districtFairyBulbs.length; i++) {
    final (fx, fy, fz) = districtFairyBulbs[i];
    holidayGroup.add(
      WorldShapes.meshNode(
        name: 'district_fairy_bulb_$i',
        geometry: SphereGeometry(radius: 0.14, segments: 8, rings: 6),
        material: twinkleMats[i % twinkleMats.length],
        position: vm.Vector3(fx, fy, fz),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // GPU-instanced 3D sculpted snowdrift mounds across parks, canal banks, trees & plazas
  final driftMat = WorldShapes.pbr(const Color(0xFFF7FBFF), roughness: 0.58);
  final drifts = InstancedMesh(
    geometry: SphereGeometry(radius: 1.0, segments: 12, rings: 8),
    material: driftMat,
  );
  const snowSpots = <(double x, double z, double rx, double ry, double rz, double y)>[
    // Central Park 4 corners
    (-8.8, -7.6, 1.9, 0.38, 1.4, 0.01),
    (8.8, -7.6, 1.8, 0.36, 1.5, 0.01),
    (-8.8, 7.6, 2.0, 0.40, 1.4, 0.01),
    (8.8, 7.6, 1.8, 0.38, 1.5, 0.01),
    (-7.4, 8.2, 1.4, 0.30, 1.2, 0.01),
    (7.4, 8.2, 1.5, 0.32, 1.2, 0.01),
    (-7.4, -8.2, 1.4, 0.30, 1.2, 0.01),
    (7.4, -8.2, 1.5, 0.32, 1.2, 0.01),
    // Songdo Canal north & south embankments
    (-8.5, -27.4, 1.7, 0.34, 1.2, 0.01),
    (-4.5, -27.4, 1.6, 0.32, 1.1, 0.01),
    (4.5, -27.4, 1.6, 0.32, 1.1, 0.01),
    (8.5, -27.4, 1.7, 0.34, 1.2, 0.01),
    (-8.5, -20.5, 1.5, 0.28, 0.9, 0.01),
    (8.5, -20.5, 1.5, 0.28, 0.9, 0.01),
    // Around hero Christmas trees & snowmen
    (-9.2, -53.8, 2.8, 0.44, 2.8, 0.01),
    (9.2, -53.8, 2.8, 0.44, 2.8, 0.01),
    (-8.8, -49.8, 1.5, 0.32, 1.5, 0.01),
    (6.8, 26.2, 2.2, 0.38, 2.2, 0.01),
    (-8.4, 58.6, 2.3, 0.40, 2.3, 0.04),
    (8.4, 58.6, 2.3, 0.40, 2.3, 0.04),
    (6.4, 63.5, 1.5, 0.32, 1.5, 0.04),
    // South Waterfront Park snowbeds
    (-8.8, 53.0, 1.8, 0.36, 1.6, 0.04),
    (-8.8, 62.0, 1.9, 0.40, 1.8, 0.04),
    (-8.8, 69.0, 1.8, 0.38, 1.6, 0.04),
    (-8.8, 74.0, 1.7, 0.34, 1.5, 0.04),
    (8.8, 53.0, 1.8, 0.36, 1.6, 0.04),
    (8.8, 62.0, 1.9, 0.40, 1.8, 0.04),
    (8.8, 69.0, 1.8, 0.38, 1.6, 0.04),
    (8.8, 74.0, 1.7, 0.34, 1.5, 0.04),
    // POSCO / G-Tower / Convensia northern plaza snowbanks
    (-5.5, -49.5, 2.1, 0.38, 1.5, 0.01),
    (5.5, -49.5, 2.1, 0.38, 1.5, 0.01),
    (-32.5, -49.5, 2.4, 0.42, 1.5, 0.01),
    (32.5, -49.5, 2.4, 0.42, 1.5, 0.01),
    (-24.0, -62.5, 2.0, 0.36, 1.6, 0.01),
    (24.0, -62.5, 2.0, 0.36, 1.6, 0.01),
    // Outer East & West park pockets
    (-41.2, 22.8, 1.8, 0.36, 1.5, 0.01),
    (-23.8, 22.8, 1.8, 0.36, 1.5, 0.01),
    (-41.2, 36.2, 1.8, 0.36, 1.5, 0.01),
    (-23.8, 36.2, 1.8, 0.36, 1.5, 0.01),
    (-41.2, -7.0, 1.8, 0.34, 1.5, 0.01),
    (-41.2, 7.0, 1.8, 0.34, 1.5, 0.01),
    (-39.5, -23.2, 2.1, 0.36, 1.4, 0.01),
    (-24.5, -23.2, 2.1, 0.36, 1.4, 0.01),
    (7.6, 34.4, 1.7, 0.34, 1.4, 0.01),
    // Flutter Plaza extra snowdrifts
    (-9.2, -3.5, 1.5, 0.30, 1.2, 0.01),
    (-9.2, 3.5, 1.5, 0.30, 1.2, 0.01),
    (9.2, -3.5, 1.5, 0.30, 1.2, 0.01),
    (9.2, 3.5, 1.5, 0.30, 1.2, 0.01),
    (-3.8, -8.8, 1.6, 0.28, 1.1, 0.01),
    (3.8, -8.8, 1.6, 0.28, 1.1, 0.01),
    (-3.8, 8.8, 1.6, 0.28, 1.1, 0.01),
    (3.8, 8.8, 1.6, 0.28, 1.1, 0.01),
    // Entry Gate (Before & After) snowdrifts
    (-42.0, -7.8, 1.9, 0.38, 1.6, 0.01),
    (-22.8, -7.5, 1.8, 0.36, 1.5, 0.01),
    (-32.5, -8.4, 1.7, 0.30, 1.2, 0.01),
    (-32.5, 8.4, 1.7, 0.30, 1.2, 0.01),
    (-22.6, 7.5, 1.8, 0.34, 1.4, 0.01),
    (-42.0, 1.0, 1.5, 0.28, 1.2, 0.01),
    (-22.5, 1.0, 1.5, 0.28, 1.2, 0.01),
    // Event Highway snowdrifts
    (-42.2, -36.6, 2.0, 0.38, 1.8, 0.01),
    (-23.0, -36.8, 1.8, 0.36, 1.5, 0.01),
    (-42.2, -22.2, 1.9, 0.36, 1.5, 0.01),
    (-23.0, -22.2, 1.8, 0.34, 1.5, 0.01),
    (-36.0, -37.2, 1.6, 0.30, 1.2, 0.01),
    (-29.0, -37.2, 1.6, 0.30, 1.2, 0.01),
    (-36.0, -21.8, 1.6, 0.30, 1.2, 0.01),
    (-29.0, -21.8, 1.6, 0.30, 1.2, 0.01),
    // Orchestration Junction (Seq / Par / Loop / DAG) snowdrifts
    (22.6, -37.2, 2.1, 0.40, 1.8, 0.01),
    (42.2, -37.0, 1.9, 0.38, 1.6, 0.01),
    (22.8, -22.0, 1.9, 0.36, 1.5, 0.01),
    (42.2, -22.0, 2.1, 0.40, 1.8, 0.01),
    (32.5, -37.6, 1.8, 0.32, 1.3, 0.01),
    (32.5, -21.6, 1.8, 0.32, 1.3, 0.01),
    (22.4, -30.0, 1.5, 0.30, 1.4, 0.01),
    (42.6, -30.0, 1.5, 0.30, 1.4, 0.01),
    (27.5, -37.2, 1.5, 0.28, 1.2, 0.01),
    (37.5, -37.2, 1.5, 0.28, 1.2, 0.01),
    (27.5, -21.8, 1.5, 0.28, 1.2, 0.01),
    (37.5, -21.8, 1.5, 0.28, 1.2, 0.01),
    // Tools Foundry snowdrifts
    (22.6, -8.2, 1.9, 0.36, 1.5, 0.01),
    (42.0, -7.8, 2.1, 0.40, 1.8, 0.01),
    (22.6, 8.2, 1.8, 0.34, 1.5, 0.01),
    (42.2, 8.0, 1.9, 0.36, 1.6, 0.01),
    (32.5, -8.6, 1.7, 0.30, 1.2, 0.01),
    (32.5, 8.6, 1.7, 0.30, 1.2, 0.01),
    (22.4, 0.0, 1.5, 0.28, 1.4, 0.01),
    (42.6, 0.0, 1.5, 0.28, 1.4, 0.01),
    (28.0, -8.4, 1.5, 0.28, 1.1, 0.01),
    (38.0, -8.4, 1.5, 0.28, 1.1, 0.01),
    // Protocol Bridges (MCP & A2A Harbor) snowdrifts
    (22.6, 22.0, 2.0, 0.38, 1.7, 0.01),
    (42.4, 22.0, 1.9, 0.36, 1.6, 0.01),
    (22.6, 37.2, 1.9, 0.36, 1.5, 0.01),
    (42.4, 37.2, 1.9, 0.36, 1.5, 0.01),
    (32.5, 21.4, 1.6, 0.28, 1.1, 0.01),
    (32.5, 37.8, 1.6, 0.28, 1.1, 0.01),
    (22.2, 29.5, 1.4, 0.28, 1.4, 0.01),
    (42.8, 29.5, 1.4, 0.28, 1.4, 0.01),
    // ADK Eval Lab snowdrifts
    (56.0, 22.4, 1.9, 0.38, 1.6, 0.01),
    (65.6, 23.6, 1.8, 0.36, 1.5, 0.01),
    (56.0, 36.8, 1.8, 0.36, 1.5, 0.01),
    (65.8, 36.8, 1.8, 0.36, 1.5, 0.01),
    (61.0, 21.8, 1.6, 0.28, 1.2, 0.01),
    (61.0, 37.2, 1.6, 0.28, 1.2, 0.01),
    // Launch Station snowdrifts
    (56.4, 51.4, 1.7, 0.34, 1.4, 0.01),
    (66.4, 51.4, 1.7, 0.34, 1.4, 0.01),
    (56.4, 63.6, 1.7, 0.34, 1.4, 0.01),
    (66.4, 63.6, 1.7, 0.34, 1.4, 0.01),
  ];
  for (var i = 0; i < snowSpots.length; i++) {
    final (sx, sz, rx, ry, rz, sy) = snowSpots[i];
    drifts.addInstance(
      trs(
        vm.Vector3(sx, sy, sz),
        rotY: i * 0.45,
        scale: vm.Vector3(rx, ry, rz),
      ),
    );
  }
  holidayGroup.add(
    Node(name: 'snow_drifts')
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(drifts)),
  );
}

void _addGiftBox(
  Node root, {
  required String name,
  required vm.Vector3 position,
  required double size,
  required Color boxColor,
  required Color ribbonColor,
  double yaw = 0.0,
}) {
  final boxNode = Node(
    name: name,
    localTransform: trs(position, rotY: yaw),
  );
  final boxMat = WorldShapes.pbr(boxColor, roughness: 0.42);
  final ribMat = WorldShapes.pbr(ribbonColor, metallic: 0.25, roughness: 0.28);
  final h = size * 0.82;
  boxNode.add(
    WorldShapes.meshNode(
      name: '${name}_body',
      geometry: CuboidGeometry(vm.Vector3(size, h, size)),
      material: boxMat,
      position: vm.Vector3(0, h * 0.5, 0),
    ),
  );
  boxNode.add(
    WorldShapes.meshNode(
      name: '${name}_rib_x',
      geometry: CuboidGeometry(vm.Vector3(size + 0.03, h + 0.03, size * 0.20)),
      material: ribMat,
      position: vm.Vector3(0, h * 0.5, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  boxNode.add(
    WorldShapes.meshNode(
      name: '${name}_rib_z',
      geometry: CuboidGeometry(vm.Vector3(size * 0.20, h + 0.03, size + 0.03)),
      material: ribMat,
      position: vm.Vector3(0, h * 0.5, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(boxNode);
}
