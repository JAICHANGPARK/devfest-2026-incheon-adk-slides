import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'city_models.dart';
import 'city_scenery.dart';
import 'dash_mascot.dart';
import 'eval_board_display.dart';
import 'flutter_phone_app.dart';
import 'math_helpers.dart';
import 'pbr_materials.dart';
import 'plaza_device_screens.dart';
import 'shapes.dart';
import 'songdo_plan.dart';
import 'tool_pipeline_display.dart';

/// Disables scene raycasting recursively for [node] and all descendants.
void disableNodeRaycast(Node node) {
  node.raycastable = false;
  for (final child in node.children) {
    disableNodeRaycast(child);
  }
}

/// Identifiers for the 7 architectural districts in ADK Runtime City.
enum DistrictId {
  overview,
  entryGate,
  eventHighway,
  dataCenter,
  orchestration,
  toolsFoundry,
  protocolBridges,
  evalLab,
  spaceStation,
  flutterPlaza,
  conferenceHall,
  tradeOffSeesaw,
}

/// Holds animated handles into the 3D scene graph so [World3D] can animate
/// packets, orbits, DAG beacons, the seesaw, and every named ADK agent Dash.
class CityAnimationHandles {
  final List<DashInstance> highwayCouriers = <DashInstance>[];
  final List<Node> orbitDevices = <Node>[];
  final List<Node> dagNodes = <Node>[];
  final List<DashInstance> a2aCouriers = <DashInstance>[];
  Node? plazaCore;
  DashInstance? loopRunnerDash;
  Node? functionGear;
  ToolPipelineDisplay? toolsPipelineDisplay;
  Node? toolCallOrb;
  Node? toolResponseOrb;
  Node? mcpBeacon;
  EvalBoardDisplay? evalBoardDisplay;
  final List<Node> evalRunOrbs = <Node>[];
  final List<Node> evalMetricBars = <Node>[];
  Node? seesawBeam;
  Node? ferrisWheelRotor;
  final List<Node> windTurbineRotors = <Node>[];
  Node? cartoonCloudsRoot;
  FlutterPhoneAppDisplay? entryPhoneApp;
  Node? entryPhoneScreenNode;
  WidgetComponent? entryPhoneWidgetComponent;
  Node? beforePhoneScreenNode;
  WidgetComponent? beforePhoneWidgetComponent;
  PlazaDeviceScreens? plazaDeviceScreens;
  Node? entryFabButton;
  final List<Node> entryHttpPackets = <Node>[];
  DashInstance? guideDash;
  DashInstance? plazaDash;
  final List<DashInstance> seesawDashes = <DashInstance>[];
  final List<DashInstance> villageDashes = <DashInstance>[];
  final List<DashInstance> citizenDashes = <DashInstance>[];
  final Map<String, DashInstance> agentDashes = <String, DashInstance>{};
  final List<DashInstance> finaleDashes = <DashInstance>[];
  final List<Node> pulseRings = <Node>[];
  final List<TreePlacement> treePlacements = <TreePlacement>[];
  final List<PropPlacement> bushPlacements = <PropPlacement>[];
  final List<PropPlacement> lampPlacements = <PropPlacement>[];
  final List<PropPlacement> benchPlacements = <PropPlacement>[];
  final List<GlbPropPlacement> glbProps = <GlbPropPlacement>[];
  final List<PhysicallyBasedMaterial> nightGlowMaterials =
      <PhysicallyBasedMaterial>[];
  final List<PhysicallyBasedMaterial> holidayTwinkleMaterials =
      <PhysicallyBasedMaterial>[];
  final List<Node> holidayStars = <Node>[];
  final List<vm.Vector3> boilerSteamSources = <vm.Vector3>[];
  final List<PhysicallyBasedMaterial> aviationBeaconMaterials =
      <PhysicallyBasedMaterial>[];
  final List<Node> hvacFanRotors = <Node>[];
  final List<UnlitMaterial> streetLampHaloMaterials = <UnlitMaterial>[];

  /// Every [DashInstance] placed anywhere inside the city (plaza, agents, village).
  Iterable<DashInstance> get allCityDashes sync* {
    if (guideDash case final g?) yield g;
    if (plazaDash case final p?) yield p;
    if (loopRunnerDash case final l?) yield l;
    yield* highwayCouriers;
    yield* a2aCouriers;
    yield* finaleDashes;
    yield* seesawDashes;
    yield* villageDashes;
    yield* citizenDashes;
    yield* agentDashes.values;
  }
}

// Matte architectural materials shared across the scale-model diorama.
const Color _plasterBase = Color(0xFFFAF3E8);
const Color _stonePad = Color(0xFFEDE2D3);
const Color _slateStructure = Color(0xFF475569);
const Color _deepSlate = Color(0xFF334155);
const Color _walkwayStone = Color(0xFFDAC8B0);

