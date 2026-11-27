import 'dart:ui' show Color;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'math_helpers.dart';

/// Shared geometry and matte/satin material builders for ADK Runtime City.
abstract final class WorldShapes {
  /// Creates a clean physically based material with optional subtle surface tint.
  static PhysicallyBasedMaterial pbr(
    Color color, {
    double metallic = 0.05,
    double roughness = 0.68,
    Color? emissive,
    double emissiveStrength = 0.0,
    double alpha = 1.0,
  }) {
    final mat = PhysicallyBasedMaterial()
      ..baseColorFactor = linColor(color, alpha)
      ..metallicFactor = metallic
      ..roughnessFactor = roughness;
    if (alpha < 1.0) {
      mat.alphaMode = AlphaMode.blend;
    }
    if (emissive != null && emissiveStrength > 0.0) {
      mat
        ..emissiveFactor = linColor(emissive, 1.0)
        ..emissiveStrength = emissiveStrength;
    }
    return mat;
  }

  /// Creates a crisp painted architectural accent material (matte/satin, no neon bloom).
  static PhysicallyBasedMaterial glow(
    Color color, {
    double strength = 0.0,
    double roughness = 0.42,
  }) => pbr(
    color,
    metallic: 0.06,
    roughness: roughness,
    emissive: strength > 0 ? color : null,
    emissiveStrength: (strength * 0.04).clamp(0.0, 0.14),
  );

  /// Creates a matte architectural plaster, concrete, or slate slab material.
  static PhysicallyBasedMaterial darkSlab(
    Color color, {
    double metallic = 0.02,
    double roughness = 0.86,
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

  /// Creates an architectural beam or pathway connecting [start] and [end].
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
