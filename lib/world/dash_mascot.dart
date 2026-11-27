import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'districts.dart';
import 'math_helpers.dart';
import 'shapes.dart';

/// Handle to an animated procedural 3D Dash mascot instance.
class DashInstance {
  DashInstance({
    required this.root,
    required this.bodyPivot,
    required this.leftWing,
    required this.rightWing,
    required this.basePosition,
    this.halo,
  });

  final Node root;
  final Node bodyPivot;
  final Node leftWing;
  final Node rightWing;
  final vm.Vector3 basePosition;
  final Node? halo;

  /// Active excitation energy (`0..1`) triggered when this Dash's ADK agent runs.
  double energy = 0.0;

  /// Triggers an active jump + halo glow when this Dash's agent emits an event.
  void excite([double amount = 1.0]) {
    energy = amount.clamp(0.0, 1.0);
  }

  /// Advances wing flapping, idle breathing, and active excitement jump.
  void animate(
    double time, {
    double dt = 0.0,
    double phase = 0.0,
    double flapSpeed = 6.5,
    double flapAmp = 0.45,
    double bobAmp = 0.07,
  }) {
    if (dt > 0 && energy > 0) {
      energy = approach(energy, 0.0, 1.7, dt);
    }
    final t = time + phase;
    final boostSpeed = flapSpeed + energy * 10.5;
    final boostAmp = flapAmp + energy * 0.45;
    final flap = math.sin(t * boostSpeed) * boostAmp;
    leftWing.rotation = vm.Quaternion.euler(0, 0, flap);
    rightWing.rotation = vm.Quaternion.euler(0, 0, -flap);

    final jump = energy * (0.28 + 0.14 * math.sin(t * 14.0).abs());
    bodyPivot.position = vm.Vector3(
      0,
      math.sin(t * 2.4).abs() * bobAmp + jump,
      0,
    );

    if (halo case final h?) {
      final active = energy > 0.04;
      h.visible = active;
      if (active) {
        final s = 0.85 + energy * 0.45;
        h.scale = vm.Vector3.all(s);
        h.position = vm.Vector3(0, 1.32 + jump, 0);
        h.rotation = vm.Quaternion.euler(t * 2.5, 0, 0);
      }
    }
  }
}

/// Hovering world-space perch coordinates for the flying Guide Dash per district.
vm.Vector3 dashPerchFor(DistrictId district) => switch (district) {
  DistrictId.overview => vm.Vector3(4.2, 6.8, 4.0),
  DistrictId.entryGate => vm.Vector3(-21.0, 8.2, 16.0),
  DistrictId.eventHighway => vm.Vector3(-13.0, 6.2, -14.5),
  DistrictId.orchestration => vm.Vector3(14.0, 7.6, -18.5),
  DistrictId.toolsFoundry => vm.Vector3(26.5, 6.8, -1.0),
  DistrictId.protocolBridges => vm.Vector3(21.5, 7.2, 19.5),
  DistrictId.flutterPlaza => vm.Vector3(3.6, 6.4, 3.6),
  DistrictId.tradeOffSeesaw => vm.Vector3(-15.5, 7.2, 26.5),
};

/// Builds procedural 3D Flutter Dash mascots out of `flutter_scene` primitives.
abstract final class DashMascot {
  static const Color defaultBlue = Color(0xFF42C2FF);
  static const Color deepBlue = Color(0xFF1D9BF0);
  static const Color bellyWhite = Color(0xFFF8FAFC);
  static const Color darkPupil = Color(0xFF0F172A);
  static const Color beakTan = Color(0xFFA86428);

