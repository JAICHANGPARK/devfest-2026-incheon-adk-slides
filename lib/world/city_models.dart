import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'districts.dart';
import 'math_helpers.dart';

/// Tree species sculpted in `assets/models/tree_*.glb` (`trunk` + `crown`).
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

  /// Populates [scene] with instanced trees, bushes, street lamps, and benches
  /// collected inside [handles].
  Future<void> populate(Scene scene, CityAnimationHandles handles) async {
    try {
      final treePartsList = await Future.wait(
        CityTreeKind.values.map(
          (k) => _loadParts('assets/models/tree_${k.file}.glb'),
        ),
      );
      final bushParts = await _loadParts('assets/models/tree_bush.glb');
      final lampParts = await _loadParts('assets/models/lamp_street.glb');
      final benchParts = await _loadParts('assets/models/park_bench.glb');

      final container = Node(name: 'city_instanced_models');
      scene.add(container);

      // 1. Sculpted multi-species city trees (cast crisp sunlight shadows).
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

      // 2. Sculpted park shrubs & border hedges.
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

      // 3. Gooseneck boulevard street lamps.
      if (handles.lampPlacements.isNotEmpty) {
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
