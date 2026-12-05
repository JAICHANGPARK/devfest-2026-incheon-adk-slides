import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'districts.dart';
import 'glb_catalog.dart';
import 'math_helpers.dart';

/// Tree species rendered in the city parklands and boulevards.
enum CityTreeKind {
  zelkova('zelkova'),
  ginkgo('ginkgo'),
  sakura('sakura'),
  pine('pine');

  const CityTreeKind(this.file);
  final String file;
}

/// World-space placement record for one instanced city tree.
class TreePlacement {
  const TreePlacement(
    this.kind,
    this.pos, {
    this.rotY = 0.0,
    this.scale = 1.0,
    this.shade = 1.0,
  });

  final CityTreeKind kind;
  final vm.Vector3 pos;
  final double rotY;
  final double scale;
  final double shade;
}

/// World-space placement record for an instanced shrub, street lamp, or bench.
class PropPlacement {
  const PropPlacement(this.pos, {this.rotY = 0.0, this.scale = 1.0});

  final vm.Vector3 pos;
  final double rotY;
  final double scale;
}

/// World-space placement record for any curated `.glb` prop, building, flower,
/// rooftop detail, or streetscape fixture rendered via GPU instancing.
class GlbPropPlacement {
  const GlbPropPlacement(
    this.asset,
    this.pos, {
    this.rotY = 0.0,
    this.scale = 1.0,
    this.scaleVec,
    this.castShadow = true,
  });

  final String asset;
  final vm.Vector3 pos;
  final double rotY;
  final double scale;
  final vm.Vector3? scaleVec;
  final bool castShadow;
}

/// Loads sculpted GLB city props (`tree_*.glb`, `lamp_street.glb`,
/// `park_bench.glb`, `gym_*.glb`) and renders them via GPU instancing.
class CityModelAssets {
  static final Map<String, Future<Map<String, MeshData>>> _partsCache =
      <String, Future<Map<String, MeshData>>>{};