/// Constructs the entire 3D "ADK Runtime City" architectural scale model.
CityAnimationHandles buildAdkRuntimeCity(Scene scene, CityPbrAssets pbr) {
  final handles = CityAnimationHandles();

  _buildGround(scene, pbr);
  _buildFlutterPlaza(scene, handles, pbr);
  _buildEntryGate(scene, handles, pbr);
  _buildEventHighway(scene, handles);
  _buildOrchestrationJunction(scene, handles, pbr);
  _buildToolsFoundry(scene, handles, pbr);
  _buildProtocolBridges(scene, handles, pbr);
  _buildEvalLab(scene, handles, pbr);
  buildAgentsCityScenery(scene, handles, pbr);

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

void _buildGround(Scene scene, CityPbrAssets pbr) {
  scene.add(
    WorldShapes.meshNode(
      name: 'ground_plane',
      geometry: tiledFlatRect(460, 460, tileW: 6.0, tileD: 6.0),
      material: pbr.grass,
      position: vm.Vector3(0, SongdoPlan.grassBaseY, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
}

void _buildFlutterPlaza(
  Scene scene,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final root = Node(name: 'district_plaza')..position = SongdoPlan.plazaCenter;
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
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(0, 0.2, 0),
    ),
  );
  // Textured stone plaza surface slightly above pedestal rim (zero z-fighting).
  root.add(
    WorldShapes.meshNode(
      name: 'plaza_tiles_top',
      geometry: tiledFlatDisc(8.15, tileSize: 3.6, segments: 48),
      material: pbr.plazaTiles,
      position: vm.Vector3(0, 0.415, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'plaza_ring_trim',
      geometry: TorusGeometry(radius: 8.1, tubeRadius: 0.10, radialSegments: 48),
      material: WorldShapes.pbr(DeckPalette.cyan, metallic: 0.1, roughness: 0.45),
      position: vm.Vector3(0, 0.42, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Sculpted tiered stone fountain basin with reflective translucent azure water.
  root.add(
    WorldShapes.meshNode(
      name: 'plaza_fountain_rim',
      geometry: TorusGeometry(radius: 3.15, tubeRadius: 0.22, radialSegments: 44),
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(0, 0.54, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'plaza_fountain_water',
      geometry: CylinderGeometry(
        bottomRadius: 3.05,
        topRadius: 3.05,
        height: 0.16,
        radialSegments: 40,
      ),
      material: WorldShapes.pbr(
        const Color(0xFF38BDF8),
        metallic: 0.18,
        roughness: 0.08,
        alpha: 0.84,
      ),
      position: vm.Vector3(0, 0.50, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'plaza_pedestal',
      geometry: CylinderGeometry(
        bottomRadius: 1.55,
        topRadius: 1.15,
        height: 1.25,
        radialSegments: 24,
      ),
      material: WorldShapes.darkSlab(_plasterBase),
      position: vm.Vector3(0, 1.05, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'plaza_pedestal_cap',
      geometry: CylinderGeometry(
        bottomRadius: 1.32,
        topRadius: 1.32,
        height: 0.18,
        radialSegments: 24,
      ),
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(0, 1.74, 0),
    ),
  );

  // Sleek cyan glass finial sculpture + twin thin metallic gimbal rings.
  final coreNode = WorldShapes.meshNode(
    name: 'plaza_core_crystal',
    geometry: IcosphereGeometry(radius: 0.85, subdivisions: 2),
    material: WorldShapes.pbr(
      const Color(0xFF0EA5E9),
      metallic: 0.25,
      roughness: 0.14,
      alpha: 0.88,
    ),
    position: vm.Vector3(0, 3.25, 0),
  );
  root.add(coreNode);
  handles.plazaCore = coreNode;

  final halo = WorldShapes.meshNode(
    name: 'plaza_halo',
    geometry: TorusGeometry(radius: 1.85, tubeRadius: 0.045, radialSegments: 44),
    material: WorldShapes.pbr(_slateStructure, metallic: 0.55, roughness: 0.28),
    position: vm.Vector3(0, 3.25, 0),
    shadowMode: ShadowCastingMode.off,
  );
  root.add(halo);
  handles.pulseRings.add(halo);

  final haloInner = WorldShapes.meshNode(
    name: 'plaza_halo_inner',
    geometry: TorusGeometry(radius: 1.40, tubeRadius: 0.036, radialSegments: 40),
    material: WorldShapes.pbr(DeckPalette.cyan, metallic: 0.4, roughness: 0.3),
    position: vm.Vector3(0, 3.25, 0),
    shadowMode: ShadowCastingMode.off,
  );
  root.add(haloInner);
  handles.pulseRings.add(haloInner);

  final plazaScreens = PlazaDeviceScreens();
  handles.plazaDeviceScreens = plazaScreens;
  final deviceConfigs = <(String, vm.Vector3, Color, UnlitMaterial)>[
    ('device_mobile', vm.Vector3(0.95, 1.85, 0.10), DeckPalette.cyan, plazaScreens.mobileMaterial),
    ('device_desktop', vm.Vector3(2.45, 1.50, 0.10), DeckPalette.emerald, plazaScreens.desktopMaterial),
    ('device_web_wasm', vm.Vector3(1.85, 1.85, 0.10), DeckPalette.indigo, plazaScreens.webWasmMaterial),
  ];
  for (var i = 0; i < deviceConfigs.length; i++) {
    final (name, dims, color, screenMat) = deviceConfigs[i];
    final angle = i * (2 * math.pi / 3);
    final pivot = Node(name: name)
      ..position = vm.Vector3(math.cos(angle) * 5.2, 3.4, math.sin(angle) * 5.2);
    pivot.add(
      WorldShapes.meshNode(
        name: '${name}_frame',
        geometry: CuboidGeometry(dims),
        material: WorldShapes.pbr(_deepSlate, metallic: 0.65, roughness: 0.28),
      ),
    );
    // Subtle colored perimeter trim along top/bottom bezel edges.
    pivot.add(
      WorldShapes.meshNode(
        name: '${name}_accent_trim',
        geometry: CuboidGeometry(vm.Vector3(dims.x + 0.04, 0.06, dims.z + 0.02)),
        material: WorldShapes.glow(color, strength: 1.8),
        position: vm.Vector3(0, dims.y * 0.5 + 0.02, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    final screenQuad = FlutterPhoneAppDisplay.buildScreenQuad(
      dims.x * 0.88,
      dims.y * 0.84,
    );
    final screenOffsetZ = dims.z * 0.5 + 0.015;
    pivot.add(
      Node(
        name: '${name}_screen_front',
        localTransform: trs(vm.Vector3(0, 0, screenOffsetZ)),
        mesh: Mesh(screenQuad, screenMat),
      )..shadowCastingMode = ShadowCastingMode.off,
    );
    pivot.add(
      Node(
        name: '${name}_screen_back',
        localTransform: trs(vm.Vector3(0, 0, -screenOffsetZ), rotY: math.pi),
        mesh: Mesh(screenQuad, screenMat),
      )..shadowCastingMode = ShadowCastingMode.off,
    );
    root.add(pivot);
    handles.orbitDevices.add(pivot);
  }

  // 5 Open-Framed Glass & Timber Exhibition Pavilions around the north arc.
  final packages = <(String, double, Color)>[
    ('pkg_adk', 3.4, DeckPalette.amber),
    ('pkg_adk_dart', 4.4, DeckPalette.cyan),
    ('pkg_flutter_adk', 4.0, DeckPalette.emerald),
    ('pkg_adk_mcp', 3.2, DeckPalette.magenta),
    ('pkg_adk_litertlm', 2.8, DeckPalette.indigo),
  ];
  for (var i = 0; i < packages.length; i++) {
    final (name, h, color) = packages[i];
    final angle = -math.pi * 0.78 + i * (math.pi * 0.14);
    final px = math.cos(angle) * 7.15;
    final pz = math.sin(angle) * 7.15;
    final facing = math.atan2(-px, -pz);
    final pavilion = Node(
      name: name,
      localTransform: trs(vm.Vector3(px, 0.40, pz), rotY: facing),
    );
    pavilion.add(
      WorldShapes.meshNode(
        name: '${name}_plinth',
        geometry: CuboidGeometry(vm.Vector3(1.55, 0.34, 1.35)),
        material: WorldShapes.darkSlab(_stonePad),
        position: vm.Vector3(0, 0.17, 0),
      ),
    );
    for (final sx in [-0.62, 0.62]) {
      for (final sz in [-0.52, 0.52]) {
        pavilion.add(
          WorldShapes.meshNode(
            name: '${name}_post_${sx}_$sz',
            geometry: CuboidGeometry(vm.Vector3(0.08, h, 0.08)),
            material: WorldShapes.pbr(_deepSlate, metallic: 0.6, roughness: 0.35),
            position: vm.Vector3(sx, 0.34 + h * 0.5, sz),
          ),
        );
      }
    }
    pavilion.add(
      WorldShapes.meshNode(
        name: '${name}_glass',
        geometry: CuboidGeometry(vm.Vector3(1.12, h - 0.18, 0.92)),
        material: WorldShapes.pbr(color, metallic: 0.15, roughness: 0.18, alpha: 0.76),
        position: vm.Vector3(0, 0.34 + h * 0.5, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    pavilion.add(
      WorldShapes.meshNode(
        name: '${name}_canopy',
        geometry: CuboidGeometry(vm.Vector3(1.85, 0.16, 1.65)),
        material: WorldShapes.darkSlab(_plasterBase),
        position: vm.Vector3(0, 0.34 + h + 0.08, 0),
      ),
    );
    pavilion.add(
      WorldShapes.meshNode(
        name: '${name}_trim',
        geometry: CuboidGeometry(vm.Vector3(1.88, 0.10, 1.68)),
        material: WorldShapes.pbr(color, metallic: 0.15, roughness: 0.35),
        position: vm.Vector3(0, 0.34 + h + 0.21, 0),
      ),
    );
    pavilion.add(
      WorldShapes.meshNode(
        name: '${name}_canopy_snow',
        geometry: CuboidGeometry(vm.Vector3(1.94, 0.13, 1.74)),
        material: WorldShapes.pbr(const Color(0xFFF8FBFF), roughness: 0.52),
        position: vm.Vector3(0, 0.34 + h + 0.32, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(pavilion);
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
}

void _buildEntryGate(
  Scene scene,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final root = Node(name: 'district_entry')
    ..position = SongdoPlan.entryGateCenter;
  scene.add(root);

  root.add(
    WorldShapes.meshNode(
      name: 'entry_pad',
      geometry: CuboidGeometry(vm.Vector3(13.5, 0.36, 9.5)),
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(0, 0.18, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'entry_pad_tiles',
      geometry: tiledFlatRect(13.3, 9.3, tileW: 3.6, tileD: 3.6),
      material: pbr.plazaTiles,
      position: vm.Vector3(0, 0.375, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Screen-LEFT (+X): Before zone pad + disconnected Flutter phone + server rack + HTTP hops.
  root.add(
    WorldShapes.meshNode(
      name: 'before_zone_pad',
      geometry: CuboidGeometry(vm.Vector3(5.6, 0.08, 6.8)),
      material: WorldShapes.pbr(DeckPalette.coral, metallic: 0.04, roughness: 0.65, alpha: 0.18),
      position: vm.Vector3(3.3, 0.40, 0.2),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'before_zone_border',
      geometry: CuboidGeometry(vm.Vector3(5.72, 0.06, 0.14)),
      material: WorldShapes.glow(DeckPalette.coral, strength: 1.5),
      position: vm.Vector3(3.3, 0.43, 3.55),
    ),
  );

  // Front-left Flutter Phone client (`x = +4.55, z = +1.95`) with live WidgetComponent screen.
  final phoneGroup = Node(
    name: 'before_flutter_phone',
    localTransform: trs(vm.Vector3(4.55, 0.44, 1.95), rotY: -0.22),
  );
  phoneGroup.add(
    WorldShapes.meshNode(
      name: 'phone_bezel',
      geometry: CuboidGeometry(vm.Vector3(2.15, 3.35, 0.22)),
      material: WorldShapes.darkSlab(_deepSlate, metallic: 0.55, roughness: 0.30),
      position: vm.Vector3(0, 1.675, 0),
    ),
  );
  final beforeScreenNode = Node(
    name: 'before_phone_screen',
    localTransform: trs(vm.Vector3(0, 1.675, 0.125)),
  )..shadowCastingMode = ShadowCastingMode.off;
  handles.beforePhoneScreenNode = beforeScreenNode;
  phoneGroup.add(beforeScreenNode);
  root.add(phoneGroup);

  // Back-left External Server Rack (`x = +2.05, z = -1.75`).
  final serverGroup = Node(
    name: 'before_external_server',
    localTransform: trs(vm.Vector3(2.05, 0.44, -1.75), rotY: 0.12),
  );
  serverGroup.add(
    WorldShapes.meshNode(
      name: 'server_cabinet',
      geometry: CuboidGeometry(vm.Vector3(2.2, 4.2, 1.8)),
      material: WorldShapes.darkSlab(const Color(0xFF1E293B), metallic: 0.45, roughness: 0.38),
      position: vm.Vector3(0, 2.1, 0),
    ),
  );
  for (var slot = 0; slot < 5; slot++) {
    final sy = 0.72 + slot * 0.72;
    serverGroup.add(
      WorldShapes.meshNode(
        name: 'server_blade_$slot',
        geometry: CuboidGeometry(vm.Vector3(1.88, 0.34, 0.06)),
        material: WorldShapes.darkSlab(_slateStructure, metallic: 0.35, roughness: 0.42),
        position: vm.Vector3(0, sy, 0.91),
      ),
    );
    serverGroup.add(
      WorldShapes.meshNode(
        name: 'server_led_$slot',
        geometry: CuboidGeometry(vm.Vector3(0.24, 0.12, 0.06)),
        material: WorldShapes.glow(
          slot.isEven ? DeckPalette.coral : DeckPalette.amber,
          strength: 3.2,
        ),
        position: vm.Vector3(-0.62, sy, 0.94),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }
  serverGroup.add(
    WorldShapes.meshNode(
      name: 'server_antenna_mast',
      geometry: CylinderGeometry(bottomRadius: 0.06, topRadius: 0.04, height: 0.85),
      material: WorldShapes.pbr(_slateStructure, metallic: 0.65, roughness: 0.3),
      position: vm.Vector3(0.55, 4.62, 0),
    ),
  );
  serverGroup.add(
    WorldShapes.meshNode(
      name: 'server_antenna_tip',
      geometry: IcosphereGeometry(radius: 0.16, subdivisions: 1),
      material: WorldShapes.glow(DeckPalette.coral, strength: 3.0),
      position: vm.Vector3(0.55, 5.10, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(serverGroup);

  // Network Hops & Proxy Barrier arcing between Phone (`+4.55, +1.95`) and Server (`+2.05, -1.75`).
  root.add(
    WorldShapes.meshNode(
      name: 'before_proxy_ring',
      geometry: TorusGeometry(radius: 0.95, tubeRadius: 0.08, radialSegments: 28),
      material: WorldShapes.glow(DeckPalette.coral, strength: 2.2),
      position: vm.Vector3(3.3, 1.95, 0.1),
      rotY: -0.58,
      shadowMode: ShadowCastingMode.off,
    ),
  );
  for (var p = 0; p < 5; p++) {
    final t = p / 4.0;
    final px = 4.35 + (2.25 - 4.35) * t;
    final pz = 1.65 + (-1.35 - 1.65) * t;
    final py = 1.55 + math.sin(t * math.pi) * 0.95 + t * 0.55;
    final packetNode = WorldShapes.meshNode(
      name: 'http_packet_$p',
      geometry: CuboidGeometry(vm.Vector3(0.30, 0.22, 0.30)),
      material: WorldShapes.glow(
        p.isEven ? DeckPalette.coral : DeckPalette.amber,
        strength: 2.8,
      ),
      position: vm.Vector3(px, py, pz),
      rotY: t * 1.1,
      shadowMode: ShadowCastingMode.off,
    );
    root.add(packetNode);
    handles.entryHttpPackets.add(packetNode);
  }

  // Center plaza transition arrow pointing screen-LEFT (+X) -> screen-RIGHT (-X).
  root.add(
    WorldShapes.meshNode(
      name: 'entry_transition_shaft',
      geometry: CuboidGeometry(vm.Vector3(1.15, 0.08, 0.26)),
      material: WorldShapes.glow(DeckPalette.cyan, strength: 2.2),
      position: vm.Vector3(0.08, 0.44, 0.4),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  for (final dirZ in [-1.0, 1.0]) {
    root.add(
      WorldShapes.meshNode(
        name: 'entry_transition_wing_$dirZ',
        geometry: CuboidGeometry(vm.Vector3(0.62, 0.08, 0.22)),
        material: WorldShapes.glow(DeckPalette.cyan, strength: 2.2),
        position: vm.Vector3(-0.42, 0.44, 0.4 + dirZ * 0.24),
        rotY: dirZ * 0.72,
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // Screen-RIGHT (-X): Unified Flutter App pedestal running adk_dart + Dash inside.
  root.add(
    WorldShapes.meshNode(
      name: 'after_zone_pad',
      geometry: CuboidGeometry(vm.Vector3(5.6, 0.08, 6.8)),
      material: WorldShapes.pbr(DeckPalette.cyan, metallic: 0.04, roughness: 0.55, alpha: 0.18),
      position: vm.Vector3(-3.3, 0.40, 0.2),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'after_zone_border',
      geometry: CuboidGeometry(vm.Vector3(5.72, 0.06, 0.14)),
      material: WorldShapes.glow(DeckPalette.cyan, strength: 1.8),
      position: vm.Vector3(-3.3, 0.43, 3.55),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'after_stage_pedestal',
      geometry: CylinderGeometry(bottomRadius: 2.25, topRadius: 2.15, height: 0.28),
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(-3.3, 0.54, 0.35),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'after_stage_ring',
      geometry: CylinderGeometry(bottomRadius: 2.30, topRadius: 2.30, height: 0.07),
      material: WorldShapes.glow(DeckPalette.cyan, strength: 2.2),
      position: vm.Vector3(-3.3, 0.65, 0.35),
    ),
  );

  // Large Unified Flutter App Frame with live WidgetComponent screen directly beside Dash.
  root.add(
    WorldShapes.meshNode(
      name: 'after_app_bezel',
      geometry: CuboidGeometry(vm.Vector3(4.18, 5.66, 0.28)),
      material: WorldShapes.darkSlab(_deepSlate, metallic: 0.55, roughness: 0.28),
      position: vm.Vector3(-3.3, 3.52, -0.95),
    ),
  );
  final phoneApp = FlutterPhoneAppDisplay();
  handles.entryPhoneApp = phoneApp;
  final screenNode = Node(
    name: 'after_app_screen',
    localTransform: trs(vm.Vector3(-3.3, 3.52, -0.79)),
    mesh: Mesh(
      FlutterPhoneAppDisplay.buildScreenQuad(3.83, 5.24),
      phoneApp.screenMaterial,
    ),
  )..shadowCastingMode = ShadowCastingMode.off;
  handles.entryPhoneScreenNode = screenNode;
  root.add(screenNode);

  // Physical 3D '+' FAB button beside the phone bezel so Dash never blocks screen clicks.
  final fabNode = Node(
    name: 'after_fab_button',
    localTransform: trs(vm.Vector3(-5.75, 0.76, 0.65)),
  )..raycastable = false;
  fabNode.add(
    WorldShapes.meshNode(
      name: 'after_fab_puck',
      geometry: CylinderGeometry(bottomRadius: 0.56, topRadius: 0.52, height: 0.22),
      material: WorldShapes.glow(DeckPalette.cyan, strength: 2.4),
    )..raycastable = false,
  );
  for (final dims in [
    vm.Vector3(0.48, 0.06, 0.13),
    vm.Vector3(0.13, 0.06, 0.48),
  ]) {
    fabNode.add(
      WorldShapes.meshNode(
        name: 'after_fab_plus_${dims.x}',
        geometry: CuboidGeometry(dims),
        material: WorldShapes.pbr(_plasterBase, metallic: 0.04, roughness: 0.28),
        position: vm.Vector3(0, 0.12, 0),
        shadowMode: ShadowCastingMode.off,
      )..raycastable = false,
    );
  }
  root.add(fabNode);
  handles.entryFabButton = fabNode;

  final entryDash = DashMascot.create(
    name: 'entry_dash',
    position: vm.Vector3(-5.75, 0.88, 0.65),
    rotY: 0.25,
    scale: 1.15,
    scarfColor: DeckPalette.cyan,
    haloColor: DeckPalette.cyan,
  );
  disableNodeRaycast(entryDash.root);
  root.add(entryDash.root);
  handles.agentDashes['entry_dash'] = entryDash;
}

void _buildEventHighway(Scene scene, CityAnimationHandles handles) {
  final root = Node(name: 'district_event_highway')
    ..position = SongdoPlan.eventHighwayCenter;
  scene.add(root);

  // Elevated steel-arch monorail viaduct deck + box girder + glass balustrades.
  root.add(
    WorldShapes.meshNode(
      name: 'highway_deck',
      geometry: CuboidGeometry(vm.Vector3(19.6, 0.36, 5.8)),
      material: WorldShapes.darkSlab(_plasterBase),
      position: vm.Vector3(0, 2.48, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'highway_girder',
      geometry: CuboidGeometry(vm.Vector3(19.0, 0.55, 3.0)),
      material: WorldShapes.darkSlab(_deepSlate, roughness: 0.65),
      position: vm.Vector3(0, 2.04, 0),
    ),
  );
  for (final sideZ in [-2.78, 2.78]) {
    root.add(
      WorldShapes.meshNode(
        name: 'highway_parapet_$sideZ',
        geometry: CuboidGeometry(vm.Vector3(19.6, 0.24, 0.22)),
        material: WorldShapes.darkSlab(_stonePad),
        position: vm.Vector3(0, 2.78, sideZ),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'highway_glass_rail_$sideZ',
        geometry: CuboidGeometry(vm.Vector3(16.0, 0.52, 0.08)),
        material: WorldShapes.pbr(
          const Color(0xFF93C5FD),
          metallic: 0.25,
          roughness: 0.14,
          alpha: 0.48,
        ),
        position: vm.Vector3(0, 3.16, sideZ),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // Twin graceful parabolic steel arch ribs over the central viaduct span.
  final archMat = WorldShapes.pbr(_slateStructure, metallic: 0.65, roughness: 0.32);
  for (final sideZ in [-2.65, 2.65]) {
    const segs = 10;
    for (var s = 0; s < segs; s++) {
      final t0 = -1.0 + (s / segs) * 2.0;
      final t1 = -1.0 + ((s + 1) / segs) * 2.0;
      final x0 = t0 * 6.4;
      final x1 = t1 * 6.4;
      final y0 = 2.66 + (1.0 - t0 * t0) * 2.65;
      final y1 = 2.66 + (1.0 - t1 * t1) * 2.65;
      root.add(
        WorldShapes.beam(
          name: 'viaduct_arch_${sideZ}_$s',
          start: vm.Vector3(x0, y0, sideZ),
          end: vm.Vector3(x1, y1, sideZ),
          thickness: 0.16,
          material: archMat,
        ),
      );
    }
  }

  for (final px in [-7.2, 0.0, 7.2]) {
    root.add(
      WorldShapes.meshNode(
        name: 'highway_pylon_$px',
        geometry: CylinderGeometry(
          bottomRadius: 0.62,
          topRadius: 0.44,
          height: 1.75,
          radialSegments: 16,
        ),
        material: WorldShapes.darkSlab(_stonePad),
        position: vm.Vector3(px, 0.88, 0),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'highway_pier_cap_$px',
        geometry: CuboidGeometry(vm.Vector3(1.15, 0.28, 3.4)),
        material: WorldShapes.darkSlab(_stonePad),
        position: vm.Vector3(px, 1.82, 0),
      ),
    );
  }

  // Modern Glass & Timber Dispatcher Pavilion + stream_dash dispatching events.
  root.add(
    WorldShapes.meshNode(
      name: 'stream_console_plinth',
      geometry: CuboidGeometry(vm.Vector3(2.2, 0.22, 3.0)),
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(-8.2, 2.77, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'stream_console',
      geometry: CuboidGeometry(vm.Vector3(1.1, 0.55, 1.9)),
      material: WorldShapes.pbr(_deepSlate, metallic: 0.45, roughness: 0.35),
      position: vm.Vector3(-8.0, 3.16, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'stream_canopy',
      geometry: CuboidGeometry(vm.Vector3(2.4, 0.14, 3.2)),
      material: WorldShapes.darkSlab(const Color(0xFFB88454), roughness: 0.62),
      position: vm.Vector3(-8.2, 5.15, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'stream_canopy_snow',
      geometry: CuboidGeometry(vm.Vector3(2.48, 0.16, 3.28)),
      material: WorldShapes.pbr(const Color(0xFFF8FBFF), roughness: 0.52),
      position: vm.Vector3(-8.2, 5.29, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  for (final sz in [-1.35, 1.35]) {
    root.add(
      WorldShapes.meshNode(
        name: 'stream_pillar_$sz',
        geometry: CuboidGeometry(vm.Vector3(0.10, 2.25, 0.10)),
        material: archMat,
        position: vm.Vector3(-9.1, 3.98, sz),
      ),
    );
  }
  final streamDash = DashMascot.create(
    name: 'stream_dash',
    position: vm.Vector3(-8.2, 2.88, 0),
    rotY: math.pi / 2,
    scale: 1.25,
    scarfColor: DeckPalette.cyan,
    haloColor: DeckPalette.cyan,
  );
  root.add(streamDash.root);
  handles.agentDashes['stream_dash'] = streamDash;

  // Receiving 3D Flutter UI Display Board at the +X end of the highway.
  root.add(
    WorldShapes.meshNode(
      name: 'flutter_monitor_frame',
      geometry: CuboidGeometry(vm.Vector3(0.32, 3.1, 4.4)),
      material: WorldShapes.pbr(_deepSlate, metallic: 0.55, roughness: 0.32),
      position: vm.Vector3(8.5, 4.3, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'flutter_monitor_screen',
      geometry: CuboidGeometry(vm.Vector3(0.38, 2.6, 3.9)),
      material: WorldShapes.pbr(DeckPalette.emerald, metallic: 0.1, roughness: 0.24),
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
        material: WorldShapes.pbr(laneColors[i], metallic: 0.25, roughness: 0.35),
        position: vm.Vector3(0.2, 2.72, z),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // 3 Animated Courier Dashes carrying Stream<Event> parcels across the viaduct.
  const courierColors = [
    DeckPalette.cyan,
    DeckPalette.amber,
    DeckPalette.emerald,
  ];
  for (var i = 0; i < 3; i++) {
    final z = (i - 1) * 1.35;
    final courier = DashMascot.create(
      name: 'highway_courier_$i',
      position: vm.Vector3(-6.8 + i * 4.5, 2.74, z),
      rotY: math.pi * 0.5,
      scale: 0.92,
      scarfColor: courierColors[i],
      withHalo: false,
      phaseOffset: i * 1.1,
    )..motionMode = DashMotionMode.run;
    courier.propAttach.add(
      WorldShapes.meshNode(
        name: 'highway_parcel_$i',
        geometry: CuboidGeometry(vm.Vector3(0.34, 0.24, 0.24)),
        material: WorldShapes.pbr(courierColors[i], metallic: 0.12, roughness: 0.36),
        position: vm.Vector3(0, 0.48, 0.34),
      ),
    );
    courier.propAttach.add(
      WorldShapes.meshNode(
        name: 'highway_parcel_ribbon_$i',
        geometry: CuboidGeometry(vm.Vector3(0.36, 0.05, 0.08)),
        material: WorldShapes.darkSlab(const Color(0xFFF8FAFC)),
        position: vm.Vector3(0, 0.58, 0.34),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(courier.root);
    handles.highwayCouriers.add(courier);
  }
}

void _buildOrchestrationJunction(
  Scene scene,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final root = Node(name: 'district_orchestration')
    ..position = SongdoPlan.orchestrationCenter;
  scene.add(root);

  root.add(
    WorldShapes.meshNode(
      name: 'orch_pad',
      geometry: CuboidGeometry(vm.Vector3(21.0, 0.4, 15.6)),
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(0, 0.2, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'orch_pad_tiles',
      geometry: tiledFlatRect(20.7, 15.3, tileW: 4.0, tileD: 4.0),
      material: pbr.plazaTiles,
      position: vm.Vector3(0, 0.415, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // 1. SequentialAgent Relay Stage (back-left): 3 stepped pedestals + 3 Dashes.
  const seqIds = ['scout_dash', 'writer_dash', 'reviewer_dash'];
  const seqColors = [DeckPalette.cyan, DeckPalette.indigo, DeckPalette.emerald];
  for (var i = 0; i < 3; i++) {
    final x = -8.0 + i * 2.8;
    const z = -4.6;
    root.add(
      WorldShapes.meshNode(
        name: 'seq_pedestal_$i',
        geometry: CuboidGeometry(vm.Vector3(1.5, 0.9 + i * 0.25, 1.5)),
        material: WorldShapes.darkSlab(_stonePad),
        position: vm.Vector3(x, (0.9 + i * 0.25) * 0.5 + 0.4, z),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'seq_arch_$i',
        geometry: CuboidGeometry(vm.Vector3(0.2, 2.4, 1.8)),
        material: WorldShapes.pbr(seqColors[i], metallic: 0.05, roughness: 0.45),
        position: vm.Vector3(x + 1.1, 1.6, z),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'seq_arch_snow_$i',
        geometry: CuboidGeometry(vm.Vector3(0.24, 0.12, 1.84)),
        material: WorldShapes.pbr(const Color(0xFFF8FBFF), roughness: 0.52),
        position: vm.Vector3(x + 1.1, 2.86, z),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    final dash = DashMascot.create(
      name: seqIds[i],
      position: vm.Vector3(x, 1.3 + i * 0.25, z),
      rotY: 0.25,
      scale: 1.15,
      scarfColor: seqColors[i],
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
      material: WorldShapes.darkSlab(_walkwayStone),
    ),
  );

  // 2. ParallelAgent Scout Launchpad (back-right): 1 -> 3 -> 1 + 3 Dashes.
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
        material: WorldShapes.darkSlab(_stonePad),
        position: parPositions[i],
      ),
    );
  }
  const parDashIds = ['web_dash', 'repo_dash', 'docs_dash'];
  const parDashColors = [DeckPalette.cyan, DeckPalette.emerald, DeckPalette.amber];
  final branchBridgeMat = WorldShapes.darkSlab(_walkwayStone);
  for (var branch = 0; branch < 3; branch++) {
    final p = parPositions[branch + 1];
    // Slight vertical stagger prevents coplanar overlap at hub entry/exit.
    final yShift = (branch - 1) * 0.03;
    root.add(
      WorldShapes.beam(
        name: 'par_in_$branch',
        start: parPositions[0] + vm.Vector3(0, yShift, 0),
        end: p + vm.Vector3(0, yShift, 0),
        thickness: 0.11,
        material: branchBridgeMat,
      ),
    );
    root.add(
      WorldShapes.beam(
        name: 'par_out_$branch',
        start: p + vm.Vector3(0, yShift + 0.015, 0),
        end: parPositions[4] + vm.Vector3(0, yShift + 0.015, 0),
        thickness: 0.11,
        material: branchBridgeMat,
      ),
    );
    final dash = DashMascot.create(
      name: parDashIds[branch],
      position: vm.Vector3(p.x, p.y + 0.7, p.z),
      rotY: -0.3,
      scale: 1.1,
      scarfColor: parDashColors[branch],
      haloColor: parDashColors[branch],
    );
    root.add(dash.root);
    handles.agentDashes[parDashIds[branch]] = dash;
  }

  // 3. LoopAgent Quality Arena (front-left): Ring + 2 facing Dashes.
  root.add(
    WorldShapes.meshNode(
      name: 'loop_torus',
      geometry: TorusGeometry(radius: 2.5, tubeRadius: 0.22, radialSegments: 36),
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(-5.2, 1.3, 3.2),
    ),
  );
  final loopRunner = DashMascot.create(
    name: 'loop_runner_dash',
    position: vm.Vector3(-5.2 + 2.5, 1.52, 3.2),
    scale: 0.88,
    scarfColor: DeckPalette.amber,
    withHalo: false,
    phaseOffset: 0.5,
  )..motionMode = DashMotionMode.run;
  root.add(loopRunner.root);
  handles.loopRunnerDash = loopRunner;

  final drafterDash = DashMascot.create(
    name: 'drafter_dash',
    position: vm.Vector3(-6.7, 0.4, 3.2),
    rotY: math.pi / 2,
    scale: 1.25,
    scarfColor: DeckPalette.cyan,
    haloColor: DeckPalette.cyan,
  );
  final criticDash = DashMascot.create(
    name: 'critic_dash',
    position: vm.Vector3(-3.7, 0.4, 3.2),
    rotY: -math.pi / 2,
    scale: 1.25,
    scarfColor: DeckPalette.magenta,
    haloColor: DeckPalette.magenta,
  );
  root
    ..add(drafterDash.root)
    ..add(criticDash.root);
  handles.agentDashes['drafter_dash'] = drafterDash;
  handles.agentDashes['critic_dash'] = criticDash;

  // 4. ADK 2.0 Workflow DAG Control Tower (front-right): 4 DAG Dashes.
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
    final nodePlatform = WorldShapes.meshNode(
      name: 'dag_node_$i',
      geometry: CylinderGeometry(
        bottomRadius: 0.95,
        topRadius: 0.85,
        height: 0.5,
        radialSegments: 20,
      ),
      material: WorldShapes.pbr(dagColors[i], metallic: 0.06, roughness: 0.48),
      position: c,
    );
    root.add(nodePlatform);
    handles.dagNodes.add(nodePlatform);

    final dash = DashMascot.create(
      name: dagIds[i],
      position: vm.Vector3(c.x, c.y + 0.25, c.z),
      rotY: -0.45,
      scale: 1.12,
      scarfColor: dagColors[i],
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
        material: WorldShapes.darkSlab(_walkwayStone),
      ),
    );
  }
  root.add(
    WorldShapes.meshNode(
      name: 'hitl_gate_arch',
      geometry: TorusGeometry(radius: 1.35, tubeRadius: 0.09, radialSegments: 28),
      material: WorldShapes.pbr(DeckPalette.magenta, metallic: 0.08, roughness: 0.42),
      position: vm.Vector3(8.5, 4.9, 3.2),
      rotX: math.pi / 2,
      shadowMode: ShadowCastingMode.off,
    ),
  );
}

void _buildToolsFoundry(
  Scene scene,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final root = Node(name: 'district_tools')
    ..position = SongdoPlan.toolsFoundryCenter;
  scene.add(root);

  root.add(
    WorldShapes.meshNode(
      name: 'tools_pad',
      geometry: CuboidGeometry(vm.Vector3(12.5, 0.36, 12.5)),
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(0, 0.18, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'tools_pad_tiles',
      geometry: tiledFlatRect(12.3, 12.3, tileW: 3.6, tileD: 3.6),
      material: pbr.plazaTiles,
      position: vm.Vector3(0, 0.375, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // 1. Screen-LEFT (+X): tool_dash (Agent) podium.
  root.add(
    WorldShapes.meshNode(
      name: 'tool_dash_pedestal',
      geometry: CylinderGeometry(bottomRadius: 1.5, topRadius: 1.4, height: 0.42),
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(3.8, 0.57, 1.0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'tool_dash_ring',
      geometry: CylinderGeometry(bottomRadius: 1.54, topRadius: 1.54, height: 0.06),
      material: WorldShapes.glow(DeckPalette.amber, strength: 2.2),
      position: vm.Vector3(3.8, 0.76, 1.0),
    ),
  );
  final toolDash = DashMascot.create(
    name: 'tool_dash',
    position: vm.Vector3(3.8, 0.78, 1.0),
    rotY: -0.35,
    scale: 1.32,
    scarfColor: DeckPalette.amber,
    haloColor: DeckPalette.amber,
  );
  root.add(toolDash.root);
  handles.agentDashes['tool_dash'] = toolDash;

  // 2. Center: InMemoryRunner dispatch console + rotating core + live billboard.
  root.add(
    WorldShapes.meshNode(
      name: 'runner_console',
      geometry: CylinderGeometry(bottomRadius: 1.35, topRadius: 1.25, height: 1.15),
      material: WorldShapes.darkSlab(_deepSlate, metallic: 0.35, roughness: 0.38),
      position: vm.Vector3(0.2, 0.94, -0.2),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'runner_console_ring',
      geometry: CylinderGeometry(bottomRadius: 1.40, topRadius: 1.40, height: 0.08),
      material: WorldShapes.glow(DeckPalette.cyan, strength: 2.4),
      position: vm.Vector3(0.2, 1.48, -0.2),
    ),
  );
  final gear = Node(name: 'function_tool_core')
    ..position = vm.Vector3(0.2, 2.05, -0.2);
  gear.add(
    WorldShapes.meshNode(
      name: 'gear_box',
      geometry: CuboidGeometry(vm.Vector3(0.65, 0.65, 0.65)),
      material: WorldShapes.pbr(DeckPalette.amber, metallic: 0.22, roughness: 0.38),
    ),
  );
  gear.add(
    WorldShapes.meshNode(
      name: 'gear_ring',
      geometry: TorusGeometry(radius: 0.85, tubeRadius: 0.06, radialSegments: 28),
      material: WorldShapes.pbr(DeckPalette.cyan, metallic: 0.35, roughness: 0.34),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(gear);
  handles.functionGear = gear;

  // Billboard monitor behind Runner showing live Tool Calling JSON stages.
  for (final px in [-1.15, 1.55]) {
    root.add(
      WorldShapes.meshNode(
        name: 'pipeline_post_$px',
        geometry: CylinderGeometry(bottomRadius: 0.12, topRadius: 0.12, height: 2.2),
        material: WorldShapes.darkSlab(_slateStructure, metallic: 0.5, roughness: 0.35),
        position: vm.Vector3(px, 1.46, -2.1),
      ),
    );
  }
  root.add(
    WorldShapes.meshNode(
      name: 'pipeline_billboard_frame',
      geometry: CuboidGeometry(vm.Vector3(3.8, 2.65, 0.22)),
      material: WorldShapes.darkSlab(_deepSlate, metallic: 0.5, roughness: 0.30),
      position: vm.Vector3(0.2, 3.65, -2.1),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'pipeline_billboard_snow',
      geometry: CuboidGeometry(vm.Vector3(3.86, 0.14, 0.30)),
      material: WorldShapes.pbr(const Color(0xFFF8FBFF), roughness: 0.52),
      position: vm.Vector3(0.2, 5.04, -2.1),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  final pipelineDisplay = ToolPipelineDisplay();
  handles.toolsPipelineDisplay = pipelineDisplay;
  root.add(
    Node(
      name: 'pipeline_billboard_screen',
      localTransform: trs(vm.Vector3(0.2, 3.65, -1.97)),
      mesh: Mesh(
        ToolPipelineDisplay.buildScreenQuad(3.52, 2.36),
        pipelineDisplay.screenMaterial,
      ),
    )..shadowCastingMode = ShadowCastingMode.off,
  );

  // 3. Screen-RIGHT (-X): 3 distinct Tool Stations (FunctionTool, OpenAPI, Skill).
  // 3a. Back-right (-3.6, -2.8): FunctionTool Dart code workstation.
  root.add(
    WorldShapes.meshNode(
      name: 'fn_station_pad',
      geometry: CylinderGeometry(bottomRadius: 1.3, topRadius: 1.2, height: 0.36),
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(-3.6, 0.54, -2.8),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'fn_station_ring',
      geometry: CylinderGeometry(bottomRadius: 1.34, topRadius: 1.34, height: 0.06),
      material: WorldShapes.glow(DeckPalette.amber, strength: 2.0),
      position: vm.Vector3(-3.6, 0.70, -2.8),
    ),
  );
  final fnMonitor = Node(
    name: 'fn_workstation',
    localTransform: trs(vm.Vector3(-3.6, 0.72, -2.8), rotY: 0.25),
  );
  fnMonitor.add(
    WorldShapes.meshNode(
      name: 'fn_stand',
      geometry: CuboidGeometry(vm.Vector3(0.28, 0.55, 0.28)),
      material: WorldShapes.darkSlab(_slateStructure),
      position: vm.Vector3(0, 0.275, 0),
    ),
  );
  fnMonitor.add(
    WorldShapes.meshNode(
      name: 'fn_bezel',
      geometry: CuboidGeometry(vm.Vector3(1.7, 1.25, 0.16)),
      material: WorldShapes.darkSlab(_deepSlate, metallic: 0.5, roughness: 0.3),
      position: vm.Vector3(0, 1.15, 0),
    ),
  );
  fnMonitor.add(
    WorldShapes.meshNode(
      name: 'fn_screen',
      geometry: CuboidGeometry(vm.Vector3(1.46, 1.00, 0.18)),
      material: WorldShapes.pbr(const Color(0xFFFEF3C7), metallic: 0.04, roughness: 0.24),
      position: vm.Vector3(0, 1.15, 0.01),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  for (var row = 0; row < 3; row++) {
    fnMonitor.add(
      WorldShapes.meshNode(
        name: 'fn_code_bar_$row',
        geometry: CuboidGeometry(vm.Vector3(1.05 - row * 0.18, 0.14, 0.04)),
        material: WorldShapes.pbr(DeckPalette.amber, metallic: 0.05, roughness: 0.35),
        position: vm.Vector3(-0.08, 1.42 - row * 0.26, 0.105),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }
  root.add(fnMonitor);

  // 3b. Mid-right (-4.0, 0.0): OpenAPIToolset compact REST API server rack.
  root.add(
    WorldShapes.meshNode(
      name: 'openapi_rack',
      geometry: CuboidGeometry(vm.Vector3(1.5, 2.3, 1.2)),
      material: WorldShapes.darkSlab(const Color(0xFF1E293B), metallic: 0.45, roughness: 0.36),
      position: vm.Vector3(-4.0, 1.51, 0.0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'openapi_rack_snow',
      geometry: CuboidGeometry(vm.Vector3(1.56, 0.10, 1.26)),
      material: WorldShapes.pbr(const Color(0xFFF8FBFF), roughness: 0.52),
      position: vm.Vector3(-4.0, 2.71, 0.0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  for (var slot = 0; slot < 3; slot++) {
    final sy = 0.92 + slot * 0.58;
    root.add(
      WorldShapes.meshNode(
        name: 'openapi_blade_$slot',
        geometry: CuboidGeometry(vm.Vector3(1.22, 0.24, 0.06)),
        material: WorldShapes.glow(DeckPalette.cyan, strength: 2.6),
        position: vm.Vector3(-4.0, sy, 0.62),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }
  root.add(
    WorldShapes.meshNode(
      name: 'openapi_api_orb',
      geometry: IcosphereGeometry(radius: 0.28, subdivisions: 2),
      material: WorldShapes.glow(DeckPalette.cyan, strength: 2.8),
      position: vm.Vector3(-4.0, 2.95, 0.0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // 3c. Front-right (-3.6, +2.8): SkillToolset modular skill cartridge dock.
  root.add(
    WorldShapes.meshNode(
      name: 'skill_dock_base',
      geometry: CuboidGeometry(vm.Vector3(1.8, 0.35, 1.4)),
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(-3.6, 0.54, 2.8),
    ),
  );
  for (var k = 0; k < 3; k++) {
    root.add(
      WorldShapes.meshNode(
        name: 'skill_card_$k',
        geometry: CuboidGeometry(vm.Vector3(0.22, 1.25, 0.92)),
        material: WorldShapes.pbr(
          k == 1 ? const Color(0xFF34D399) : DeckPalette.emerald,
          metallic: 0.10,
          roughness: 0.35,
        ),
        position: vm.Vector3(-3.6 + (k - 1) * 0.48, 1.32, 2.8),
      ),
    );
  }

  // Connecting floor rail conduits: Agent <-> Runner <-> Tool Stations.
  final railMat = WorldShapes.pbr(DeckPalette.cyan, metallic: 0.25, roughness: 0.32);
  root.add(
    WorldShapes.beam(
      name: 'rail_agent_runner',
      start: vm.Vector3(3.8, 0.54, 1.0),
      end: vm.Vector3(0.2, 0.54, -0.2),
      thickness: 0.15,
      material: railMat,
    ),
  );
  for (final (idx, dest) in [
    (0, vm.Vector3(-3.6, 0.54, -2.8)),
    (1, vm.Vector3(-4.0, 0.54, 0.0)),
    (2, vm.Vector3(-3.6, 0.54, 2.8)),
  ]) {
    root.add(
      WorldShapes.beam(
        name: 'rail_runner_tool_$idx',
        start: vm.Vector3(0.2, 0.54, -0.2),
        end: dest,
        thickness: 0.13,
        material: railMat,
      ),
    );
  }

  // Animated FunctionCall (amber) & FunctionResponse (emerald) orbs.
  final callOrb = WorldShapes.meshNode(
    name: 'tool_call_orb',
    geometry: IcosphereGeometry(radius: 0.26, subdivisions: 2),
    material: WorldShapes.glow(DeckPalette.amber, strength: 3.4),
    position: vm.Vector3(3.8, 1.5, 1.0),
    shadowMode: ShadowCastingMode.off,
  );
  final respOrb = WorldShapes.meshNode(
    name: 'tool_response_orb',
    geometry: IcosphereGeometry(radius: 0.26, subdivisions: 2),
    material: WorldShapes.glow(DeckPalette.emerald, strength: 3.4),
    position: vm.Vector3(-4.0, 1.5, 0.0),
    shadowMode: ShadowCastingMode.off,
  )..visible = false;
  root.add(callOrb);
  root.add(respOrb);
  handles.toolCallOrb = callOrb;
  handles.toolResponseOrb = respOrb;
}

void _buildProtocolBridges(
  Scene scene,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final root = Node(name: 'district_bridges')
    ..position = SongdoPlan.protocolBridgesCenter;
  scene.add(root);

  // Recessed stone-walled Songdo coastal harbor basin (`21.6 x 17.6` rim,
  // `20.4 x 16.4` calm coastal water recessed 9cm below granite quay walkways).
  final quayWallMat = WorldShapes.darkSlab(const Color(0xFFD6DADF), roughness: 0.78);
  final basinFloorMat = WorldShapes.darkSlab(const Color(0xFF1F384A), roughness: 0.90);
  const rimW = 21.6;
  const rimD = 17.6;
  const wallT = 0.6;
  final quaySnowMat = WorldShapes.pbr(const Color(0xFFF8FBFF), roughness: 0.52);
  for (final s in [-1.0, 1.0]) {
    root.add(
      WorldShapes.meshNode(
        name: 'harbor_quay_z_$s',
        geometry: CuboidGeometry(vm.Vector3(rimW, 0.18, wallT)),
        material: quayWallMat,
        position: vm.Vector3(0, -0.02, s * (rimD - wallT) * 0.5),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'harbor_quay_snow_z_$s',
        geometry: CuboidGeometry(vm.Vector3(rimW, 0.06, wallT + 0.06)),
        material: quaySnowMat,
        position: vm.Vector3(0, 0.10, s * (rimD - wallT) * 0.5),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'harbor_quay_x_$s',
        geometry: CuboidGeometry(vm.Vector3(wallT, 0.18, rimD - wallT * 2)),
        material: quayWallMat,
        position: vm.Vector3(s * (rimW - wallT) * 0.5, -0.02, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'harbor_quay_snow_x_$s',
        geometry: CuboidGeometry(vm.Vector3(wallT + 0.06, 0.06, rimD - wallT * 2)),
        material: quaySnowMat,
        position: vm.Vector3(s * (rimW - wallT) * 0.5, 0.10, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }
  root.add(
    WorldShapes.meshNode(
      name: 'harbor_basin_floor',
      geometry: CuboidGeometry(vm.Vector3(rimW - wallT, 0.04, rimD - wallT)),
      material: basinFloorMat,
      position: vm.Vector3(0, -0.09, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'harbor_water',
      geometry: CuboidGeometry(vm.Vector3(rimW - wallT * 2, 0.05, rimD - wallT * 2)),
      material: WorldShapes.pbr(
        const Color(0xFF2E5E7E),
        metallic: 0.22,
        roughness: 0.07,
      ),
      position: vm.Vector3(0, -0.045, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  final hubPos = vm.Vector3(-3.5, 0.25, -3.5);
  root.add(
    WorldShapes.meshNode(
      name: 'bridges_hub',
      geometry: CylinderGeometry(bottomRadius: 4.5, topRadius: 4.2, height: 0.5),
      material: WorldShapes.darkSlab(_stonePad),
      position: hubPos,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'bridges_hub_tiles',
      geometry: tiledFlatDisc(4.15, tileSize: 3.4, segments: 32),
      material: pbr.plazaTiles,
      position: vm.Vector3(-3.5, 0.515, -3.5),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'bridge_pylon',
      geometry: CuboidGeometry(vm.Vector3(0.6, 7.2, 0.6)),
      material: WorldShapes.darkSlab(_stonePad),
      // Clear of `bridges_hub` (radius 4.5 around -3.5, -3.5) to eliminate overlap.
      position: vm.Vector3(0.9, 3.6, -1.2),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'bridge_pylon_snow',
      geometry: CuboidGeometry(vm.Vector3(0.68, 0.12, 0.68)),
      material: quaySnowMat,
      position: vm.Vector3(0.9, 7.26, -1.2),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  final coordinatorDash = DashMascot.create(
    name: 'coordinator_dash',
    position: vm.Vector3(-3.5, 0.5, -3.5),
    rotY: -0.6,
    scale: 1.35,
    scarfColor: DeckPalette.cyan,
    haloColor: DeckPalette.cyan,
  );
  root.add(coordinatorDash.root);
  handles.agentDashes['coordinator_dash'] = coordinatorDash;

  // Bridge 1: adk_mcp -> MCP Lighthouse Island + mcp_dash.
  final mcpIslandPos = vm.Vector3(5.5, 0.3, -4.2);
  root.add(
    WorldShapes.meshNode(
      name: 'mcp_island',
      geometry: CylinderGeometry(bottomRadius: 3.0, topRadius: 2.7, height: 0.6),
      material: WorldShapes.darkSlab(_plasterBase),
      position: mcpIslandPos,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'mcp_tower',
      geometry: CuboidGeometry(vm.Vector3(1.8, 3.8, 1.8)),
      material: WorldShapes.darkSlab(_stonePad),
      position: mcpIslandPos + vm.Vector3(0.6, 2.2, -0.6),
    ),
  );
  final mcpBeacon = WorldShapes.meshNode(
    name: 'mcp_beacon',
    geometry: SphereGeometry(radius: 0.5),
    material: WorldShapes.pbr(DeckPalette.magenta, metallic: 0.08, roughness: 0.35),
    position: mcpIslandPos + vm.Vector3(0.6, 4.7, -0.6),
  );
  root.add(mcpBeacon);
  handles.mcpBeacon = mcpBeacon;

  final mcpDash = DashMascot.create(
    name: 'mcp_dash',
    position: mcpIslandPos + vm.Vector3(-1.1, 0.3, 0.9),
    rotY: -0.9,
    scale: 1.25,
    scarfColor: DeckPalette.magenta,
    haloColor: DeckPalette.magenta,
  );
  root.add(mcpDash.root);
  handles.agentDashes['mcp_dash'] = mcpDash;

  final cableMat = WorldShapes.darkSlab(_slateStructure);
  root.add(
    WorldShapes.beam(
      name: 'mcp_http_beam',
      start: vm.Vector3(-1.5, 1.8, -3.8),
      end: mcpIslandPos + vm.Vector3(-1.0, 1.8, 0.4),
      thickness: 0.22,
      material: WorldShapes.pbr(DeckPalette.cyan, roughness: 0.48),
    ),
  );
  root.add(
    WorldShapes.beam(
      name: 'mcp_stdio_beam',
      start: vm.Vector3(-1.5, 1.0, -3.0),
      end: mcpIslandPos + vm.Vector3(-1.0, 1.0, 1.1),
      thickness: 0.14,
      material: WorldShapes.pbr(DeckPalette.amber, roughness: 0.48),
    ),
  );
  root.add(
    WorldShapes.beam(
      name: 'pylon_cable_mcp',
      start: vm.Vector3(0.9, 6.8, -1.2),
      end: mcpIslandPos + vm.Vector3(-1.0, 1.8, 0.4),
      thickness: 0.06,
      material: cableMat,
    ),
  );

  // Bridge 2: A2A Gateway -> python_dash & go_dash Islands.
  final a2aTargets = <(String, String, vm.Vector3, Color)>[
    ('python_agent', 'python_dash', vm.Vector3(-4.0, 0.3, 5.2), DeckPalette.indigo),
    ('go_agent', 'go_dash', vm.Vector3(3.8, 0.3, 4.8), DeckPalette.emerald),
  ];
  for (var i = 0; i < a2aTargets.length; i++) {
    final (name, dashId, pos, color) = a2aTargets[i];
    root.add(
      WorldShapes.meshNode(
        name: '${name}_pad',
        geometry: CylinderGeometry(bottomRadius: 2.6, topRadius: 2.3, height: 0.5),
        material: WorldShapes.darkSlab(_plasterBase),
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
        material: WorldShapes.pbr(color, metallic: 0.06, roughness: 0.48),
        position: pos + vm.Vector3(0.8, 1.65, 0.4),
      ),
    );
    root.add(
      WorldShapes.beam(
        name: 'a2a_beam_$i',
        start: vm.Vector3(-3.0, 1.6, -2.5),
        end: pos + vm.Vector3(0, 1.6, 0),
        thickness: 0.18,
        material: WorldShapes.pbr(color, roughness: 0.48),
      ),
    );
    root.add(
      WorldShapes.beam(
        name: 'pylon_cable_$i',
        start: vm.Vector3(0.9, 6.8, -1.2),
        end: pos + vm.Vector3(0, 1.6, 0),
        thickness: 0.06,
        material: cableMat,
      ),
    );
    final a2aDash = DashMascot.create(
      name: dashId,
      position: pos + vm.Vector3(-0.8, 0.25, -0.4),
      rotY: -0.7,
      scale: 1.25,
      scarfColor: color,
      haloColor: color,
    );
    root.add(a2aDash.root);
    handles.agentDashes[dashId] = a2aDash;

    final a2aCourier = DashMascot.create(
      name: 'a2a_courier_$i',
      position: pos + vm.Vector3(0, 2.1, 0),
      scale: 0.88,
      scarfColor: color,
      withHalo: false,
      phaseOffset: i * 1.4,
    )..motionMode = DashMotionMode.fly;
    a2aCourier.propAttach.add(
      WorldShapes.meshNode(
        name: 'a2a_envelope_$i',
        geometry: CuboidGeometry(vm.Vector3(0.30, 0.20, 0.08)),
        material: WorldShapes.darkSlab(const Color(0xFFF8FAFC)),
        position: vm.Vector3(0, 0.46, 0.32),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    root.add(a2aCourier.root);
    handles.a2aCouriers.add(a2aCourier);
  }
}

void _buildEvalLab(
  Scene scene,
  CityAnimationHandles handles,
  CityPbrAssets pbr,
) {
  final root = Node(name: 'district_eval_lab')
    ..position = SongdoPlan.evalLabCenter;
  scene.add(root);

  // Raised architectural laboratory platform (11.2 x 14.6m inside East Avenue lot).
  root.add(
    WorldShapes.meshNode(
      name: 'eval_lab_base',
      geometry: CuboidGeometry(vm.Vector3(11.2, 0.42, 14.6)),
      material: WorldShapes.darkSlab(_stonePad),
      position: vm.Vector3(0, 0.21, 0),
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'eval_lab_tiles_top',
      geometry: tiledFlatRect(10.8, 14.2, tileW: 3.6, tileD: 3.6),
      material: pbr.plazaTiles,
      position: vm.Vector3(0, 0.425, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  root.add(
    WorldShapes.meshNode(
      name: 'eval_lab_border_front',
      geometry: CuboidGeometry(vm.Vector3(11.35, 0.08, 0.16)),
      material: WorldShapes.glow(DeckPalette.emerald, strength: 1.8),
      position: vm.Vector3(0, 0.44, 7.25),
      shadowMode: ShadowCastingMode.off,
    ),
  );

  // Hero Live Evaluation Scoreboard Gantry (north end of the lab).
  final boardGroup = Node(
    name: 'eval_scoreboard_gantry',
    localTransform: trs(vm.Vector3(0.0, 0.42, -4.4), rotY: -0.06),
  );
  final steelMat = WorldShapes.pbr(
    const Color(0xFF94A3B8),
    metallic: 0.65,
    roughness: 0.28,
  );
  for (final px in <double>[-3.25, 3.25]) {
    boardGroup.add(
      WorldShapes.meshNode(
        name: 'eval_board_pillar_$px',
        geometry: CylinderGeometry(
          bottomRadius: 0.16,
          topRadius: 0.14,
          height: 3.9,
          radialSegments: 14,
        ),
        material: steelMat,
        position: vm.Vector3(px, 1.95, 0),
      ),
    );
  }
  boardGroup.add(
    WorldShapes.meshNode(
      name: 'eval_board_frame',
      geometry: CuboidGeometry(vm.Vector3(7.2, 4.05, 0.24)),
      material: WorldShapes.darkSlab(const Color(0xFF0F172A), metallic: 0.4, roughness: 0.35),
      position: vm.Vector3(0, 3.85, 0),
    ),
  );
  boardGroup.add(
    WorldShapes.meshNode(
      name: 'eval_board_snow',
      geometry: CuboidGeometry(vm.Vector3(7.28, 0.14, 0.32)),
      material: WorldShapes.pbr(const Color(0xFFF8FBFF), roughness: 0.52),
      position: vm.Vector3(0, 5.94, 0),
      shadowMode: ShadowCastingMode.off,
    ),
  );
  final evalBoard = EvalBoardDisplay();
  handles.evalBoardDisplay = evalBoard;
  boardGroup.add(
    Node(
      name: 'eval_board_screen',
      localTransform: trs(vm.Vector3(0, 3.85, 0.14)),
      mesh: Mesh(
        EvalBoardDisplay.buildBoardQuad(6.8, 3.82),
        evalBoard.screenMaterial,
      ),
    )..shadowCastingMode = ShadowCastingMode.off,
  );
  root.add(boardGroup);

  // Left Zone: 4 Physical 3D Metric Bar Pillars on a dark glass plinth.
  root.add(
    WorldShapes.meshNode(
      name: 'eval_metric_plinth',
      geometry: CuboidGeometry(vm.Vector3(4.2, 0.22, 3.4)),
      material: WorldShapes.darkSlab(const Color(0xFF1E293B), metallic: 0.35, roughness: 0.35),
      position: vm.Vector3(-2.8, 0.53, 1.0),
    ),
  );
  const metricSpecs = <(double height, Color color, double dx, double dz)>[
    (3.1, DeckPalette.cyan, -3.9, 0.6),
    (2.65, DeckPalette.emerald, -3.15, 1.15),
    (2.25, DeckPalette.indigo, -2.4, 0.75),
    (2.85, DeckPalette.amber, -1.65, 1.25),
  ];
  for (var i = 0; i < metricSpecs.length; i++) {
    final (h, color, mx, mz) = metricSpecs[i];
    final bar = WorldShapes.meshNode(
      name: 'eval_metric_bar_$i',
      geometry: CuboidGeometry(vm.Vector3(0.56, h, 0.56)),
      material: WorldShapes.pbr(color, metallic: 0.2, roughness: 0.32),
      position: vm.Vector3(mx, 0.64 + h * 0.5, mz),
    );
    root.add(bar);
    handles.evalMetricBars.add(bar);
    root.add(
      WorldShapes.meshNode(
        name: 'eval_metric_cap_$i',
        geometry: CuboidGeometry(vm.Vector3(0.62, 0.12, 0.62)),
        material: WorldShapes.glow(color, strength: 2.2),
        position: vm.Vector3(mx, 0.64 + h + 0.06, mz),
        shadowMode: ShadowCastingMode.off,
      ),
    );
  }

  // Right Zone: 5 Multi-Run Test Pods (`Run #1 .. #5` for pass@k / pass^k).
  root.add(
    WorldShapes.meshNode(
      name: 'eval_pods_base',
      geometry: CuboidGeometry(vm.Vector3(4.8, 0.18, 4.4)),
      material: WorldShapes.darkSlab(const Color(0xFF1E293B), metallic: 0.35, roughness: 0.4),
      position: vm.Vector3(2.3, 0.51, 1.4),
    ),
  );
  for (var r = 0; r < 5; r++) {
    final angle = -0.85 + r * 0.425;
    final px = 2.3 + math.sin(angle) * 1.65;
    final pz = 1.65 - math.cos(angle) * 1.05 + (r.isEven ? 0.55 : -0.15);
    final podColor = r == 3 ? DeckPalette.amber : DeckPalette.emerald;
    root.add(
      WorldShapes.meshNode(
        name: 'eval_run_pad_$r',
        geometry: CylinderGeometry(
          bottomRadius: 0.52,
          topRadius: 0.46,
          height: 0.22,
          radialSegments: 16,
        ),
        material: WorldShapes.darkSlab(_plasterBase),
        position: vm.Vector3(px, 0.71, pz),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'eval_run_ring_$r',
        geometry: TorusGeometry(radius: 0.48, tubeRadius: 0.045, radialSegments: 16),
        material: WorldShapes.glow(podColor, strength: 2.3),
        position: vm.Vector3(px, 0.83, pz),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    final orb = WorldShapes.meshNode(
      name: 'eval_run_orb_$r',
      geometry: IcosphereGeometry(radius: 0.24, subdivisions: 2),
      material: WorldShapes.glow(podColor, strength: 2.8),
      position: vm.Vector3(px, 1.65, pz),
      shadowMode: ShadowCastingMode.off,
    );
    root.add(orb);
    handles.evalRunOrbs.add(orb);
  }

  // Named Eval & Judge Dash Mascots inspecting the test pods and scoreboard.
  final evalDash = DashMascot.create(
    name: 'eval_dash',
    position: vm.Vector3(-0.3, 0.44, 2.2),
    rotY: 0.18,
    scale: 1.32,
    scarfColor: DeckPalette.emerald,
    haloColor: DeckPalette.emerald,
  );
  root.add(evalDash.root);
  handles.agentDashes['eval_dash'] = evalDash;

  final judgeDash = DashMascot.create(
    name: 'judge_dash',
    position: vm.Vector3(3.7, 0.44, -1.6),
    rotY: -0.35,
    scale: 1.18,
    scarfColor: DeckPalette.indigo,
    haloColor: DeckPalette.cyan,
  );
  root.add(judgeDash.root);
  handles.agentDashes['judge_dash'] = judgeDash;
}
