import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'math_helpers.dart';

/// Immutable snapshot of interpolated sky, lighting, fog, and post-processing
/// parameters at a given [progress] along the talk timeline (`0.0` morning ->
/// `0.5` midday -> `0.75` sunset -> `1.0` festival night).
class DayAtmosphereSample {
  const DayAtmosphereSample({
    required this.progress,
    required this.zenith,
    required this.horizon,
    required this.ground,
    required this.sunDirection,
    required this.sunDiskColor,
    required this.sunSharpness,
    required this.lightDirection,
    required this.lightColor,
    required this.lightIntensity,
    required this.fogColor,
    required this.fogDensity,
    required this.fogSunInScatter,
    required this.exposure,
    required this.environmentIntensity,
    required this.bloomThreshold,
    required this.bloomIntensity,
    required this.nightFactor,
    required this.fireworkIntensity,
  });

  final double progress;
  final vm.Vector3 zenith;
  final vm.Vector3 horizon;
  final vm.Vector3 ground;
  final vm.Vector3 sunDirection;
  final vm.Vector3 sunDiskColor;
  final double sunSharpness;
  final vm.Vector3 lightDirection;
  final vm.Vector3 lightColor;
  final double lightIntensity;
  final vm.Vector3 fogColor;
  final double fogDensity;
  final double fogSunInScatter;
  final double exposure;
  final double environmentIntensity;
  final double bloomThreshold;
  final double bloomIntensity;
  final double nightFactor;
  final double fireworkIntensity;
}

class _DayKeyframe {
  const _DayKeyframe({
    required this.t,
    required this.zenith,
    required this.horizon,
    required this.ground,
    required this.sunDirection,
    required this.sunDiskColor,
    required this.sunSharpness,
    required this.lightColor,
    required this.lightIntensity,
    required this.fogColor,
    required this.fogDensity,
    required this.fogSunInScatter,
    required this.exposure,
    required this.environmentIntensity,
    required this.bloomThreshold,
    required this.bloomIntensity,
  });

  final double t;
  final vm.Vector3 zenith;
  final vm.Vector3 horizon;
  final vm.Vector3 ground;
  final vm.Vector3 sunDirection;
  final vm.Vector3 sunDiskColor;
  final double sunSharpness;
  final vm.Vector3 lightColor;
  final double lightIntensity;
  final vm.Vector3 fogColor;
  final double fogDensity;
  final double fogSunInScatter;
  final double exposure;
  final double environmentIntensity;
  final double bloomThreshold;
  final double bloomIntensity;
}

/// Drives smooth morning -> midday -> sunset -> starry night transitions across
/// `Scene`, `GradientSkySource`, `SkyEnvironment`, and the twinkling star dome.
class DayCycleController {
  DayCycleController() {
    starsRoot.scale = vm.Vector3.zero();
  }

  static const int _starCount = 120;