  static final PhysicallyBasedMaterial _barkMat = PhysicallyBasedMaterial()
    ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0)
    ..metallicFactor = 0.0
    ..roughnessFactor = 0.92;

  static final PhysicallyBasedMaterial _foliageMat = PhysicallyBasedMaterial()
    ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0)
    ..metallicFactor = 0.0
    ..roughnessFactor = 0.78;

  static final PhysicallyBasedMaterial _ironMat = PhysicallyBasedMaterial()
    ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0)
    ..metallicFactor = 0.65
    ..roughnessFactor = 0.38;

  static final PhysicallyBasedMaterial _woodMat = PhysicallyBasedMaterial()
    ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0)
    ..metallicFactor = 0.02
    ..roughnessFactor = 0.68;

  static final PhysicallyBasedMaterial _lampGlowMat = PhysicallyBasedMaterial()
    ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0)
    ..metallicFactor = 0.0
    ..roughnessFactor = 0.25
    ..emissiveFactor = linColor(const Color(0xFFFFE4B5), 1.0)
    ..emissiveStrength = 0.45;

  static final PhysicallyBasedMaterial _chromeMat = PhysicallyBasedMaterial()
    ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0)
    ..metallicFactor = 0.85
    ..roughnessFactor = 0.25;

  static final PhysicallyBasedMaterial _plateMat = PhysicallyBasedMaterial()
    ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0)
    ..metallicFactor = 0.08
    ..roughnessFactor = 0.55;

  /// Adjusts instanced street-lamp bulb glow for [nightFactor] (`0.0` day -> `1.0` night).
  void setNightGlow(double nightFactor) {
    final n = nightFactor.clamp(0.0, 1.0);
    _lampGlowMat.emissiveStrength = 0.35 + 3.2 * n;
  }

  static Future<Map<String, MeshData>> _loadParts(String asset) {
    return _partsCache[asset] ??= () async {
      final root = await Node.fromGlbAsset(asset);
      final out = <String, MeshData>{};
      void walk(Node n) {
        if (n.mesh != null) {
          out[n.name] = n.extractMeshData(transform: n.globalTransform);
        }
        for (final child in n.children) {
          walk(child);
        }
      }

      walk(root);
      return out;
    }();
  }

  /// Populates [scene] with instanced trees, bushes, street lamps, benches,
  /// village/commercial GLB buildings, rooftop details, and park flora.
  Future<void> populate(
    Scene scene,
    CityAnimationHandles handles, [
    GlbCatalog? catalog,
  ]) async {
    try {
      final lampParts = await _loadParts('assets/models/lamp_street.glb');
      final benchParts = await _loadParts('assets/models/park_bench.glb');

      final container = Node(name: 'city_instanced_models');
      scene.add(container);

      // 1 & 2. Sculpted trees & bushes: prefer multi-material Kenney Nature GLBs when catalog provided.
      if (catalog != null) {
        await _populateNatureTreesAndBushes(container, handles, catalog);
        await _populateGlbPropBatches(container, handles.glbProps, catalog);
      } else {
        await _populateLegacyTreesAndBushes(container, handles);
      }

      // 3. Sculpted Korean holiday gooseneck street lamps (`custom_korean_lamp.glb` fallback `lamp_street.glb`).
      if (handles.lampPlacements.isNotEmpty) {
        final customLampSlices = catalog != null
            ? await catalog.extractInstancedPrimitives(
                'assets/models/custom_korean_lamp.glb',
              )
            : const <GlbPrimitiveSlice>[];
        if (customLampSlices.isNotEmpty) {
          for (var sIdx = 0; sIdx < customLampSlices.length; sIdx++) {
            final slice = customLampSlices[sIdx];
            final mat = slice.material;
            final isGlow =
                mat is PhysicallyBasedMaterial && mat.emissiveFactor.length > 0.4;
            final inst = InstancedMesh(
              geometry: slice.geometry,
              material: isGlow ? _lampGlowMat : mat,
              cullInstances: true,
            );
            for (final p in handles.lampPlacements) {
              inst.addInstance(
                trs(p.pos, rotY: p.rotY, scale: vm.Vector3.all(p.scale)) *
                    slice.localTransform,
              );
            }
            container.add(
              Node(name: 'inst_custom_lamp_$sIdx')
                ..shadowCastingMode =
                    isGlow ? ShadowCastingMode.off : ShadowCastingMode.on
                ..addComponent(InstancedMeshComponent(inst)),
            );
          }
        } else {
          _addInstancedProps(
            container,
            namePrefix: 'inst_lamp',
            parts: lampParts,
            placements: handles.lampPlacements,
            materials: <String, PhysicallyBasedMaterial>{
              'pole': _ironMat,
              'glow': _lampGlowMat,
            },
            castShadow: true,
          );
        }
      }

      // 4. Cast-iron & slatted cedar park benches.
      if (handles.benchPlacements.isNotEmpty) {
        _addInstancedProps(
          container,
          namePrefix: 'inst_bench',
          parts: benchParts,
          placements: handles.benchPlacements,
          materials: <String, PhysicallyBasedMaterial>{
            'frame': _ironMat,
            'wood': _woodMat,
          },
          castShadow: true,
        );
      }
    } catch (error) {
      debugPrint('CityModelAssets: failed to populate city GLBs ($error)');
    }
  }

  Future<void> _populateNatureTreesAndBushes(
    Node container,
    CityAnimationHandles handles,
    GlbCatalog catalog,
  ) async {
    const specs = <(CityTreeKind kind, String asset, double baseScale, double minYOffset)>[
      (CityTreeKind.zelkova, 'assets/models/nat_tree_detailed.glb', 3.8, 0.19),
      (CityTreeKind.sakura, 'assets/models/nat_tree_oak.glb', 3.7, 0.185),
      (CityTreeKind.ginkgo, 'assets/models/nat_tree_fall.glb', 3.2, 0.16),
      (CityTreeKind.pine, 'assets/models/nat_tree_pine.glb', 3.2, 0.16),
    ];

    final slicesList = await Future.wait(
      specs.map((s) => catalog.extractInstancedPrimitives(s.$2)),
    );
    for (var i = 0; i < specs.length; i++) {
      final (kind, _, baseScale, yOff) = specs[i];
      final placements = handles.treePlacements
          .where((p) => p.kind == kind)
          .toList(growable: false);
      if (placements.isEmpty) continue;

      final slices = slicesList[i];
      for (var sIdx = 0; sIdx < slices.length; sIdx++) {
        final slice = slices[sIdx];
        var mat = slice.material;
        var isFoliage = false;
        if (mat is PhysicallyBasedMaterial) {
          final c = mat.baseColorFactor;
          // Detect canopy foliage vs wood bark cleanly to tint sakura pink & ginkgo gold.
          final looksGreenCanopy = c.g > c.r * 1.15;
          final looksAutumnLeaf = c.r > 0.78 && c.g < 0.72;
          isFoliage = looksGreenCanopy || looksAutumnLeaf;
          if (kind == CityTreeKind.sakura && looksGreenCanopy) {
            mat = PhysicallyBasedMaterial()
              ..baseColorFactor = linColor(const Color(0xFFF6A5C0), 1.0)
              ..metallicFactor = 0.0
              ..roughnessFactor = 0.80;
          } else if (kind == CityTreeKind.ginkgo && looksAutumnLeaf) {
            mat = PhysicallyBasedMaterial()
              ..baseColorFactor = linColor(const Color(0xFFF5C542), 1.0)
              ..metallicFactor = 0.0
              ..roughnessFactor = 0.78;
          } else if (kind == CityTreeKind.zelkova && looksGreenCanopy) {
            mat = PhysicallyBasedMaterial()
              ..baseColorFactor = linColor(const Color(0xFF47A85C), 1.0)
              ..metallicFactor = 0.0
              ..roughnessFactor = 0.80;
          }
        }
        final inst = InstancedMesh(
          geometry: slice.geometry,
          material: mat,
          cullInstances: false,
        );
        for (final p in placements) {
          final sc = p.scale * baseScale;
          final pos = vm.Vector3(p.pos.x, p.pos.y + yOff * p.scale, p.pos.z);
          final m = trs(pos, rotY: p.rotY, scale: vm.Vector3.all(sc)) *
              slice.localTransform;
          final shade = isFoliage ? p.shade : 1.0;
          inst.addInstance(
            m,
            color: vm.Vector4(shade, shade, shade, 1.0),
          );
        }
        container.add(
          Node(name: 'inst_nat_tree_${kind.file}_$sIdx')
            ..addComponent(InstancedMeshComponent(inst)),
        );
      }
    }

    if (handles.bushPlacements.isNotEmpty) {
      final bushSlices =
          await catalog.extractInstancedPrimitives('assets/models/nat_bush.glb');
      for (var sIdx = 0; sIdx < bushSlices.length; sIdx++) {
        final slice = bushSlices[sIdx];
        final mat = slice.material is PhysicallyBasedMaterial
            ? (PhysicallyBasedMaterial()
                ..baseColorFactor = linColor(const Color(0xFF4D8B55), 1.0)
                ..metallicFactor = 0.0
                ..roughnessFactor = 0.84)
            : slice.material;
        final inst = InstancedMesh(
          geometry: slice.geometry,
          material: mat,
          cullInstances: false,
        );
        for (var i = 0; i < handles.bushPlacements.length; i++) {
          final p = handles.bushPlacements[i];
          const baseScale = 2.15;
          final pos = vm.Vector3(
            p.pos.x,
            p.pos.y + 0.107 * p.scale,
            p.pos.z,
          );
          final m = trs(pos, rotY: p.rotY, scale: vm.Vector3.all(p.scale * baseScale)) *
              slice.localTransform;
          final shade = 0.88 + (i % 4) * 0.04;
          inst.addInstance(m, color: vm.Vector4(shade, shade, shade, 1.0));
        }
        container.add(
          Node(name: 'inst_nat_bush_$sIdx')
            ..addComponent(InstancedMeshComponent(inst)),
        );
      }
    }
  }

  Future<void> _populateGlbPropBatches(
    Node container,
    List<GlbPropPlacement> props,
    GlbCatalog catalog,
  ) async {
    if (props.isEmpty) return;
    final byAsset = <String, List<GlbPropPlacement>>{};
    for (final p in props) {
      byAsset.putIfAbsent(p.asset, () => <GlbPropPlacement>[]).add(p);
    }

    final assetKeys = byAsset.keys.toList(growable: false);
    final slicesList = await Future.wait(
      assetKeys.map((a) => catalog.extractInstancedPrimitives(a)),
    );

    for (var aIdx = 0; aIdx < assetKeys.length; aIdx++) {
      final asset = assetKeys[aIdx];
      final list = byAsset[asset]!;
      final slices = slicesList[aIdx];
      final safeTag = asset.split('/').last.replaceAll('.glb', '');

      for (var sIdx = 0; sIdx < slices.length; sIdx++) {
        final slice = slices[sIdx];
        final inst = InstancedMesh(
          geometry: slice.geometry,
          material: slice.material,
          cullInstances: false,
        );
        var anyShadow = false;
        for (final p in list) {
          if (p.castShadow) anyShadow = true;
          final sc = p.scaleVec ?? vm.Vector3.all(p.scale);
          final m = trs(p.pos, rotY: p.rotY, scale: sc) * slice.localTransform;
          inst.addInstance(m);
        }
        final node = Node(name: 'inst_glb_${safeTag}_$sIdx')
          ..addComponent(InstancedMeshComponent(inst))
          ..shadowCastingMode =
              anyShadow ? ShadowCastingMode.on : ShadowCastingMode.off;
        container.add(node);
      }
    }
  }

  Future<void> _populateLegacyTreesAndBushes(
    Node container,
    CityAnimationHandles handles,
  ) async {
    final treePartsList = await Future.wait(
      CityTreeKind.values.map(
        (k) => _loadParts('assets/models/tree_${k.file}.glb'),
      ),
    );
    final bushParts = await _loadParts('assets/models/tree_bush.glb');

    for (var i = 0; i < CityTreeKind.values.length; i++) {
      final kind = CityTreeKind.values[i];
      final placements = handles.treePlacements
          .where((p) => p.kind == kind)
          .toList(growable: false);
      if (placements.isEmpty) continue;

      final parts = treePartsList[i];
      final trunkData = parts['trunk'];
      final crownData = parts['crown'];
      if (trunkData != null) {
        final trunks = InstancedMesh(
          geometry: MeshGeometry.fromMeshData(trunkData),
          material: _barkMat,
          cullInstances: true,
        );
        for (final p in placements) {
          trunks.addInstance(
            trs(p.pos, rotY: p.rotY, scale: vm.Vector3.all(p.scale)),
          );
        }
        container.add(
          Node(name: 'inst_tree_${kind.file}_trunks')
            ..addComponent(InstancedMeshComponent(trunks)),
        );
      }
      if (crownData != null) {
        final crowns = InstancedMesh(
          geometry: MeshGeometry.fromMeshData(crownData),
          material: _foliageMat,
          cullInstances: true,
        );
        for (final p in placements) {
          crowns.addInstance(
            trs(p.pos, rotY: p.rotY, scale: vm.Vector3.all(p.scale)),
            color: vm.Vector4(p.shade, p.shade, p.shade, 1.0),
          );
        }
        container.add(
          Node(name: 'inst_tree_${kind.file}_crowns')
            ..addComponent(InstancedMeshComponent(crowns)),
        );
      }
    }

    if (handles.bushPlacements.isNotEmpty && bushParts['crown'] != null) {
      final bushes = InstancedMesh(
        geometry: MeshGeometry.fromMeshData(bushParts['crown']!),
        material: _foliageMat,
        cullInstances: true,
      );
      for (var i = 0; i < handles.bushPlacements.length; i++) {
        final p = handles.bushPlacements[i];
        final shade = 0.88 + (i % 4) * 0.04;
        bushes.addInstance(
          trs(p.pos, rotY: p.rotY, scale: vm.Vector3.all(p.scale)),
          color: vm.Vector4(shade, shade, shade, 1.0),
        );
      }
      container.add(
        Node(name: 'inst_city_bushes')
          ..addComponent(InstancedMeshComponent(bushes)),
      );
    }
  }

  static void _addInstancedProps(
    Node parent, {
    required String namePrefix,
    required Map<String, MeshData> parts,
    required List<PropPlacement> placements,
    required Map<String, PhysicallyBasedMaterial> materials,
    required bool castShadow,
  }) {
    for (final MapEntry(:key, :value) in parts.entries) {
      final mat = materials[key] ?? _ironMat;
      final inst = InstancedMesh(
        geometry: MeshGeometry.fromMeshData(value),
        material: mat,
        cullInstances: true,
      );
      for (final p in placements) {
        inst.addInstance(
          trs(p.pos, rotY: p.rotY, scale: vm.Vector3.all(p.scale)),
        );
      }
      final node = Node(name: '${namePrefix}_$key')
        ..addComponent(InstancedMeshComponent(inst));
      node.shadowCastingMode =
          castShadow && key != 'glow' ? ShadowCastingMode.on : ShadowCastingMode.off;
      parent.add(node);
    }
  }

  /// Builds a freshly loaded 3D Olympic barbell node (`gym_barbell.glb`).
  Future<Node?> loadBarbellNode() async {
    try {
      final parts = await _loadParts('assets/models/gym_barbell.glb');
      final node = Node(name: 'gym_barbell');
      if (parts['metal'] case final m?) {
        node.add(
          Node(
            name: 'gym_barbell_metal',
            mesh: Mesh(MeshGeometry.fromMeshData(m), _chromeMat),
          ),
        );
      }
      if (parts['plates'] case final p?) {
        node.add(
          Node(
            name: 'gym_barbell_plates',
            mesh: Mesh(MeshGeometry.fromMeshData(p), _plateMat),
          ),
        );
      }
      return node;
    } catch (error) {
      debugPrint('CityModelAssets: failed to load barbell ($error)');
      return null;
    }
  }

  /// Builds a freshly loaded 3D hex dumbbell node (`gym_dumbbell.glb`).
  Future<Node?> loadDumbbellNode() async {
    try {
      final parts = await _loadParts('assets/models/gym_dumbbell.glb');
      final node = Node(name: 'gym_dumbbell');
      if (parts['metal'] case final m?) {
        node.add(
          Node(
            name: 'gym_dumbbell_metal',
            mesh: Mesh(MeshGeometry.fromMeshData(m), _chromeMat),
          ),
        );
      }
      if (parts['plates'] case final p?) {
        node.add(
          Node(
            name: 'gym_dumbbell_plates',
            mesh: Mesh(MeshGeometry.fromMeshData(p), _plateMat),
          ),
        );
      }
      return node;
    } catch (error) {
      debugPrint('CityModelAssets: failed to load dumbbell ($error)');
      return null;
    }
  }

  /// Builds a city vehicle node from [asset] (`body`, `glass`, `wheels`),
  /// optionally tinting the `body` paint with [paintTint].
  Future<Node?> loadVehicleNode(
    String asset, {
    required String name,
    Color? paintTint,
  }) async {
    try {
      final parts = await _loadParts(asset);
      final bodyMat = PhysicallyBasedMaterial()
        ..baseColorFactor = paintTint != null
            ? linColor(paintTint, 1.0)
            : vm.Vector4(1.0, 1.0, 1.0, 1.0)
        ..metallicFactor = 0.22
        ..roughnessFactor = 0.34;
      final glassMat = PhysicallyBasedMaterial()
        ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0)
        ..metallicFactor = 0.65
        ..roughnessFactor = 0.14;
      final wheelMat = PhysicallyBasedMaterial()
        ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0)
        ..metallicFactor = 0.08
        ..roughnessFactor = 0.78;

      final node = Node(name: name);
      if (parts['body'] case final b?) {
        node.add(
          Node(
            name: '${name}_body',
            mesh: Mesh(MeshGeometry.fromMeshData(b), bodyMat),
          ),
        );
      }
      if (parts['glass'] case final g?) {
        node.add(
          Node(
            name: '${name}_glass',
            mesh: Mesh(MeshGeometry.fromMeshData(g), glassMat),
          )..shadowCastingMode = ShadowCastingMode.off,
        );
      }
      if (parts['wheels'] case final w?) {
        node.add(
          Node(
            name: '${name}_wheels',
            mesh: Mesh(MeshGeometry.fromMeshData(w), wheelMat),
          )..shadowCastingMode = ShadowCastingMode.off,
        );
      }
      return node;
    } catch (error) {
      debugPrint('CityModelAssets: failed to load vehicle $asset ($error)');
      return null;
    }
  }
}
