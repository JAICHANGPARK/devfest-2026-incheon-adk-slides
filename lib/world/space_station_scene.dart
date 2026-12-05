import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'dash_mascot.dart';
import 'flutter_phone_app.dart';
import 'math_helpers.dart';
import 'pbr_materials.dart';
import 'shapes.dart';
import 'shot.dart';
import 'songdo_plan.dart';

/// Cel-shaded ink outline & rim-halo material paired with negative-scale
/// inverted-hull meshes (`scale: vm.Vector3.all(-1.0)`).
class _ToonOutlineMaterial extends UnlitMaterial {
  _ToonOutlineMaterial(Color color) {
    displayReferred = true;
    baseColorFactor = vm.Vector4(color.r, color.g, color.b, 1.0);
  }
}

/// Orbital flight phase for the Dash Rocket Ship.
enum SpaceFlightMode { hidden, padReady, ascending, orbitDocked, descending }

/// High-orbit 3D Spaceship Command Bridge floating above a stylized **Cartoon /
/// Cel-Shaded** Planet Earth, Moon, Ringed Planet, nebula ribbons, 4-point
/// comic star sparkles, and shooting stars at `origin = (0, 520, -40)`.
class SpaceStationScene {
  SpaceStationScene(Scene scene, CityPbrAssets pbr) {
    _build(scene, pbr);
  }

  /// World-space origin of the orbital command bridge high above Songdo.
  static final vm.Vector3 origin = vm.Vector3(0.0, 520.0, -40.0);

  /// Top surface height of the Songdo Launch Station blast pad (`y = 0.55m`).
  static const double launchPadTopY = 0.55;

  /// Vertical offset from the Crew Spacecraft origin to its 4 lander feet.
  static const double crewFootOffsetY = 1.45;

  /// Vertical offset from the stacked 3-stage rocket origin to Stage 1's 4 feet.
  static const double stage1FootOffsetY = 7.85;

  /// Backwards-compatible alias for the upper Crew Spacecraft foot offset.
  static const double rocketFootOffsetY = crewFootOffsetY;

  /// World-space launch pad position where the full 3-stage rocket blasts off.
  static final vm.Vector3 rocketLaunchStart =
      SongdoPlan.launchStationCenter +
      vm.Vector3(0.0, launchPadTopY + stage1FootOffsetY, 0.0);

  /// World-space Songdo pad touchdown position for the returning Crew Spacecraft.
  static final vm.Vector3 rocketReturnLandPos =
      SongdoPlan.launchStationCenter +
      vm.Vector3(0.0, launchPadTopY + crewFootOffsetY, 0.0);

  /// Top surface height of the Songdo LZ-1 Booster Recovery Pad (`y = 0.36m`).
  static const double recoveryPadTopY = 0.36;

  /// Vertical offset from Stage 2 origin to its 4 landing foot pads (`y = -4.30m`).
  static const double stage2FootOffsetY = 4.30;

  /// World-space Songdo LZ-1 landing position for the reusable Stage 1 booster.
  static final vm.Vector3 boosterRecoveryLandPos =
      SongdoPlan.boosterRecoveryCenter +
      vm.Vector3(0.0, recoveryPadTopY + stage1FootOffsetY, 0.0);

  /// Top surface height of the Alien Planet Landing Pad (`y = 0.45m`).
  static const double alienPadTopY = 0.45;

  /// Local offset of the Alien Planet Landing Pad relative to [origin].
  static final vm.Vector3 alienPadLocalCenter = vm.Vector3(5.6, 0.0, -16.5);

  /// Local offset of the Alien Planet LZ-2 Stage 2 Recovery Pad relative to [origin].
  static final vm.Vector3 alienStage2PadLocalCenter = vm.Vector3(13.8, 0.0, -21.0);

  /// World-space Alien Planet Landing Pad position where the Crew Spacecraft lands.
  static final vm.Vector3 rocketOrbitPark =
      origin +
      alienPadLocalCenter +
      vm.Vector3(0.0, alienPadTopY + crewFootOffsetY, 0.0);

  /// World-space Alien Planet LZ-2 position where the reusable Stage 2 booster lands.
  static final vm.Vector3 stage2OrbitPark =
      origin +
      alienStage2PadLocalCenter +
      vm.Vector3(0.0, alienPadTopY + stage2FootOffsetY, 0.0);

  /// Hero camera shot framing the Songdo Rocket Launch Station, gantry tower, and 3-stage rocket.
  static Shot get launchPadHeroShot => Shot(
    SongdoPlan.launchStationCenter + vm.Vector3(14.0, 6.8, 25.0),
    SongdoPlan.launchStationCenter + vm.Vector3(-0.5, 7.2, 0.0),
    fovDegrees: 48.0,
    drift: 0.0,
  );

  static const double screenW = 3.20;
  static const double screenH = 1.80; // 16:9 wide orbital monitor
  static const double fov0 = 32.0;

  /// World-space center of the 16:9 `adk web` command monitor.
  static final vm.Vector3 screenMid = origin + vm.Vector3(0.0, 2.42, -2.55);

  /// Unit normal pointing outward (`+Z`) toward the bridge crew & camera.
  static final vm.Vector3 screenFacing = vm.Vector3(0.0, 0.0, 1.0);

  /// Interior overview shot framing the bridge, `adk web` monitor, Dash crew,
  /// and Cartoon Earth + Moon through the panoramic forward viewport.
  static Shot get bridgeOverviewShot => Shot.rightFramed(
    eye: origin + vm.Vector3(0.45, 2.55, 5.15),
    subject: origin + vm.Vector3(0.0, 2.28, -2.55),
    fov: 46.0,
    rightBias: 0.36,
  );

  /// Shot locked squarely onto the 16:9 orbital `adk web` monitor.
  static Shot get monitorLockShot {
    final d0 = (screenH * 0.5) / math.tan(fov0 * math.pi / 360.0);
    return Shot(
      screenMid + screenFacing * d0,
      screenMid,
      fovDegrees: fov0,
      drift: 0.0,
    );
  }

  /// Computes active rocket stage (`1`, `2`, or `3` Crew Spacecraft) and
  /// normalized detachment progress (`0.0..1.0`) for Stage 1 and Stage 2.
  static ({int activeStage, double stage1Sep, double stage2Sep})
  computeStageSeparation(double progress, {bool descending = false}) {
    if (descending) {
      return (activeStage: 3, stage1Sep: 1.0, stage2Sep: 1.0);
    }
    final p = progress.clamp(0.0, 1.0);
    final stage1Sep = p < 0.34 ? 0.0 : ((p - 0.34) / 0.16).clamp(0.0, 1.0);
    final stage2Sep = p < 0.50 ? 0.0 : ((p - 0.50) / 0.16).clamp(0.0, 1.0);
    final activeStage = p < 0.34 ? 1 : (p < 0.50 ? 2 : 3);
    return (
      activeStage: activeStage,
      stage1Sep: stage1Sep,
      stage2Sep: stage2Sep,
    );
  }

  /// Computes the reusable Stage 1 Booster's world-space pose and landing burn thrust
  /// as it separates at `p = 0.34`, flips, glides back, and lands upright on Songdo `LZ-1`.
  static ({vm.Vector3 position, vm.Quaternion rotation, double thrust})
  computeStage1BoosterPose(double progress, {bool descending = false}) {
    if (descending) {
      return (
        position: boosterRecoveryLandPos.clone(),
        rotation: vm.Quaternion.identity(),
        thrust: 0.0,
      );
    }
    final p = progress.clamp(0.0, 1.0);
    if (p < 0.34) {
      return computeRocketPose(p);
    }

    final sepPose = computeRocketPose(0.34);
    final flipPeak = vm.Vector3(68.0, 72.0, 56.0);
    final lzHover = boosterRecoveryLandPos + vm.Vector3(0.0, 24.0, 0.0);

    if (p <= 0.44) {
      final u = smoothstep(0.0, 1.0, (p - 0.34) / 0.10);
      final pos = vm.Vector3(
        _lerp(sepPose.position.x, flipPeak.x, u),
        _lerp(sepPose.position.y, flipPeak.y, u),
        _lerp(sepPose.position.z, flipPeak.z, u),
      );
      final rotX = _lerp(-0.18, 0.0, u);
      final rotZ = math.sin(u * math.pi) * 0.55;
      return (
        position: pos,
        rotation: vm.Quaternion.euler(0.0, rotX, rotZ),
        thrust: 0.0,
      );
    }

    if (p <= 0.68) {
      final v = smoothstep(0.0, 1.0, (p - 0.44) / 0.24);
      final pos = vm.Vector3(
        _lerp(flipPeak.x, lzHover.x, v),
        _lerp(flipPeak.y, lzHover.y, v),
        _lerp(flipPeak.z, lzHover.z, v),
      );
      return (
        position: pos,
        rotation: vm.Quaternion.identity(),
        thrust: 0.0,
      );
    }

    if (p <= 0.82) {
      final v = ((p - 0.68) / 0.14).clamp(0.0, 1.0);
      final decel = 1.0 - math.pow(1.0 - v, 2.6).toDouble();
      final pos = vm.Vector3(
        boosterRecoveryLandPos.x,
        _lerp(lzHover.y, boosterRecoveryLandPos.y, decel),
        boosterRecoveryLandPos.z,
      );
      final thrust = v < 0.90
          ? _lerp(0.90, 0.50, v / 0.90)
          : _lerp(0.50, 0.0, (v - 0.90) / 0.10);
      return (
        position: pos,
        rotation: vm.Quaternion.identity(),
        thrust: thrust,
      );
    }

    return (
      position: boosterRecoveryLandPos.clone(),
      rotation: vm.Quaternion.identity(),
      thrust: 0.0,
    );
  }

  /// Computes the reusable Stage 2 Booster's world-space pose and landing burn thrust
  /// as it separates at `p = 0.50` and lands upright on Alien Planet `LZ-2`.
  static ({vm.Vector3 position, vm.Quaternion rotation, double thrust})
  computeStage2BoosterPose(double progress, {bool descending = false}) {
    if (descending) {
      return (
        position: stage2OrbitPark.clone(),
        rotation: vm.Quaternion.identity(),
        thrust: 0.0,
      );
    }
    final p = progress.clamp(0.0, 1.0);
    if (p < 0.50) {
      return computeRocketPose(p);
    }

    final sep2Pose = computeRocketPose(0.50);
    final alienS2Hover = stage2OrbitPark + vm.Vector3(2.5, 30.0, 2.0);

    if (p <= 0.68) {
      final u = smoothstep(0.0, 1.0, (p - 0.50) / 0.18);
      final pos = vm.Vector3(
        _lerp(sep2Pose.position.x, alienS2Hover.x, u),
        _lerp(sep2Pose.position.y, alienS2Hover.y, u),
        _lerp(sep2Pose.position.z, alienS2Hover.z, u),
      );
      final rotX = _lerp(-0.10, 0.0, u);
      final rotY = _lerp(0.10, 0.0, u);
      return (
        position: pos,
        rotation: vm.Quaternion.euler(rotY, rotX, 0.0),
        thrust: p < 0.55 ? 0.0 : 0.45,
      );
    }

    if (p <= 0.84) {
      final v = ((p - 0.68) / 0.16).clamp(0.0, 1.0);
      final decel = 1.0 - math.pow(1.0 - v, 2.6).toDouble();
      final pos = vm.Vector3(
        stage2OrbitPark.x,
        _lerp(alienS2Hover.y, stage2OrbitPark.y, decel),
        stage2OrbitPark.z,
      );
      final thrust = v < 0.90
          ? _lerp(0.85, 0.45, v / 0.90)
          : _lerp(0.45, 0.0, (v - 0.90) / 0.10);
      return (
        position: pos,
        rotation: vm.Quaternion.identity(),
        thrust: thrust,
      );
    }

    return (
      position: stage2OrbitPark.clone(),
      rotation: vm.Quaternion.identity(),
      thrust: 0.0,
    );
  }

  static vm.Vector3 _cubicBezier(
    vm.Vector3 p0,
    vm.Vector3 p1,
    vm.Vector3 p2,
    vm.Vector3 p3,
    double t,
  ) {
    final u = 1.0 - t;
    final uu = u * u;
    final tt = t * t;
    return p0 * (uu * u) +
        p1 * (3.0 * uu * t) +
        p2 * (3.0 * u * tt) +
        p3 * (tt * t);
  }

  static vm.Vector3 _cubicBezierTangent(
    vm.Vector3 p0,
    vm.Vector3 p1,
    vm.Vector3 p2,
    vm.Vector3 p3,
    double t,
  ) {
    final u = 1.0 - t;
    return (p1 - p0) * (3.0 * u * u) +
        (p2 - p1) * (6.0 * u * t) +
        (p3 - p2) * (3.0 * t * t);
  }

  static vm.Quaternion _nlerpQuat(
    vm.Quaternion a,
    vm.Quaternion b,
    double t,
  ) {
    final dot = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;
    final sign = dot < 0.0 ? -1.0 : 1.0;
    final omt = 1.0 - t;
    return vm.Quaternion(
      a.x * omt + b.x * sign * t,
      a.y * omt + b.y * sign * t,
      a.z * omt + b.z * sign * t,
      a.w * omt + b.w * sign * t,
    ).normalized();
  }

  /// Computes the Dash Rocket Ship's world-space position, rotation, and thruster
  /// intensity along the parabolic gravity-turn Songdo -> Alien Planet Station
  /// (`!descending`) or Crew Spacecraft return (`descending`) arc.
  static ({vm.Vector3 position, vm.Quaternion rotation, double thrust})
  computeRocketPose(double progress, {bool descending = false}) {
    final p = progress.clamp(0.0, 1.0);
    final up = vm.Vector3(0.0, 1.0, 0.0);
    if (descending) {
      final alienDepart = rocketOrbitPark + vm.Vector3(-2.0, 34.0, 6.0);
      final descP1 = vm.Vector3(-90.0, 410.0, 12.0);
      final descP2 = vm.Vector3(10.0, 185.0, 52.0);
      final landingHover = rocketReturnLandPos + vm.Vector3(0.0, 36.0, 0.0);

      vm.Vector3 pos;
      vm.Quaternion rot = vm.Quaternion.identity();
      double thrust;

      if (p <= 0.22) {
        if (p <= 0.10) {
          pos = rocketOrbitPark.clone();
          thrust = p < 0.04 ? 0.0 : smoothstep(0.04, 0.10, p) * 0.85;
        } else {
          final u = ((p - 0.10) / 0.12).clamp(0.0, 1.0);
          final accel = u * u * (0.45 + 0.55 * u);
          pos = vm.Vector3(
            _lerp(rocketOrbitPark.x, alienDepart.x, accel),
            _lerp(rocketOrbitPark.y, alienDepart.y, accel),
            _lerp(rocketOrbitPark.z, alienDepart.z, accel),
          );
          final pitchT = smoothstep(0.35, 1.0, u);
          rot = vm.Quaternion.euler(-0.25 * pitchT, 0.42 * pitchT, 0.08 * pitchT);
          thrust = _lerp(0.85, 1.0, smoothstep(0.0, 0.30, u));
        }
      } else if (p <= 0.64) {
        final v = smoothstep(0.0, 1.0, (p - 0.22) / 0.42);
        pos = _cubicBezier(alienDepart, descP1, descP2, landingHover, v);
        final uprightT = smoothstep(0.65, 1.0, v);
        final glideRot = vm.Quaternion.euler(-0.25, 0.42, 0.08);
        rot = _nlerpQuat(glideRot, vm.Quaternion.identity(), uprightT);
        thrust = _lerp(0.85, 0.95, v);
      } else if (p <= 0.84) {
        final v = ((p - 0.64) / 0.20).clamp(0.0, 1.0);
        final decel = 1.0 - math.pow(1.0 - v, 2.6).toDouble();
        pos = vm.Vector3(
          rocketReturnLandPos.x,
          _lerp(landingHover.y, rocketReturnLandPos.y, decel),
          rocketReturnLandPos.z,
        );
        thrust = v < 0.90
            ? _lerp(0.95, 0.55, v / 0.90)
            : _lerp(0.55, 0.0, (v - 0.90) / 0.10);
      } else {
        pos = rocketReturnLandPos.clone();
        thrust = 0.0;
      }

      return (
        position: pos,
        rotation: rot,
        thrust: thrust,
      );
    }

    final p0 = rocketLaunchStart;
    final p1 = rocketLaunchStart + vm.Vector3(0.0, 86.6, 0.0);
    final p2 = vm.Vector3(-210.0, 340.0, -35.0);
    final alienHover = rocketOrbitPark + vm.Vector3(1.5, 36.0, 2.0);

    vm.Vector3 pos;
    vm.Quaternion rot = vm.Quaternion.identity();
    double thrust;

    if (p <= 0.15) {
      pos = rocketLaunchStart.clone();
      thrust = p < 0.08 ? 0.0 : smoothstep(0.08, 0.15, p) * 0.85;
    } else if (p <= 0.64) {
      final s = ((p - 0.15) / 0.49).clamp(0.0, 1.0);
      final t = s * (0.35 + 0.65 * s);
      pos = _cubicBezier(p0, p1, p2, alienHover, t);
      final vel = _cubicBezierTangent(p0, p1, p2, alienHover, t).normalized();
      final tangentRot = vm.Quaternion.fromTwoVectors(up, vel);

      if (t < 0.04) {
        rot = vm.Quaternion.identity();
      } else if (s < 0.78) {
        final blendIn = smoothstep(0.04, 0.12, t);
        rot = _nlerpQuat(vm.Quaternion.identity(), tangentRot, blendIn);
      } else {
        final uprightT = smoothstep(0.78, 1.0, s);
        rot = _nlerpQuat(tangentRot, vm.Quaternion.identity(), uprightT);
      }

      if (p <= 0.32) {
        thrust = _lerp(0.85, 1.0, smoothstep(0.15, 0.22, p));
      } else if (p < 0.35 || (p >= 0.48 && p < 0.51)) {
        // MECO & SECO thrust cutoff right at Stage 1 and Stage 2 separation
        thrust = 0.0;
      } else {
        thrust = 1.0;
      }
    } else if (p <= 0.84) {
      final v = ((p - 0.64) / 0.20).clamp(0.0, 1.0);
      final decel = 1.0 - math.pow(1.0 - v, 2.6).toDouble();
      pos = vm.Vector3(
        _lerp(alienHover.x, rocketOrbitPark.x, decel),
        _lerp(alienHover.y, rocketOrbitPark.y, decel),
        _lerp(alienHover.z, rocketOrbitPark.z, decel),
      );
      thrust = v < 0.90
          ? _lerp(0.95, 0.55, v / 0.90)
          : _lerp(0.55, 0.0, (v - 0.90) / 0.10);
    } else {
      pos = rocketOrbitPark.clone();
      thrust = 0.0;
    }

    return (
      position: pos,
      rotation: rot,
      thrust: thrust,
    );
  }

