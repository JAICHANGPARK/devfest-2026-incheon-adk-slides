import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'math_helpers.dart';

/// Shared Poly Haven CC0 PBR surface materials (`Albedo + Normal + ARM`)
/// loaded once and reused across every street, plaza, and building facade.
class CityPbrAssets {
  CityPbrAssets();

  static const TextureSampling _repeatSampling = TextureSampling(
    mipmaps: true,
    addressMode: gpu.SamplerAddressMode.repeat,
  );

  final PhysicallyBasedMaterial facadeGlass = _fallback(
    const Color(0xFF3E617C),
    metallic: 0.55,
    roughness: 0.22,
  );
  final PhysicallyBasedMaterial facadeGlassGreen = _fallback(
    const Color(0xFF47727D),
    metallic: 0.55,
    roughness: 0.22,
  );
  final PhysicallyBasedMaterial facadePanel = _fallback(
    const Color(0xFFD5DADF),
    roughness: 0.55,
  );
  final PhysicallyBasedMaterial facadeClad = _fallback(
    const Color(0xFFE7E2D8),
    roughness: 0.65,
  );
  final PhysicallyBasedMaterial facadeStone = _fallback(
    const Color(0xFFDCD5CA),
    roughness: 0.78,
  );
  final PhysicallyBasedMaterial facadeTile = _fallback(
    const Color(0xFFE4E6E8),
    roughness: 0.70,
  );
  final PhysicallyBasedMaterial asphalt = _fallback(
    const Color(0xFF262C35),
    roughness: 0.88,
  );
  final PhysicallyBasedMaterial pavement = _fallback(
    const Color(0xFFE1DFD8),
    roughness: 0.84,
  );
  final PhysicallyBasedMaterial plazaTiles = _fallback(
    const Color(0xFFE5DFD5),
    roughness: 0.76,
  );
  final PhysicallyBasedMaterial grass = _fallback(
    const Color(0xFF537846),
    roughness: 0.92,
  );

  /// Adds warm interior window glow to skyscraper curtain-wall & masonry facades at dusk/night.
  void setNightGlow(double nightFactor) {
    final n = nightFactor.clamp(0.0, 1.0);
    final warmGlass = linColor(const Color(0xFFFFD89B), 1.0);
    final warmWall = linColor(const Color(0xFFFFD4A0), 1.0);
    facadeGlass
      ..emissiveFactor = warmGlass
      ..emissiveStrength = 0.30 * n;
    facadeGlassGreen
      ..emissiveFactor = warmGlass
      ..emissiveStrength = 0.30 * n;
    facadeClad
      ..emissiveFactor = warmWall
      ..emissiveStrength = 0.12 * n;
    facadePanel
      ..emissiveFactor = warmWall
      ..emissiveStrength = 0.12 * n;
  }

  bool _loaded = false;

  /// All 6 architectural building facade materials in visual variety order.
  List<PhysicallyBasedMaterial> get facades => <PhysicallyBasedMaterial>[
    facadeGlass,
    facadePanel,
    facadeClad,
    facadeStone,
    facadeTile,
    facadeGlassGreen,
  ];

  static PhysicallyBasedMaterial _fallback(
    Color c, {
    double metallic = 0.04,
    double roughness = 0.72,
  }) => PhysicallyBasedMaterial()
    ..baseColorFactor = linColor(c, 1.0)
    ..metallicFactor = metallic
    ..roughnessFactor = roughness;

  /// Uploads all 8 PBR texture triplets onto the shared materials in parallel.
  Future<void> loadTextures() async {
    if (_loaded) return;
    _loaded = true;
    try {
      await Future.wait<void>(<Future<void>>[
        _applyTriplet(facadeGlass, 'facade_glass', tint: vm.Vector4(0.92, 0.96, 1.0, 1.0)),
        _applyTriplet(facadeGlassGreen, 'facade_glass', tint: vm.Vector4(0.84, 0.94, 0.92, 1.0)),
        _applyTriplet(facadePanel, 'facade_panel'),
        _applyTriplet(facadeClad, 'facade_clad', tint: vm.Vector4(0.97, 0.96, 0.93, 1.0)),
        _applyTriplet(facadeStone, 'facade_stone'),
        _applyTriplet(facadeTile, 'facade_tile'),
        _applyTriplet(
          asphalt,
          'asphalt',
          tint: vm.Vector4(0.36, 0.39, 0.44, 1.0),
          normalScale: 1.2,
        ),
        _applyTriplet(pavement, 'pavement', tint: vm.Vector4(0.98, 0.97, 0.95, 1.0)),
        _applyTriplet(plazaTiles, 'plaza_tiles'),
        _applyTriplet(
          grass,
          'grass',
          tint: vm.Vector4(0.74, 0.88, 0.60, 1.0),
          normalScale: 1.0,
        ),
      ]);
    } catch (error) {
      debugPrint('CityPbrAssets: failed to load textures ($error)');
    }
  }

  static Future<void> _applyTriplet(
    PhysicallyBasedMaterial mat,
    String name, {
    vm.Vector4? tint,
    double normalScale = 1.0,
  }) async {
    final (albedo, normal, arm) = await (
      Texture2D.fromAsset(
        'assets/textures/${name}_albedo.jpg',
        content: TextureContent.color,
        sampling: _repeatSampling,
      ),
      Texture2D.fromAsset(
        'assets/textures/${name}_normal.jpg',
        content: TextureContent.normal,
        sampling: _repeatSampling,
      ),
      Texture2D.fromAsset(
        'assets/textures/${name}_arm.jpg',
        content: TextureContent.data,
        sampling: _repeatSampling,
      ),
    ).wait;

    mat
      ..baseColorTexture = albedo
      ..baseColorFactor = tint ?? vm.Vector4(1.0, 1.0, 1.0, 1.0)
      ..normalTexture = normal
      ..normalScale = normalScale
      ..metallicRoughnessTexture = arm
      ..metallicFactor = 1.0
      ..roughnessFactor = 1.0
      ..occlusionTexture = arm
      ..occlusionStrength = 1.0;
  }
}

