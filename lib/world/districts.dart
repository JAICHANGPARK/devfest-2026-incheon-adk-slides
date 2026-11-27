import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'dash_mascot.dart';
import 'math_helpers.dart';
import 'shapes.dart';

/// Identifiers for the 7 architectural districts in ADK Runtime City.
enum DistrictId {
  overview,
  entryGate,
  eventHighway,
  orchestration,
  toolsFoundry,
  protocolBridges,
  flutterPlaza,
  tradeOffSeesaw,
}

/// Holds animated handles into the 3D scene graph so [World3D] can animate
/// packets, orbits, DAG beacons, the seesaw, and every named ADK agent Dash.
class CityAnimationHandles {
  final List<Node> eventPackets = <Node>[];
  final List<Node> orbitDevices = <Node>[];
  final List<Node> dagNodes = <Node>[];
  final List<Node> a2aPackets = <Node>[];
  Node? plazaCore;
  Node? loopBeacon;
  Node? functionGear;
  Node? mcpBeacon;
  Node? seesawBeam;
  DashInstance? guideDash;
  DashInstance? plazaDash;
  final List<DashInstance> seesawDashes = <DashInstance>[];
  final Map<String, DashInstance> agentDashes = <String, DashInstance>{};
  final List<Node> finaleOrbs = <Node>[];
  final List<Node> pulseRings = <Node>[];
}

/// Constructs the entire 3D "ADK Runtime City" architecture on [scene].
CityAnimationHandles buildAdkRuntimeCity(Scene scene) {
  final handles = CityAnimationHandles();

  _buildGroundAndAvenues(scene);
  _buildFlutterPlaza(scene, handles);
  _buildEntryGate(scene, handles);
  _buildEventHighway(scene, handles);
  _buildOrchestrationJunction(scene, handles);
  _buildToolsFoundry(scene, handles);
  _buildProtocolBridges(scene, handles);
  _buildTradeOffSeesaw(scene, handles);

  // Flying Guide Dash hovering across ADK Runtime City districts.
  final guide = DashMascot.create(
    name: 'guide_dash',
    position: dashPerchFor(DistrictId.overview),
    rotY: 0.2,
    scale: 1.45,
    withHalo: false,
  );
  scene.add(guide.root);
  handles.guideDash = guide;

  return handles;
}

