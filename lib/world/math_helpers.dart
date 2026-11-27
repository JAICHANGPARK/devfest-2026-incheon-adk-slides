import 'dart:math' as math;
import 'dart:ui' show Color, Offset, Size;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// Smooth Hermite interpolation between [edge0] and [edge1].
double smoothstep(double edge0, double edge1, double x) {
  if (edge1 <= edge0) return x >= edge1 ? 1.0 : 0.0;
  final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
  return t * t * (3.0 - 2.0 * t);
}

/// Exponential frame-rate-independent damping toward [target].
double approach(double current, double target, double rate, double dt) {
  final factor = 1.0 - math.exp(-rate * dt);
  return current + (target - current) * factor;
}

/// Builds a translation-rotation-scale matrix from Euler angles in radians.
vm.Matrix4 trs(
  vm.Vector3 position, {
  double rotX = 0,
  double rotY = 0,
  double rotZ = 0,
  vm.Vector3? scale,
}) {
  final q = vm.Quaternion.euler(rotY, rotX, rotZ);
  return vm.Matrix4.compose(position, q, scale ?? vm.Vector3.all(1));
}

/// Converts an sRGB [Color] to a linear RGBA vector for PBR materials.
vm.Vector4 linColor(Color c, [double? alpha]) {
  double toLinear(double channel) => math.pow(channel, 2.2).toDouble();
  return vm.Vector4(toLinear(c.r), toLinear(c.g), toLinear(c.b), alpha ?? c.a);
}

/// Converts an sRGB [Color] to a linear RGB vector scaled by [gain].
vm.Vector3 linRgb(Color c, [double gain = 1.0]) {
  double toLinear(double channel) => math.pow(channel, 2.2).toDouble() * gain;
  return vm.Vector3(toLinear(c.r), toLinear(c.g), toLinear(c.b));
}

/// Projects a 3D [worldPos] onto 2D logical screen coordinates in [viewport].
///
/// Returns `null` when the point lies behind the camera's near plane.
Offset? projectToScreen(
  vm.Vector3 worldPos,
  PerspectiveCamera camera,
  Size viewport,
) {
  if (viewport.width <= 0 || viewport.height <= 0) return null;
  final view = camera.getViewMatrix();
  final proj = camera.projection.getProjectionMatrixForViewport(viewport);
  final clip = proj * (view * vm.Vector4(worldPos.x, worldPos.y, worldPos.z, 1.0));
  if (clip.w <= camera.fovNear) return null;
  final ndcX = clip.x / clip.w;
  final ndcY = clip.y / clip.w;
  if (ndcX < -1.3 || ndcX > 1.3 || ndcY < -1.3 || ndcY > 1.3) return null;
  return Offset(
    (ndcX * 0.5 + 0.5) * viewport.width,
    (0.5 - ndcY * 0.5) * viewport.height,
  );
}
