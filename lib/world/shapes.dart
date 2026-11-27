import 'dart:ui' show Color;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'math_helpers.dart';

/// Shared geometry and material builders for ADK Runtime City.
abstract final class WorldShapes {
  /// Creates a PBR material from an sRGB [color], optional [emissive] glow,
  /// and surface roughness/metallic tuning.
  static PhysicallyBasedMaterial pbr(
    Color color, {
    double metallic = 0.25,
    double roughness = 0.45,
    Color? emissive,
    double emissiveStrength = 1.0,
    double alpha = 1.0,
  }) {
    final mat = PhysicallyBasedMaterial()
      ..baseColorFactor = linColor(color, alpha)
      ..metallicFactor = metallic
      ..roughnessFactor = roughness;
    if (alpha < 1.0) {
      mat.alphaMode = AlphaMode.blend;
    }
    if (emissive != null) {
      mat
        ..emissiveFactor = linColor(emissive, 1.0)
        ..emissiveStrength = emissiveStrength;
    }
    return mat;
  }

  /// Creates an emissive accent material that pops with HDR bloom.
  static PhysicallyBasedMaterial glow(
    Color color, {
    double strength = 2.2,
    double roughness = 0.25,
  }) => pbr(
    color,
    metallic: 0.1,
    roughness: roughness,
    emissive: color,
    emissiveStrength: strength,
  );

  /// Creates a dark matte architectural surface material.
  static PhysicallyBasedMaterial darkSlab(
    Color color, {
    double metallic = 0.4,
    double roughness = 0.55,
  }) => pbr(color, metallic: metallic, roughness: roughness);

  /// Helper to instantiate a positioned [Node] with a single [Geometry] and [Material].
  static Node meshNode({
    required String name,
    required Geometry geometry,
    required Material material,
    vm.Vector3? position,
    double rotX = 0,
    double rotY = 0,
    double rotZ = 0,
    vm.Vector3? scale,
    ShadowCastingMode shadowMode = ShadowCastingMode.on,
  }) {
    final node = Node(
      name: name,
      localTransform: trs(
        position ?? vm.Vector3.zero(),
        rotX: rotX,
        rotY: rotY,
        rotZ: rotZ,
        scale: scale,
      ),
      mesh: Mesh(geometry, material),
    );
    node.shadowCastingMode = shadowMode;
    return node;
  }

  /// Creates a glowing rectangular beam connecting [start] and [end].
  static Node beam({
    required String name,
    required vm.Vector3 start,
    required vm.Vector3 end,
    required double thickness,
    required Material material,
  }) {
    final delta = end - start;
    final length = delta.length;
    final mid = (start + end) * 0.5;
    final dir = length > 1e-6 ? delta.normalized() : vm.Vector3(0, 0, 1);

    // Align +Z axis of CuboidGeometry with `dir`.
    final forward = vm.Vector3(0, 0, 1);
    final q = vm.Quaternion.fromTwoVectors(forward, dir);
    return Node(
      name: name,
      localTransform: vm.Matrix4.compose(mid, q, vm.Vector3.all(1.0)),
      mesh: Mesh(
        CuboidGeometry(vm.Vector3(thickness, thickness, length)),
        material,
      ),
    )..shadowCastingMode = ShadowCastingMode.off;
  }
}
