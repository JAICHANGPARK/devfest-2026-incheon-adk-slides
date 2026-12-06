import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'math_helpers.dart';

/// Cached geometry + material slice extracted from an imported `.glb` node tree.
class GlbPrimitiveSlice {
  const GlbPrimitiveSlice({
    required this.geometry,
    required this.material,
    required this.localTransform,
    required this.materialName,
  });

  final Geometry geometry;
  final Material material;
  final vm.Matrix4 localTransform;
  final String materialName;
}

/// Shared loader, unlit-to-PBR material upgrader, and GPU template cache for
/// sculpted CC0 `.glb` assets under `assets/models/`.
class GlbCatalog {
  GlbCatalog();

  /// Complete manifest of all curated Data Center, city, vehicle, nature,
  /// cafe, and prop `.glb` assets bundled under `assets/models/`.
  static const List<String> bundledAssets = <String>[
    // Data Center hardware & sculpted 42U GPU Server Rack
    'assets/models/dc_server_rack.glb',
    'assets/models/dc_terminal.glb',
    'assets/models/dc_console_wide.glb',
    'assets/models/dc_display_wall.glb',
    'assets/models/dc_pipe.glb',
    'assets/models/dc_pipe_bend.glb',
    'assets/models/dc_floor_panel.glb',
    'assets/models/dc_wall_detail.glb',
    'assets/models/dc_chair.glb',
    'assets/models/dc_desk.glb',
    // City Traffic Vehicles
    'assets/models/car_sedan.glb',
    'assets/models/car_taxi.glb',
    'assets/models/car_suv.glb',
    'assets/models/car_hatchback.glb',
    'assets/models/car_van.glb',
    'assets/models/car_delivery.glb',
    'assets/models/car_police.glb',
    'assets/models/car_ambulance.glb',
    // Village / Commercial Buildings & Rooftop / Streetscape Details
    'assets/models/bldg_suburban_a.glb',
    'assets/models/bldg_suburban_b.glb',
    'assets/models/bldg_suburban_c.glb',
    'assets/models/bldg_commercial_a.glb',
    'assets/models/bldg_commercial_b.glb',
    'assets/models/bldg_commercial_c.glb',
    'assets/models/prop_roof_tank.glb',
    'assets/models/prop_chimney.glb',
    'assets/models/prop_awning.glb',
    'assets/models/prop_parasol.glb',
    'assets/models/prop_dumpster.glb',
    'assets/models/prop_barrier.glb',
    // Sculpted Nature (Trees, Bushes, Flowers)
    'assets/models/nat_tree_detailed.glb',
    'assets/models/nat_tree_oak.glb',
    'assets/models/nat_tree_fall.glb',
    'assets/models/nat_tree_pine.glb',
    'assets/models/nat_bush.glb',
    'assets/models/nat_flower_purple.glb',
    'assets/models/nat_flower_yellow.glb',
    // Furniture & Cafe Food Props
    'assets/models/furn_chair_desk.glb',
    'assets/models/furn_chair_cafe.glb',
    'assets/models/furn_table_round.glb',
    'assets/models/furn_coffee_machine.glb',
    'assets/models/furn_potted_plant.glb',
    'assets/models/furn_plant_small.glb',
    'assets/models/furn_trashcan.glb',
    'assets/models/food_cup_coffee.glb',
    'assets/models/food_croissant.glb',
    // Procedural Sculpted Holiday & Korean Streetscape Assets (`tool/glb_gen/generate_custom_glbs.py`)
    'assets/models/custom_christmas_tree.glb',
    'assets/models/custom_snowman.glb',
    'assets/models/custom_korean_lamp.glb',
    'assets/models/custom_holiday_arch.glb',
  ];

  final Map<String, Future<Node?>> _templates = <String, Future<Node?>>{};

  /// Preloads all [assets] in parallel into the shared GPU template cache.
  Future<void> preloadAll([Iterable<String> assets = bundledAssets]) async {
    await Future.wait<void>(
      assets.map((asset) => _loadTemplate(asset).then((_) {})),
    );
  }

  /// Instantiates a positioned clone of [asset] with preserved embedded PBR
  /// materials and optional [tintFactor] paint override.
  Future<Node?> instantiate(
    String asset, {
    required String name,
    vm.Vector3? position,
    double rotY = 0.0,
    double rotX = 0.0,
    double rotZ = 0.0,
    double scale = 1.0,
    vm.Vector3? scaleVec,
    bool castShadow = true,
    Color? tintFactor,
  }) async {
    final template = await _loadTemplate(asset);
    if (template == null) return null;

    final clone = template.clone(recursive: true);
    final wrapper = Node(
      name: name,
      localTransform: trs(
        position ?? vm.Vector3.zero(),
        rotX: rotX,
        rotY: rotY,
        rotZ: rotZ,
        scale: scaleVec ?? vm.Vector3.all(scale),
      ),
    );
    wrapper.add(clone);

    final linTint = tintFactor != null ? linColor(tintFactor, 1.0) : null;
    _walkNodes(clone, (node) {
      node.shadowCastingMode =
          castShadow ? ShadowCastingMode.on : ShadowCastingMode.off;
      final mesh = node.mesh;
      if (mesh == null) return;
      for (final prim in mesh.primitives) {
        if (linTint != null && prim.material is PhysicallyBasedMaterial) {
          final pbr = prim.material as PhysicallyBasedMaterial;
          final copy = _copyPbr(pbr)..baseColorFactor = linTint;
          prim.material = copy;
        }
      }
    });
    return wrapper;
  }

