import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'math_helpers.dart';
import 'shot.dart';

/// Smooth curved 3D camera flight between two [Shot]s, inspired by
/// `Rahiche/text-rendering-3d-slides` `Flight`.
///
/// The camera climbs along a gentle sinusoidal arc proportional to horizontal
/// distance while interpolating yaw/pitch along the shorter angular path.
class Flight {
  Flight(
    this.from,
    this.to, {
    double fly = 1.6,
    bool back = false,
    bool cut = false,
  }) {
    final a = from.eye;
    final b = to.eye;
    final delta = b - a;
    final flatDist = math.sqrt(delta.x * delta.x + delta.z * delta.z);
    final totalDist = delta.length;

    _arcLift = flatDist < 3.0 ? 0.0 : math.min(0.14 * flatDist, 14.0);

    final dirA = _dir(from);
    final dirB = _dir(to);
    _yaw0 = math.atan2(dirA.x, dirA.z);
    _pitch0 = math.asin(dirA.y.clamp(-1.0, 1.0));
    _yawDelta = _wrapAngle(math.atan2(dirB.x, dirB.z) - _yaw0);
    _pitchDelta = math.asin(dirB.y.clamp(-1.0, 1.0)) - _pitch0;

    _dist0 = (from.target - from.eye).length;
    _dist1 = (to.target - to.eye).length;

    final degrees =
        math.sqrt(_yawDelta * _yawDelta + _pitchDelta * _pitchDelta) *
        180.0 /
        math.pi;

    duration = cut
        ? 0.0
        : back
        ? math.min(
            2.4,
            math.max(math.min(fly, 1.1), 0.55 + math.sqrt(totalDist) / 7.0),
          )
        : math.min(
            4.2,
            math.max(math.max(fly, degrees / 38.0), 0.9 + math.sqrt(totalDist) / 5.0),
          );
  }

  final Shot from;
  final Shot to;
  late final double duration;
  late final double _arcLift;
  late final double _yaw0;
  late final double _pitch0;
  late final double _yawDelta;
  late final double _pitchDelta;
  late final double _dist0;
  late final double _dist1;

  /// Evaluates the interpolated camera pose at normalized progress `t` in `[0, 1]`.
  ({vm.Vector3 eye, vm.Vector3 target, double fovRadians}) sample(
    double t, {
    double clockTime = 0.0,
  }) {
    final u = smoothstep(0.0, 1.0, t.clamp(0.0, 1.0));
    final endEye = to.driftedEye(clockTime);
    final eye = vm.Vector3(
      from.eye.x + (endEye.x - from.eye.x) * u,
      from.eye.y + (endEye.y - from.eye.y) * u + _arcLift * math.sin(math.pi * u),
      from.eye.z + (endEye.z - from.eye.z) * u,
    );

    final yaw = _yaw0 + _yawDelta * u;
    final pitch = _pitch0 + _pitchDelta * u;
    final cosP = math.cos(pitch);
    final forward = vm.Vector3(
      math.sin(yaw) * cosP,
      math.sin(pitch),
      math.cos(yaw) * cosP,
    );
    final dist = _dist0 + (_dist1 - _dist0) * u;
    final target = eye + forward * dist;
    final fov = from.fovRadians + (to.fovRadians - from.fovRadians) * u;
    return (eye: eye, target: target, fovRadians: fov);
  }

  static vm.Vector3 _dir(Shot s) {
    final d = s.target - s.eye;
    return d.length2 > 1e-8 ? d.normalized() : vm.Vector3(0, 0, 1);
  }

  static double _wrapAngle(double rad) {
    var a = rad;
    while (a > math.pi) {
      a -= 2 * math.pi;
    }
    while (a < -math.pi) {
      a += 2 * math.pi;
    }
    return a;
  }
}

/// Evaluator callback for custom parametric camera curves (e.g. rooftop laptop pullback).
typedef ShotCurveEvaluator = Shot Function(double progress);

/// Interface used by [TalkController] to command camera flights and active
/// district focus without requiring a live GPU [Scene] in unit tests.
abstract interface class CameraFlightHost {
  void flyTo(Shot targetShot, {double fly = 1.6, bool back = false, bool cut = false});
  void flyCurve(ShotCurveEvaluator evaluator, {required double duration});
  void setActiveDistrict(Object district);
  void setDayProgress(double progress);
  void setLaptopLidClose(double progress);
  void setDataCenterLidOpen(double progress);
  void setConferenceMonitorPage(int page);
}

/// Drives the live [PerspectiveCamera] using [Flight] transitions and optional
/// mouse/trackpad orbit inspection.
class CameraDirector implements CameraFlightHost {
  CameraDirector(Shot initialShot)
    : _activeShot = initialShot,
      camera = PerspectiveCamera(
        position: initialShot.eye.clone(),
        target: initialShot.target.clone(),
        fovRadiansY: initialShot.fovRadians,
        fovNear: 0.45,
        fovFar: 900.0,
      );

