import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'districts.dart';
import 'math_helpers.dart';
import 'shapes.dart';

/// Handle to an animated procedural 3D Flutter Dash mascot instance.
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

  /// Triggers a cheerful hop and ground focus ring when this Dash's agent runs.
  void excite([double amount = 1.0]) {
    energy = amount.clamp(0.0, 1.0);
  }

  /// Advances gentle wing movement, idle breathing, and active hop animation.
  void animate(
    double time, {
    double dt = 0.0,
    double phase = 0.0,
    double flapSpeed = 5.2,
    double flapAmp = 0.22,
    double bobAmp = 0.04,
  }) {
    if (dt > 0 && energy > 0) {
      energy = approach(energy, 0.0, 1.7, dt);
    }
    final t = time + phase;
    final boostSpeed = flapSpeed + energy * 8.0;
    final boostAmp = flapAmp + energy * 0.30;
    final flap = math.sin(t * boostSpeed) * boostAmp;
    leftWing.rotation = vm.Quaternion.euler(0, 0, flap);
    rightWing.rotation = vm.Quaternion.euler(0, 0, -flap);

    final jump = energy * (0.26 + 0.14 * math.sin(t * 13.0).abs());
    bodyPivot.position = vm.Vector3(
      0,
      math.sin(t * 2.2).abs() * bobAmp + jump,
      0,
    );

    if (halo case final h?) {
      final active = energy > 0.04;
      h.visible = active;
      if (active) {
        final s = 0.92 + energy * 0.25;
        h.scale = vm.Vector3.all(s);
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

/// Builds faithful matte-plush 3D Flutter Dash mascots out of `flutter_scene`
/// primitives with role-colored scarves instead of neon tints.
abstract final class DashMascot {
  static const Color defaultBlue = Color(0xFF58C4F6);
  static const Color deepBlue = Color(0xFF2492E8);
  static const Color eyeRingTeal = Color(0xFF2EC4B6);
  static const Color bellyWhite = Color(0xFFF8FAFC);
  static const Color darkEye = Color(0xFF111827);
  static const Color beakBrown = Color(0xFF8C5A32);

  /// Instantiates a matte-plush 3D Dash rooted at [position] facing `+Z`.
  static DashInstance create({
    String name = 'dash',
    vm.Vector3? position,
    double rotY = 0.0,
    double scale = 1.0,
    Color bodyColor = defaultBlue,
    Color wingColor = deepBlue,
    Color? scarfColor,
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
      metallic: 0.0,
      roughness: 0.72,
    );
    final maskMat = WorldShapes.pbr(
      wingColor,
      metallic: 0.0,
      roughness: 0.70,
    );
    final tealRingMat = WorldShapes.pbr(
      eyeRingTeal,
      metallic: 0.02,
      roughness: 0.45,
    );
    final whiteMat = WorldShapes.pbr(
      bellyWhite,
      metallic: 0.0,
      roughness: 0.76,
    );
    final eyeMat = WorldShapes.pbr(
      darkEye,
      metallic: 0.05,
      roughness: 0.14,
    );
    final beakMat = WorldShapes.pbr(
      beakBrown,
      metallic: 0.0,
      roughness: 0.64,
    );

    // Chubby lower body + seamlessly merged round head (cute pear silhouette).
    bodyPivot.add(
      WorldShapes.meshNode(
        name: '${name}_body',
        geometry: SphereGeometry(radius: 1.0, segments: 24, rings: 16),
        material: bodyMat,
        position: vm.Vector3(0, 0.40, 0),
        scale: vm.Vector3(0.47, 0.41, 0.45),
      ),
    );
    bodyPivot.add(
      WorldShapes.meshNode(
        name: '${name}_head',
        geometry: SphereGeometry(radius: 1.0, segments: 24, rings: 16),
        material: bodyMat,
        position: vm.Vector3(0, 0.64, 0.02),
        scale: vm.Vector3(0.39, 0.34, 0.38),
      ),
    );

    // Fluffy white chest & belly patch.
    bodyPivot.add(
      WorldShapes.meshNode(
        name: '${name}_belly',
        geometry: SphereGeometry(radius: 1.0, segments: 20, rings: 14),
        material: whiteMat,
        position: vm.Vector3(0, 0.35, 0.16),
        scale: vm.Vector3(0.33, 0.31, 0.33),
      ),
    );

    // Optional matte collar scarf distinguishing multi-agent Dash roles.
    if (scarfColor != null) {
      bodyPivot.add(
        WorldShapes.meshNode(
          name: '${name}_scarf',
          geometry: TorusGeometry(radius: 0.31, tubeRadius: 0.042, radialSegments: 24),
          material: WorldShapes.pbr(scarfColor, metallic: 0.0, roughness: 0.78),
          position: vm.Vector3(0, 0.49, 0.01),
        ),
      );
    }

    // Cozy swept-back 3-feather crown tuft nestled into top of head.
    for (final (i, xOff, tiltZ, h) in [
      (0, -0.065, 0.38, 0.072),
      (1, 0.0, 0.0, 0.092),
      (2, 0.065, -0.38, 0.072),
    ]) {
      bodyPivot.add(
        WorldShapes.meshNode(
          name: '${name}_crest_$i',
          geometry: SphereGeometry(radius: 1.0, segments: 12, rings: 10),
          material: maskMat,
          position: vm.Vector3(xOff, 0.945 + (i == 1 ? 0.015 : 0.0), -0.02),
          rotX: -0.24,
          rotZ: tiltZ,
          scale: vm.Vector3(0.044, h, 0.044),
        ),
      );
    }

    // Authentic Dash eyes: blue face patch + mint-teal outer ring + glossy black pupil.
    for (final side in [-1.0, 1.0]) {
      final tag = side > 0 ? 'L' : 'R';
      bodyPivot.add(
        WorldShapes.meshNode(
          name: '${name}_mask_$tag',
          geometry: SphereGeometry(radius: 1.0, segments: 16, rings: 12),
          material: maskMat,
          position: vm.Vector3(side * 0.145, 0.66, 0.285),
          rotY: side * 0.24,
          scale: vm.Vector3(0.145, 0.14, 0.11),
        ),
      );
      bodyPivot.add(
        WorldShapes.meshNode(
          name: '${name}_eye_ring_$tag',
          geometry: SphereGeometry(radius: 1.0, segments: 16, rings: 12),
          material: tealRingMat,
          position: vm.Vector3(side * 0.145, 0.66, 0.34),
          rotY: side * 0.24,
          scale: vm.Vector3(0.095, 0.095, 0.065),
        ),
      );
      bodyPivot.add(
        WorldShapes.meshNode(
          name: '${name}_pupil_$tag',
          geometry: SphereGeometry(radius: 1.0, segments: 16, rings: 12),
          material: eyeMat,
          position: vm.Vector3(side * 0.148, 0.66, 0.372),
          rotY: side * 0.24,
          scale: vm.Vector3(0.072, 0.076, 0.052),
        ),
      );
      bodyPivot.add(
        WorldShapes.meshNode(
          name: '${name}_spark_$tag',
          geometry: SphereGeometry(radius: 0.018, segments: 10, rings: 8),
          material: whiteMat,
          position: vm.Vector3(side * 0.168, 0.684, 0.412),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Short, cute rounded brown beak (+Z).
    bodyPivot.add(
      WorldShapes.meshNode(
        name: '${name}_beak_upper',
        geometry: SphereGeometry(radius: 1.0, segments: 16, rings: 12),
        material: beakMat,
        position: vm.Vector3(0, 0.585, 0.405),
        scale: vm.Vector3(0.078, 0.050, 0.092),
      ),
    );
    bodyPivot.add(
      WorldShapes.meshNode(
        name: '${name}_beak_lower',
        geometry: SphereGeometry(radius: 1.0, segments: 14, rings: 10),
        material: beakMat,
        position: vm.Vector3(0, 0.556, 0.388),
        scale: vm.Vector3(0.056, 0.032, 0.068),
      ),
    );

    // Cute rounded tail tucked at back (-Z).
    bodyPivot.add(
      WorldShapes.meshNode(
        name: '${name}_tail',
        geometry: SphereGeometry(radius: 1.0, segments: 14, rings: 10),
        material: maskMat,
        position: vm.Vector3(0, 0.29, -0.41),
        rotX: 0.35,
        scale: vm.Vector3(0.11, 0.075, 0.14),
      ),
    );

    // Snug teardrop wings hugging the sides cleanly without any air gap.
    final leftWing = Node(
      name: '${name}_wing_L',
      localTransform: trs(vm.Vector3(0.39, 0.46, -0.02)),
    );
    leftWing.add(
      WorldShapes.meshNode(
        name: '${name}_wing_L_mesh',
        geometry: SphereGeometry(radius: 1.0, segments: 16, rings: 12),
        material: maskMat,
        position: vm.Vector3(0.05, -0.06, -0.02),
        rotZ: -0.25,
        scale: vm.Vector3(0.11, 0.20, 0.21),
      ),
    );
    bodyPivot.add(leftWing);

    final rightWing = Node(
      name: '${name}_wing_R',
      localTransform: trs(vm.Vector3(-0.39, 0.46, -0.02)),
    );
    rightWing.add(
      WorldShapes.meshNode(
        name: '${name}_wing_R_mesh',
        geometry: SphereGeometry(radius: 1.0, segments: 16, rings: 12),
        material: maskMat,
        position: vm.Vector3(-0.05, -0.06, -0.02),
        rotZ: 0.25,
        scale: vm.Vector3(0.11, 0.20, 0.21),
      ),
    );
    bodyPivot.add(rightWing);

    // Cute 2-toe rounded brown feet resting on y = 0.
    for (final side in [-1.0, 1.0]) {
      final tag = side > 0 ? 'L' : 'R';
      for (final (toeIdx, xDelta, yaw) in [(0, -0.032, 0.18), (1, 0.032, -0.18)]) {
        root.add(
          WorldShapes.meshNode(
            name: '${name}_foot_${tag}_$toeIdx',
            geometry: SphereGeometry(radius: 1.0, segments: 12, rings: 10),
            material: beakMat,
            position: vm.Vector3(side * 0.145 + xDelta, 0.032, 0.075),
            rotY: yaw,
            scale: vm.Vector3(0.044, 0.034, 0.095),
          ),
        );
      }
    }

    Node? halo;
    if (withHalo) {
      halo = WorldShapes.meshNode(
        name: '${name}_active_ring',
        geometry: TorusGeometry(radius: 0.56, tubeRadius: 0.032, radialSegments: 28),
        material: WorldShapes.pbr(
          haloColor,
          metallic: 0.05,
          roughness: 0.4,
        ),
        position: vm.Vector3(0, 0.036, 0),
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