  /// Instantiates a 3D Dash rooted at [position] facing `+Z` (rotated by [rotY]),
  /// scaled uniformly by [scale]. Feet rest at local `y = 0`.
  static DashInstance create({
    String name = 'dash',
    vm.Vector3? position,
    double rotY = 0.0,
    double scale = 1.0,
    Color bodyColor = defaultBlue,
    Color wingColor = deepBlue,
    Color haloColor = DeckPalette.cyan,
    bool withHalo = true,
  }) {
    final pos = position ?? vm.Vector3.zero();
    final root = Node(
      name: name,
      localTransform: trs(
        pos,
        rotY: rotY,
        scale: vm.Vector3.all(scale),
      ),
    );
    final bodyPivot = Node(name: '${name}_body_pivot');
    root.add(bodyPivot);

    final bodyMat = WorldShapes.pbr(
      bodyColor,
      metallic: 0.12,
      roughness: 0.38,
      emissive: bodyColor,
      emissiveStrength: 0.24,
    );
    final maskMat = WorldShapes.pbr(
      wingColor,
      metallic: 0.14,
      roughness: 0.38,
      emissive: wingColor,
      emissiveStrength: 0.22,
    );
    final whiteMat = WorldShapes.pbr(
      bellyWhite,
      metallic: 0.05,
      roughness: 0.35,
      emissive: bellyWhite,
      emissiveStrength: 0.18,
    );
    final pupilMat = WorldShapes.pbr(
      darkPupil,
      metallic: 0.2,
      roughness: 0.18,
    );
    final tanMat = WorldShapes.pbr(
      beakTan,
      metallic: 0.08,
      roughness: 0.45,
      emissive: beakTan,
      emissiveStrength: 0.1,
    );

    // Plump oval torso/head.
    bodyPivot.add(
      WorldShapes.meshNode(
        name: '${name}_torso',
        geometry: SphereGeometry(radius: 1.0, segments: 24, rings: 16),
        material: bodyMat,
        position: vm.Vector3(0, 0.48, 0),
        scale: vm.Vector3(0.46, 0.49, 0.43),
      ),
    );

    // Soft white belly patch.
    bodyPivot.add(
      WorldShapes.meshNode(
        name: '${name}_belly',
        geometry: SphereGeometry(radius: 1.0, segments: 20, rings: 14),
        material: whiteMat,
        position: vm.Vector3(0, 0.40, 0.14),
        scale: vm.Vector3(0.32, 0.34, 0.32),
      ),
    );

    // 3 crown crest feathers on top of head.
    for (final (i, xOff, tiltZ, h) in [
      (0, -0.07, 0.24, 0.15),
      (1, 0.0, 0.0, 0.19),
      (2, 0.07, -0.24, 0.15),
    ]) {
      bodyPivot.add(
        WorldShapes.meshNode(
          name: '${name}_crest_$i',
          geometry: CapsuleGeometry(radius: 0.045, height: h),
          material: maskMat,
          position: vm.Vector3(xOff, 0.96, -0.02),
          rotZ: tiltZ,
        ),
      );
    }

    // Left & right eyes (mask patch + white sclera + dark pupil + highlight).
    for (final side in [-1.0, 1.0]) {
      final tag = side > 0 ? 'L' : 'R';
      bodyPivot.add(
        WorldShapes.meshNode(
          name: '${name}_mask_$tag',
          geometry: SphereGeometry(radius: 1.0, segments: 16, rings: 12),
          material: maskMat,
          position: vm.Vector3(side * 0.15, 0.62, 0.29),
          scale: vm.Vector3(0.14, 0.14, 0.11),
        ),
      );
      bodyPivot.add(
        WorldShapes.meshNode(
          name: '${name}_eye_$tag',
          geometry: SphereGeometry(radius: 0.092, segments: 16, rings: 12),
          material: whiteMat,
          position: vm.Vector3(side * 0.15, 0.62, 0.34),
        ),
      );
      bodyPivot.add(
        WorldShapes.meshNode(
          name: '${name}_pupil_$tag',
          geometry: SphereGeometry(radius: 0.056, segments: 14, rings: 10),
          material: pupilMat,
          position: vm.Vector3(side * 0.155, 0.62, 0.39),
        ),
      );
      bodyPivot.add(
        WorldShapes.meshNode(
          name: '${name}_spark_$tag',
          geometry: SphereGeometry(radius: 0.02, segments: 8, rings: 8),
          material: WorldShapes.glow(DeckPalette.ink, strength: 1.6),
          position: vm.Vector3(side * 0.175, 0.645, 0.43),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Forward-pointing tapered beak (+Z).
    bodyPivot.add(
      WorldShapes.meshNode(
        name: '${name}_beak',
        geometry: CylinderGeometry(
          bottomRadius: 0.08,
          topRadius: 0.015,
          height: 0.18,
          radialSegments: 16,
        ),
        material: tanMat,
        position: vm.Vector3(0, 0.52, 0.44),
        rotX: math.pi / 2,
      ),
    );

    // Tail feathers behind body (-Z).
    bodyPivot.add(
      WorldShapes.meshNode(
        name: '${name}_tail',
        geometry: CapsuleGeometry(radius: 0.075, height: 0.16),
        material: maskMat,
        position: vm.Vector3(0, 0.34, -0.40),
        rotX: -0.75,
      ),
    );

    // Articulated left & right wings.
    final leftWing = Node(
      name: '${name}_wing_L',
      localTransform: trs(vm.Vector3(0.42, 0.50, -0.02)),
    );
    leftWing.add(
      WorldShapes.meshNode(
        name: '${name}_wing_L_mesh',
        geometry: SphereGeometry(radius: 1.0, segments: 16, rings: 12),
        material: maskMat,
        position: vm.Vector3(0.11, -0.03, -0.03),
        rotZ: -0.35,
        scale: vm.Vector3(0.18, 0.10, 0.24),
      ),
    );
    bodyPivot.add(leftWing);

    final rightWing = Node(
      name: '${name}_wing_R',
      localTransform: trs(vm.Vector3(-0.42, 0.50, -0.02)),
    );
    rightWing.add(
      WorldShapes.meshNode(
        name: '${name}_wing_R_mesh',
        geometry: SphereGeometry(radius: 1.0, segments: 16, rings: 12),
        material: maskMat,
        position: vm.Vector3(-0.11, -0.03, -0.03),
        rotZ: 0.35,
        scale: vm.Vector3(0.18, 0.10, 0.24),
      ),
    );
    bodyPivot.add(rightWing);

    // Two feet resting on y = 0.
    for (final side in [-1.0, 1.0]) {
      root.add(
        WorldShapes.meshNode(
          name: '${name}_foot_${side > 0 ? 'L' : 'R'}',
          geometry: CuboidGeometry(vm.Vector3(0.12, 0.07, 0.19)),
          material: tanMat,
          position: vm.Vector3(side * 0.15, 0.035, 0.07),
        ),
      );
    }

    Node? halo;
    if (withHalo) {
      halo = WorldShapes.meshNode(
        name: '${name}_active_halo',
        geometry: TorusGeometry(radius: 0.42, tubeRadius: 0.045, radialSegments: 24),
        material: WorldShapes.glow(haloColor, strength: 2.8),
        position: vm.Vector3(0, 1.32, 0),
        shadowMode: ShadowCastingMode.off,
      )..visible = false;
      root.add(halo);
    }

    return DashInstance(
      root: root,
      bodyPivot: bodyPivot,
      leftWing: leftWing,
      rightWing: rightWing,
      basePosition: pos.clone(),
      halo: halo,
    );
  }
}