  static final List<_DayKeyframe> _keyframes = <_DayKeyframe>[
    _DayKeyframe(
      t: 0.00,
      zenith: linRgb(const Color(0xFF2596F0), 1.08),
      horizon: linRgb(const Color(0xFFA8EAFF), 1.10),
      ground: linRgb(const Color(0xFFE6CFAF), 0.78),
      sunDirection: vm.Vector3(0.72, 0.36, -0.58).normalized(),
      sunDiskColor: vm.Vector3(4.2, 3.0, 1.9),
      sunSharpness: 320.0,
      lightColor: linRgb(const Color(0xFFFFF4E0)),
      lightIntensity: 3.35,
      fogColor: linRgb(const Color(0xFFE6F4FB)),
      fogDensity: 0.00058,
      fogSunInScatter: 0.24,
      exposure: 0.98,
      environmentIntensity: 0.62,
      bloomThreshold: 1.65,
      bloomIntensity: 0.04,
    ),
    _DayKeyframe(
      t: 0.25,
      zenith: linRgb(const Color(0xFF1FB6FF), 1.10),
      horizon: linRgb(const Color(0xFF8CE8FF), 1.10),
      ground: linRgb(const Color(0xFFEBD8BC), 0.80),
      sunDirection: vm.Vector3(0.28, 0.72, -0.52).normalized(),
      sunDiskColor: vm.Vector3(3.6, 3.3, 2.8),
      sunSharpness: 420.0,
      lightColor: linRgb(const Color(0xFFFFF9EE)),
      lightIntensity: 3.50,
      fogColor: linRgb(const Color(0xFFE4F4FC)),
      fogDensity: 0.00048,
      fogSunInScatter: 0.20,
      exposure: 1.00,
      environmentIntensity: 0.66,
      bloomThreshold: 1.75,
      bloomIntensity: 0.03,
    ),
    _DayKeyframe(
      t: 0.50,
      zenith: linRgb(const Color(0xFF14A8F5), 1.12),
      horizon: linRgb(const Color(0xFF96EEFF), 1.10),
      ground: linRgb(const Color(0xFFEDDDC4), 0.80),
      sunDirection: vm.Vector3(-0.24, 0.90, -0.36).normalized(),
      sunDiskColor: vm.Vector3(3.4, 3.3, 3.1),
      sunSharpness: 480.0,
      lightColor: linRgb(const Color(0xFFFFFCF2)),
      lightIntensity: 3.60,
      fogColor: linRgb(const Color(0xFFEAF6FC)),
      fogDensity: 0.00042,
      fogSunInScatter: 0.18,
      exposure: 1.02,
      environmentIntensity: 0.68,
      bloomThreshold: 1.80,
      bloomIntensity: 0.025,
    ),
    _DayKeyframe(
      t: 0.75,
      zenith: linRgb(const Color(0xFF2B3A70), 0.92),
      horizon: linRgb(const Color(0xFFF08752), 1.15),
      ground: linRgb(const Color(0xFF2D2432), 0.60),
      sunDirection: vm.Vector3(-0.74, 0.24, -0.62).normalized(),
      sunDiskColor: vm.Vector3(4.8, 2.1, 0.95),
      sunSharpness: 260.0,
      lightColor: linRgb(const Color(0xFFFFB572)),
      lightIntensity: 2.35,
      fogColor: linRgb(const Color(0xFFCFA088)),
      fogDensity: 0.00115,
      fogSunInScatter: 0.45,
      exposure: 0.92,
      environmentIntensity: 0.68,
      bloomThreshold: 1.25,
      bloomIntensity: 0.12,
    ),
    _DayKeyframe(
      t: 0.90,
      zenith: linRgb(const Color(0xFF1C2C62), 0.95),
      horizon: linRgb(const Color(0xFF7D4B7D), 1.0),
      ground: linRgb(const Color(0xFF2A314C), 0.72),
      sunDirection: vm.Vector3(-0.62, 0.16, -0.76).normalized(),
      sunDiskColor: vm.Vector3(1.4, 0.68, 0.48),
      sunSharpness: 180.0,
      lightColor: linRgb(const Color(0xFFB8C9F2)),
      lightIntensity: 1.85,
      fogColor: linRgb(const Color(0xFF3A4674)),
      fogDensity: 0.00110,
      fogSunInScatter: 0.16,
      exposure: 1.04,
      environmentIntensity: 0.68,
      bloomThreshold: 0.98,
      bloomIntensity: 0.24,
    ),
    _DayKeyframe(
      t: 1.00,
      zenith: linRgb(const Color(0xFF182758), 0.92),
      horizon: linRgb(const Color(0xFF3E4B82), 1.0),
      ground: linRgb(const Color(0xFF242D4B), 0.70),
      sunDirection: vm.Vector3(0.35, 0.58, -0.73).normalized(),
      sunDiskColor: vm.Vector3(0.55, 0.65, 0.92),
      sunSharpness: 650.0,
      lightColor: linRgb(const Color(0xFFB4C8F2)),
      lightIntensity: 1.55,
      fogColor: linRgb(const Color(0xFF2F3E6E)),
      fogDensity: 0.00115,
      fogSunInScatter: 0.08,
      exposure: 1.08,
      environmentIntensity: 0.62,
      bloomThreshold: 0.88,
      bloomIntensity: 0.30,
    ),
  ];

