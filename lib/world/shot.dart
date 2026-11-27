import 'dart:math' as math;

import 'package:vector_math/vector_math.dart' as vm;

/// A camera framing at a 3D world landmark with gentle breathing [drift].
class Shot {
  Shot(
    this.eye,
    this.target, {
    this.fovDegrees = 42.0,
    this.drift = 0.25,
  });

  /// Convenience constructor from plain coordinates.
  factory Shot.at(
    double ex,
    double ey,
    double ez,
    double tx,
    double ty,
    double tz, {
    double fov = 42.0,
    double drift = 0.25,
  }) => Shot(
    vm.Vector3(ex, ey, ez),
    vm.Vector3(tx, ty, tz),
    fovDegrees: fov,
    drift: drift,
  );

  final vm.Vector3 eye;
  final vm.Vector3 target;
  final double fovDegrees;
  final double drift;

  double get fovRadians => fovDegrees * vm.degrees2Radians;

  /// Returns an eye position subtly drifting around [eye] at clock [time].
  vm.Vector3 driftedEye(double time) {
    if (drift <= 0) return eye.clone();
    return vm.Vector3(
      eye.x + math.sin(time * 0.42) * drift,
      eye.y + math.cos(time * 0.31) * (drift * 0.45),
      eye.z + math.cos(time * 0.37) * drift,
    );
  }
}