void _buildGroundAndAvenues(Scene scene) {
  scene.add(
    WorldShapes.meshNode(
      name: 'ground_plane',
      geometry: PlaneGeometry(width: 190, depth: 190, segmentsX: 1, segmentsZ: 1),
      material: WorldShapes.darkSlab(
        const Color(0xFF0B1222),
        metallic: 0.35,
        roughness: 0.65,
      ),
      position: vm.Vector3(0, 0, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  final gridMat = WorldShapes.pbr(
    const Color(0xFF1A2842),
    metallic: 0.2,
    roughness: 0.5,
    emissive: const Color(0xFF1E3A5F),
    emissiveStrength: 0.35,
  );
  const extent = 120.0;
  for (var i = -5; i <= 5; i++) {
    final coord = i * 12.0;
    scene.add(
      WorldShapes.meshNode(
        name: 'grid_x_$i',
        geometry: CuboidGeometry(vm.Vector3(extent, 0.02, 0.08)),
        material: gridMat,
        position: vm.Vector3(0, 0.015, coord),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    scene.add(
      WorldShapes.meshNode(
        name: 'grid_z_$i',
        geometry: CuboidGeometry(vm.Vector3(0.08, 0.02, extent)),
        material: gridMat,
        position: vm.Vector3(coord, 0.015, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  final conduitMat = WorldShapes.glow(DeckPalette.cyan, strength: 1.5);
  final districtCenters = <vm.Vector3>[
    vm.Vector3(-24, 0.06, 14),
    vm.Vector3(-16, 0.06, -18),
    vm.Vector3(12, 0.06, -24),
    vm.Vector3(28, 0.06, -4),
    vm.Vector3(22, 0.06, 22),
    vm.Vector3(-18, 0.06, 28),
  ];
  for (var i = 0; i < districtCenters.length; i++) {
    scene.add(
      WorldShapes.beam(
        name: 'avenue_$i',
        start: vm.Vector3(0, 0.06, 0),
        end: districtCenters[i],
        thickness: 0.16,
        material: conduitMat,
      ),
    );
  }
}

void _buildFlutterPlaza(Scene scene, CityAnimationHandles handles) {
  final root = Node(name: 'district_plaza')..position = vm.Vector3(0, 0, 0);
  scene.add(root);

  root.add(
    WorldShapes.meshNode(
      name: 'plaza_base_outer',
      geometry: CylinderGeometry(
        bottomRadius: 8.6,
        topRadius: 8.2,
        height: 0.4,
        radialSegments: 40,
      ),
      material: WorldShapes.darkSlab(const Color(0xFF132038)),
      position: vm.Vector3(0, 0.2, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'plaza_ring_glow',
      geometry: TorusGeometry(radius: 8.1, tubeRadius: 0.12, radialSegments: 48),
      material: WorldShapes.glow(DeckPalette.cyan, strength: 2.4),
      position: vm.Vector3(0, 0.42, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  root.add(
    WorldShapes.meshNode(
      name: 'plaza_pedestal',
      geometry: CylinderGeometry(
        bottomRadius: 2.3,
        topRadius: 1.8,
        height: 1.4,
        radialSegments: 8,
      ),
      material: WorldShapes.pbr(
        const Color(0xFF1B2E4E),
        metallic: 0.6,
        roughness: 0.3,
      ),
      position: vm.Vector3(0, 1.1, 0),
    ),
  );

  final coreNode = WorldShapes.meshNode(
    name: 'plaza_core_crystal',
    geometry: IcosphereGeometry(radius: 1.35, subdivisions: 1),
    material: WorldShapes.glow(DeckPalette.cyan, strength: 2.6),
    position: vm.Vector3(0, 3.6, 0),
  );
  root.add(coreNode);
  handles.plazaCore = coreNode;

  final halo = WorldShapes.meshNode(
    name: 'plaza_halo',
    geometry: TorusGeometry(radius: 2.6, tubeRadius: 0.08, radialSegments: 40),
    material: WorldShapes.glow(DeckPalette.indigo, strength: 2.0),
    position: vm.Vector3(0, 3.6, 0),
    shadowMode: ShadowCastingMode.off,
  );
  root.add(halo);
  handles.pulseRings.add(halo);

  final deviceConfigs = <(String, vm.Vector3, Color)>[
    ('device_mobile', vm.Vector3(1.1, 2.1, 0.24), DeckPalette.cyan),
    ('device_desktop', vm.Vector3(2.8, 1.75, 0.22), DeckPalette.emerald),
    ('device_web_wasm', vm.Vector3(2.1, 2.1, 0.22), DeckPalette.indigo),
  ];
  for (var i = 0; i < deviceConfigs.length; i++) {
    final (name, dims, color) = deviceConfigs[i];
    final angle = i * (2 * math.pi / 3);
    final pivot = Node(name: name)
      ..position = vm.Vector3(math.cos(angle) * 5.2, 2.8, math.sin(angle) * 5.2);
    pivot.add(
      WorldShapes.meshNode(
        name: '${name}_frame',
        geometry: CuboidGeometry(dims),
        material: WorldShapes.darkSlab(const Color(0xFF1E293B), metallic: 0.7),
      ),
    );
    pivot.add(
      WorldShapes.meshNode(
        name: '${name}_screen',
        geometry: CuboidGeometry(
          vm.Vector3(dims.x * 0.84, dims.y * 0.8, dims.z + 0.04),
        ),
        material: WorldShapes.glow(color, strength: 1.6),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(pivot);
    handles.orbitDevices.add(pivot);
  }

  final packages = <(String, double, Color)>[
    ('pkg_adk', 4.6, DeckPalette.amber),
    ('pkg_adk_dart', 5.8, DeckPalette.cyan),
    ('pkg_flutter_adk', 5.2, DeckPalette.emerald),
    ('pkg_adk_mcp', 4.2, DeckPalette.magenta),
    ('pkg_adk_litertlm', 3.6, DeckPalette.indigo),
  ];
  for (var i = 0; i < packages.length; i++) {
    final (name, h, color) = packages[i];
    final angle = -math.pi * 0.78 + i * (math.pi * 0.14);
    final px = math.cos(angle) * 7.2;
    final pz = math.sin(angle) * 7.2;
    root.add(
      WorldShapes.meshNode(
        name: name,
        geometry: CuboidGeometry(vm.Vector3(1.25, h, 1.25)),
        material: WorldShapes.pbr(
          const Color(0xFF1A2942),
          metallic: 0.5,
          roughness: 0.35,
        ),
        position: vm.Vector3(px, h * 0.5 + 0.4, pz),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: '${name}_cap',
        geometry: CuboidGeometry(vm.Vector3(1.32, 0.22, 1.32)),
        material: WorldShapes.glow(color, strength: 2.2),
        position: vm.Vector3(px, h + 0.52, pz),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // Friendly Plaza Dash welcoming the audience in front of the core pedestal.
  final plazaDash = DashMascot.create(
    name: 'plaza_dash',
    position: vm.Vector3(0, 0.40, 3.8),
    rotY: -0.25,
    scale: 1.35,
  );
  root.add(plazaDash.root);
  handles.plazaDash = plazaDash;

  root.add(
    Node(name: 'plaza_light')
      ..position = vm.Vector3(0, 7, 0)
      ..addComponent(
        PointLightComponent(
          PointLight(
            color: linRgb(DeckPalette.cyan),
            intensity: 28,
            range: 36,
          ),
        ),
      ),
  );
}

void _buildEntryGate(Scene scene, CityAnimationHandles handles) {
  final root = Node(name: 'district_entry')
    ..position = vm.Vector3(-24, 0, 14);
  scene.add(root);

  root.add(
    WorldShapes.meshNode(
      name: 'entry_pad',
      geometry: CuboidGeometry(vm.Vector3(13.5, 0.36, 9.5)),
      material: WorldShapes.darkSlab(const Color(0xFF111C30)),
      position: vm.Vector3(0, 0.18, 0),
    ),
  );

  // LEFT ("Before"): Disconnected legacy server racks + proxy hops.
  final legacyColors = [
    const Color(0xFF475569),
    DeckPalette.coral,
    DeckPalette.amber,
    DeckPalette.coral,
  ];
  for (var i = 0; i < 4; i++) {
    final y = 1.1 + i * 1.45;
    final offset = (i.isEven ? -0.35 : 0.35);
    root.add(
      WorldShapes.meshNode(
        name: 'legacy_block_$i',
        geometry: CuboidGeometry(vm.Vector3(2.8, 0.72, 2.2)),
        material: WorldShapes.pbr(
          const Color(0xFF272235),
          emissive: legacyColors[i],
          emissiveStrength: 0.75,
        ),
        position: vm.Vector3(-3.3 + offset, y, 0),
        rotY: (i - 1.5) * 0.12,
      ),
    );
  }

  // RIGHT ("Now"): Unified Dart In-Process Monolith + Studio Arch + working Dash.
  root.add(
    WorldShapes.meshNode(
      name: 'dart_monolith',
      geometry: CuboidGeometry(vm.Vector3(3.0, 6.2, 2.6)),
      material: WorldShapes.pbr(
        const Color(0xFF0F2942),
        metallic: 0.65,
        roughness: 0.25,
      ),
      position: vm.Vector3(3.2, 3.46, 0),
    ),
  );
  for (var i = 0; i < 3; i++) {
    root.add(
      WorldShapes.meshNode(
        name: 'dart_ring_$i',
        geometry: CuboidGeometry(vm.Vector3(3.25, 0.16, 2.85)),
        material: WorldShapes.glow(DeckPalette.cyan, strength: 2.4),
        position: vm.Vector3(3.2, 1.6 + i * 1.9, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  final entryDash = DashMascot.create(
    name: 'entry_dash',
    position: vm.Vector3(3.2, 0.36, 2.5),
    rotY: 0.2,
    scale: 1.25,
    haloColor: DeckPalette.cyan,
  );
  root.add(entryDash.root);
  handles.agentDashes['entry_dash'] = entryDash;
}

void _buildEventHighway(Scene scene, CityAnimationHandles handles) {
  final root = Node(name: 'district_event_highway')
    ..position = vm.Vector3(-16, 0, -18);
  scene.add(root);

  // Elevated viaduct deck.
  root.add(
    WorldShapes.meshNode(
      name: 'highway_deck',
      geometry: CuboidGeometry(vm.Vector3(19, 0.5, 5.6)),
      material: WorldShapes.darkSlab(const Color(0xFF14213A), metallic: 0.5),
      position: vm.Vector3(0, 2.4, 0),
    ),
  );

  for (final px in [-7.2, 0.0, 7.2]) {
    root.add(
      WorldShapes.meshNode(
        name: 'highway_pylon_$px',
        geometry: CylinderGeometry(
          bottomRadius: 0.55,
          topRadius: 0.4,
          height: 2.2,
          radialSegments: 16,
        ),
        material: WorldShapes.darkSlab(const Color(0xFF1B2B47)),
        position: vm.Vector3(px, 1.1, 0),
      ),
    );
  }

  // Starting Control Console + stream_dash dispatching Event packets.
  root.add(
    WorldShapes.meshNode(
      name: 'stream_console',
      geometry: CuboidGeometry(vm.Vector3(1.8, 1.1, 2.6)),
      material: WorldShapes.pbr(
        const Color(0xFF1B2F4D),
        emissive: DeckPalette.cyan,
        emissiveStrength: 0.6,
      ),
      position: vm.Vector3(-8.2, 3.2, 0),
    ),
  );
  final streamDash = DashMascot.create(
    name: 'stream_dash',
    position: vm.Vector3(-8.2, 3.75, 0),
    rotY: math.pi / 2,
    scale: 1.25,
    haloColor: DeckPalette.cyan,
  );
  root.add(streamDash.root);
  handles.agentDashes['stream_dash'] = streamDash;

  // Receiving 3D Flutter UI Monitor Frame at the +X end of the highway.
  root.add(
    WorldShapes.meshNode(
      name: 'flutter_monitor_frame',
      geometry: CuboidGeometry(vm.Vector3(0.45, 3.2, 4.4)),
      material: WorldShapes.darkSlab(const Color(0xFF1E293B), metallic: 0.7),
      position: vm.Vector3(8.5, 4.3, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'flutter_monitor_screen',
      geometry: CuboidGeometry(vm.Vector3(0.52, 2.6, 3.8)),
      material: WorldShapes.glow(DeckPalette.emerald, strength: 1.7),
      position: vm.Vector3(8.46, 4.3, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  final laneColors = [
    DeckPalette.cyan,
    DeckPalette.amber,
    DeckPalette.emerald,
  ];
  for (var i = 0; i < 3; i++) {
    final z = (i - 1) * 1.35;
    root.add(
      WorldShapes.meshNode(
        name: 'highway_rail_$i',
        geometry: CuboidGeometry(vm.Vector3(15.2, 0.1, 0.16)),
        material: WorldShapes.glow(laneColors[i], strength: 1.8),
        position: vm.Vector3(0.2, 2.72, z),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  final packetColors = [
    DeckPalette.cyan,
    DeckPalette.amber,
    DeckPalette.magenta,
    DeckPalette.emerald,
    DeckPalette.cyan,
    DeckPalette.indigo,
  ];
  for (var i = 0; i < packetColors.length; i++) {
    final z = ((i % 3) - 1) * 1.35;
    final packet = WorldShapes.meshNode(
      name: 'event_packet_$i',
      geometry: SphereGeometry(radius: 0.42, segments: 20, rings: 12),
      material: WorldShapes.glow(packetColors[i], strength: 3.0),
      position: vm.Vector3(-7.0 + i * 2.4, 3.25, z),
    );
    root.add(packet);
    handles.eventPackets.add(packet);
  }
}

void _buildOrchestrationJunction(Scene scene, CityAnimationHandles handles) {
  final root = Node(name: 'district_orchestration')
    ..position = vm.Vector3(12, 0, -24);
  scene.add(root);

  root.add(
    WorldShapes.meshNode(
      name: 'orch_pad',
      geometry: CuboidGeometry(vm.Vector3(22, 0.4, 16)),
      material: WorldShapes.darkSlab(const Color(0xFF111B30)),
      position: vm.Vector3(0, 0.2, 0),
    ),
  );

  // ── 1. SequentialAgent Relay Stage (back-left): 3 arched gates + 3 Dashes ──
  const seqIds = ['scout_dash', 'writer_dash', 'reviewer_dash'];
  const seqColors = [DeckPalette.cyan, DeckPalette.indigo, DeckPalette.emerald];
  for (var i = 0; i < 3; i++) {
    final x = -8.0 + i * 2.8;
    const z = -4.6;
    // Stage pedestal.
    root.add(
      WorldShapes.meshNode(
        name: 'seq_pedestal_$i',
        geometry: CuboidGeometry(vm.Vector3(1.5, 0.9 + i * 0.25, 1.5)),
        material: WorldShapes.pbr(
          const Color(0xFF193052),
          emissive: seqColors[i],
          emissiveStrength: 0.65,
        ),
        position: vm.Vector3(x, (0.9 + i * 0.25) * 0.5 + 0.4, z),
      ),
    );
    // Relay gate arch behind pedestal.
    root.add(
      WorldShapes.meshNode(
        name: 'seq_arch_$i',
        geometry: CuboidGeometry(vm.Vector3(0.2, 2.4, 1.8)),
        material: WorldShapes.glow(seqColors[i], strength: 1.5),
        position: vm.Vector3(x + 1.1, 1.6, z),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    final dash = DashMascot.create(
      name: seqIds[i],
      position: vm.Vector3(x, 1.3 + i * 0.25, z),
      rotY: 0.25,
      scale: 1.15,
      bodyColor: seqColors[i],
      haloColor: seqColors[i],
    );
    root.add(dash.root);
    handles.agentDashes[seqIds[i]] = dash;
  }
  root.add(
    WorldShapes.beam(
      name: 'seq_beam',
      start: vm.Vector3(-8.0, 0.9, -4.6),
      end: vm.Vector3(-2.4, 1.4, -4.6),
      thickness: 0.16,
      material: WorldShapes.glow(DeckPalette.cyan, strength: 2.2),
    ),
  );

  // ── 2. ParallelAgent Scout Launchpad (back-right): 1 -> 3 -> 1 + 3 Dashes ──
  final parPositions = <vm.Vector3>[
    vm.Vector3(1.6, 1.1, -4.6),
    vm.Vector3(4.8, 1.1, -6.5),
    vm.Vector3(4.8, 1.1, -4.6),
    vm.Vector3(4.8, 1.1, -2.7),
    vm.Vector3(8.0, 1.1, -4.6),
  ];
  for (var i = 0; i < parPositions.length; i++) {
    root.add(
      WorldShapes.meshNode(
        name: 'par_node_$i',
        geometry: CylinderGeometry(
          bottomRadius: 0.72,
          topRadius: 0.65,
          height: 1.4,
          radialSegments: 16,
        ),
        material: WorldShapes.pbr(
          const Color(0xFF1B3344),
          emissive: DeckPalette.emerald,
          emissiveStrength: 0.8,
        ),
        position: parPositions[i],
      ),
    );
  }
  const parDashIds = ['web_dash', 'repo_dash', 'docs_dash'];
  const parDashColors = [DeckPalette.cyan, DeckPalette.emerald, DeckPalette.amber];
  for (var branch = 0; branch < 3; branch++) {
    final p = parPositions[branch + 1];
    root.add(
      WorldShapes.beam(
        name: 'par_in_$branch',
        start: parPositions[0],
        end: p,
        thickness: 0.12,
        material: WorldShapes.glow(DeckPalette.emerald, strength: 2.0),
      ),
    );
    root.add(
      WorldShapes.beam(
        name: 'par_out_$branch',
        start: p,
        end: parPositions[4],
        thickness: 0.12,
        material: WorldShapes.glow(DeckPalette.emerald, strength: 2.0),
      ),
    );
    final dash = DashMascot.create(
      name: parDashIds[branch],
      position: vm.Vector3(p.x, p.y + 0.7, p.z),
      rotY: -0.3,
      scale: 1.1,
      bodyColor: parDashColors[branch],
      haloColor: parDashColors[branch],
    );
    root.add(dash.root);
    handles.agentDashes[parDashIds[branch]] = dash;
  }

  // ── 3. LoopAgent Quality Arena (front-left): Ring + 2 facing Dashes ───────
  root.add(
    WorldShapes.meshNode(
      name: 'loop_torus',
      geometry: TorusGeometry(radius: 2.5, tubeRadius: 0.24, radialSegments: 36),
      material: WorldShapes.glow(DeckPalette.magenta, strength: 1.9),
      position: vm.Vector3(-5.2, 1.3, 3.2),
    ),
  );
  final loopBeacon = WorldShapes.meshNode(
    name: 'loop_beacon',
    geometry: SphereGeometry(radius: 0.42),
    material: WorldShapes.glow(DeckPalette.amber, strength: 3.0),
    position: vm.Vector3(-5.2 + 2.5, 1.4, 3.2),
  );
  root.add(loopBeacon);
  handles.loopBeacon = loopBeacon;

  final drafterDash = DashMascot.create(
    name: 'drafter_dash',
    position: vm.Vector3(-6.7, 0.4, 3.2),
    rotY: math.pi / 2,
    scale: 1.25,
    haloColor: DeckPalette.cyan,
  );
  final criticDash = DashMascot.create(
    name: 'critic_dash',
    position: vm.Vector3(-3.7, 0.4, 3.2),
    rotY: -math.pi / 2,
    scale: 1.25,
    bodyColor: DeckPalette.magenta,
    wingColor: const Color(0xFFBE185D),
    haloColor: DeckPalette.magenta,
  );
  root
    ..add(drafterDash.root)
    ..add(criticDash.root);
  handles.agentDashes['drafter_dash'] = drafterDash;
  handles.agentDashes['critic_dash'] = criticDash;

  // ── 4. ADK 2.0 Workflow DAG Control Tower (front-right): 4 DAG Dashes ─────
  final dagCoords = <vm.Vector3>[
    vm.Vector3(2.4, 1.4, 1.6), // security_dash
    vm.Vector3(2.4, 1.4, 4.8), // perf_dash
    vm.Vector3(5.6, 2.5, 3.2), // join_dash
    vm.Vector3(8.5, 3.6, 3.2), // approval_dash
  ];
  const dagIds = ['security_dash', 'perf_dash', 'join_dash', 'approval_dash'];
  const dagColors = [
    DeckPalette.indigo,
    DeckPalette.amber,
    DeckPalette.emerald,
    DeckPalette.magenta,
  ];
  for (var i = 0; i < dagCoords.length; i++) {
    final c = dagCoords[i];
    // Elevated cylindrical platform for each DAG Dash node.
    final nodePlatform = WorldShapes.meshNode(
      name: 'dag_node_$i',
      geometry: CylinderGeometry(
        bottomRadius: 0.95,
        topRadius: 0.85,
        height: 0.5,
        radialSegments: 20,
      ),
      material: WorldShapes.glow(dagColors[i], strength: 2.0),
      position: c,
    );
    root.add(nodePlatform);
    handles.dagNodes.add(nodePlatform);

    final dash = DashMascot.create(
      name: dagIds[i],
      position: vm.Vector3(c.x, c.y + 0.25, c.z),
      rotY: -0.45,
      scale: 1.12,
      bodyColor: dagColors[i],
      haloColor: dagColors[i],
    );
    root.add(dash.root);
    handles.agentDashes[dagIds[i]] = dash;
  }
  final dagEdges = [(0, 2), (1, 2), (2, 3)];
  for (final (a, b) in dagEdges) {
    root.add(
      WorldShapes.beam(
        name: 'dag_edge_${a}_$b',
        start: dagCoords[a],
        end: dagCoords[b],
        thickness: 0.14,
        material: WorldShapes.glow(DeckPalette.indigo, strength: 1.8),
      ),
    );
  }
  // HITL Checkpoint Arch over approval_dash.
  root.add(
    WorldShapes.meshNode(
      name: 'hitl_gate_arch',
      geometry: TorusGeometry(radius: 1.35, tubeRadius: 0.1, radialSegments: 28),
      material: WorldShapes.glow(DeckPalette.magenta, strength: 2.4),
      position: vm.Vector3(8.5, 4.9, 3.2),
      rotX: math.pi / 2,
      shadowMode: ShadowCastingMode.off,
    ),
  );

  root.add(
    Node(name: 'orch_light')
      ..position = vm.Vector3(0, 7, 0)
      ..addComponent(
        PointLightComponent(
          PointLight(
            color: linRgb(DeckPalette.indigo),
            intensity: 26,
            range: 34,
          ),
        ),
      ),
  );
}

void _buildToolsFoundry(Scene scene, CityAnimationHandles handles) {
  final root = Node(name: 'district_tools')
    ..position = vm.Vector3(28, 0, -4);
  scene.add(root);

  root.add(
    WorldShapes.meshNode(
      name: 'tools_pad',
      geometry: CuboidGeometry(vm.Vector3(12.5, 0.36, 12.5)),
      material: WorldShapes.darkSlab(const Color(0xFF121C30)),
      position: vm.Vector3(0, 0.18, 0),
    ),
  );

  // Rotating FunctionTool precision core.
  final gear = Node(name: 'function_tool_core')
    ..position = vm.Vector3(-2.6, 2.7, -2.0);
  gear.add(
    WorldShapes.meshNode(
      name: 'gear_box',
      geometry: CuboidGeometry(vm.Vector3(2.2, 2.2, 2.2)),
      material: WorldShapes.pbr(
        const Color(0xFF1D3557),
        metallic: 0.75,
        roughness: 0.25,
        emissive: DeckPalette.amber,
        emissiveStrength: 0.65,
      ),
    ),
  );
  gear.add(
    WorldShapes.meshNode(
      name: 'gear_ring',
      geometry: TorusGeometry(radius: 1.9, tubeRadius: 0.14, radialSegments: 32),
      material: WorldShapes.glow(DeckPalette.amber, strength: 2.2),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(gear);
  handles.functionGear = gear;

  // Stacked OpenAPI $ref schema slabs.
  for (var i = 0; i < 4; i++) {
    root.add(
      WorldShapes.meshNode(
        name: 'openapi_slab_$i',
        geometry: CuboidGeometry(vm.Vector3(3.4 - i * 0.35, 0.55, 2.4 - i * 0.2)),
        material: WorldShapes.pbr(
          const Color(0xFF1A2D46),
          emissive: DeckPalette.cyan,
          emissiveStrength: 0.4 + i * 0.25,
        ),
        position: vm.Vector3(2.8, 0.8 + i * 0.95, -1.6),
      ),
    );
  }

  // SkillToolset crystal cluster.
  for (var i = 0; i < 3; i++) {
    root.add(
      WorldShapes.meshNode(
        name: 'skill_pillar_$i',
        geometry: CylinderGeometry(
          bottomRadius: 0.5,
          topRadius: 0.15,
          height: 2.5 + i * 0.7,
          radialSegments: 6,
        ),
        material: WorldShapes.glow(DeckPalette.emerald, strength: 1.8),
        position: vm.Vector3(-1.2 + i * 1.6, 1.4 + i * 0.3, 3.2),
      ),
    );
  }

  // Maker's workbench + tool_dash inspecting the tools.
  root.add(
    WorldShapes.meshNode(
      name: 'tools_workbench',
      geometry: CuboidGeometry(vm.Vector3(2.8, 0.65, 1.4)),
      material: WorldShapes.pbr(
        const Color(0xFF28374E),
        emissive: DeckPalette.amber,
        emissiveStrength: 0.25,
      ),
      position: vm.Vector3(-2.4, 0.68, 1.5),
    ),
  );
  final toolDash = DashMascot.create(
    name: 'tool_dash',
    position: vm.Vector3(-4.2, 0.36, 2.6),
    rotY: -0.75,
    scale: 1.35,
    bodyColor: DeckPalette.amber,
    wingColor: const Color(0xFFD97706),
    haloColor: DeckPalette.amber,
  );
  root.add(toolDash.root);
  handles.agentDashes['tool_dash'] = toolDash;
}

void _buildProtocolBridges(Scene scene, CityAnimationHandles handles) {
  final root = Node(name: 'district_bridges')
    ..position = vm.Vector3(22, 0, 22);
  scene.add(root);

  // Dark harbor water slab underneath the Incheon-bridge-inspired protocol spans.
  root.add(
    WorldShapes.meshNode(
      name: 'harbor_water',
      geometry: PlaneGeometry(width: 24, depth: 24),
      material: WorldShapes.pbr(
        const Color(0xFF061124),
        metallic: 0.75,
        roughness: 0.2,
      ),
      position: vm.Vector3(0.5, 0.04, 1.5),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Main pier + coordinator_dash.
  final hubPos = vm.Vector3(-3.5, 0.25, -3.5);
  root.add(
    WorldShapes.meshNode(
      name: 'bridges_hub',
      geometry: CylinderGeometry(bottomRadius: 4.5, topRadius: 4.2, height: 0.5),
      material: WorldShapes.darkSlab(const Color(0xFF13223A)),
      position: hubPos,
    ),
  );
  // Cable-stayed bridge pylon tower (Incheon Bridge homage).
  root.add(
    WorldShapes.meshNode(
      name: 'bridge_pylon',
      geometry: CuboidGeometry(vm.Vector3(0.6, 7.2, 0.6)),
      material: WorldShapes.pbr(
        const Color(0xFF283A5A),
        metallic: 0.65,
        roughness: 0.3,
      ),
      position: vm.Vector3(-0.5, 3.6, -1.5),
    ),
  );
  final coordinatorDash = DashMascot.create(
    name: 'coordinator_dash',
    position: vm.Vector3(-3.5, 0.5, -3.5),
    rotY: -0.6,
    scale: 1.35,
    haloColor: DeckPalette.cyan,
  );
  root.add(coordinatorDash.root);
  handles.agentDashes['coordinator_dash'] = coordinatorDash;

  // Bridge 1: adk_mcp -> MCP Lighthouse Island + mcp_dash.
  final mcpIslandPos = vm.Vector3(5.5, 0.3, -4.5);
  root.add(
    WorldShapes.meshNode(
      name: 'mcp_island',
      geometry: CylinderGeometry(bottomRadius: 3.0, topRadius: 2.7, height: 0.6),
      material: WorldShapes.darkSlab(const Color(0xFF1A2540)),
      position: mcpIslandPos,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'mcp_tower',
      geometry: CuboidGeometry(vm.Vector3(1.8, 3.8, 1.8)),
      material: WorldShapes.pbr(
        const Color(0xFF202B4A),
        emissive: DeckPalette.magenta,
        emissiveStrength: 0.85,
      ),
      position: mcpIslandPos + vm.Vector3(0.6, 2.2, -0.6),
    ),
  );
  final mcpBeacon = WorldShapes.meshNode(
    name: 'mcp_beacon',
    geometry: SphereGeometry(radius: 0.55),
    material: WorldShapes.glow(DeckPalette.magenta, strength: 2.8),
    position: mcpIslandPos + vm.Vector3(0.6, 4.7, -0.6),
  );
  root.add(mcpBeacon);
  handles.mcpBeacon = mcpBeacon;

  final mcpDash = DashMascot.create(
    name: 'mcp_dash',
    position: mcpIslandPos + vm.Vector3(-1.1, 0.3, 0.9),
    rotY: -0.9,
    scale: 1.25,
    bodyColor: DeckPalette.magenta,
    wingColor: const Color(0xFFBE185D),
    haloColor: DeckPalette.magenta,
  );
  root.add(mcpDash.root);
  handles.agentDashes['mcp_dash'] = mcpDash;

  // Dual MCP beams + suspension cables.
  root.add(
    WorldShapes.beam(
      name: 'mcp_http_beam',
      start: vm.Vector3(-1.5, 1.8, -3.8),
      end: mcpIslandPos + vm.Vector3(-1.0, 1.8, 0.4),
      thickness: 0.22,
      material: WorldShapes.glow(DeckPalette.cyan, strength: 2.4),
    ),
  );
  root.add(
    WorldShapes.beam(
      name: 'mcp_stdio_beam',
      start: vm.Vector3(-1.5, 1.0, -3.0),
      end: mcpIslandPos + vm.Vector3(-1.0, 1.0, 1.1),
      thickness: 0.14,
      material: WorldShapes.glow(DeckPalette.amber, strength: 1.9),
    ),
  );
  root.add(
    WorldShapes.beam(
      name: 'pylon_cable_mcp',
      start: vm.Vector3(-0.5, 6.8, -1.5),
      end: mcpIslandPos + vm.Vector3(-1.0, 1.8, 0.4),
      thickness: 0.06,
      material: WorldShapes.glow(DeckPalette.cyan, strength: 1.2),
    ),
  );

  // Bridge 2: A2A Gateway -> python_dash & go_dash Islands.
  final a2aTargets = <(String, String, vm.Vector3, Color)>[
    ('python_agent', 'python_dash', vm.Vector3(-4.0, 0.3, 6.0), DeckPalette.indigo),
    ('go_agent', 'go_dash', vm.Vector3(3.8, 0.3, 5.2), DeckPalette.emerald),
  ];
  for (var i = 0; i < a2aTargets.length; i++) {
    final (name, dashId, pos, color) = a2aTargets[i];
    root.add(
      WorldShapes.meshNode(
        name: '${name}_pad',
        geometry: CylinderGeometry(bottomRadius: 2.6, topRadius: 2.3, height: 0.5),
        material: WorldShapes.darkSlab(const Color(0xFF15243D)),
        position: pos,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: '${name}_tower',
        geometry: CylinderGeometry(
          bottomRadius: 0.85,
          topRadius: 0.65,
          height: 2.8,
          radialSegments: 8,
        ),
        material: WorldShapes.pbr(
          const Color(0xFF1B2E4E),
          emissive: color,
          emissiveStrength: 1.1,
        ),
        position: pos + vm.Vector3(0.8, 1.65, 0.4),
      ),
    );
    root.add(
      WorldShapes.beam(
        name: 'a2a_beam_$i',
        start: vm.Vector3(-3.0, 1.6, -2.5),
        end: pos + vm.Vector3(0, 1.6, 0),
        thickness: 0.18,
        material: WorldShapes.glow(color, strength: 2.2),
      ),
    );
    root.add(
      WorldShapes.beam(
        name: 'pylon_cable_$i',
        start: vm.Vector3(-0.5, 6.8, -1.5),
        end: pos + vm.Vector3(0, 1.6, 0),
        thickness: 0.06,
        material: WorldShapes.glow(color, strength: 1.2),
      ),
    );
    final a2aDash = DashMascot.create(
      name: dashId,
      position: pos + vm.Vector3(-0.8, 0.25, -0.4),
      rotY: -0.7,
      scale: 1.25,
      bodyColor: color,
      haloColor: color,
    );
    root.add(a2aDash.root);
    handles.agentDashes[dashId] = a2aDash;

    final pkt = WorldShapes.meshNode(
      name: 'a2a_packet_$i',
      geometry: SphereGeometry(radius: 0.38),
      material: WorldShapes.glow(color, strength: 3.0),
      position: pos + vm.Vector3(0, 1.6, 0),
    );
    root.add(pkt);
    handles.a2aPackets.add(pkt);
  }
}

void _buildTradeOffSeesaw(Scene scene, CityAnimationHandles handles) {
  final root = Node(name: 'district_seesaw')
    ..position = vm.Vector3(-18, 0, 28);
  scene.add(root);

  root.add(
    WorldShapes.meshNode(
      name: 'seesaw_pad',
      geometry: CylinderGeometry(bottomRadius: 7.5, topRadius: 7.2, height: 0.36),
      material: WorldShapes.darkSlab(const Color(0xFF111C30)),
      position: vm.Vector3(0, 0.18, 0),
    ),
  );

  root.add(
    WorldShapes.meshNode(
      name: 'seesaw_fulcrum',
      geometry: WedgeGeometry(vm.Vector3(2.2, 2.0, 2.4)),
      material: WorldShapes.pbr(
        const Color(0xFF233657),
        metallic: 0.6,
        roughness: 0.3,
      ),
      position: vm.Vector3(0, 0.36, 0),
    ),
  );

  final beam = Node(name: 'seesaw_beam')..position = vm.Vector3(0, 2.55, 0);
  beam.add(
    WorldShapes.meshNode(
      name: 'seesaw_plank',
      geometry: CuboidGeometry(vm.Vector3(10.6, 0.28, 1.4)),
      material: WorldShapes.pbr(
        const Color(0xFF2B4166),
        metallic: 0.7,
        roughness: 0.3,
      ),
    ),
  );
  beam.add(
    WorldShapes.meshNode(
      name: 'weight_inapp',
      geometry: CuboidGeometry(vm.Vector3(1.8, 1.8, 1.1)),
      material: WorldShapes.glow(DeckPalette.cyan, strength: 2.0),
      position: vm.Vector3(-4.2, 1.04, 0),
    ),
  );
  beam.add(
    WorldShapes.meshNode(
      name: 'weight_server',
      geometry: CuboidGeometry(vm.Vector3(1.8, 2.2, 1.1)),
      material: WorldShapes.glow(DeckPalette.amber, strength: 2.0),
      position: vm.Vector3(4.2, 1.24, 0),
    ),
  );

  final inAppDash = DashMascot.create(
    name: 'seesaw_dash_inapp',
    position: vm.Vector3(-4.2, 1.94, 0),
    rotY: 0.45,
    scale: 1.3,
    withHalo: false,
  );
  final serverDash = DashMascot.create(
    name: 'seesaw_dash_server',
    position: vm.Vector3(4.2, 2.34, 0),
    rotY: -0.35,
    scale: 1.3,
    bodyColor: DeckPalette.amber,
    wingColor: const Color(0xFFD97706),
    withHalo: false,
  );
  beam
    ..add(inAppDash.root)
    ..add(serverDash.root);
  handles.seesawDashes
    ..add(inAppDash)
    ..add(serverDash);

  root.add(beam);
  handles.seesawBeam = beam;

  final orbColors = [
    DeckPalette.cyan,
    DeckPalette.emerald,
    DeckPalette.amber,
    DeckPalette.magenta,
    DeckPalette.indigo,
  ];
  for (var i = 0; i < orbColors.length; i++) {
    final angle = i * (2 * math.pi / orbColors.length);
    final orb = WorldShapes.meshNode(
      name: 'finale_orb_$i',
      geometry: SphereGeometry(radius: 0.36),
      material: WorldShapes.glow(orbColors[i], strength: 2.6),
      position: vm.Vector3(
        math.cos(angle) * 5.2,
        4.6 + (i.isEven ? 0.5 : 0.0),
        math.sin(angle) * 5.2,
      ),
    );
    root.add(orb);
    handles.finaleOrbs.add(orb);
  }
}