/// Builds a 4-walled architectural building shaft (`w x h x d`) standing on `y = 0`
/// with world-scaled repeating UVs matching `8 x 8` bay facade textures (`1.7m x 2.6m` bays).
MeshGeometry tiledFacadeBox(
  double w,
  double h,
  double d, {
  double tileW = 13.6,
  double tileH = 20.8,
  double uOffset = 0.0,
  double vOffset = 0.0,
}) {
  final hw = w * 0.5;
  final hd = d * 0.5;
  final uW = w / tileW;
  final uD = d / tileW;
  final vH = h / tileH;

  final positions = <double>[];
  final normals = <double>[];
  final uvs = <double>[];
  final indices = <int>[];

  void addQuad(
    vm.Vector3 p0,
    vm.Vector3 p1,
    vm.Vector3 p2,
    vm.Vector3 p3,
    vm.Vector3 n,
    double uMax,
    double vMax,
  ) {
    final base = positions.length ~/ 3;
    for (final p in [p0, p1, p2, p3]) {
      positions.addAll([p.x, p.y, p.z]);
      normals.addAll([n.x, n.y, n.z]);
    }
    // v = 0 at top of texture so top window rows align upright.
    uvs.addAll([
      uOffset, vOffset + vMax,
      uOffset + uMax, vOffset + vMax,
      uOffset + uMax, vOffset,
      uOffset, vOffset,
    ]);
    indices.addAll([base, base + 1, base + 2, base, base + 2, base + 3]);
  }

  // +Z front face.
  addQuad(
    vm.Vector3(-hw, 0, hd),
    vm.Vector3(hw, 0, hd),
    vm.Vector3(hw, h, hd),
    vm.Vector3(-hw, h, hd),
    vm.Vector3(0, 0, 1),
    uW,
    vH,
  );
  // -Z back face.
  addQuad(
    vm.Vector3(hw, 0, -hd),
    vm.Vector3(-hw, 0, -hd),
    vm.Vector3(-hw, h, -hd),
    vm.Vector3(hw, h, -hd),
    vm.Vector3(0, 0, -1),
    uW,
    vH,
  );
  // +X right face.
  addQuad(
    vm.Vector3(hw, 0, hd),
    vm.Vector3(hw, 0, -hd),
    vm.Vector3(hw, h, -hd),
    vm.Vector3(hw, h, hd),
    vm.Vector3(1, 0, 0),
    uD,
    vH,
  );
  // -X left face.
  addQuad(
    vm.Vector3(-hw, 0, -hd),
    vm.Vector3(-hw, 0, hd),
    vm.Vector3(-hw, h, hd),
    vm.Vector3(-hw, h, -hd),
    vm.Vector3(-1, 0, 0),
    uD,
    vH,
  );

  return MeshGeometry.fromArrays(
    positions: Float32List.fromList(positions),
    normals: Float32List.fromList(normals),
    texCoords: Float32List.fromList(uvs),
    indices: indices,
  );
}

/// Builds a horizontal `+Y`-facing quad (`w x d`) at `y = 0` with tiled UVs.
MeshGeometry tiledFlatRect(
  double w,
  double d, {
  double tileW = 4.0,
  double tileD = 4.0,
}) {
  final hw = w * 0.5;
  final hd = d * 0.5;
  final uMax = w / tileW;
  final vMax = d / tileD;
  return MeshGeometry.fromArrays(
    positions: Float32List.fromList([
      -hw, 0.0, hd,
      hw, 0.0, hd,
      hw, 0.0, -hd,
      -hw, 0.0, -hd,
    ]),
    normals: Float32List.fromList([
      0, 1, 0,
      0, 1, 0,
      0, 1, 0,
      0, 1, 0,
    ]),
    texCoords: Float32List.fromList([
      0.0, vMax,
      uMax, vMax,
      uMax, 0.0,
      0.0, 0.0,
    ]),
    indices: const [0, 1, 2, 0, 2, 3],
  );
}

/// Builds a horizontal `+Y`-facing circular disc with planar tiled UVs.
MeshGeometry tiledFlatDisc(
  double radius, {
  double tileSize = 4.0,
  int segments = 48,
}) {
  final positions = <double>[0.0, 0.0, 0.0];
  final normals = <double>[0.0, 1.0, 0.0];
  final uvs = <double>[0.0, 0.0];
  final indices = <int>[];

  for (var i = 0; i <= segments; i++) {
    final a = i * (2 * math.pi / segments);
    final x = math.cos(a) * radius;
    final z = math.sin(a) * radius;
    positions.addAll([x, 0.0, z]);
    normals.addAll([0.0, 1.0, 0.0]);
    uvs.addAll([x / tileSize, z / tileSize]);
  }
  for (var i = 1; i <= segments; i++) {
    indices.addAll([0, i + 1, i]);
  }

  return MeshGeometry.fromArrays(
    positions: Float32List.fromList(positions),
    normals: Float32List.fromList(normals),
    texCoords: Float32List.fromList(uvs),
    indices: indices,
  );
}