  final Node starsRoot = Node(name: 'night_sky_stars');
  UnlitMaterial? _starMaterial;
  InstancedMesh? _starsMesh;
  final List<vm.Vector3> _starPositions = <vm.Vector3>[];
  final List<double> _starBaseScales = <double>[];
  final List<double> _starPhases = <double>[];
  double? _lastBakedProgress;

  /// Allocates the GPU instanced star-dome geometry after
  /// `Scene.initializeStaticResources()` has completed.
  void initStars() {
    if (_starsMesh != null) return;
    starsRoot.add(_buildStarsNode());
  }

  /// Samples interpolated sky, lighting, and fog parameters at [progress] in `[0, 1]`.
  static DayAtmosphereSample sample(double progress) {
    final p = progress.clamp(0.0, 1.0);
    var left = _keyframes.first;
    var right = _keyframes.last;
    for (var i = 0; i < _keyframes.length - 1; i++) {
      final a = _keyframes[i];
      final b = _keyframes[i + 1];
      if (p >= a.t && p <= b.t) {
        left = a;
        right = b;
        break;
      }
    }
    final span = (right.t - left.t).abs();
    final u = span < 1e-6 ? 0.0 : ((p - left.t) / span).clamp(0.0, 1.0);

    final sunDir = _lerpVec3(left.sunDirection, right.sunDirection, u).normalized();
    final rawLight = -sunDir;
    final lightDir = vm.Vector3(
      rawLight.x,
      math.min(rawLight.y, -0.18),
      rawLight.z,
    ).normalized();

    return DayAtmosphereSample(
      progress: p,
      zenith: _lerpVec3(left.zenith, right.zenith, u),
      horizon: _lerpVec3(left.horizon, right.horizon, u),
      ground: _lerpVec3(left.ground, right.ground, u),
      sunDirection: sunDir,
      sunDiskColor: _lerpVec3(left.sunDiskColor, right.sunDiskColor, u),
      sunSharpness: _lerp(left.sunSharpness, right.sunSharpness, u),
      lightDirection: lightDir,
      lightColor: _lerpVec3(left.lightColor, right.lightColor, u),
      lightIntensity: _lerp(left.lightIntensity, right.lightIntensity, u),
      fogColor: _lerpVec3(left.fogColor, right.fogColor, u),
      fogDensity: _lerp(left.fogDensity, right.fogDensity, u),
      fogSunInScatter: _lerp(left.fogSunInScatter, right.fogSunInScatter, u),
      exposure: _lerp(left.exposure, right.exposure, u),
      environmentIntensity: _lerp(left.environmentIntensity, right.environmentIntensity, u),
      bloomThreshold: _lerp(left.bloomThreshold, right.bloomThreshold, u),
      bloomIntensity: _lerp(left.bloomIntensity, right.bloomIntensity, u),
      nightFactor: smoothstep(0.72, 0.96, p),
      fireworkIntensity: smoothstep(0.88, 0.96, p),
    );
  }