  final PerspectiveCamera camera;
  Shot _activeShot;
  Flight? _flight;
  ShotCurveEvaluator? _curveFlight;
  double _curveDuration = 0.0;
  double _flightElapsed = 0.0;
  double _clock = 0.0;

  /// Temporary pointer drag offset (yaw/pitch in radians) for ad-hoc inspection.
  double _orbitYaw = 0.0;
  double _orbitPitch = 0.0;

  Shot get activeShot => _activeShot;
  bool get inFlight => _flight != null || _curveFlight != null;
  double? get curveProgress => _curveFlight == null
      ? null
      : (_flightElapsed / _curveDuration).clamp(0.0, 1.0);

  /// Smoothly flies the camera from its current pose to [targetShot].
  @override
  void flyTo(Shot targetShot, {double fly = 1.6, bool back = false, bool cut = false}) {
    final current = Shot(
      camera.position.clone(),
      camera.target.clone(),
      fovDegrees: camera.fovRadiansY * vm.radians2Degrees,
      drift: 0,
    );
    _orbitYaw = 0;
    _orbitPitch = 0;
    _curveFlight = null;
    _activeShot = targetShot;
    if (cut) {
      _flight = null;
      _applyPose(targetShot.eye, targetShot.target, targetShot.fovRadians);
      return;
    }
    _flight = Flight(current, targetShot, fly: fly, back: back);
    _flightElapsed = 0.0;
  }

  /// Drives the camera along a custom parametric curve [evaluator] over [duration] seconds.
  @override
  void flyCurve(ShotCurveEvaluator evaluator, {required double duration}) {
    _orbitYaw = 0;
    _orbitPitch = 0;
    _flight = null;
    _curveFlight = evaluator;
    _curveDuration = duration <= 0 ? 0.001 : duration;
    _flightElapsed = 0.0;
    _activeShot = evaluator(1.0);
    final startShot = evaluator(0.0);
    _applyPose(startShot.eye, startShot.target, startShot.fovRadians);
  }

  /// Updates the active district marker (used by [World3D] subclasses/hosts).
  @override
  void setActiveDistrict(Object district) {}

  /// Updates the target time-of-day progress (`0.0` morning -> `1.0` night).
  @override
  void setDayProgress(double progress) {}

  /// Updates the rooftop laptop lid closure target (`0.0` open -> `1.0` closed).
  @override
  void setLaptopLidClose(double progress) {}

  /// Updates the Data Center laptop lid opening target (`0.0` closed -> `1.0` open).
  @override
  void setDataCenterLidOpen(double progress) {}

  /// Updates the conference hall wall monitor preview page.
  @override
  void setConferenceMonitorPage(int page) {}

  /// Adds subtle pointer orbit while the presenter drags the stage.
  void orbitDelta(double dx, double dy) {
    _orbitYaw = (_orbitYaw - dx * 0.004).clamp(-0.65, 0.65);
    _orbitPitch = (_orbitPitch + dy * 0.003).clamp(-0.35, 0.35);
  }

  /// Resets any manual drag offset.
  void resetOrbit() {
    _orbitYaw = 0.0;
    _orbitPitch = 0.0;
  }

  /// Advances flight and idle breathing drift by [dt] seconds.
  void update(double dt) {
    _clock += dt;
    final curve = _curveFlight;
    if (curve != null) {
      _flightElapsed += dt;
      final t = (_flightElapsed / _curveDuration).clamp(0.0, 1.0);
      final shot = curve(t);
      _applyPose(shot.driftedEye(_clock), shot.target, shot.fovRadians);
      if (t >= 1.0) {
        _curveFlight = null;
        _activeShot = shot;
      }
      return;
    }

    final flight = _flight;
    if (flight != null) {
      _flightElapsed += dt;
      final t = flight.duration <= 0
          ? 1.0
          : (_flightElapsed / flight.duration).clamp(0.0, 1.0);
      final pose = flight.sample(t, clockTime: _clock);
      _applyPose(pose.eye, pose.target, pose.fovRadians);
      if (t >= 1.0) {
        _flight = null;
      }
      return;
    }

    // Idle settled breathing + optional subtle manual inspection offset.
    final baseEye = _activeShot.driftedEye(_clock);
    final baseTarget = _activeShot.target;
    if (_orbitYaw.abs() > 1e-4 || _orbitPitch.abs() > 1e-4) {
      final offset = baseEye - baseTarget;
      final rotY = vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), _orbitYaw);
      final rotated = rotY.rotated(offset);
      rotated.y = (rotated.y + offset.length * math.sin(_orbitPitch) * 0.5).clamp(1.2, 85.0);
      _applyPose(baseTarget + rotated, baseTarget, _activeShot.fovRadians);
    } else {
      _applyPose(baseEye, baseTarget, _activeShot.fovRadians);
    }
  }

  void _applyPose(vm.Vector3 eye, vm.Vector3 target, double fovRadians) {
    // Guard against degenerate target == eye.
    if ((target - eye).length2 < 1e-6) return;
    camera.position = eye;
    camera.target = target;
    camera.fovRadiansY = fovRadians;
  }
}