  /// Returns every `(geometry, material, localTransform)` primitive slice inside
  /// [asset] so large populations (trees, shrubs, flowers, buildings) can render
  /// cleanly via GPU `InstancedMesh` while keeping embedded textures & PBR maps.
  Future<List<GlbPrimitiveSlice>> extractInstancedPrimitives(
    String asset,
  ) async {
    final template = await _loadTemplate(asset);
    if (template == null) return const <GlbPrimitiveSlice>[];

    final slices = <GlbPrimitiveSlice>[];
    void visit(Node n, vm.Matrix4 parentWorld) {
      final world = parentWorld * n.localTransform;
      final mesh = n.mesh;
      if (mesh != null) {
        for (final prim in mesh.primitives) {
          slices.add(
            GlbPrimitiveSlice(
              geometry: prim.geometry,
              material: prim.material,
              localTransform: world.clone(),
              materialName: prim.material.runtimeType.toString(),
            ),
          );
        }
      }
      for (final child in n.children) {
        visit(child, world);
      }
    }

    visit(template, vm.Matrix4.identity());
    return slices;
  }

  Future<Node?> _loadTemplate(String asset) {
    return _templates[asset] ??= () async {
      try {
        final root = await Node.fromGlbAsset(asset);
        _upgradeMaterialsToPbr(root, asset);
        return root;
      } catch (error) {
        debugPrint('GlbCatalog: failed to load $asset ($error)');
        return null;
      }
    }();
  }

  /// Normalizes PBR material properties of [mat] for [assetPath] toward a
  /// cohesive matte cartoon/webtoon look, fixing UniGLTF exports that set
  /// `metallicFactor = 1.0` on nature foliage, bushes, and flowers.
  static void normalizeCartoonMaterial(
    PhysicallyBasedMaterial mat,
    String assetPath,
  ) {
    final file = assetPath.split('/').last.toLowerCase();
    if (file.startsWith('nat_') || file.startsWith('tree_')) {
      mat
        ..metallicFactor = 0.0
        ..roughnessFactor = math.max(mat.roughnessFactor, 0.86);
      return;
    }
    if (file.startsWith('bldg_') ||
        file.startsWith('furn_') ||
        file.startsWith('food_') ||
        file.startsWith('prop_') ||
        file == 'park_bench.glb') {
      mat
        ..metallicFactor = 0.0
        ..roughnessFactor = math.max(mat.roughnessFactor, 0.82);
      return;
    }
    if (file.startsWith('car_') || file.startsWith('vehicle_')) {
      mat
        ..metallicFactor = 0.0
        ..roughnessFactor = mat.roughnessFactor.clamp(0.55, 0.72);
    }
  }

  static void _upgradeMaterialsToPbr(Node root, String assetPath) {
    _walkNodes(root, (node) {
      final mesh = node.mesh;
      if (mesh == null) return;
      for (final prim in mesh.primitives) {
        final mat = prim.material;
        if (mat is UnlitMaterial) {
          final pbr = PhysicallyBasedMaterial(
            baseColorTexture: mat.baseColorTexture,
          )
            ..baseColorFactor = mat.baseColorFactor.clone()
            ..metallicFactor = 0.0
            ..roughnessFactor = 0.84
            ..alphaMode = mat.alphaMode
            ..baseColorTextureTransform = mat.baseColorTextureTransform
            ..baseColorTextureTexCoord = mat.baseColorTextureTexCoord;
          normalizeCartoonMaterial(pbr, assetPath);
          prim.material = pbr;
        } else if (mat is PhysicallyBasedMaterial) {
          normalizeCartoonMaterial(mat, assetPath);
        }
      }
    });
  }

  static PhysicallyBasedMaterial _copyPbr(PhysicallyBasedMaterial src) =>
      PhysicallyBasedMaterial(
        baseColorTexture: src.baseColorTexture,
        metallicRoughnessTexture: src.metallicRoughnessTexture,
        normalTexture: src.normalTexture,
        occlusionTexture: src.occlusionTexture,
        emissiveTexture: src.emissiveTexture,
      )
        ..baseColorFactor = src.baseColorFactor.clone()
        ..metallicFactor = src.metallicFactor
        ..roughnessFactor = src.roughnessFactor
        ..normalScale = src.normalScale
        ..occlusionStrength = src.occlusionStrength
        ..emissiveFactor = src.emissiveFactor.clone()
        ..emissiveStrength = src.emissiveStrength
        ..alphaMode = src.alphaMode
        ..alphaCutoff = src.alphaCutoff
        ..doubleSided = src.doubleSided
        ..baseColorTextureTransform = src.baseColorTextureTransform
        ..baseColorTextureTexCoord = src.baseColorTextureTexCoord;

  static void _walkNodes(Node node, void Function(Node) visitor) {
    visitor(node);
    for (final child in node.children) {
      _walkNodes(child, visitor);
    }
  }
}