  /// Applies the sampled time-of-day atmosphere onto [scene], optional procedural
  /// [skySource]/[skyEnvironment], and the evening star dome. When
  /// [spaceFactor] rises above `0.0` (high-altitude orbital flight), the sky
  /// blends into deep cosmic space, atmospheric fog clears, and stars brighten.
  void applyToScene(
    Scene scene,
    double progress, {
    GradientSkySource? skySource,
    SkyEnvironment? skyEnvironment,
    double time = 0.0,
    double spaceFactor = 0.0,
  }) {
    final s = sample(progress);
    final sp = spaceFactor.clamp(0.0, 1.0);
    final spaceZenith = linRgb(const Color(0xFF0D1438), 0.90);
    final spaceHorizon = linRgb(const Color(0xFF1C205A), 0.92);

    scene.exposure = _lerp(s.exposure, 1.02, sp);
    scene.environmentIntensity = _lerp(s.environmentIntensity, 0.52, sp);

    scene.fog
      ..color = _lerpVec3(s.fogColor, spaceHorizon, sp)
      ..density = s.fogDensity * (1.0 - sp)
      ..sunInScatter = s.fogSunInScatter * (1.0 - sp);

    final dirLight = scene.directionalLight;
    if (dirLight != null) {
      dirLight
        ..direction = s.lightDirection
        ..color = s.lightColor
        ..intensity = s.lightIntensity;
    }

    scene.postProcess.bloom
      ..threshold = s.bloomThreshold
      ..intensity = s.bloomIntensity;

    if (skySource != null) {
      skySource
        ..zenithColor = _lerpVec3(s.zenith, spaceZenith, sp)
        ..horizonColor = _lerpVec3(s.horizon, spaceHorizon, sp)
        ..groundColor = _lerpVec3(s.ground, spaceZenith, sp)
        ..sunDirection = s.sunDirection
        ..sunColor = s.sunDiskColor
        ..sunSharpness = s.sunSharpness;
    }

    if (skyEnvironment != null &&
        (_lastBakedProgress == null || (s.progress - _lastBakedProgress!).abs() >= 0.04)) {
      _lastBakedProgress = s.progress;
      skyEnvironment.invalidate();
    }

    _updateStars(math.max(s.nightFactor, sp), time);
  }

  Node _buildStarsNode() {
    final material = UnlitMaterial()..baseColorFactor = vm.Vector4(0, 0, 0, 1);
    final mesh = InstancedMesh(
      geometry: SphereGeometry(radius: 0.35, segments: 5, rings: 4),
      material: material,
      cullInstances: false,
      sortTransparentInstances: false,
    );

    final rng = math.Random(202608);
    for (var i = 0; i < _starCount; i++) {
      final theta = rng.nextDouble() * math.pi * 2.0;
      final elev = 0.16 + rng.nextDouble() * 0.68; // 9 deg to 48 deg above horizon
      final cosE = math.cos(elev);
      const radius = 175.0;
      final pos = vm.Vector3(
        math.cos(theta) * cosE * radius,
        math.sin(elev) * radius + 12.0,
        math.sin(theta) * cosE * radius,
      );
      final baseScale = 0.45 + rng.nextDouble() * 0.95;
      _starPositions.add(pos);
      _starBaseScales.add(baseScale);
      _starPhases.add(rng.nextDouble() * math.pi * 2.0);
      mesh.addInstance(trs(pos, scale: vm.Vector3.all(baseScale)));
    }
    _starMaterial = material;
    _starsMesh = mesh;

    return Node(name: 'night_sky_stars_mesh')
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(InstancedMeshComponent(mesh));
  }

  void _updateStars(double nightFactor, double time) {
    final material = _starMaterial;
    final mesh = _starsMesh;
    if (material == null || mesh == null) return;
    if (nightFactor <= 0.02) {
      starsRoot.scale = vm.Vector3.zero();
      material.baseColorFactor = vm.Vector4(0, 0, 0, 1);
      return;
    }

    starsRoot.scale = vm.Vector3.all(1.0);
    final gain = nightFactor;
    material.baseColorFactor = vm.Vector4(2.4 * gain, 2.6 * gain, 3.0 * gain, 1.0);

    mesh.updateInstanceTransforms((transforms) {
      for (var i = 0; i < transforms.length; i++) {
        final twinkle = 0.72 + 0.28 * math.sin(time * 2.4 + _starPhases[i]);
        final sc = _starBaseScales[i] * twinkle * nightFactor;
        transforms[i].setFrom(trs(_starPositions[i], scale: vm.Vector3.all(sc)));
      }
    }, recomputeWinding: false);
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  static vm.Vector3 _lerpVec3(vm.Vector3 a, vm.Vector3 b, double t) => vm.Vector3(
    a.x + (b.x - a.x) * t,
    a.y + (b.y - a.y) * t,
    a.z + (b.z - a.z) * t,
  );
}