  /// Smooth orbital launch: Eval Lab -> Songdo Launch Station -> Parabolic Gravity Turn
  /// & Stage 1/2 Separation -> Alien Planet Station Touchdown -> Command Bridge.
  static Shot computeEntryShot(double progress, Shot fromShot) {
    final p = progress.clamp(0.0, 1.0);
    final padShot = launchPadHeroShot;
    final alienPadHeroEye = origin + vm.Vector3(15.5, 7.6, -2.5);
    final portalEye = origin + vm.Vector3(2.2, 3.0, 11.2);
    final portalTarget = origin + vm.Vector3(0.5, 2.3, -6.0);
    final endShot = bridgeOverviewShot;

    Shot chaseShotAt(double prog) {
      final r = computeRocketPose(prog).position;
      final t = ((prog - 0.32) / 0.32).clamp(0.0, 1.0);
      final offset = vm.Vector3(
        prog < 0.48
            ? _lerp(14.0, 22.0, ((prog - 0.32) / 0.16).clamp(0.0, 1.0))
            : _lerp(22.0, 12.0, ((prog - 0.48) / 0.16).clamp(0.0, 1.0)),
        prog < 0.48
            ? _lerp(-1.8, 3.0, ((prog - 0.32) / 0.16).clamp(0.0, 1.0))
            : _lerp(3.0, 3.2, ((prog - 0.48) / 0.16).clamp(0.0, 1.0)),
        prog < 0.48
            ? _lerp(22.0, 26.0, ((prog - 0.32) / 0.16).clamp(0.0, 1.0))
            : _lerp(26.0, 16.0, ((prog - 0.48) / 0.16).clamp(0.0, 1.0)),
      );
      final fov = prog < 0.48
          ? _lerp(48.0, 56.0, ((prog - 0.32) / 0.16).clamp(0.0, 1.0))
          : _lerp(56.0, 48.0, ((prog - 0.48) / 0.16).clamp(0.0, 1.0));
      return Shot(
        r + offset,
        r + vm.Vector3(0.0, _lerp(-2.6, 0.0, t), 0.0),
        fovDegrees: fov,
        drift: 0.0,
      );
    }

    if (p <= 0.15) {
      final u = smoothstep(0.0, 1.0, p / 0.15);
      return Shot(
        vm.Vector3(
          _lerp(fromShot.eye.x, padShot.eye.x, u),
          _lerp(fromShot.eye.y, padShot.eye.y, u),
          _lerp(fromShot.eye.z, padShot.eye.z, u),
        ),
        vm.Vector3(
          _lerp(fromShot.target.x, padShot.target.x, u),
          _lerp(fromShot.target.y, padShot.target.y, u),
          _lerp(fromShot.target.z, padShot.target.z, u),
        ),
        fovDegrees: _lerp(fromShot.fovDegrees, padShot.fovDegrees, u),
        drift: 0.0,
      );
    }

    if (p <= 0.32) {
      final u = ((p - 0.15) / 0.17).clamp(0.0, 1.0);
      final r = computeRocketPose(p).position;
      final chaseEnd = chaseShotAt(0.32);
      final eyeBlend = smoothstep(0.46, 1.0, u);
      final eye = padShot.eye * (1.0 - eyeBlend) + chaseEnd.eye * eyeBlend;
      final padLookTarget = vm.Vector3(
        r.x - 0.3 * (1.0 - eyeBlend),
        math.max(padShot.target.y, r.y - 1.0),
        r.z,
      );
      final target =
          padLookTarget * (1.0 - eyeBlend) + chaseEnd.target * eyeBlend;
      return Shot(
        eye,
        target,
        fovDegrees: _lerp(padShot.fovDegrees, 48.0, eyeBlend),
        drift: 0.0,
      );
    }

    if (p <= 0.64) {
      return chaseShotAt(p);
    }

    if (p <= 0.84) {
      final v = smoothstep(0.0, 1.0, (p - 0.64) / 0.20);
      final chaseEnd = chaseShotAt(0.64);
      final r = computeRocketPose(p).position;
      final eye = chaseEnd.eye * (1.0 - v) + alienPadHeroEye * v;
      final padLook = vm.Vector3(r.x - 1.2 * v, math.max(origin.y + 3.2, r.y), r.z);
      final target = chaseEnd.target * (1.0 - v) + padLook * v;
      return Shot(
        eye,
        target,
        fovDegrees: _lerp(48.0, 46.0, v),
        drift: 0.0,
      );
    }

    if (p <= 0.93) {
      final v = smoothstep(0.0, 1.0, (p - 0.84) / 0.09);
      final alienPadLookEnd = vm.Vector3(
        rocketOrbitPark.x - 1.2,
        origin.y + 3.2,
        rocketOrbitPark.z,
      );
      return Shot(
        alienPadHeroEye * (1.0 - v) + portalEye * v,
        alienPadLookEnd * (1.0 - v) + portalTarget * v,
        fovDegrees: _lerp(46.0, 47.0, v),
        drift: 0.0,
      );
    }

    final w = smoothstep(0.0, 1.0, (p - 0.93) / 0.07);
    return Shot(
      portalEye * (1.0 - w) + endShot.eye * w,
      portalTarget * (1.0 - w) + endShot.target * w,
      fovDegrees: _lerp(47.0, endShot.fovDegrees, w),
      drift: 0.0,
    );
  }

  /// Smooth zoom from [bridgeOverviewShot] directly onto the 16:9 `adk web` monitor.
  static Shot computeMonitorZoomShot(double progress) {
    final u = smoothstep(0.0, 1.0, progress.clamp(0.0, 1.0));
    final start = bridgeOverviewShot;
    final end = monitorLockShot;
    return Shot(
      start.eye * (1.0 - u) + end.eye * u,
      start.target * (1.0 - u) + end.target * u,
      fovDegrees: _lerp(start.fovDegrees, end.fovDegrees, u),
      drift: 0.0,
    );
  }

  /// Smooth return flight: Bridge Monitor -> Alien Planet Liftoff -> Spaceflight
  /// -> Songdo Launch Station Touchdown -> Songdo Evening Overview ([nextShot]).
  static Shot computeExitShot(double progress, Shot nextShot) {
    final p = progress.clamp(0.0, 1.0);
    final start = monitorLockShot;
    final portalEye = origin + vm.Vector3(2.2, 3.0, 11.2);
    final alienPadHeroEye = origin + vm.Vector3(15.5, 7.6, -2.5);
    final landingPadEye =
        SongdoPlan.launchStationCenter + vm.Vector3(16.0, 7.2, 26.5);

    Shot reEntryChaseAt(double prog) {
      final r = computeRocketPose(prog, descending: true).position;
      final u = ((prog - 0.22) / 0.42).clamp(0.0, 1.0);
      final offset = vm.Vector3(
        _lerp(8.2, 10.6, u),
        _lerp(3.0, 4.4, u),
        _lerp(13.0, 16.5, u),
      );
      final fov = prog < 0.43
          ? _lerp(48.0, 54.0, ((prog - 0.22) / 0.21).clamp(0.0, 1.0))
          : _lerp(54.0, 48.0, ((prog - 0.43) / 0.21).clamp(0.0, 1.0));
      return Shot(
        r + offset,
        r + vm.Vector3(0.0, -0.4, 0.0),
        fovDegrees: fov,
        drift: 0.0,
      );
    }

    if (p <= 0.22) {
      final u = smoothstep(0.0, 1.0, p / 0.22);
      final r = computeRocketPose(p, descending: true).position;
      final chaseStart = reEntryChaseAt(0.22);
      final eye = u < 0.55
          ? start.eye * (1.0 - u / 0.55) +
              (portalEye * 0.45 + alienPadHeroEye * 0.55) * (u / 0.55)
          : (portalEye * 0.45 + alienPadHeroEye * 0.55) *
                  (1.0 - (u - 0.55) / 0.45) +
              chaseStart.eye * ((u - 0.55) / 0.45);
      final look = vm.Vector3(r.x - 0.4 * (1.0 - u), r.y + 0.4, r.z);
      final target = start.target * (1.0 - smoothstep(0.0, 0.45, u)) +
          look * smoothstep(0.0, 0.45, u);
      return Shot(
        eye,
        target,
        fovDegrees: _lerp(start.fovDegrees, 48.0, u),
        drift: 0.0,
      );
    }

    if (p <= 0.64) {
      return reEntryChaseAt(p);
    }

    if (p <= 0.84) {
      final v = smoothstep(0.0, 1.0, (p - 0.64) / 0.20);
      final chaseEnd = reEntryChaseAt(0.64);
      final r = computeRocketPose(p, descending: true).position;
      final eye = chaseEnd.eye * (1.0 - v) + landingPadEye * v;
      final padTarget = vm.Vector3(r.x + 4.0 * v, math.max(4.4, r.y + 0.6), r.z);
      final target = chaseEnd.target * (1.0 - v) + padTarget * v;
      return Shot(
        eye,
        target,
        fovDegrees: _lerp(48.0, 48.0, v),
        drift: 0.0,
      );
    }

    final w = smoothstep(0.0, 1.0, (p - 0.84) / 0.16);
    final padTargetEnd =
        SongdoPlan.launchStationCenter + vm.Vector3(4.0, 4.4, 0.0);
    return Shot(
      landingPadEye * (1.0 - w) + nextShot.eye * w,
      padTargetEnd * (1.0 - w) + nextShot.target * w,
      fovDegrees: _lerp(48.0, nextShot.fovDegrees, w),
      drift: 0.0,
    );
  }

  static const Color _comicInk = Color(0xFF090D1C);

  final UnlitMaterial _monitorMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final UnlitMaterial _earthMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final UnlitMaterial _earthCloudsMaterial = UnlitMaterial()
    ..alphaMode = AlphaMode.blend
    ..baseColorFactor = vm.Vector4(1, 1, 1, 0.94);

  final UnlitMaterial _moonMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final UnlitMaterial _ringPlanetMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final UnlitMaterial _rocketHullMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final UnlitMaterial _launchSignMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final UnlitMaterial _recoverySignMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final List<PhysicallyBasedMaterial> _pulseLedMats =
      <PhysicallyBasedMaterial>[];
  final List<Node> _sparkleStars = <Node>[];
  final List<Node> _shootingStars = <Node>[];
  final List<Node> _rocketExhaustPuffs = <Node>[];
  final List<Node> _sepBurstPuffs = <Node>[];
  final List<Node> _flameBulges = <Node>[];
  final List<
      ({
        Node node,
        double dirX,
        double dirZ,
        double maxReachX,
        double maxReachZ,
        double peakY,
        double baseScale,
        double phase,
        int tier,
      })> _padCloudUnits = [];
  final List<
      ({
        Node node,
        double dirX,
        double dirZ,
        double maxReachX,
        double maxReachZ,
        double peakY,
        double baseScale,
        double phase,
        int tier,
      })> _alienPadCloudUnits = [];
  final List<
      ({
        Node node,
        double dirX,
        double dirZ,
        double maxReachX,
        double maxReachZ,
        double peakY,
        double baseScale,
        double phase,
        int tier,
      })> _recoveryPadCloudUnits = [];

  late final Node _root;
  late final Node _launchStationRoot;
  late final Node _recoveryStationRoot;
  late final Node _umbilicalArmNode;
  late final PhysicallyBasedMaterial _towerBeaconMat;
  late final Node _rocketRoot;
  late final Node _stage1Node;
  late final Node _stage2Node;
  late final Node _stage1FlameNode;
  late final Node _stage2FlameNode;
  late final Node _crewFlameNode;
  late final Node _earthNode;
  late final Node _earthCloudsNode;
  late final Node _moonNode;
  late final Node _ringedPlanetNode;
  late final DashInstance captainDash;
  late final DashInstance pilotDash;
  late final DashInstance rocketDash;
  bool _texturesBaked = false;

