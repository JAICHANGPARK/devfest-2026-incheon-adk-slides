import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'desk_scene.dart';
import 'math_helpers.dart';

/// GPU-instanced gentle winter snowfall drifting across Songdo International
/// City while automatically hiding in outer space and clearing the presenter's
/// laptop close-up lens.
class SnowfallSystem {
  final Node root = Node(name: 'winter_snowfall');

  static const int flakeCount = 240;
  static const double minY = 0.6;
  static const double maxY = 48.0;
  static const double spanY = maxY - minY;

  InstancedMesh? _mesh;
  double _time = 0.0;

  static final vm.Matrix4 _parkedTransform = vm.Matrix4.translationValues(
    0.0,
    -50.0,
    0.0,
  )..scaleByVector3(vm.Vector3.all(0.001));

  static double _hash01(int index, int salt) {
    final x = math.sin((index + 1) * 12.9898 + salt * 78.233) * 43758.5453;
    return x - x.floorToDouble();
  }

  /// Evaluates the deterministic world position of snowflake [index] at [time].
  static vm.Vector3 sampleFlakePosition(int index, double time) {
    final baseX = -96.0 + _hash01(index, 1) * 192.0;
    final baseZ = -86.0 + _hash01(index, 2) * 168.0;
    final startY = minY + _hash01(index, 3) * spanY;
    final fallSpeed = 2.0 + _hash01(index, 4) * 1.8;
    final swayAmp = 0.55 + _hash01(index, 5) * 0.80;
    final swayFreq = 0.65 + _hash01(index, 6) * 0.75;
    final phase = _hash01(index, 7) * math.pi * 2.0;

    final rawY = startY - time * fallSpeed;
    final y = minY + (((rawY - minY) % spanY) + spanY) % spanY;
    final x = baseX + math.sin(time * swayFreq + phase) * swayAmp;
    final z = baseZ + math.cos(time * swayFreq * 0.85 + phase) * (swayAmp * 0.75);
    return vm.Vector3(x, y, z);
  }

  /// Allocates the GPU instanced snowflake mesh after scene initialization.
  void init() {
    if (_mesh != null) return;
    final mat = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.96, 0.98, 1.0, 0.92);

    final mesh = InstancedMesh(
      geometry: SphereGeometry(radius: 1.0, segments: 5, rings: 4),
      material: mat,
      cullInstances: false,
      sortTransparentInstances: false,
    );

    for (var i = 0; i < flakeCount; i++) {
      mesh.addInstance(_parkedTransform);
    }
    _mesh = mesh;

    root.add(
      Node(name: 'snowfall_flakes')
        ..shadowCastingMode = ShadowCastingMode.off
        ..addComponent(InstancedMeshComponent(mesh)),
    );
  }

  /// Advances snowfall and parks flakes when the camera ascends to space or
  /// nears the rooftop laptop screen.
  void update(double dt, {required double spaceFactor}) {
    _time += dt;
    final visible = spaceFactor < 0.35;
    root.visible = visible;
    final mesh = _mesh;
    if (!visible || mesh == null) return;

    final lensGuard = DeskScene.screenMid;
    mesh.updateInstanceTransforms((transforms) {
      for (var i = 0; i < flakeCount; i++) {
        final pos = sampleFlakePosition(i, _time);
        if (pos.distanceToSquared(lensGuard) < 2.8 * 2.8) {
          transforms[i].setFrom(_parkedTransform);
          continue;
        }
        final radius = 0.09 + _hash01(i, 8) * 0.08;
        transforms[i].setFrom(trs(pos, scale: vm.Vector3.all(radius)));
      }
    }, recomputeWinding: false);
  }
}