  void _build(Scene scene, CityPbrAssets pbr) {
    _root = Node(name: 'orbital_space_station')..position = origin;
    scene.add(_root);
    _buildLaunchStation(scene);
    _buildBoosterRecoveryStation(scene);
    _buildDashRocket(scene);

    final inkMat = _ToonOutlineMaterial(_comicInk);
    final atmoCyanHalo = _ToonOutlineMaterial(const Color(0xFF38BDF8));

    // 1. Comic Starfield, 4-point Sparkles, Nebula Ribbons & Shooting Stars.
    _root.add(_buildOrbitalStars());
    _buildComicSparklesAndNebula();
    _buildShootingStars();

    // 2. Cartoon Cel-Shaded Planet Earth (rising above Alien Planet horizon).
    final earthCenter = vm.Vector3(14.0, 14.0, -68.0);
    _earthNode = WorldShapes.meshNode(
      name: 'orbital_cartoon_earth',
      geometry: SphereGeometry(radius: 12.5, segments: 36, rings: 26),
      material: _earthMaterial,
      position: earthCenter,
      shadowMode: ShadowCastingMode.off,
    );
    _root.add(_earthNode);

    _earthCloudsNode = WorldShapes.meshNode(
      name: 'orbital_cartoon_earth_clouds',
      geometry: SphereGeometry(radius: 12.85, segments: 36, rings: 26),
      material: _earthCloudsMaterial,
      position: earthCenter,
      shadowMode: ShadowCastingMode.off,
    );
    _root.add(_earthCloudsNode);

    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_cartoon_earth_halo',
        geometry: SphereGeometry(radius: 13.25, segments: 32, rings: 22),
        material: atmoCyanHalo,
        position: earthCenter,
        scale: vm.Vector3.all(-1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_cartoon_earth_ink',
        geometry: SphereGeometry(radius: 13.60, segments: 32, rings: 22),
        material: inkMat,
        position: earthCenter,
        scale: vm.Vector3.all(-1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 3. Cartoon Cel-Shaded Moon + Black Ink Outline.
    final moonCenter = vm.Vector3(32.0, 20.0, -62.0);
    _moonNode = WorldShapes.meshNode(
      name: 'orbital_cartoon_moon',
      geometry: SphereGeometry(radius: 3.1, segments: 24, rings: 18),
      material: _moonMaterial,
      position: moonCenter,
      shadowMode: ShadowCastingMode.off,
    );
    _root.add(_moonNode);
    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_cartoon_moon_ink',
        geometry: SphereGeometry(radius: 3.28, segments: 24, rings: 18),
        material: inkMat,
        position: moonCenter,
        scale: vm.Vector3.all(-1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 4. Stylized Cartoon Ringed Planet on the opposite side of the viewport.
    final planetCenter = vm.Vector3(-18.0, 15.0, -64.0);
    _ringedPlanetNode = WorldShapes.meshNode(
      name: 'orbital_cartoon_ringed_planet',
      geometry: SphereGeometry(radius: 3.6, segments: 24, rings: 18),
      material: _ringPlanetMaterial,
      position: planetCenter,
      shadowMode: ShadowCastingMode.off,
    );
    _root.add(_ringedPlanetNode);
    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_cartoon_ringed_planet_ink',
        geometry: SphereGeometry(radius: 3.82, segments: 24, rings: 18),
        material: inkMat,
        position: planetCenter,
        scale: vm.Vector3.all(-1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    final ringColorMat = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.133, 0.827, 0.933, 1.0);
    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_cartoon_planet_ring',
        geometry: TorusGeometry(radius: 5.5, tubeRadius: 0.34, radialSegments: 36),
        material: ringColorMat,
        position: planetCenter,
        rotX: 0.36,
        rotZ: -0.28,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'orbital_cartoon_planet_ring_ink',
        geometry: TorusGeometry(radius: 5.5, tubeRadius: 0.44, radialSegments: 36),
        material: inkMat,
        position: planetCenter,
        rotX: 0.36,
        rotZ: -0.28,
        scale: vm.Vector3.all(-1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 5. Spaceship Command Bridge Hull (Cohesive Pop-Art Comic Trim).
    final deckDark = WorldShapes.pbr(
      const Color(0xFF10192E),
      metallic: 0.60,
      roughness: 0.38,
    );
    final hullSlate = WorldShapes.pbr(
      const Color(0xFF1C2944),
      metallic: 0.56,
      roughness: 0.38,
    );
    final consoleSlate = WorldShapes.pbr(
      const Color(0xFF162138),
      metallic: 0.64,
      roughness: 0.32,
    );
    final cyanGlow = WorldShapes.glow(DeckPalette.cyan, strength: 2.4);
    final indigoGlow = WorldShapes.glow(DeckPalette.indigo, strength: 2.0);
    final emeraldGlow = WorldShapes.glow(DeckPalette.emerald, strength: 2.2);
    final popYellow = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.992, 0.878, 0.278, 1.0);
    final popCoral = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.984, 0.443, 0.522, 1.0);
    _pulseLedMats.addAll([cyanGlow, indigoGlow, emeraldGlow]);

    // Floor & LED walkway strips.
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_floor',
        geometry: CuboidGeometry(vm.Vector3(13.8, 0.24, 12.2)),
        material: deckDark,
        position: vm.Vector3(0.0, -0.12, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final x in [-1.65, 1.65]) {
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_walkway_led_$x',
          geometry: CuboidGeometry(vm.Vector3(0.10, 0.03, 9.8)),
          material: cyanGlow,
          position: vm.Vector3(x, 0.015, 0.4),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Ribbed ceiling arches & overhead canopy.
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_ceiling',
        geometry: CuboidGeometry(vm.Vector3(13.8, 0.26, 12.2)),
        material: hullSlate,
        position: vm.Vector3(0.0, 5.38, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final z in [-4.5, -1.5, 1.5, 4.5]) {
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_arch_beam_$z',
          geometry: CuboidGeometry(vm.Vector3(13.4, 0.24, 0.38)),
          material: hullSlate,
          position: vm.Vector3(0.0, 5.14, z),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_arch_led_$z',
          geometry: CuboidGeometry(vm.Vector3(9.4, 0.06, 0.12)),
          material: indigoGlow,
          position: vm.Vector3(0.0, 5.0, z),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Side structural bulkheads.
    for (final side in [-1.0, 1.0]) {
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_side_wall_$side',
          geometry: CuboidGeometry(vm.Vector3(0.32, 5.4, 12.0)),
          material: hullSlate,
          position: vm.Vector3(side * 6.8, 2.7, 0.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_side_strip_$side',
          geometry: CuboidGeometry(vm.Vector3(0.08, 0.10, 10.6)),
          material: cyanGlow,
          position: vm.Vector3(side * 6.6, 1.85, 0.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Forward lower bulkhead sill + pop-art comic stripe trim.
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_forward_sill',
        geometry: CuboidGeometry(vm.Vector3(13.6, 1.35, 0.42)),
        material: hullSlate,
        position: vm.Vector3(0.0, 0.675, -5.85),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_forward_sill_led',
        geometry: CuboidGeometry(vm.Vector3(12.8, 0.08, 0.10)),
        material: popYellow,
        position: vm.Vector3(0.0, 1.36, -5.66),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_forward_sill_coral',
        geometry: CuboidGeometry(vm.Vector3(12.4, 0.05, 0.08)),
        material: popCoral,
        position: vm.Vector3(0.0, 1.18, -5.62),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 6. Central Command Console & 16:9 Main `adk web` Monitor with Comic Ink Frame.
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_command_pedestal',
        geometry: CuboidGeometry(vm.Vector3(4.2, 1.15, 1.25)),
        material: consoleSlate,
        position: vm.Vector3(0.0, 0.575, -2.65),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_monitor_ink_outline',
        geometry: CuboidGeometry(vm.Vector3(screenW + 0.28, screenH + 0.26, 0.14)),
        material: inkMat,
        position: vm.Vector3(0.0, 2.42, -2.63),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_monitor_bezel',
        geometry: CuboidGeometry(vm.Vector3(screenW + 0.18, screenH + 0.16, 0.12)),
        material: hullSlate,
        position: vm.Vector3(0.0, 2.42, -2.62),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'bridge_adk_web_screen',
        geometry: FlutterPhoneAppDisplay.buildScreenQuad(screenW, screenH),
        material: _monitorMaterial,
        position: vm.Vector3(0.0, 2.42, -2.55),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Flanking holographic telemetry wings with comic ink frames (clear of right-side pad view).
    for (final side in [-1.0, 1.0]) {
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_holo_wing_ink_$side',
          geometry: CuboidGeometry(vm.Vector3(1.55, 0.96, 0.07)),
          material: inkMat,
          position: vm.Vector3(side * 3.55, 2.15, -2.16),
          rotY: -side * 0.34,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_holo_wing_$side',
          geometry: CuboidGeometry(vm.Vector3(1.45, 0.86, 0.06)),
          material: side < 0 ? cyanGlow : emeraldGlow,
          position: vm.Vector3(side * 3.55, 2.15, -2.15),
          rotY: -side * 0.34,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_side_console_$side',
          geometry: CuboidGeometry(vm.Vector3(1.35, 0.96, 0.85)),
          material: consoleSlate,
          position: vm.Vector3(side * 3.60, 0.48, -1.75),
          rotY: -side * 0.28,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_side_console_trim_$side',
          geometry: CuboidGeometry(vm.Vector3(1.48, 0.08, 0.88)),
          material: side < 0 ? popYellow : popCoral,
          position: vm.Vector3(side * 3.2, 0.96, -1.75),
          rotY: -side * 0.28,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      final btnColors = <Material>[popYellow, popCoral, cyanGlow, emeraldGlow];
      for (var b = 0; b < 4; b++) {
        _root.add(
          WorldShapes.meshNode(
            name: 'bridge_console_btn_${side}_$b',
            geometry: CuboidGeometry(vm.Vector3(0.22, 0.05, 0.16)),
            material: btnColors[b],
            position: vm.Vector3(
              side * 3.2 + (b - 1.5) * 0.30,
              1.02,
              -1.72,
            ),
            rotY: -side * 0.28,
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
    }

    // 7. Crew Dash Mascots inside the bridge.
    captainDash = DashMascot.create(
      name: 'space_captain_dash',
      position: vm.Vector3(-2.15, 0.0, -1.35),
      rotY: 0.42,
      scale: 0.88,
      scarfColor: DeckPalette.cyan,
    );
    pilotDash = DashMascot.create(
      name: 'space_pilot_dash',
      position: vm.Vector3(2.25, 0.0, -1.15),
      rotY: -0.44,
      scale: 0.84,
      scarfColor: DeckPalette.emerald,
    );
    _root.add(captainDash.root);
    _root.add(pilotDash.root);
    _buildBridgeHolidayTouch();
    _buildAlienPlanetOutpost();
  }

  void _buildBridgeHolidayTouch() {
    final trunkMat = WorldShapes.darkSlab(const Color(0xFF6B4226), roughness: 0.85);
    final pineMat = WorldShapes.pbr(const Color(0xFF14532D), roughness: 0.76);
    final snowMat = WorldShapes.pbr(const Color(0xFFF6FAFF), roughness: 0.56);
    final goldGlow = WorldShapes.pbr(
      const Color(0xFFFBBF24),
      metallic: 0.35,
      roughness: 0.22,
      emissive: const Color(0xFFF59E0B),
      emissiveStrength: 1.5,
    );
    final redGlow = WorldShapes.pbr(
      const Color(0xFFEF4444),
      metallic: 0.25,
      roughness: 0.24,
      emissive: const Color(0xFFDC2626),
      emissiveStrength: 1.5,
    );
    final cyanGlow = WorldShapes.pbr(
      const Color(0xFF38BDF8),
      metallic: 0.28,
      roughness: 0.22,
      emissive: const Color(0xFF0EA5E9),
      emissiveStrength: 1.5,
    );
    final baubles = <PhysicallyBasedMaterial>[cyanGlow, goldGlow, redGlow];

    // Cozy 2.15m Space Christmas Tree in left-forward bridge corner
    final tree = Node(
      name: 'bridge_xmas_tree',
      localTransform: trs(vm.Vector3(-4.95, 0.0, -3.85)),
    );
    tree.add(
      WorldShapes.meshNode(
        name: 'bridge_tree_trunk',
        geometry: CylinderGeometry(bottomRadius: 0.14, topRadius: 0.11, height: 0.34, radialSegments: 10),
        material: trunkMat,
        position: vm.Vector3(0, 0.17, 0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (var t = 0; t < 3; t++) {
      final r = 0.68 - t * 0.17;
      final h = 0.68 - t * 0.08;
      final y = 0.56 + t * 0.48;
      tree.add(
        WorldShapes.meshNode(
          name: 'bridge_tree_tier_$t',
          geometry: CylinderGeometry(bottomRadius: r, topRadius: r * 0.14, height: h, radialSegments: 14),
          material: pineMat,
          position: vm.Vector3(0, y, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      tree.add(
        WorldShapes.meshNode(
          name: 'bridge_tree_snow_$t',
          geometry: TorusGeometry(radius: r * 0.92, tubeRadius: 0.032, radialSegments: 16),
          material: snowMat,
          position: vm.Vector3(0, y - h * 0.42, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    for (var b = 0; b < 9; b++) {
      final u = (b + 0.5) / 9.0;
      final a = b * 2.1;
      final r = 0.64 * (1.0 - u * 0.74);
      tree.add(
        WorldShapes.meshNode(
          name: 'bridge_tree_bauble_$b',
          geometry: SphereGeometry(radius: 0.055, segments: 6, rings: 5),
          material: baubles[b % baubles.length],
          position: vm.Vector3(math.cos(a) * r, 0.44 + u * 1.42, math.sin(a) * r),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    tree.add(
      WorldShapes.meshNode(
        name: 'bridge_tree_star',
        geometry: CuboidGeometry(vm.Vector3(0.22, 0.22, 0.07)),
        material: goldGlow,
        position: vm.Vector3(0, 2.10, 0),
        rotZ: math.pi * 0.25,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final (g, gx, gz, sz, mat) in <(int, double, double, double, PhysicallyBasedMaterial)>[
      (0, -0.32, 0.30, 0.26, redGlow),
      (1, 0.32, 0.26, 0.22, cyanGlow),
    ]) {
      tree.add(
        WorldShapes.meshNode(
          name: 'bridge_tree_gift_$g',
          geometry: CuboidGeometry(vm.Vector3(sz, sz * 0.8, sz)),
          material: mat,
          position: vm.Vector3(gx, sz * 0.4, gz),
          rotY: g * 0.5,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    _root.add(tree);

    // 11 Warm-gold & ruby holiday fairy bulbs along upper forward viewport beam
    for (var i = 0; i < 11; i++) {
      final u = i / 10.0;
      final x = -5.4 + u * 10.8;
      final y = 4.78 - math.sin(u * math.pi) * 0.26;
      _root.add(
        WorldShapes.meshNode(
          name: 'bridge_viewport_fairy_$i',
          geometry: SphereGeometry(radius: 0.075, segments: 6, rings: 5),
          material: i.isEven ? goldGlow : redGlow,
          position: vm.Vector3(x, y, -5.45),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }

  void _buildAlienPlanetOutpost() {
    final planetMat = WorldShapes.pbr(
      const Color(0xFF37306B),
      metallic: 0.04,
      roughness: 0.88,
      emissive: const Color(0xFF4C3D86),
      emissiveStrength: 0.22,
    );
    final craterRimMat = WorldShapes.pbr(
      const Color(0xFF5B4B9A),
      metallic: 0.05,
      roughness: 0.82,
      emissive: const Color(0xFF5B4B9A),
      emissiveStrength: 0.16,
    );
    final craterPitMat = WorldShapes.pbr(
      const Color(0xFF261F4D),
      metallic: 0.02,
      roughness: 0.92,
    );
    final crystalCyanMat = WorldShapes.pbr(
      const Color(0xFF22D3EE),
      metallic: 0.15,
      roughness: 0.18,
      emissive: const Color(0xFF22D3EE),
      emissiveStrength: 1.4,
    );
    final crystalMagentaMat = WorldShapes.pbr(
      const Color(0xFFE879F9),
      metallic: 0.15,
      roughness: 0.18,
      emissive: const Color(0xFFE879F9),
      emissiveStrength: 1.2,
    );
    final habitatWhite = WorldShapes.pbr(
      const Color(0xFFF1F5F9),
      metallic: 0.18,
      roughness: 0.34,
      emissive: const Color(0xFFF1F5F9),
      emissiveStrength: 0.10,
    );
    final habitatSlate = WorldShapes.pbr(
      const Color(0xFF1E293B),
      metallic: 0.48,
      roughness: 0.38,
    );
    final padCyanGlow = WorldShapes.pbr(
      const Color(0xFF38BDF8),
      emissive: const Color(0xFF38BDF8),
      emissiveStrength: 1.8,
      roughness: 0.2,
    );
    final padAmberGlow = WorldShapes.pbr(
      const Color(0xFFF59E0B),
      emissive: const Color(0xFFF59E0B),
      emissiveStrength: 1.4,
      roughness: 0.25,
    );

    // 1. Curved Cartoon Alien Planet Ground Dome (flat top at y = -0.25).
    _root.add(
      WorldShapes.meshNode(
        name: 'alien_planet_surface_dome',
        geometry: SphereGeometry(radius: 68.0, segments: 42, rings: 24),
        material: planetMat,
        position: vm.Vector3(0.0, -68.25, -8.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 2. Stylized Alien Craters & Glowing Crystal Spires.
    const craters = <(double x, double z, double r)>[
      (-18.0, -14.0, 3.2),
      (-14.5, -27.5, 4.4),
      (-2.5, -29.0, 2.8),
      (22.5, -26.5, 3.8),
      (21.0, -13.0, 3.0),
      (-24.0, -21.0, 3.6),
      (12.0, -33.0, 4.2),
    ];
    for (var i = 0; i < craters.length; i++) {
      final (cx, cz, cr) = craters[i];
      _root.add(
        WorldShapes.meshNode(
          name: 'alien_crater_rim_$i',
          geometry: TorusGeometry(radius: cr, tubeRadius: 0.24, radialSegments: 22),
          material: craterRimMat,
          position: vm.Vector3(cx, -0.35, cz),
          rotX: math.pi / 2.0,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _root.add(
        WorldShapes.meshNode(
          name: 'alien_crater_pit_$i',
          geometry: CylinderGeometry(
            bottomRadius: cr * 0.85,
            topRadius: cr * 0.85,
            height: 0.14,
            radialSegments: 18,
          ),
          material: craterPitMat,
          position: vm.Vector3(cx, -0.42, cz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    const crystals = <(double x, double z, double h, bool cyan)>[
      (-11.5, -15.5, 2.2, true),
      (-12.4, -16.2, 1.5, false),
      (-8.5, -23.0, 2.6, false),
      (14.0, -12.0, 2.4, true),
      (14.8, -12.8, 1.6, true),
      (21.5, -18.5, 2.8, false),
      (-19.0, -26.0, 2.1, true),
      (0.5, -24.0, 1.7, true),
    ];
    for (var i = 0; i < crystals.length; i++) {
      final (cx, cz, ch, isCyan) = crystals[i];
      _root.add(
        WorldShapes.meshNode(
          name: 'alien_crystal_$i',
          geometry: CylinderGeometry(
            bottomRadius: 0.34,
            topRadius: 0.03,
            height: ch,
            radialSegments: 6,
          ),
          material: isCyan ? crystalCyanMat : crystalMagentaMat,
          position: vm.Vector3(cx, ch * 0.5 - 0.45, cz),
          rotZ: (i.isEven ? 0.14 : -0.14),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // 3. Outpost Habitat Exterior Shell wrapping the Command Bridge (open rear +Z).
    _root.add(
      WorldShapes.meshNode(
        name: 'outpost_roof_cowling',
        geometry: CuboidGeometry(vm.Vector3(14.6, 1.4, 12.6)),
        material: habitatWhite,
        position: vm.Vector3(0.0, 6.2, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'outpost_roof_trim',
        geometry: CuboidGeometry(vm.Vector3(15.0, 0.16, 13.0)),
        material: padCyanGlow,
        position: vm.Vector3(0.0, 5.55, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'outpost_comm_dome',
        geometry: SphereGeometry(radius: 1.65, segments: 18, rings: 12),
        material: habitatWhite,
        position: vm.Vector3(0.0, 7.2, -1.5),
        scale: vm.Vector3(1.2, 0.75, 1.2),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'outpost_comm_spire',
        geometry: CylinderGeometry(
          bottomRadius: 0.12,
          topRadius: 0.03,
          height: 3.2,
          radialSegments: 10,
        ),
        material: padCyanGlow,
        position: vm.Vector3(0.0, 9.4, -1.5),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final (lx, lz) in <(double, double)>[
      (-7.2, -5.8),
      (7.2, -5.8),
      (-7.2, 5.8),
      (7.2, 5.8),
    ]) {
      _root.add(
        WorldShapes.beam(
          name: 'outpost_leg_${lx}_$lz',
          start: vm.Vector3(lx * 0.92, 0.4, lz * 0.92),
          end: vm.Vector3(lx * 1.18, -1.35, lz * 1.12),
          thickness: 0.48,
          material: habitatSlate,
        ),
      );
    }

    // 4. Right-Side Alien Planet Landing Pad at alienPadLocalCenter (5.6, 0, -16.5).
    final px = alienPadLocalCenter.x;
    final pz = alienPadLocalCenter.z;
    _root.add(
      WorldShapes.meshNode(
        name: 'alien_landing_pad',
        geometry: CylinderGeometry(
          bottomRadius: 4.3,
          topRadius: 3.9,
          height: 0.70,
          radialSegments: 20,
        ),
        material: habitatSlate,
        position: vm.Vector3(px, 0.10, pz),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'alien_pad_outer_ring',
        geometry: TorusGeometry(radius: 3.65, tubeRadius: 0.09, radialSegments: 28),
        material: padCyanGlow,
        position: vm.Vector3(px, 0.47, pz),
        rotX: math.pi / 2.0,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'alien_pad_inner_ring',
        geometry: TorusGeometry(radius: 1.75, tubeRadius: 0.07, radialSegments: 24),
        material: padAmberGlow,
        position: vm.Vector3(px, 0.47, pz),
        rotX: math.pi / 2.0,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi * 0.5 + math.pi * 0.25;
      _root.add(
        WorldShapes.meshNode(
          name: 'alien_pad_bollard_$i',
          geometry: CylinderGeometry(
            bottomRadius: 0.16,
            topRadius: 0.12,
            height: 0.55,
            radialSegments: 10,
          ),
          material: padCyanGlow,
          position: vm.Vector3(px + math.cos(a) * 4.0, 0.72, pz + math.sin(a) * 4.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // Alien Outpost Comm/Gantry Mast beside the pad.
    _root.add(
      WorldShapes.meshNode(
        name: 'alien_pad_mast',
        geometry: CuboidGeometry(vm.Vector3(0.55, 8.5, 0.55)),
        material: habitatWhite,
        position: vm.Vector3(px + 4.2, 4.0, pz - 1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'alien_pad_mast_beacon',
        geometry: SphereGeometry(radius: 0.26, segments: 10, rings: 8),
        material: padCyanGlow,
        position: vm.Vector3(px + 4.2, 8.45, pz - 1.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Illuminated walkway lights connecting Alien Landing Pad back to Bridge Habitat.
    for (var w = 0; w < 6; w++) {
      final t = w / 5.0;
      _root.add(
        WorldShapes.meshNode(
          name: 'alien_walkway_dot_$w',
          geometry: SphereGeometry(radius: 0.15, segments: 8, rings: 6),
          material: padCyanGlow,
          position: vm.Vector3(_lerp(px - 1.2, 2.2, t), 0.12, _lerp(pz + 3.6, -6.2, t)),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // 5. 24 Chunky Cel-Shaded Alien Pad Landing/Liftoff Smoke Units.
    final alienCloudWhite = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.961, 0.953, 1.0, 1.0);
    final alienCloudShadow = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.647, 0.706, 0.988, 1.0);
    final alienCloudCore = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.992, 0.902, 0.541, 1.0);
    final cloudGeoMain = SphereGeometry(radius: 1.0, segments: 12, rings: 10);
    final cloudGeoShade = SphereGeometry(radius: 0.85, segments: 10, rings: 8);
    final rng = math.Random(20261206);

    for (var i = 0; i < 24; i++) {
      final int tier = i < 12 ? 0 : (i < 18 ? 1 : 2);
      final double angle = tier == 2
          ? (i - 18) * (math.pi * 2.0 / 6.0) + rng.nextDouble() * 0.3
          : ((i.isEven ? 0.0 : math.pi) + (rng.nextDouble() - 0.5) * 1.2);
      final dirX = math.cos(angle);
      final dirZ = math.sin(angle);
      final maxReachX = tier == 2 ? 1.0 + rng.nextDouble() * 2.4 : 4.2 + rng.nextDouble() * 6.5;
      final maxReachZ = tier == 2 ? 1.0 + rng.nextDouble() * 2.4 : 2.2 + rng.nextDouble() * 3.4;
      final peakY = tier == 1 ? 0.8 + rng.nextDouble() * 1.4 : 1.4 + rng.nextDouble() * 2.8;
      final baseScale = tier == 2 ? 0.85 + rng.nextDouble() * 0.5 : 1.1 + rng.nextDouble() * 0.75;

      final unit = Node(name: 'alien_pad_cloud_$i')..visible = false;
      if (tier == 2) {
        unit.add(
          WorldShapes.meshNode(
            name: 'alien_cloud_core_$i',
            geometry: cloudGeoMain,
            material: alienCloudCore,
            shadowMode: ShadowCastingMode.off,
          ),
        );
      } else {
        unit.add(
          WorldShapes.meshNode(
            name: 'alien_cloud_main_$i',
            geometry: cloudGeoMain,
            material: tier == 0 ? alienCloudWhite : alienCloudShadow,
            shadowMode: ShadowCastingMode.off,
          ),
        );
        unit.add(
          WorldShapes.meshNode(
            name: 'alien_cloud_shade_$i',
            geometry: cloudGeoShade,
            material: tier == 0 ? alienCloudShadow : alienCloudWhite,
            position: vm.Vector3(-0.14, tier == 0 ? -0.24 : 0.24, -0.10),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
      _root.add(unit);
      _alienPadCloudUnits.add((
        node: unit,
        dirX: dirX,
        dirZ: dirZ,
        maxReachX: maxReachX,
        maxReachZ: maxReachZ,
        peakY: peakY,
        baseScale: baseScale,
        phase: rng.nextDouble(),
        tier: tier,
      ));
    }

    // 6. Secondary Alien Stage 2 Recovery Pad (LZ-2) beside the Crew Pad.
    final s2x = alienStage2PadLocalCenter.x;
    final s2z = alienStage2PadLocalCenter.z;
    final emeraldGlow = WorldShapes.pbr(
      const Color(0xFF10B981),
      emissive: const Color(0xFF10B981),
      emissiveStrength: 1.6,
      roughness: 0.25,
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'alien_lz2_pad',
        geometry: CylinderGeometry(
          bottomRadius: 3.4,
          topRadius: 3.1,
          height: 0.70,
          radialSegments: 20,
        ),
        material: habitatSlate,
        position: vm.Vector3(s2x, 0.10, s2z),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _root.add(
      WorldShapes.meshNode(
        name: 'alien_lz2_ring',
        geometry: TorusGeometry(radius: 2.85, tubeRadius: 0.08, radialSegments: 24),
        material: emeraldGlow,
        position: vm.Vector3(s2x, 0.47, s2z),
        rotX: math.pi / 2.0,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final rz in [0.0, math.pi * 0.5]) {
      _root.add(
        WorldShapes.meshNode(
          name: 'alien_lz2_x_$rz',
          geometry: CuboidGeometry(vm.Vector3(3.6, 0.04, 0.44)),
          material: habitatWhite,
          position: vm.Vector3(s2x, 0.46, s2z),
          rotY: rz + math.pi * 0.25,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi * 0.5 + math.pi * 0.25;
      _root.add(
        WorldShapes.meshNode(
          name: 'alien_lz2_bollard_$i',
          geometry: CylinderGeometry(
            bottomRadius: 0.14,
            topRadius: 0.10,
            height: 0.48,
            radialSegments: 10,
          ),
          material: emeraldGlow,
          position: vm.Vector3(s2x + math.cos(a) * 3.1, 0.68, s2z + math.sin(a) * 3.1),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }

  void _buildBoosterRecoveryStation(Scene scene) {
    _recoveryStationRoot = Node(name: 'songdo_booster_recovery_station')
      ..position = SongdoPlan.boosterRecoveryCenter;
    scene.add(_recoveryStationRoot);

    final concreteMat = WorldShapes.darkSlab(const Color(0xFF94A3B8), roughness: 0.88);
    final padMat = WorldShapes.darkSlab(const Color(0xFF1E293B), metallic: 0.3, roughness: 0.62);
    final markWhite = WorldShapes.pbr(
      const Color(0xFFF8FAFC),
      emissive: const Color(0xFFF8FAFC),
      emissiveStrength: 0.18,
      roughness: 0.35,
    );
    final ringCyan = WorldShapes.pbr(
      const Color(0xFF38BDF8),
      emissive: const Color(0xFF38BDF8),
      emissiveStrength: 1.8,
      roughness: 0.2,
    );

    _recoveryStationRoot.add(
      WorldShapes.meshNode(
        name: 'lz1_apron',
        geometry: CuboidGeometry(vm.Vector3(10.6, 0.16, 10.6)),
        material: concreteMat,
        position: vm.Vector3(0.0, 0.08, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _recoveryStationRoot.add(
      WorldShapes.meshNode(
        name: 'lz1_pad',
        geometry: CylinderGeometry(
          bottomRadius: 4.6,
          topRadius: 4.4,
          height: 0.28,
          radialSegments: 24,
        ),
        material: padMat,
        position: vm.Vector3(0.0, 0.22, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final rz in [0.0, math.pi * 0.5]) {
      _recoveryStationRoot.add(
        WorldShapes.meshNode(
          name: 'lz1_x_mark_$rz',
          geometry: CuboidGeometry(vm.Vector3(5.6, 0.04, 0.62)),
          material: markWhite,
          position: vm.Vector3(0.0, 0.37, 0.0),
          rotY: rz + math.pi * 0.25,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    _recoveryStationRoot.add(
      WorldShapes.meshNode(
        name: 'lz1_outer_ring',
        geometry: TorusGeometry(radius: 4.05, tubeRadius: 0.09, radialSegments: 28),
        material: ringCyan,
        position: vm.Vector3(0.0, 0.38, 0.0),
        rotX: math.pi / 2.0,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (final (lx, lz) in <(double, double)>[
      (-4.6, -4.6),
      (4.6, -4.6),
      (-4.6, 4.6),
      (4.6, 4.6),
    ]) {
      _recoveryStationRoot.add(
        WorldShapes.meshNode(
          name: 'lz1_beacon_post_${lx}_$lz',
          geometry: CylinderGeometry(
            bottomRadius: 0.14,
            topRadius: 0.10,
            height: 1.4,
            radialSegments: 10,
          ),
          material: padMat,
          position: vm.Vector3(lx, 0.70, lz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _recoveryStationRoot.add(
        WorldShapes.meshNode(
          name: 'lz1_beacon_head_${lx}_$lz',
          geometry: SphereGeometry(radius: 0.18, segments: 10, rings: 8),
          material: ringCyan,
          position: vm.Vector3(lx, 1.46, lz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
    _recoveryStationRoot.add(
      WorldShapes.meshNode(
        name: 'lz1_signboard',
        geometry: CuboidGeometry(vm.Vector3(3.0, 1.15, 0.14)),
        material: _recoverySignMaterial,
        position: vm.Vector3(0.0, 1.35, 4.9),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    final cloudWhite = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(1.0, 0.992, 0.976, 1.0);
    final cloudShadow = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.769, 0.843, 0.961, 1.0);
    final cloudGeoMain = SphereGeometry(radius: 1.0, segments: 12, rings: 10);
    final cloudGeoShade = SphereGeometry(radius: 0.85, segments: 10, rings: 8);
    final rng = math.Random(20261207);
    for (var i = 0; i < 18; i++) {
      final angle = (i.isEven ? 0.0 : math.pi) + (rng.nextDouble() - 0.5) * 1.4;
      final unit = Node(name: 'lz1_cloud_$i')..visible = false;
      unit.add(
        WorldShapes.meshNode(
          name: 'lz1_cloud_main_$i',
          geometry: cloudGeoMain,
          material: cloudWhite,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      unit.add(
        WorldShapes.meshNode(
          name: 'lz1_cloud_shade_$i',
          geometry: cloudGeoShade,
          material: cloudShadow,
          position: vm.Vector3(-0.14, -0.24, -0.10),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _recoveryStationRoot.add(unit);
      _recoveryPadCloudUnits.add((
        node: unit,
        dirX: math.cos(angle),
        dirZ: math.sin(angle),
        maxReachX: 3.8 + rng.nextDouble() * 5.8,
        maxReachZ: 2.4 + rng.nextDouble() * 3.8,
        peakY: 1.2 + rng.nextDouble() * 2.4,
        baseScale: 1.0 + rng.nextDouble() * 0.7,
        phase: rng.nextDouble(),
        tier: i % 2,
      ));
    }
  }

  void _buildLaunchStation(Scene scene) {
    _launchStationRoot = Node(name: 'songdo_launch_station')
      ..position = SongdoPlan.launchStationCenter;
    scene.add(_launchStationRoot);

    final concreteMat = WorldShapes.darkSlab(const Color(0xFF94A3B8), roughness: 0.88);
    final padConcreteMat = WorldShapes.darkSlab(const Color(0xFFCBD5E1), roughness: 0.78);
    final slateTrimMat = WorldShapes.darkSlab(const Color(0xFF1E293B), metallic: 0.25, roughness: 0.65);
    final steelWhiteMat = WorldShapes.pbr(
      const Color(0xFFF1F5F9),
      metallic: 0.35,
      roughness: 0.38,
      emissive: const Color(0xFFF1F5F9),
      emissiveStrength: 0.08,
    );
    final towerRedMat = WorldShapes.pbr(
      const Color(0xFFEF4444),
      metallic: 0.22,
      roughness: 0.36,
      emissive: const Color(0xFFEF4444),
      emissiveStrength: 0.14,
    );
    final hazardAmberMat = WorldShapes.pbr(
      const Color(0xFFF59E0B),
      metallic: 0.12,
      roughness: 0.36,
      emissive: const Color(0xFFF59E0B),
      emissiveStrength: 0.22,
    );
    final floodlightGlowMat = WorldShapes.pbr(
      const Color(0xFFE0F2FE),
      emissive: const Color(0xFF7DD3FC),
      emissiveStrength: 2.2,
      roughness: 0.2,
    );
    final kioskGlassMat = WorldShapes.pbr(
      const Color(0xFF0C4A6E),
      metallic: 0.2,
      roughness: 0.14,
      emissive: const Color(0xFF38BDF8),
      emissiveStrength: 0.85,
    );
    _towerBeaconMat = WorldShapes.pbr(
      const Color(0xFFEF4444),
      emissive: const Color(0xFFEF4444),
      emissiveStrength: 2.0,
      roughness: 0.2,
    );

    // 1. Concrete apron slab + dark border trim.
    _launchStationRoot.add(
      WorldShapes.meshNode(
        name: 'launch_apron_slab',
        geometry: CuboidGeometry(vm.Vector3(11.4, 0.18, 11.4)),
        material: concreteMat,
        position: vm.Vector3(0.0, 0.09, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _launchStationRoot.add(
      WorldShapes.meshNode(
        name: 'launch_apron_border',
        geometry: CuboidGeometry(vm.Vector3(11.8, 0.10, 11.8)),
        material: slateTrimMat,
        position: vm.Vector3(0.0, 0.05, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 2. Elevated octagonal concrete blast pad + blast trench + safety ring + 4 clamp pedestals.
    _launchStationRoot.add(
      WorldShapes.meshNode(
        name: 'launch_blast_pad',
        geometry: CylinderGeometry(
          bottomRadius: 4.1,
          topRadius: 3.7,
          height: 0.42,
          radialSegments: 16,
        ),
        material: padConcreteMat,
        position: vm.Vector3(0.0, 0.34, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _launchStationRoot.add(
      WorldShapes.meshNode(
        name: 'launch_blast_pit',
        geometry: CylinderGeometry(
          bottomRadius: 1.55,
          topRadius: 1.55,
          height: 0.08,
          radialSegments: 18,
        ),
        material: slateTrimMat,
        position: vm.Vector3(0.0, 0.54, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _launchStationRoot.add(
      WorldShapes.meshNode(
        name: 'launch_blast_deflector',
        geometry: CuboidGeometry(vm.Vector3(1.5, 0.12, 4.6)),
        material: slateTrimMat,
        position: vm.Vector3(0.0, 0.52, 1.4),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _launchStationRoot.add(
      WorldShapes.meshNode(
        name: 'launch_safety_ring',
        geometry: TorusGeometry(radius: 3.55, tubeRadius: 0.08, radialSegments: 28),
        material: hazardAmberMat,
        position: vm.Vector3(0.0, 0.56, 0.0),
        rotX: math.pi / 2.0,
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi * 0.5 + math.pi * 0.25;
      _launchStationRoot.add(
        WorldShapes.meshNode(
          name: 'launch_clamp_pedestal_$i',
          geometry: CuboidGeometry(vm.Vector3(0.46, 0.30, 0.46)),
          material: slateTrimMat,
          position: vm.Vector3(math.cos(a) * 2.05, 0.66, math.sin(a) * 2.05),
          rotY: -a,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // 3. Red-and-white steel lattice umbilical launch gantry tower at (-3.2, 0, -0.8).
    const towerX = -3.2;
    const towerZ = -0.8;
    final towerNode = Node(name: 'launch_gantry_tower')
      ..position = vm.Vector3(towerX, 0.0, towerZ);
    _launchStationRoot.add(towerNode);

    towerNode.add(
      WorldShapes.meshNode(
        name: 'gantry_base',
        geometry: CuboidGeometry(vm.Vector3(2.2, 0.65, 2.2)),
        material: slateTrimMat,
        position: vm.Vector3(0.0, 0.325, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    const colOff = 0.78;
    const towerH = 12.2;
    for (final sx in [-colOff, colOff]) {
      for (final sz in [-colOff, colOff]) {
        towerNode.add(
          WorldShapes.meshNode(
            name: 'gantry_col_${sx}_$sz',
            geometry: CuboidGeometry(vm.Vector3(0.18, towerH, 0.18)),
            material: towerRedMat,
            position: vm.Vector3(sx, 0.65 + towerH * 0.5, sz),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }
    }
    const deckYs = <double>[2.0, 4.0, 6.0, 8.0, 10.0, 12.0];
    for (var d = 0; d < deckYs.length; d++) {
      final dy = deckYs[d];
      towerNode.add(
        WorldShapes.meshNode(
          name: 'gantry_deck_$d',
          geometry: CuboidGeometry(vm.Vector3(1.88, 0.14, 1.88)),
          material: d.isEven ? steelWhiteMat : slateTrimMat,
          position: vm.Vector3(0.0, dy, 0.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      if (d + 1 < deckYs.length) {
        final nextY = deckYs[d + 1];
        towerNode.add(
          WorldShapes.beam(
            name: 'gantry_brace_f1_$d',
            start: vm.Vector3(-colOff, dy, colOff),
            end: vm.Vector3(colOff, nextY, colOff),
            thickness: 0.09,
            material: towerRedMat,
          ),
        );
        towerNode.add(
          WorldShapes.beam(
            name: 'gantry_brace_f2_$d',
            start: vm.Vector3(colOff, dy, colOff),
            end: vm.Vector3(-colOff, nextY, colOff),
            thickness: 0.09,
            material: towerRedMat,
          ),
        );
        towerNode.add(
          WorldShapes.beam(
            name: 'gantry_brace_r1_$d',
            start: vm.Vector3(colOff, dy, -colOff),
            end: vm.Vector3(colOff, nextY, colOff),
            thickness: 0.09,
            material: steelWhiteMat,
          ),
        );
      }
    }
    towerNode.add(
      WorldShapes.meshNode(
        name: 'gantry_spire',
        geometry: CylinderGeometry(
          bottomRadius: 0.08,
          topRadius: 0.02,
          height: 2.2,
          radialSegments: 10,
        ),
        material: steelWhiteMat,
        position: vm.Vector3(0.0, 13.1, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    towerNode.add(
      WorldShapes.meshNode(
        name: 'gantry_beacon',
        geometry: SphereGeometry(radius: 0.20, segments: 12, rings: 8),
        material: _towerBeaconMat,
        position: vm.Vector3(0.0, 14.3, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Animated swing-away umbilical arm anchored on the east face of the tower.
    _umbilicalArmNode = Node(name: 'gantry_umbilical_arm')
      ..position = vm.Vector3(towerX + 0.95, 8.6, towerZ);
    _umbilicalArmNode.add(
      WorldShapes.meshNode(
        name: 'umbilical_truss',
        geometry: CuboidGeometry(vm.Vector3(1.65, 0.22, 0.34)),
        material: steelWhiteMat,
        position: vm.Vector3(0.82, 0.0, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _umbilicalArmNode.add(
      WorldShapes.meshNode(
        name: 'umbilical_coupler',
        geometry: CuboidGeometry(vm.Vector3(0.24, 0.36, 0.44)),
        material: hazardAmberMat,
        position: vm.Vector3(1.62, 0.0, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _launchStationRoot.add(_umbilicalArmNode);

    // 4. 4 corner floodlight poles illuminating the blast pad.
    for (final (lx, lz) in <(double, double)>[
      (-4.6, -4.6),
      (4.6, -4.6),
      (-4.6, 4.6),
      (4.6, 4.6),
    ]) {
      _launchStationRoot.add(
        WorldShapes.meshNode(
          name: 'pad_light_pole_${lx}_$lz',
          geometry: CylinderGeometry(
            bottomRadius: 0.11,
            topRadius: 0.08,
            height: 6.2,
            radialSegments: 10,
          ),
          material: slateTrimMat,
          position: vm.Vector3(lx, 3.1, lz),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _launchStationRoot.add(
        WorldShapes.meshNode(
          name: 'pad_light_head_${lx}_$lz',
          geometry: CuboidGeometry(vm.Vector3(0.55, 0.22, 0.32)),
          material: floodlightGlowMat,
          position: vm.Vector3(lx * 0.92, 6.18, lz * 0.92),
          rotY: math.atan2(-lx, -lz),
          rotX: 0.35,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // 5. Launch Control Kiosk & Signboard at (3.6, 0, 3.5).
    final kiosk = Node(name: 'launch_control_kiosk')
      ..position = vm.Vector3(3.6, 0.0, 3.5)
      ..rotation = vm.Quaternion.axisAngle(vm.Vector3(0.0, 1.0, 0.0), -0.55);
    kiosk.add(
      WorldShapes.meshNode(
        name: 'kiosk_bunker',
        geometry: CuboidGeometry(vm.Vector3(2.4, 1.5, 1.8)),
        material: slateTrimMat,
        position: vm.Vector3(0.0, 0.75, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    kiosk.add(
      WorldShapes.meshNode(
        name: 'kiosk_window',
        geometry: CuboidGeometry(vm.Vector3(1.75, 0.56, 0.14)),
        material: kioskGlassMat,
        position: vm.Vector3(0.0, 1.08, 0.88),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    kiosk.add(
      WorldShapes.meshNode(
        name: 'kiosk_signboard',
        geometry: CuboidGeometry(vm.Vector3(2.6, 1.0, 0.12)),
        material: _launchSignMaterial,
        position: vm.Vector3(0.0, 2.05, 0.25),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _launchStationRoot.add(kiosk);

    // 6. 36 chunky 2-tone cel-shaded cartoon smoke billows erupting across the pad.
    final cloudWhite = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(1.0, 0.992, 0.976, 1.0);
    final cloudShadow = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.769, 0.843, 0.961, 1.0);
    final cloudWarmCore = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.996, 0.875, 0.678, 1.0);

    final cloudGeoMain = SphereGeometry(radius: 1.0, segments: 12, rings: 10);
    final cloudGeoShadow = SphereGeometry(radius: 0.86, segments: 10, rings: 8);
    final rng = math.Random(20261205);

    for (var i = 0; i < 36; i++) {
      final int tier = i < 18 ? 0 : (i < 28 ? 1 : 2);
      final double angle = tier == 2
          ? (i - 28) * (math.pi * 2.0 / 8.0) + rng.nextDouble() * 0.3
          : ((i.isEven ? 0.0 : math.pi) + (rng.nextDouble() - 0.5) * 1.15);
      final dirX = math.cos(angle);
      final dirZ = math.sin(angle);

      final double maxReachX;
      final double maxReachZ;
      final double peakY;
      final double baseScale;
      if (tier == 0) {
        maxReachX = 5.5 + rng.nextDouble() * 8.0; // up to 13.5m
        maxReachZ = 2.8 + rng.nextDouble() * 3.7; // up to 6.5m
        peakY = 1.8 + rng.nextDouble() * 3.4;
        baseScale = 1.25 + rng.nextDouble() * 0.85;
      } else if (tier == 1) {
        maxReachX = 8.5 + rng.nextDouble() * 6.5; // up to 15.0m
        maxReachZ = 3.2 + rng.nextDouble() * 4.2;
        peakY = 0.9 + rng.nextDouble() * 1.6;
        baseScale = 1.40 + rng.nextDouble() * 0.95;
      } else {
        maxReachX = 1.2 + rng.nextDouble() * 3.3;
        maxReachZ = 1.2 + rng.nextDouble() * 3.3;
        peakY = 1.0 + rng.nextDouble() * 2.4;
        baseScale = 0.95 + rng.nextDouble() * 0.60;
      }

      final unit = Node(name: 'pad_cloud_unit_$i')..visible = false;
      if (tier == 0) {
        unit.add(
          WorldShapes.meshNode(
            name: 'pad_cloud_main_$i',
            geometry: cloudGeoMain,
            material: cloudWhite,
            shadowMode: ShadowCastingMode.off,
          ),
        );
        unit.add(
          WorldShapes.meshNode(
            name: 'pad_cloud_shade_$i',
            geometry: cloudGeoShadow,
            material: cloudShadow,
            position: vm.Vector3(-0.14, -0.26, -0.10),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      } else if (tier == 1) {
        unit.add(
          WorldShapes.meshNode(
            name: 'pad_cloud_wave_$i',
            geometry: cloudGeoMain,
            material: cloudShadow,
            shadowMode: ShadowCastingMode.off,
          ),
        );
        unit.add(
          WorldShapes.meshNode(
            name: 'pad_cloud_cap_$i',
            geometry: cloudGeoShadow,
            material: cloudWhite,
            position: vm.Vector3(0.08, 0.28, 0.08),
            shadowMode: ShadowCastingMode.off,
          ),
        );
      } else {
        unit.add(
          WorldShapes.meshNode(
            name: 'pad_cloud_core_$i',
            geometry: cloudGeoMain,
            material: cloudWarmCore,
            shadowMode: ShadowCastingMode.off,
          ),
        );
      }

      _launchStationRoot.add(unit);
      _padCloudUnits.add((
        node: unit,
        dirX: dirX,
        dirZ: dirZ,
        maxReachX: maxReachX,
        maxReachZ: maxReachZ,
        peakY: peakY,
        baseScale: baseScale,
        phase: rng.nextDouble(),
        tier: tier,
      ));
    }

    // 7. Ground Launch Director Dash cheering beside the kiosk.
    rocketDash = DashMascot.create(
      name: 'space_rocket_dash',
      position: vm.Vector3(3.0, 0.18, 2.2),
      rotY: -0.78,
      scale: 0.92,
      scarfColor: const Color(0xFFFDE047),
    );
    _launchStationRoot.add(rocketDash.root);
  }

  /// Builds a watertight 3D extruded swept delta rocket fin in the X-Y plane.
  static MeshGeometry _buildSweptRocketFinGeometry() {
    const hz = 0.075;
    const pts = <(double x, double y)>[
      (0.72, -0.45), // P0: upper root inside fuselage
      (0.72, -2.25), // P1: lower root inside aft skirt
      (1.16, -2.85), // P2: inner landing foot base
      (1.66, -2.85), // P3: outer landing foot tip
      (1.72, -1.72), // P4: outer swept delta shoulder
    ];

    final pos = <double>[];
    final norm = <double>[];
    final idx = <int>[];

    void addTri(
      vm.Vector3 a,
      vm.Vector3 b,
      vm.Vector3 c,
      vm.Vector3 n,
    ) {
      final base = pos.length ~/ 3;
      for (final p in [a, b, c]) {
        pos.addAll([p.x, p.y, p.z]);
        norm.addAll([n.x, n.y, n.z]);
      }
      idx.addAll([base, base + 1, base + 2]);
    }

    // Front (+Z) and Back (-Z) triangles
    const fanTris = <(int, int, int)>[(0, 1, 2), (0, 2, 3), (0, 3, 4)];
    for (final (i0, i1, i2) in fanTris) {
      final a = vm.Vector3(pts[i0].$1, pts[i0].$2, hz);
      final b = vm.Vector3(pts[i1].$1, pts[i1].$2, hz);
      final c = vm.Vector3(pts[i2].$1, pts[i2].$2, hz);
      addTri(a, b, c, vm.Vector3(0.0, 0.0, 1.0));

      final ab = vm.Vector3(pts[i0].$1, pts[i0].$2, -hz);
      final bb = vm.Vector3(pts[i1].$1, pts[i1].$2, -hz);
      final cb = vm.Vector3(pts[i2].$1, pts[i2].$2, -hz);
      addTri(ab, cb, bb, vm.Vector3(0.0, 0.0, -1.0));
    }

    // Perimeter edge quads
    for (var i = 0; i < pts.length; i++) {
      final p0 = pts[i];
      final p1 = pts[(i + 1) % pts.length];
      final dx = p1.$1 - p0.$1;
      final dy = p1.$2 - p0.$2;
      final outN = vm.Vector3(dy, -dx, 0.0).normalized();

      final f0 = vm.Vector3(p0.$1, p0.$2, hz);
      final f1 = vm.Vector3(p1.$1, p1.$2, hz);
      final b0 = vm.Vector3(p0.$1, p0.$2, -hz);
      final b1 = vm.Vector3(p1.$1, p1.$2, -hz);
      addTri(f0, b0, b1, outN);
      addTri(f0, b1, f1, outN);
    }

    return MeshGeometry.fromArrays(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList(norm),
      indices: idx,
    );
  }

  void _buildDashRocket(Scene scene) {
    _rocketRoot = Node(name: 'dash_rocket_ship')
      ..position = rocketLaunchStart
      ..visible = true;
    scene.add(_rocketRoot);

    final hullWhite = WorldShapes.pbr(
      const Color(0xFFF8FAFC),
      metallic: 0.08,
      roughness: 0.30,
      emissive: const Color(0xFFF8FAFC),
      emissiveStrength: 0.14,
    );
    final hullSilver = WorldShapes.pbr(
      const Color(0xFFCBD5E1),
      metallic: 0.45,
      roughness: 0.32,
      emissive: const Color(0xFFCBD5E1),
      emissiveStrength: 0.10,
    );
    final coralRed = WorldShapes.pbr(
      const Color(0xFFEF4444),
      metallic: 0.12,
      roughness: 0.32,
      emissive: const Color(0xFFEF4444),
      emissiveStrength: 0.14,
    );
    final flutterBlue = WorldShapes.pbr(
      const Color(0xFF0284C7),
      metallic: 0.14,
      roughness: 0.28,
      emissive: const Color(0xFF0284C7),
      emissiveStrength: 0.16,
    );
    final flutterCyan = WorldShapes.pbr(
      const Color(0xFF38BDF8),
      metallic: 0.10,
      roughness: 0.24,
      emissive: const Color(0xFF38BDF8),
      emissiveStrength: 0.22,
    );
    final navyDark = WorldShapes.pbr(
      const Color(0xFF0F172A),
      metallic: 0.55,
      roughness: 0.35,
    );
    final glassTint = WorldShapes.pbr(
      const Color(0xFF0C4A6E),
      metallic: 0.35,
      roughness: 0.10,
      emissive: const Color(0xFF38BDF8),
      emissiveStrength: 0.30,
    );
    final glintWhite = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.95, 0.99, 1.0, 1.0);
    final throatGlow = WorldShapes.pbr(
      const Color(0xFFFB923C),
      emissive: const Color(0xFFF97316),
      emissiveStrength: 1.6,
      roughness: 0.3,
    );
    final flameOuter = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.984, 0.573, 0.235, 1.0);
    final flameMid = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.996, 0.941, 0.541, 1.0);
    final flameCore = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0);
    final bulgeMat = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(1.0, 0.984, 0.922, 1.0);

    // 1. Sleek Symmetrical Ogive Nose Cone (y = 2.05..4.14).
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_nose_lower',
        geometry: CylinderGeometry(
          bottomRadius: 0.90,
          topRadius: 0.60,
          height: 0.80,
          radialSegments: 28,
        ),
        material: coralRed,
        position: vm.Vector3(0.0, 2.45, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_nose_upper',
        geometry: CylinderGeometry(
          bottomRadius: 0.60,
          topRadius: 0.14,
          height: 0.85,
          radialSegments: 28,
        ),
        material: coralRed,
        position: vm.Vector3(0.0, 3.275, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_nose_cap',
        geometry: SphereGeometry(radius: 0.14, segments: 14, rings: 10),
        material: coralRed,
        position: vm.Vector3(0.0, 3.70, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_nose_spire',
        geometry: CylinderGeometry(
          bottomRadius: 0.045,
          topRadius: 0.015,
          height: 0.44,
          radialSegments: 12,
        ),
        material: hullSilver,
        position: vm.Vector3(0.0, 3.92, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_nose_collar',
        geometry: TorusGeometry(radius: 0.90, tubeRadius: 0.045, radialSegments: 28),
        material: navyDark,
        position: vm.Vector3(0.0, 2.05, 0.0),
        rotX: math.pi / 2.0,
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 2. Crew Spacecraft / Lander Cabin (always attached to _rocketRoot, y = -1.45..2.05).
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_crew_module',
        geometry: CylinderGeometry(
          bottomRadius: 0.92,
          topRadius: 0.90,
          height: 2.30,
          radialSegments: 28,
        ),
        material: hullWhite,
        position: vm.Vector3(0.0, 0.90, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_flutter_blue_band',
        geometry: CylinderGeometry(
          bottomRadius: 0.935,
          topRadius: 0.935,
          height: 0.22,
          radialSegments: 28,
        ),
        material: flutterBlue,
        position: vm.Vector3(0.0, 0.14, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_flutter_cyan_stripe',
        geometry: CylinderGeometry(
          bottomRadius: 0.936,
          topRadius: 0.936,
          height: 0.10,
          radialSegments: 28,
        ),
        material: flutterCyan,
        position: vm.Vector3(0.0, -0.04, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_crew_boattail',
        geometry: CylinderGeometry(
          bottomRadius: 0.66,
          topRadius: 0.92,
          height: 0.70,
          radialSegments: 28,
        ),
        material: coralRed,
        position: vm.Vector3(0.0, -0.60, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_crew_heatshield',
        geometry: CylinderGeometry(
          bottomRadius: 0.60,
          topRadius: 0.66,
          height: 0.14,
          radialSegments: 24,
        ),
        material: navyDark,
        position: vm.Vector3(0.0, -1.02, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_crew_nozzle',
        geometry: CylinderGeometry(
          bottomRadius: 0.42,
          topRadius: 0.24,
          height: 0.34,
          radialSegments: 20,
        ),
        material: navyDark,
        position: vm.Vector3(0.0, -1.24, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(
      WorldShapes.meshNode(
        name: 'rocket_crew_nozzle_throat',
        geometry: CylinderGeometry(
          bottomRadius: 0.34,
          topRadius: 0.20,
          height: 0.08,
          radialSegments: 18,
        ),
        material: throatGlow,
        position: vm.Vector3(0.0, -1.38, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 4 compact Crew Lander Legs (feet flush at y = -1.45).
    for (var i = 0; i < 4; i++) {
      final legArm = Node(name: 'rocket_crew_leg_arm_$i')
        ..rotation = vm.Quaternion.axisAngle(
          vm.Vector3(0.0, 1.0, 0.0),
          i * math.pi * 0.5 + math.pi * 0.25,
        );
      legArm.add(
        WorldShapes.beam(
          name: 'rocket_crew_leg_strut_$i',
          start: vm.Vector3(0.76, -0.45, 0.0),
          end: vm.Vector3(1.16, -1.42, 0.0),
          thickness: 0.10,
          material: hullSilver,
        ),
      );
      legArm.add(
        WorldShapes.meshNode(
          name: 'rocket_crew_foot_$i',
          geometry: CylinderGeometry(
            bottomRadius: 0.15,
            topRadius: 0.10,
            height: 0.08,
            radialSegments: 12,
          ),
          material: navyDark,
          position: vm.Vector3(1.18, -1.41, 0.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _rocketRoot.add(legArm);
    }

    // Crew Spacecraft Stage 3 Plume (mounted at y = -1.38).
    _crewFlameNode = Node(name: 'rocket_crew_flame')
      ..position = vm.Vector3(0.0, -1.38, 0.0)
      ..visible = false;
    _crewFlameNode.add(
      WorldShapes.meshNode(
        name: 'crew_flame_outer',
        geometry: CylinderGeometry(
          bottomRadius: 0.06,
          topRadius: 0.42,
          height: 3.40,
          radialSegments: 16,
        ),
        material: flameOuter,
        position: vm.Vector3(0.0, -1.70, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _crewFlameNode.add(
      WorldShapes.meshNode(
        name: 'crew_flame_mid',
        geometry: CylinderGeometry(
          bottomRadius: 0.04,
          topRadius: 0.28,
          height: 2.50,
          radialSegments: 14,
        ),
        material: flameMid,
        position: vm.Vector3(0.0, -1.25, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _crewFlameNode.add(
      WorldShapes.meshNode(
        name: 'crew_flame_core',
        geometry: CylinderGeometry(
          bottomRadius: 0.02,
          topRadius: 0.16,
          height: 1.50,
          radialSegments: 12,
        ),
        material: flameCore,
        position: vm.Vector3(0.0, -0.75, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _rocketRoot.add(_crewFlameNode);

    // 3. Clean Symmetrical Spacecraft Porthole Windows on +Z and -Z.
    for (final side in [1.0, -1.0]) {
      _rocketRoot.add(
        WorldShapes.meshNode(
          name: 'rocket_porthole_bezel_$side',
          geometry: CylinderGeometry(
            bottomRadius: 0.44,
            topRadius: 0.44,
            height: 0.14,
            radialSegments: 24,
          ),
          material: navyDark,
          position: vm.Vector3(0.0, 1.18, side * 0.87),
          rotX: math.pi / 2.0,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _rocketRoot.add(
        WorldShapes.meshNode(
          name: 'rocket_porthole_ring_$side',
          geometry: TorusGeometry(radius: 0.37, tubeRadius: 0.04, radialSegments: 24),
          material: hullSilver,
          position: vm.Vector3(0.0, 1.18, side * 0.93),
          rotX: math.pi / 2.0,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _rocketRoot.add(
        WorldShapes.meshNode(
          name: 'rocket_porthole_glass_$side',
          geometry: SphereGeometry(radius: 0.35, segments: 18, rings: 12),
          material: glassTint,
          position: vm.Vector3(0.0, 1.18, side * 0.92),
          scale: vm.Vector3(1.0, 1.0, 0.32),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _rocketRoot.add(
        WorldShapes.meshNode(
          name: 'rocket_porthole_glint_$side',
          geometry: SphereGeometry(radius: 0.10, segments: 10, rings: 8),
          material: glintWhite,
          position: vm.Vector3(-0.12 * side, 1.31, side * 1.02),
          scale: vm.Vector3(1.1, 0.55, 0.25),
          rotZ: 0.42 * side,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    // 4. Stage 2 Upper Sustainer Stage (_stage2Node, spans y = -4.30..-1.05).
    _stage2Node = Node(name: 'rocket_stage_2')
      ..position = rocketLaunchStart;
    scene.add(_stage2Node);
    _stage2Node.add(
      WorldShapes.meshNode(
        name: 'stage2_interstage_shroud',
        geometry: CylinderGeometry(
          bottomRadius: 0.96,
          topRadius: 0.94,
          height: 0.48,
          radialSegments: 28,
        ),
        material: navyDark,
        position: vm.Vector3(0.0, -1.27, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage2Node.add(
      WorldShapes.meshNode(
        name: 'stage2_tank',
        geometry: CylinderGeometry(
          bottomRadius: 0.94,
          topRadius: 0.94,
          height: 2.18,
          radialSegments: 28,
        ),
        material: hullWhite,
        position: vm.Vector3(0.0, -2.58, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage2Node.add(
      WorldShapes.meshNode(
        name: 'stage2_navy_band',
        geometry: CylinderGeometry(
          bottomRadius: 0.955,
          topRadius: 0.955,
          height: 0.22,
          radialSegments: 28,
        ),
        material: navyDark,
        position: vm.Vector3(0.0, -2.25, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage2Node.add(
      WorldShapes.meshNode(
        name: 'stage2_cyan_band',
        geometry: CylinderGeometry(
          bottomRadius: 0.955,
          topRadius: 0.955,
          height: 0.14,
          radialSegments: 28,
        ),
        material: flutterCyan,
        position: vm.Vector3(0.0, -2.55, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage2Node.add(
      WorldShapes.meshNode(
        name: 'stage2_aft_ring',
        geometry: CylinderGeometry(
          bottomRadius: 0.95,
          topRadius: 0.95,
          height: 0.12,
          radialSegments: 28,
        ),
        material: hullSilver,
        position: vm.Vector3(0.0, -3.62, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage2Node.add(
      WorldShapes.meshNode(
        name: 'stage2_nozzle',
        geometry: CylinderGeometry(
          bottomRadius: 0.56,
          topRadius: 0.34,
          height: 0.52,
          radialSegments: 22,
        ),
        material: navyDark,
        position: vm.Vector3(0.0, -3.96, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage2Node.add(
      WorldShapes.meshNode(
        name: 'stage2_nozzle_throat',
        geometry: CylinderGeometry(
          bottomRadius: 0.46,
          topRadius: 0.28,
          height: 0.10,
          radialSegments: 20,
        ),
        material: throatGlow,
        position: vm.Vector3(0.0, -4.20, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    _stage2FlameNode = Node(name: 'rocket_stage2_flame')
      ..position = vm.Vector3(0.0, -4.22, 0.0)
      ..visible = false;
    _stage2FlameNode.add(
      WorldShapes.meshNode(
        name: 'stage2_flame_outer',
        geometry: CylinderGeometry(
          bottomRadius: 0.07,
          topRadius: 0.52,
          height: 4.80,
          radialSegments: 18,
        ),
        material: flutterCyan,
        position: vm.Vector3(0.0, -2.40, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage2FlameNode.add(
      WorldShapes.meshNode(
        name: 'stage2_flame_mid',
        geometry: CylinderGeometry(
          bottomRadius: 0.05,
          topRadius: 0.36,
          height: 3.60,
          radialSegments: 16,
        ),
        material: flameMid,
        position: vm.Vector3(0.0, -1.80, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage2FlameNode.add(
      WorldShapes.meshNode(
        name: 'stage2_flame_core',
        geometry: CylinderGeometry(
          bottomRadius: 0.03,
          topRadius: 0.22,
          height: 2.40,
          radialSegments: 14,
        ),
        material: flameCore,
        position: vm.Vector3(0.0, -1.20, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage2Node.add(_stage2FlameNode);

    // 4 compact landing legs on Stage 2 for vertical landing on Alien LZ-2 (feet at y = -4.30).
    for (var i = 0; i < 4; i++) {
      final s2Leg = Node(name: 'stage2_leg_arm_$i')
        ..rotation = vm.Quaternion.axisAngle(
          vm.Vector3(0.0, 1.0, 0.0),
          i * math.pi * 0.5 + math.pi * 0.25,
        );
      s2Leg.add(
        WorldShapes.beam(
          name: 'stage2_leg_strut_$i',
          start: vm.Vector3(0.84, -3.45, 0.0),
          end: vm.Vector3(1.22, -4.28, 0.0),
          thickness: 0.09,
          material: hullSilver,
        ),
      );
      s2Leg.add(
        WorldShapes.meshNode(
          name: 'stage2_foot_pad_$i',
          geometry: CylinderGeometry(
            bottomRadius: 0.14,
            topRadius: 0.10,
            height: 0.08,
            radialSegments: 12,
          ),
          material: navyDark,
          position: vm.Vector3(1.24, -4.26, 0.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _stage2Node.add(s2Leg);
    }

    // 5. Stage 1 Heavy First-Stage Booster (_stage1Node, spans y = -7.85..-4.05).
    _stage1Node = Node(name: 'rocket_stage_1')
      ..position = rocketLaunchStart;
    scene.add(_stage1Node);
    _stage1Node.add(
      WorldShapes.meshNode(
        name: 'stage1_interstage_collar',
        geometry: CylinderGeometry(
          bottomRadius: 0.99,
          topRadius: 0.96,
          height: 0.46,
          radialSegments: 28,
        ),
        material: navyDark,
        position: vm.Vector3(0.0, -4.26, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage1Node.add(
      WorldShapes.meshNode(
        name: 'stage1_booster_tank',
        geometry: CylinderGeometry(
          bottomRadius: 0.98,
          topRadius: 0.98,
          height: 2.52,
          radialSegments: 28,
        ),
        material: hullWhite,
        position: vm.Vector3(0.0, -5.72, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage1Node.add(
      WorldShapes.meshNode(
        name: 'stage1_coral_band',
        geometry: CylinderGeometry(
          bottomRadius: 0.995,
          topRadius: 0.995,
          height: 0.26,
          radialSegments: 28,
        ),
        material: coralRed,
        position: vm.Vector3(0.0, -5.20, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage1Node.add(
      WorldShapes.meshNode(
        name: 'stage1_navy_band',
        geometry: CylinderGeometry(
          bottomRadius: 0.995,
          topRadius: 0.995,
          height: 0.16,
          radialSegments: 28,
        ),
        material: navyDark,
        position: vm.Vector3(0.0, -5.45, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage1Node.add(
      WorldShapes.meshNode(
        name: 'stage1_boattail_skirt',
        geometry: CylinderGeometry(
          bottomRadius: 0.76,
          topRadius: 0.98,
          height: 0.56,
          radialSegments: 28,
        ),
        material: coralRed,
        position: vm.Vector3(0.0, -7.20, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage1Node.add(
      WorldShapes.meshNode(
        name: 'stage1_heatshield_ring',
        geometry: CylinderGeometry(
          bottomRadius: 0.70,
          topRadius: 0.76,
          height: 0.14,
          radialSegments: 24,
        ),
        material: navyDark,
        position: vm.Vector3(0.0, -7.52, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // 4 upper Grid Fins + 4 large Swept Delta Booster Fins (feet flush at y = -7.85).
    final finGeo = _buildSweptRocketFinGeometry();
    for (var i = 0; i < 4; i++) {
      final finArm = Node(name: 'stage1_fin_arm_$i')
        ..rotation = vm.Quaternion.axisAngle(
          vm.Vector3(0.0, 1.0, 0.0),
          i * math.pi * 0.5,
        );
      finArm.add(
        WorldShapes.meshNode(
          name: 'stage1_grid_fin_$i',
          geometry: CuboidGeometry(vm.Vector3(0.42, 0.08, 0.34)),
          material: hullSilver,
          position: vm.Vector3(1.18, -4.62, 0.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      finArm.add(
        WorldShapes.meshNode(
          name: 'stage1_fin_$i',
          geometry: finGeo,
          material: coralRed,
          position: vm.Vector3(0.0, -5.00, 0.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      finArm.add(
        WorldShapes.meshNode(
          name: 'stage1_foot_pad_$i',
          geometry: CylinderGeometry(
            bottomRadius: 0.16,
            topRadius: 0.11,
            height: 0.12,
            radialSegments: 14,
          ),
          material: navyDark,
          position: vm.Vector3(1.42, -7.84, 0.0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _stage1Node.add(finArm);
    }

    // Stage 1 Engine Bell + 6.6m Blazing Flame Pillar + 3 Shock-Diamond Bulges.
    _stage1Node.add(
      WorldShapes.meshNode(
        name: 'stage1_nozzle',
        geometry: CylinderGeometry(
          bottomRadius: 0.58,
          topRadius: 0.36,
          height: 0.50,
          radialSegments: 22,
        ),
        material: navyDark,
        position: vm.Vector3(0.0, -7.66, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage1Node.add(
      WorldShapes.meshNode(
        name: 'stage1_nozzle_throat',
        geometry: CylinderGeometry(
          bottomRadius: 0.48,
          topRadius: 0.30,
          height: 0.10,
          radialSegments: 20,
        ),
        material: throatGlow,
        position: vm.Vector3(0.0, -7.84, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    _stage1FlameNode = Node(name: 'rocket_stage1_flame')
      ..position = vm.Vector3(0.0, -7.86, 0.0)
      ..visible = false;
    _stage1FlameNode.add(
      WorldShapes.meshNode(
        name: 'rocket_flame_outer',
        geometry: CylinderGeometry(
          bottomRadius: 0.08,
          topRadius: 0.62,
          height: 6.60,
          radialSegments: 18,
        ),
        material: flameOuter,
        position: vm.Vector3(0.0, -3.30, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage1FlameNode.add(
      WorldShapes.meshNode(
        name: 'rocket_flame_mid',
        geometry: CylinderGeometry(
          bottomRadius: 0.06,
          topRadius: 0.44,
          height: 5.20,
          radialSegments: 16,
        ),
        material: flameMid,
        position: vm.Vector3(0.0, -2.60, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    _stage1FlameNode.add(
      WorldShapes.meshNode(
        name: 'rocket_flame_inner',
        geometry: CylinderGeometry(
          bottomRadius: 0.04,
          topRadius: 0.28,
          height: 3.60,
          radialSegments: 14,
        ),
        material: flameCore,
        position: vm.Vector3(0.0, -1.80, 0.0),
        shadowMode: ShadowCastingMode.off,
      ),
    );
    for (var b = 0; b < 3; b++) {
      final bulge = WorldShapes.meshNode(
        name: 'rocket_flame_bulge_$b',
        geometry: SphereGeometry(radius: 0.46, segments: 12, rings: 10),
        material: bulgeMat,
        position: vm.Vector3(0.0, -1.2 - b * 1.4, 0.0),
        scale: vm.Vector3(0.95, 1.75, 0.95),
        shadowMode: ShadowCastingMode.off,
      );
      _stage1FlameNode.add(bulge);
      _flameBulges.add(bulge);
    }
    _stage1Node.add(_stage1FlameNode);

    // 6. 18 Chunky Cartoon Exhaust Cloud Puffs + 10 Stage Separation Burst Puffs.
    final puffWhite = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(1.0, 0.992, 0.976, 1.0);
    final puffShade = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.859, 0.918, 0.996, 1.0);
    final puffWarm = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.996, 0.941, 0.541, 1.0);
    for (var i = 0; i < 18; i++) {
      final mat = i < 3 ? puffWarm : (i.isEven ? puffWhite : puffShade);
      final puff = WorldShapes.meshNode(
        name: 'rocket_exhaust_puff_$i',
        geometry: SphereGeometry(radius: 0.56, segments: 10, rings: 8),
        material: mat,
        position: vm.Vector3(0.0, -9.5 - i * 0.62, 0.0),
        shadowMode: ShadowCastingMode.off,
      )..visible = false;
      _rocketRoot.add(puff);
      _rocketExhaustPuffs.add(puff);
    }

    for (var i = 0; i < 10; i++) {
      final burst = WorldShapes.meshNode(
        name: 'rocket_sep_burst_$i',
        geometry: SphereGeometry(radius: 0.42, segments: 10, rings: 8),
        material: i.isEven ? puffWhite : flutterCyan,
        position: vm.Vector3(0.0, -4.25, 0.0),
        shadowMode: ShadowCastingMode.off,
      )..visible = false;
      _rocketRoot.add(burst);
      _sepBurstPuffs.add(burst);
    }
  }

  Node _buildOrbitalStars() {
    final starMat = UnlitMaterial()..baseColorFactor = vm.Vector4(2.8, 3.0, 3.4, 1.0);
    final mesh = InstancedMesh(
      geometry: SphereGeometry(radius: 0.26, segments: 5, rings: 4),
      material: starMat,
      cullInstances: false,
      sortTransparentInstances: false,
    );
    final palette = <vm.Vector4>[
      vm.Vector4(1.0, 1.0, 1.0, 1.0),
      vm.Vector4(0.49, 0.83, 0.99, 1.0),
      vm.Vector4(0.99, 0.88, 0.28, 1.0),
      vm.Vector4(0.98, 0.66, 0.83, 1.0),
    ];
    final rng = math.Random(20261203);
    for (var i = 0; i < 220; i++) {
      final theta = rng.nextDouble() * math.pi * 2.0;
      final phi = (rng.nextDouble() - 0.5) * math.pi * 0.85;
      final r = 48.0 + rng.nextDouble() * 44.0;
      final pos = vm.Vector3(
        math.cos(theta) * math.cos(phi) * r,
        math.sin(phi) * r,
        math.sin(theta) * math.cos(phi) * r,
      );
      final sc = 0.45 + rng.nextDouble() * 0.95;
      mesh.addInstance(
        trs(pos, scale: vm.Vector3.all(sc)),
        color: palette[i % palette.length],
      );
    }
    return Node(name: 'orbital_starfield')
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(mesh));
  }

  void _buildComicSparklesAndNebula() {
    final sparkleGold = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.992, 0.878, 0.278, 1.0);
    final sparkleCyan = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.490, 0.827, 0.988, 1.0);

    final sparkleSpots = <vm.Vector3>[
      vm.Vector3(-18.0, 16.0, -46.0),
      vm.Vector3(14.0, 17.5, -45.0),
      vm.Vector3(-8.5, 11.5, -42.0),
      vm.Vector3(28.0, 14.0, -49.0),
      vm.Vector3(-32.0, 5.0, -48.0),
      vm.Vector3(8.0, 6.0, -41.0),
      vm.Vector3(-14.0, 21.0, -54.0),
      vm.Vector3(20.0, 2.5, -46.0),
      vm.Vector3(-23.0, 19.0, -52.0),
      vm.Vector3(4.5, 19.5, -48.0),
    ];

    for (var i = 0; i < sparkleSpots.length; i++) {
      final parent = Node(name: 'comic_sparkle_$i')
        ..position = sparkleSpots[i];
      final mat = i.isEven ? sparkleGold : sparkleCyan;
      parent.add(
        WorldShapes.meshNode(
          name: 'sparkle_v_$i',
          geometry: CuboidGeometry(vm.Vector3(0.22, 1.45, 0.14)),
          material: mat,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      parent.add(
        WorldShapes.meshNode(
          name: 'sparkle_h_$i',
          geometry: CuboidGeometry(vm.Vector3(1.45, 0.22, 0.14)),
          material: mat,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      _root.add(parent);
      _sparkleStars.add(parent);
    }

    // Flat graphic translucent nebula ribbons deep in the backdrop.
    final nebulaSpecs = <(vm.Vector3 pos, double rotZ, Color col, vm.Vector3 size)>[
      (vm.Vector3(-18.0, 14.0, -76.0), 0.24, const Color(0xFF8B5CF6), vm.Vector3(42.0, 5.2, 0.2)),
      (vm.Vector3(16.0, 10.0, -79.0), -0.18, const Color(0xFFEC4899), vm.Vector3(38.0, 4.4, 0.2)),
      (vm.Vector3(0.0, 20.0, -82.0), 0.12, const Color(0xFF06B6D4), vm.Vector3(46.0, 3.8, 0.2)),
    ];
    for (var i = 0; i < nebulaSpecs.length; i++) {
      final (pos, rz, col, size) = nebulaSpecs[i];
      final nebMat = UnlitMaterial()
        ..alphaMode = AlphaMode.blend
        ..baseColorFactor = vm.Vector4(col.r, col.g, col.b, 0.22);
      _root.add(
        WorldShapes.meshNode(
          name: 'comic_nebula_$i',
          geometry: CuboidGeometry(size),
          material: nebMat,
          position: pos,
          rotZ: rz,
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }
  }

  void _buildShootingStars() {
    final cometGold = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.992, 0.910, 0.420, 1.0);
    final cometCyan = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.490, 0.880, 1.0, 1.0);
    for (var i = 0; i < 3; i++) {
      final comet = WorldShapes.meshNode(
        name: 'comic_shooting_star_$i',
        geometry: CuboidGeometry(vm.Vector3(3.6, 0.16, 0.16)),
        material: i.isEven ? cometCyan : cometGold,
        position: vm.Vector3(-40.0, 18.0, -56.0),
        rotZ: -0.35,
        shadowMode: ShadowCastingMode.off,
      );
      _root.add(comet);
      _shootingStars.add(comet);
    }
  }

  /// Advances Cartoon Earth & Cloud rotation, sparkles, shooting stars, Dash crew,
  /// and the Dash Rocket Ship ascent/orbit/re-entry animation.
  void update(
    double dt, {
    required double time,
    SpaceFlightMode flightMode = SpaceFlightMode.padReady,
    double flightProgress = 0.0,
    double cameraY = 0.0,
  }) {
    _root.visible = cameraY > 110.0;
    _launchStationRoot.visible = cameraY < 320.0;
    _recoveryStationRoot.visible = cameraY < 320.0;
    _towerBeaconMat.emissiveStrength =
        1.2 + 1.4 * (0.5 + 0.5 * math.sin(time * 4.5));

    _earthNode.rotation = vm.Quaternion.euler(time * 0.028, 0.14, 0.08);
    _earthCloudsNode.rotation = vm.Quaternion.euler(time * 0.052, 0.10, 0.04);
    _moonNode.rotation = vm.Quaternion.euler(time * 0.04, 0.0, 0.0);
    _ringedPlanetNode.rotation = vm.Quaternion.euler(time * 0.045, 0.0, 0.18);

    for (var i = 0; i < _sparkleStars.length; i++) {
      final pulse = 0.72 + 0.38 * math.sin(time * 3.0 + i * 0.9);
      _sparkleStars[i].scale = vm.Vector3.all(pulse);
    }

    for (var i = 0; i < _shootingStars.length; i++) {
      final cycle = (time * 0.22 + i * 0.37) % 1.0;
      if (cycle < 0.28) {
        final u = cycle / 0.28;
        final x = -34.0 + u * 68.0;
        final y = (16.0 - i * 4.5) - u * 16.0;
        _shootingStars[i]
          ..visible = true
          ..position = vm.Vector3(x, y, -54.0 - i * 3.0);
      } else {
        _shootingStars[i].visible = false;
      }
    }

    for (var i = 0; i < _pulseLedMats.length; i++) {
      _pulseLedMats[i].emissiveStrength =
          1.7 + 0.8 * math.sin(time * 2.2 + i * 1.1);
    }
    captainDash.animate(
      time,
      dt: dt,
      phase: 0.3,
      flapSpeed: 4.8,
      flapAmp: 0.28,
      bobAmp: 0.05,
    );
    pilotDash.animate(
      time,
      dt: dt,
      phase: 1.7,
      flapSpeed: 5.2,
      flapAmp: 0.30,
      bobAmp: 0.05,
    );

    _updateLaunchStation(
      dt,
      time: time,
      flightMode: flightMode,
      flightProgress: flightProgress,
    );
    _updateRecoveryStation(
      time: time,
      flightMode: flightMode,
      flightProgress: flightProgress,
    );
    _updateAlienPadSmoke(
      time: time,
      flightMode: flightMode,
      flightProgress: flightProgress,
    );
    _updateRocket(
      dt,
      time: time,
      flightMode: flightMode,
      flightProgress: flightProgress,
    );
  }

  void _updateRecoveryStation({
    required double time,
    required SpaceFlightMode flightMode,
    required double flightProgress,
  }) {
    final p = flightProgress.clamp(0.0, 1.0);
    final activeRecoverySmoke =
        flightMode == SpaceFlightMode.ascending && p >= 0.70 && p <= 0.90;
    if (!activeRecoverySmoke) {
      for (final unit in _recoveryPadCloudUnits) {
        unit.node.visible = false;
      }
      return;
    }

    final surge = smoothstep(0.70, 0.84, p);
    final inflate = smoothstep(0.70, 0.76, p);
    final fadeOut = 1.0 - smoothstep(0.84, 0.90, p);
    final envelope = inflate * fadeOut;
    for (final unit in _recoveryPadCloudUnits) {
      final roll = (time * 0.75 + unit.phase) % 1.0;
      final reachFrac = (0.25 + 0.75 * surge) * (0.75 + 0.25 * roll);
      final sc = unit.baseScale *
          envelope *
          (0.82 + 0.32 * math.sin(time * 4.5 + unit.phase * 6.28));
      if (sc <= 0.04) {
        unit.node.visible = false;
        continue;
      }
      unit.node
        ..visible = true
        ..position = vm.Vector3(
          unit.dirX * unit.maxReachX * reachFrac,
          recoveryPadTopY + unit.peakY * (0.25 + 0.75 * surge),
          unit.dirZ * unit.maxReachZ * reachFrac,
        )
        ..scale = vm.Vector3.all(sc);
    }
  }

  void _updateLaunchStation(
    double dt, {
    required double time,
    required SpaceFlightMode flightMode,
    required double flightProgress,
  }) {
    final p = flightProgress.clamp(0.0, 1.0);

    // Swing umbilical service arm clear before liftoff and reconnect after landing.
    var armAngle = 0.0;
    if (flightMode == SpaceFlightMode.orbitDocked) {
      armAngle = -1.35;
    } else if (flightMode == SpaceFlightMode.ascending) {
      armAngle = -1.35 * smoothstep(0.08, 0.18, p);
    } else if (flightMode == SpaceFlightMode.descending) {
      armAngle = -1.35 * (1.0 - smoothstep(0.86, 0.98, p));
    }
    _umbilicalArmNode.rotation = vm.Quaternion.axisAngle(
      vm.Vector3(0.0, 1.0, 0.0),
      armAngle,
    );

    // Dramatic cartoon/anime ground smoke wall erupting outward across the launch pad.
    final activeAscentSmoke =
        flightMode == SpaceFlightMode.ascending && p >= 0.08 && p <= 0.46;
    final activeLandingSmoke =
        flightMode == SpaceFlightMode.descending && p >= 0.68 && p <= 0.94;
    if (activeAscentSmoke || activeLandingSmoke) {
      final double surge;
      final double inflate;
      final double fadeOut;
      if (activeAscentSmoke) {
        surge = smoothstep(0.08, 0.30, p);
        inflate = smoothstep(0.08, 0.19, p);
        fadeOut = 1.0 - smoothstep(0.35, 0.46, p);
      } else {
        surge = smoothstep(0.68, 0.84, p);
        inflate = smoothstep(0.68, 0.76, p);
        fadeOut = 1.0 - smoothstep(0.85, 0.94, p);
      }
      final envelope = inflate * fadeOut;
      for (final unit in _padCloudUnits) {
        final roll = (time * 0.72 + unit.phase) % 1.0;
        final reachFrac = (0.28 + 0.72 * surge) * (0.72 + 0.28 * roll);
        final liftFrac = unit.tier == 1
            ? (0.35 + 0.65 * math.sin(roll * math.pi))
            : (0.25 + 0.75 * surge);
        final sc = unit.baseScale *
            envelope *
            (0.80 + 0.35 * math.sin(time * 4.5 + unit.phase * 6.28));
        if (sc <= 0.04) {
          unit.node.visible = false;
          continue;
        }
        unit.node
          ..visible = true
          ..position = vm.Vector3(
            unit.dirX * unit.maxReachX * reachFrac,
            0.55 + unit.peakY * liftFrac,
            unit.dirZ * unit.maxReachZ * reachFrac,
          )
          ..scale = vm.Vector3.all(sc);
      }
    } else {
      for (final unit in _padCloudUnits) {
        unit.node.visible = false;
      }
    }

    if (flightMode == SpaceFlightMode.ascending ||
        flightMode == SpaceFlightMode.descending) {
      rocketDash.excite(0.90);
      rocketDash.animate(
        time,
        dt: dt,
        phase: 0.2,
        flapSpeed: 8.5,
        flapAmp: 0.42,
        bobAmp: 0.06,
      );
    } else {
      rocketDash.animate(
        time,
        dt: dt,
        phase: 0.9,
        flapSpeed: 3.6,
        flapAmp: 0.20,
        bobAmp: 0.03,
      );
    }
  }

  void _updateAlienPadSmoke({
    required double time,
    required SpaceFlightMode flightMode,
    required double flightProgress,
  }) {
    final p = flightProgress.clamp(0.0, 1.0);
    final activeLanding =
        flightMode == SpaceFlightMode.ascending && p >= 0.70 && p <= 0.92;
    final activeLiftoff =
        flightMode == SpaceFlightMode.descending && p >= 0.04 && p <= 0.28;
    if (!activeLanding && !activeLiftoff) {
      for (final unit in _alienPadCloudUnits) {
        unit.node.visible = false;
      }
      return;
    }

    final double surge;
    final double inflate;
    final double fadeOut;
    if (activeLanding) {
      surge = smoothstep(0.70, 0.85, p);
      inflate = smoothstep(0.70, 0.78, p);
      fadeOut = 1.0 - smoothstep(0.86, 0.92, p);
    } else {
      surge = smoothstep(0.04, 0.20, p);
      inflate = smoothstep(0.04, 0.11, p);
      fadeOut = 1.0 - smoothstep(0.20, 0.28, p);
    }
    final envelope = inflate * fadeOut;
    final px = alienPadLocalCenter.x;
    final pz = alienPadLocalCenter.z;
    for (final unit in _alienPadCloudUnits) {
      final roll = (time * 0.75 + unit.phase) % 1.0;
      final reachFrac = (0.25 + 0.75 * surge) * (0.75 + 0.25 * roll);
      final sc = unit.baseScale *
          envelope *
          (0.82 + 0.32 * math.sin(time * 4.5 + unit.phase * 6.28));
      if (sc <= 0.04) {
        unit.node.visible = false;
        continue;
      }
      unit.node
        ..visible = true
        ..position = vm.Vector3(
          px + unit.dirX * unit.maxReachX * reachFrac,
          alienPadTopY + unit.peakY * (0.25 + 0.75 * surge),
          pz + unit.dirZ * unit.maxReachZ * reachFrac,
        )
        ..scale = vm.Vector3.all(sc);
    }
  }

  void _updateRocket(
    double dt, {
    required double time,
    required SpaceFlightMode flightMode,
    required double flightProgress,
  }) {
    if (flightMode == SpaceFlightMode.hidden) {
      _rocketRoot.visible = false;
      _stage1Node.visible = false;
      _stage2Node.visible = false;
      return;
    }

    _rocketRoot.visible = true;

    if (flightMode == SpaceFlightMode.padReady) {
      _rocketRoot
        ..position = rocketLaunchStart.clone()
        ..rotation = vm.Quaternion.identity();
      _stage1Node
        ..visible = true
        ..position = rocketLaunchStart.clone()
        ..rotation = vm.Quaternion.identity();
      _stage2Node
        ..visible = true
        ..position = rocketLaunchStart.clone()
        ..rotation = vm.Quaternion.identity();
      _stage1FlameNode.visible = false;
      _stage2FlameNode.visible = false;
      _crewFlameNode.visible = false;
      for (final puff in _rocketExhaustPuffs) {
        puff.visible = false;
      }
      for (final burst in _sepBurstPuffs) {
        burst.visible = false;
      }
      return;
    }

    if (flightMode == SpaceFlightMode.orbitDocked) {
      _rocketRoot
        ..position = rocketOrbitPark.clone()
        ..rotation = vm.Quaternion.identity();
      _stage1Node
        ..visible = true
        ..position = boosterRecoveryLandPos.clone()
        ..rotation = vm.Quaternion.identity();
      _stage2Node
        ..visible = true
        ..position = stage2OrbitPark.clone()
        ..rotation = vm.Quaternion.identity();
      _stage1FlameNode.visible = false;
      _stage2FlameNode.visible = false;
      _crewFlameNode.visible = false;
      for (final puff in _rocketExhaustPuffs) {
        puff.visible = false;
      }
      for (final burst in _sepBurstPuffs) {
        burst.visible = false;
      }
      return;
    }

    final descending = flightMode == SpaceFlightMode.descending;
    final p = flightProgress.clamp(0.0, 1.0);
    final pose = computeRocketPose(p, descending: descending);
    final sep = computeStageSeparation(p, descending: descending);
    final stage1Pose = computeStage1BoosterPose(p, descending: descending);
    final stage2Pose = computeStage2BoosterPose(p, descending: descending);

    var pos = pose.position;
    var s1Pos = stage1Pose.position;
    var s2Pos = stage2Pose.position;
    if (!descending && p >= 0.08 && p <= 0.15) {
      final shake = vm.Vector3(
        math.sin(time * 48.0) * 0.035,
        0.0,
        math.cos(time * 53.0) * 0.035,
      );
      pos = pos + shake;
      s1Pos = s1Pos + shake;
      s2Pos = s2Pos + shake;
    }

    _rocketRoot
      ..position = pos
      ..rotation = pose.rotation;
    _stage1Node
      ..visible = true
      ..position = s1Pos
      ..rotation = stage1Pose.rotation;
    _stage2Node
      ..visible = true
      ..position = s2Pos
      ..rotation = stage2Pose.rotation;

    // Radial Cartoon Separation Burst Ring at Stage 1 (0.34..0.41) & Stage 2 (0.50..0.57).
    final sep1Burst = !descending && p >= 0.34 && p <= 0.41;
    final sep2Burst = !descending && p >= 0.50 && p <= 0.57;
    if (sep1Burst || sep2Burst) {
      final u = sep1Burst ? (p - 0.34) / 0.07 : (p - 0.50) / 0.07;
      final seamY = sep1Burst ? -4.25 : -1.35;
      final r = 1.1 + u * 2.8;
      final sc = math.sin(u * math.pi) * 1.15;
      for (var i = 0; i < _sepBurstPuffs.length; i++) {
        final a = i * (math.pi * 2.0 / _sepBurstPuffs.length);
        _sepBurstPuffs[i]
          ..visible = sc > 0.04
          ..position = vm.Vector3(math.cos(a) * r, seamY - u * 0.8, math.sin(a) * r)
          ..scale = vm.Vector3.all(sc);
      }
    } else {
      for (final burst in _sepBurstPuffs) {
        burst.visible = false;
      }
    }

    final flicker = 0.90 + 0.20 * math.sin(time * 32.0);
    vm.Vector3 flameScaleFor(double thrust, double altAbovePad) {
      final padClearScale = _lerp(0.32, 1.42, smoothstep(0.0, 9.0, altAbovePad));
      final flameLen = padClearScale * (0.45 + thrust * 0.55) * flicker;
      return vm.Vector3(0.88 + 0.22 * thrust, flameLen, 0.88 + 0.22 * thrust);
    }

    // Drive Stage 1 flame independently (Launch Pad 01 ascent + LZ-1 SpaceX landing burn).
    if (stage1Pose.thrust > 0.02) {
      _stage1FlameNode.visible = true;
      final s1BaseY = p < 0.34 ? rocketLaunchStart.y : boosterRecoveryLandPos.y;
      final s1Alt = (s1Pos.y - s1BaseY).clamp(0.0, 12.0);
      _stage1FlameNode.scale = flameScaleFor(stage1Pose.thrust, s1Alt);
      for (var b = 0; b < _flameBulges.length; b++) {
        final cycle = (time * 4.8 + b / _flameBulges.length) % 1.0;
        final bulge = _flameBulges[b];
        bulge
          ..position = vm.Vector3(0.0, -1.0 - cycle * 4.4, 0.0)
          ..scale = vm.Vector3(
            0.95 - cycle * 0.35,
            (1.6 + 0.4 * math.sin(time * 22.0 + b)) * (1.0 - cycle * 0.25),
            0.95 - cycle * 0.35,
          );
      }
    } else {
      _stage1FlameNode.visible = false;
    }

    // Drive Stage 2 flame independently (Stage 2 burn + Alien LZ-2 landing burn).
    if (stage2Pose.thrust > 0.02) {
      _stage2FlameNode.visible = true;
      final s2Alt = (s2Pos.y - stage2OrbitPark.y).clamp(0.0, 12.0);
      _stage2FlameNode.scale = flameScaleFor(stage2Pose.thrust, s2Alt);
    } else {
      _stage2FlameNode.visible = false;
    }

    // Drive Crew Spacecraft Stage 3 flame (Alien arrival + Songdo return landing).
    final crewActiveThrust = sep.activeStage == 3 ? pose.thrust : 0.0;
    if (crewActiveThrust > 0.02) {
      _crewFlameNode.visible = true;
      final nearAlienPad = pos.y >= 260.0;
      final cBaseY = nearAlienPad ? rocketOrbitPark.y : rocketReturnLandPos.y;
      final cAlt = (pos.y - cBaseY).clamp(0.0, 12.0);
      _crewFlameNode.scale = flameScaleFor(crewActiveThrust, cAlt);
    } else {
      _crewFlameNode.visible = false;
    }

    if (pose.thrust <= 0.02) {
      for (final puff in _rocketExhaustPuffs) {
        puff.visible = false;
      }
      return;
    }

    final nearAlienPad = pos.y >= 260.0;
    final activePadTopY =
        nearAlienPad ? (origin.y + alienPadTopY) : launchPadTopY;
    final activeNozzleY =
        sep.activeStage == 1 ? -9.5 : (sep.activeStage == 2 ? -5.8 : -2.8);
    for (var i = 0; i < _rocketExhaustPuffs.length; i++) {
      final cycle = (time * 3.1 + i / _rocketExhaustPuffs.length) % 1.0;
      final localY = activeNozzleY - cycle * 9.5;
      final puff = _rocketExhaustPuffs[i];
      if (pos.y + localY < activePadTopY + 0.4) {
        puff.visible = false;
        continue;
      }
      puff
        ..visible = true
        ..position = vm.Vector3(
          math.sin(time * 8.5 + i * 1.9) * (0.28 + cycle * 0.45),
          localY,
          math.cos(time * 7.5 + i * 1.4) * (0.28 + cycle * 0.45),
        )
        ..scale = vm.Vector3.all(
          (0.65 + cycle * 1.15) * (1.0 - cycle * 0.28) * pose.thrust,
        );
    }
  }

  /// Bakes the procedural Cartoon Planet Earth, Clouds, Moon, Ringed Planet, and
  /// `adk web` preview textures.
  Future<void> initTextures() async {
    if (_texturesBaked) return;
    _texturesBaked = true;
    try {
      await Future.wait<void>([
        _bakeCanvasTexture(1024, 512, paintCartoonEarth, _earthMaterial, opaque: true),
        _bakeCanvasTexture(1024, 512, paintCartoonClouds, _earthCloudsMaterial, opaque: false),
        _bakeCanvasTexture(512, 256, paintCartoonMoon, _moonMaterial, opaque: true),
        _bakeCanvasTexture(256, 128, paintCartoonRingedPlanet, _ringPlanetMaterial, opaque: true),
        _bakeCanvasTexture(512, 512, paintCartoonRocketHull, _rocketHullMaterial, opaque: true),
        _bakeCanvasTexture(512, 200, paintLaunchStationSign, _launchSignMaterial, opaque: true),
        _bakeCanvasTexture(512, 200, paintRecoveryPadSign, _recoverySignMaterial, opaque: true),
        _bakeMonitorTexture(),
      ]);
    } catch (_) {
      // Safe no-op in headless unit test environments without GPU texture support.
    }
  }

  Future<void> _bakeCanvasTexture(
    int width,
    int height,
    void Function(Canvas canvas, Size size) painter,
    UnlitMaterial targetMaterial, {
    required bool opaque,
  }) async {
    final recorder = ui.PictureRecorder();
    final size = Size(width.toDouble(), height.toDouble());
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, size.width, size.height));
    painter(canvas, size);
    final pic = recorder.endRecording();
    final img = await pic.toImage(width, height);
    pic.dispose();
    try {
      final tex = await Texture2D.fromImage(
        img,
        opaque: opaque,
        sampling: const TextureSampling(
          mipmaps: false,
          addressMode: gpu.SamplerAddressMode.clampToEdge,
        ),
      );
      targetMaterial.baseColorTexture = tex;
    } finally {
      img.dispose();
    }
  }

  /// Paints a bold 3-step cel-shaded Cartoon Planet Earth texture with inked coastlines.
  static void paintCartoonEarth(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;

    // 3-step hard-edged cel ocean (sunlit sky-cyan -> cerulean -> indigo night side).
    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFF0284C7));
    c.drawRect(
      Rect.fromLTWH(0, 0, w * 0.42, h),
      Paint()..color = const Color(0xFF0EA5E9),
    );
    c.drawRect(
      Rect.fromLTWH(w * 0.72, 0, w * 0.28, h),
      Paint()..color = const Color(0xFF1E1B4B),
    );

    // Bold comic continents with emerald fill + crisp dark-navy ink outlines.
    final landFill = Paint()..color = const Color(0xFF22C55E);
    final landLit = Paint()..color = const Color(0xFF4ADE80);
    final landInk = Paint()
      ..color = const Color(0xFF0B1F3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5;

    final continents = <Rect>[
      Rect.fromLTWH(w * 0.10, h * 0.18, w * 0.24, h * 0.28),
      Rect.fromLTWH(w * 0.24, h * 0.52, w * 0.14, h * 0.28),
      Rect.fromLTWH(w * 0.45, h * 0.16, w * 0.30, h * 0.34),
      Rect.fromLTWH(w * 0.66, h * 0.54, w * 0.18, h * 0.22),
      Rect.fromLTWH(w * 0.80, h * 0.22, w * 0.14, h * 0.24),
    ];

    for (var i = 0; i < continents.length; i++) {
      final r = continents[i];
      c.drawOval(r, landFill);
      if (i < 2) {
        c.drawOval(
          Rect.fromLTWH(r.left + 8, r.top + 6, r.width * 0.58, r.height * 0.58),
          landLit,
        );
      }
      c.drawOval(r, landInk);
    }

    // Crisp cel polar ice caps.
    final icePaint = Paint()..color = const Color(0xFFF0F9FF);
    c.drawRect(Rect.fromLTWH(0, 0, w, h * 0.08), icePaint);
    c.drawRect(Rect.fromLTWH(0, h * 0.92, w, h * 0.08), icePaint);

    // Comic city lights on the indigo night side.
    final cityYellow = Paint()..color = const Color(0xFFFDE047);
    final cityOrange = Paint()..color = const Color(0xFFFB923C);
    const nightDots = <Offset>[
      Offset(0.76, 0.30),
      Offset(0.79, 0.33),
      Offset(0.84, 0.28),
      Offset(0.88, 0.35),
      Offset(0.74, 0.62),
      Offset(0.81, 0.65),
      Offset(0.92, 0.44),
    ];
    for (var i = 0; i < nightDots.length; i++) {
      final pt = Offset(nightDots[i].dx * w, nightDots[i].dy * h);
      c.drawRect(
        Rect.fromCenter(center: pt, width: 7.0, height: 7.0),
        i.isEven ? cityYellow : cityOrange,
      );
    }
  }

  /// Paints chunky, inked cartoon cloud clusters on a transparent background.
  static void paintCartoonClouds(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;
    final white = Paint()..color = const Color(0xFFFFFFFF);
    final shadowBlue = Paint()..color = const Color(0xFF93C5FD);
    final ink = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    const clusters = <(double cx, double cy, double rx, double ry)>[
      (0.18, 0.30, 72, 22),
      (0.42, 0.22, 86, 26),
      (0.64, 0.44, 78, 24),
      (0.84, 0.32, 68, 20),
      (0.28, 0.66, 82, 24),
      (0.56, 0.74, 74, 22),
      (0.86, 0.68, 66, 20),
    ];
    for (final (cx, cy, rx, ry) in clusters) {
      final center = Offset(cx * w, cy * h);
      final base = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(base.left, base.top + ry * 0.55, base.width, base.height * 0.8),
          Radius.circular(ry),
        ),
        shadowBlue,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(base, Radius.circular(ry)),
        white,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(base, Radius.circular(ry)),
        ink,
      );
    }
  }

  /// Paints a bold 2-tone cel-shaded Cartoon Moon texture with inked craters.
  static void paintCartoonMoon(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;

    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFFEF3C7));
    c.drawRect(
      Rect.fromLTWH(w * 0.56, 0, w * 0.44, h),
      Paint()..color = const Color(0xFF4F46E5),
    );

    final craterLitShadow = Paint()..color = const Color(0xFFFDE68A);
    final craterDarkShadow = Paint()..color = const Color(0xFF312E81);
    final craterInk = Paint()
      ..color = const Color(0xFF1E1B4B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    const craters = <(double cx, double cy, double r)>[
      (0.20, 0.34, 24),
      (0.36, 0.62, 18),
      (0.46, 0.28, 15),
      (0.68, 0.42, 26),
      (0.82, 0.66, 20),
      (0.76, 0.24, 14),
    ];
    for (final (cx, cy, r) in craters) {
      final pos = Offset(cx * w, cy * h);
      c.drawCircle(pos, r, cx < 0.55 ? craterLitShadow : craterDarkShadow);
      c.drawCircle(pos, r, craterInk);
    }
  }

  /// Paints a 2-tone cel-shaded Cartoon Coral/Magenta Ringed Planet texture.
  static void paintCartoonRingedPlanet(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;
    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFFB7185));
    c.drawRect(
      Rect.fromLTWH(w * 0.58, 0, w * 0.42, h),
      Paint()..color = const Color(0xFF4C1D95),
    );
    final stripe = Paint()..color = const Color(0xFFFDA4AF);
    c.drawRect(Rect.fromLTWH(0, h * 0.26, w * 0.58, h * 0.14), stripe);
    c.drawRect(Rect.fromLTWH(0, h * 0.62, w * 0.58, h * 0.10), stripe);
  }

  Future<void> _bakeMonitorTexture() async {
    const w = 1024;
    const h = 576;
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder, const Rect.fromLTWH(0, 0, w * 1.0, h * 1.0));

    c.drawRect(
      const Rect.fromLTWH(0, 0, w * 1.0, h * 1.0),
      Paint()..color = const Color(0xFF090F1E),
    );
    c.drawRect(
      const Rect.fromLTWH(0, 0, w * 1.0, 56),
      Paint()..color = const Color(0xFF111B33),
    );
    _paintText(
      c,
      'adk web  |  http://127.0.0.1:8000/dev-ui',
      const Offset(24, 16),
      20,
      const Color(0xFF38BDF8),
      weight: FontWeight.w700,
    );
    _paintText(
      c,
      'app: my_agent',
      const Offset(830, 18),
      18,
      const Color(0xFF34D399),
      weight: FontWeight.w700,
    );

    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 74, 390, 480),
        const Radius.circular(14),
      ),
      Paint()..color = const Color(0xFF111827),
    );
    _paintText(
      c,
      'Events   Trace   State',
      const Offset(42, 94),
      18,
      const Color(0xFFE2E8F0),
      weight: FontWeight.w700,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(38, 134, 354, 62),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFF1E293B),
    );
    _paintText(
      c,
      'invocation -> agent_run (142ms)',
      const Offset(52, 154),
      16,
      const Color(0xFF7DD3FC),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(38, 210, 354, 62),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFF1E293B),
    );
    _paintText(
      c,
      'FunctionTool: get_session_info',
      const Offset(52, 230),
      16,
      const Color(0xFF34D399),
    );

    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(430, 74, 574, 480),
        const Radius.circular(14),
      ),
      Paint()..color = const Color(0xFF0F172A),
    );
    _paintText(
      c,
      'User: DevFest 인천 세션 3 요약해줘',
      const Offset(454, 100),
      18,
      const Color(0xFFF8FAFC),
      weight: FontWeight.w700,
    );
    _paintText(
      c,
      'adk web /dev-ui 실시간 스트리밍 응답 연결 준비 완료',
      const Offset(454, 148),
      16,
      const Color(0xFF94A3B8),
    );

    final pic = recorder.endRecording();
    final img = await pic.toImage(w, h);
    pic.dispose();
    try {
      final tex = await Texture2D.fromImage(
        img,
        opaque: true,
        sampling: const TextureSampling(
          mipmaps: false,
          addressMode: gpu.SamplerAddressMode.clampToEdge,
        ),
      );
      _monitorMaterial.baseColorTexture = tex;
    } finally {
      img.dispose();
    }
  }

  static void _paintText(
    Canvas canvas,
    String text,
    Offset offset,
    double size,
    Color color, {
    FontWeight weight = FontWeight.w500,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  /// Paints the Songdo LZ-1 Reusable Booster Recovery Station signboard texture.
  static void paintRecoveryPadSign(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;
    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFF0F172A));
    c.drawRect(
      Rect.fromLTWH(0, 0, w, 16),
      Paint()..color = const Color(0xFF38BDF8),
    );
    c.drawRect(
      Rect.fromLTWH(0, h - 16, w, 16),
      Paint()..color = const Color(0xFF10B981),
    );
    _paintText(
      c,
      'LZ-1 BOOSTER RECOVERY',
      const Offset(28, 34),
      28,
      const Color(0xFF38BDF8),
      weight: FontWeight.w800,
    );
    _paintText(
      c,
      '재사용 추진체 착륙 스테이션',
      const Offset(28, 88),
      36,
      const Color(0xFFF8FAFC),
      weight: FontWeight.w800,
    );
  }

  /// Paints the Songdo Launch Station control kiosk signboard texture.
  static void paintLaunchStationSign(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;
    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFF0F172A));
    c.drawRect(
      Rect.fromLTWH(0, 0, w, 16),
      Paint()..color = const Color(0xFFF59E0B),
    );
    c.drawRect(
      Rect.fromLTWH(0, h - 16, w, 16),
      Paint()..color = const Color(0xFF0EA5E9),
    );
    _paintText(
      c,
      'ADK LAUNCH PAD 01',
      const Offset(28, 34),
      30,
      const Color(0xFF38BDF8),
      weight: FontWeight.w800,
    );
    _paintText(
      c,
      '우주선 발사 스테이션',
      const Offset(28, 88),
      38,
      const Color(0xFFF8FAFC),
      weight: FontWeight.w800,
    );
  }

  /// Paints a 3-step cel-shaded retro-anime rocket hull texture with coral nose,
  /// cyan/pop-yellow racing stripes, comic ink seams, and cartoon rivets.
  static void paintCartoonRocketHull(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;

    // 3-step cel-shaded ivory/cream hull with pastel lavender-blue shadow side.
    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFF8EFE2));
    c.drawRect(
      Rect.fromLTWH(0, 0, w * 0.36, h),
      Paint()..color = const Color(0xFFFFFBF2),
    );
    c.drawRect(
      Rect.fromLTWH(w * 0.68, 0, w * 0.32, h),
      Paint()..color = const Color(0xFFC8D6F0),
    );

    // Bold coral-red nose cap (top 24%) + dark comic ink seam.
    c.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.24),
      Paint()..color = const Color(0xFFFB7185),
    );
    c.drawRect(
      Rect.fromLTWH(0, 0, w * 0.34, h * 0.24),
      Paint()..color = const Color(0xFFFDA4AF),
    );
    final ink = Paint()
      ..color = const Color(0xFF090D1C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0;
    c.drawLine(Offset(0, h * 0.24), Offset(w, h * 0.24), ink);

    // Bold cyan + pop-yellow racing waist bands (58%..72%).
    c.drawRect(
      Rect.fromLTWH(0, h * 0.58, w, h * 0.08),
      Paint()..color = const Color(0xFF38BDF8),
    );
    c.drawRect(
      Rect.fromLTWH(0, h * 0.66, w, h * 0.06),
      Paint()..color = const Color(0xFFFDE047),
    );
    c.drawLine(Offset(0, h * 0.58), Offset(w, h * 0.58), ink);
    c.drawLine(Offset(0, h * 0.66), Offset(w, h * 0.66), ink);
    c.drawLine(Offset(0, h * 0.72), Offset(w, h * 0.72), ink);

    // Bold coral-red + deep-navy aft skirt (78%..100%).
    c.drawRect(
      Rect.fromLTWH(0, h * 0.78, w, h * 0.14),
      Paint()..color = const Color(0xFFFB7185),
    );
    c.drawRect(
      Rect.fromLTWH(0, h * 0.92, w, h * 0.08),
      Paint()..color = const Color(0xFF1E293B),
    );
    c.drawLine(Offset(0, h * 0.78), Offset(w, h * 0.78), ink);

    // Vertical panel seams & cartoon rivet dots.
    final seam = Paint()
      ..color = const Color(0xFF090D1C).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    final rivet = Paint()..color = const Color(0xFF090D1C);
    for (var col = 1; col <= 4; col++) {
      final x = w * (col / 5.0);
      c.drawLine(Offset(x, h * 0.24), Offset(x, h * 0.78), seam);
      for (final ry in [0.30, 0.42, 0.52, 0.75]) {
        c.drawCircle(Offset(x - 10, h * ry), 3.5, rivet);
        c.drawCircle(Offset(x + 10, h * ry), 3.5, rivet);
      }
    }
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}
