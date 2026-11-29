import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'math_helpers.dart';

enum _ShellPattern { dashMascot, chrysanthemum, willow, crownRing }

class _FireworkShell {
  _FireworkShell({
    required this.launchPos,
    required this.burstHeight,
    required this.cycleDuration,
    required this.elapsed,
    required this.paletteSeed,
  });

  final vm.Vector3 launchPos;
  final double burstHeight;
  final double cycleDuration;
  final int paletteSeed;
  double elapsed;
  int launchCount = 0;
}

/// GPU-instanced 3D festival fireworks launching and bursting over Songdo
/// Central Park and POSCO Tower during the evening finale beats.
class FireworksSystem {
  FireworksSystem() {
    for (var i = 0; i < 2; i++) {
      final light = PointLight(
        color: vm.Vector3(1.0, 0.85, 0.5),
        intensity: 0.0,
        range: 68.0,
      );
      final lightNode = Node(
        name: 'firework_flash_$i',
        localTransform: trs(vm.Vector3(0, -25, 0)),
      )..addComponent(PointLightComponent(light));
      _flashLights.add(light);
      _flashNodes.add(lightNode);
      root.add(lightNode);
    }
  }

  /// Allocates the GPU instanced spark geometry and material after
  /// `Scene.initializeStaticResources()` has completed.
  void init() {
    if (_mesh != null) return;
    _sparkMaterial = UnlitMaterial()
      ..baseColorFactor = vm.Vector4(3.2, 3.2, 3.2, 1.0)
      ..vertexColorWeight = 1.0;

    final mesh = InstancedMesh(
      geometry: SphereGeometry(radius: 1.0, segments: 6, rings: 5),
      material: _sparkMaterial!,
      cullInstances: false,
      sortTransparentInstances: false,
    );

    final totalInstances = _shells.length * _slotsPerShell;
    for (var i = 0; i < totalInstances; i++) {
      mesh.addInstance(_parkedTransform, color: _zeroColor);
    }
    _mesh = mesh;

    root.add(
      Node(name: 'firework_sparks')
        ..shadowCastingMode = ShadowCastingMode.off
        ..addComponent(InstancedMeshComponent(mesh)),
    );
  }

  static const int _ascentSlots = 6;
  static const int _burstSparkCount = 64;
  static const int _slotsPerShell = _ascentSlots + _burstSparkCount; // 70
  static const double _ascentDuration = 0.85;
  static const double _burstDuration = 2.15;

  static final List<({vm.Vector3 offset, vm.Vector3 color})> _dashTemplate =
      buildDashSparkTemplate();

  static final vm.Matrix4 _parkedTransform = trs(
    vm.Vector3(0, -25, 0),
    scale: vm.Vector3.zero(),
  );
  static final vm.Vector4 _zeroColor = vm.Vector4(0, 0, 0, 1);

  static final List<(vm.Vector3 primary, vm.Vector3 secondary)> _palettes =
      <(vm.Vector3, vm.Vector3)>[
        (linRgb(const Color(0xFFFFD166), 1.4), linRgb(const Color(0xFFFFF3B0), 1.2)),
        (linRgb(const Color(0xFF38BDF8), 1.4), linRgb(const Color(0xFFE0F2FE), 1.2)),
        (linRgb(const Color(0xFFFB7185), 1.4), linRgb(const Color(0xFFFDE047), 1.2)),
        (linRgb(const Color(0xFF34D399), 1.4), linRgb(const Color(0xFFA7F3D0), 1.2)),
        (linRgb(const Color(0xFFC084FC), 1.4), linRgb(const Color(0xFFF472B6), 1.2)),
      ];

  final Node root = Node(name: 'festival_fireworks');
  UnlitMaterial? _sparkMaterial;
  InstancedMesh? _mesh;
  final List<PointLight> _flashLights = <PointLight>[];
  final List<Node> _flashNodes = <Node>[];

  final List<_FireworkShell> _shells = <_FireworkShell>[
    _FireworkShell(
      launchPos: vm.Vector3(-36.0, 1.5, -48.0),
      burstHeight: 28.0,
      cycleDuration: 3.5,
      elapsed: 0.4,
      paletteSeed: 0,
    ),
    _FireworkShell(
      launchPos: vm.Vector3(-48.0, 1.5, -52.0),
      burstHeight: 32.0,
      cycleDuration: 3.9,
      elapsed: 1.5,
      paletteSeed: 1,
    ),
    _FireworkShell(
      launchPos: vm.Vector3(-28.0, 1.5, -56.0),
      burstHeight: 34.0,
      cycleDuration: 4.2,
      elapsed: 2.3,
      paletteSeed: 2,
    ),
    _FireworkShell(
      launchPos: vm.Vector3(-54.0, 1.5, -42.0),
      burstHeight: 26.0,
      cycleDuration: 3.7,
      elapsed: 0.9,
      paletteSeed: 3,
    ),
    _FireworkShell(
      launchPos: vm.Vector3(34.0, 1.5, -50.0),
      burstHeight: 30.0,
      cycleDuration: 4.0,
      elapsed: 2.9,
      paletteSeed: 4,
    ),
    _FireworkShell(
      launchPos: vm.Vector3(44.0, 1.5, -44.0),
      burstHeight: 27.0,
      cycleDuration: 3.4,
      elapsed: 1.9,
      paletteSeed: 1,
    ),
  ];

  double _lastIntensity = 0.0;
  int _visibleSparkCount = 0;
  bool _parkedClean = true;

  /// World-space launch positions of all firework shells (kept clear of drones).
  List<vm.Vector3> get launchPositions =>
      _shells.map((s) => s.launchPos).toList(growable: false);

  /// Current normalized fireworks intensity (`0..1`).
  double get activeIntensity => _lastIntensity;

  /// Number of active glowing rocket/burst spark instances in the latest frame.
  int get visibleSparkCount => _visibleSparkCount;

  /// Whether this fireworks system includes Dash silhouette bursts.
  bool get hasDashPattern => true;

  /// Advances fireworks simulation by [dt] seconds at normalized [intensity].
  void update(double dt, {required double intensity}) {
    _lastIntensity = intensity.clamp(0.0, 1.0);
    final mesh = _mesh;
    if (_lastIntensity <= 0.005) {
      _visibleSparkCount = 0;
      for (final l in _flashLights) {
        l.intensity = 0.0;
      }
      if (!_parkedClean) {
        _parkedClean = true;
        mesh?.updateInstanceTransforms((transforms) {
          for (var i = 0; i < transforms.length; i++) {
            transforms[i].setFrom(_parkedTransform);
            mesh.setInstanceColor(i, _zeroColor);
          }
        }, recomputeWinding: false);
      }
      return;
    }

    _parkedClean = false;
    var activeCount = 0;
    final flashCandidates = <(double strength, vm.Vector3 pos, vm.Vector3 color)>[];

    void stepSimulation(List<vm.Matrix4>? transforms) {
      for (var s = 0; s < _shells.length; s++) {
        final shell = _shells[s];
        shell.elapsed += dt;
        while (shell.elapsed >= shell.cycleDuration) {
          shell.elapsed -= shell.cycleDuration;
          shell.launchCount++;
        }

        final baseIdx = s * _slotsPerShell;
        final pattern = _patternFor(s, shell.launchCount);
        final palette = _palettes[(shell.paletteSeed + shell.launchCount) % _palettes.length];
        final heightShift = ((shell.launchCount % 3) - 1) * 2.2;
        final burstPos = vm.Vector3(
          shell.launchPos.x,
          shell.burstHeight + heightShift,
          shell.launchPos.z,
        );
        final t = shell.elapsed;

        if (t < _ascentDuration) {
          // Ascending rocket head + 5 trailing spark beads.
          final a = (t / _ascentDuration).clamp(0.0, 1.0);
          final rise = 1.0 - (1.0 - a) * (1.0 - a);
          const trailSpan = 0.035;
          for (var k = 0; k < _ascentSlots; k++) {
            final idx = baseIdx + k;
            final delayedA = (a - k * trailSpan).clamp(0.0, 1.0);
            final delayedRise = 1.0 - (1.0 - delayedA) * (1.0 - delayedA);
            final y = shell.launchPos.y + (burstPos.y - shell.launchPos.y) * delayedRise;
            final x = burstPos.x + math.sin(delayedA * math.pi * 2.0 + s) * 0.35;
            final z = burstPos.z + math.cos(delayedA * math.pi * 2.0 + s) * 0.35;
            final radius = (k == 0 ? 0.24 : 0.16 * (1.0 - k / _ascentSlots)) * _lastIntensity;
            final heat = (1.0 - k * 0.15) * _lastIntensity * (0.4 + 0.6 * rise);
            if (transforms != null && mesh != null) {
              transforms[idx].setFrom(
                trs(vm.Vector3(x, y, z), scale: vm.Vector3.all(radius)),
              );
              mesh.setInstanceColor(
                idx,
                vm.Vector4(heat * 1.4, heat * 1.05, heat * 0.55, 1.0),
              );
            }
            activeCount++;
          }
          if (transforms != null && mesh != null) {
            for (var k = _ascentSlots; k < _slotsPerShell; k++) {
              final idx = baseIdx + k;
              transforms[idx].setFrom(_parkedTransform);
              mesh.setInstanceColor(idx, _zeroColor);
            }
          }
        } else if (t < _ascentDuration + _burstDuration) {
          // Burst expansion.
          if (transforms != null && mesh != null) {
            for (var k = 0; k < _ascentSlots; k++) {
              final idx = baseIdx + k;
              transforms[idx].setFrom(_parkedTransform);
              mesh.setInstanceColor(idx, _zeroColor);
            }
          }

          final bt = t - _ascentDuration;
          final u = (bt / _burstDuration).clamp(0.0, 1.0);
          final isDash = pattern == _ShellPattern.dashMascot;
          final drag = pattern == _ShellPattern.willow ? 0.95 : 1.35;
          final gravity = isDash
              ? 1.4
              : pattern == _ShellPattern.willow
              ? 5.6
              : 4.2;
          final spreadDist = (1.0 - math.exp(-drag * bt)) / drag;
          final dashScale = 8.2 * (1.0 - math.exp(-2.2 * bt));
          final fade = (1.0 - smoothstep(isDash ? 0.55 : 0.45, 1.0, u)) * _lastIntensity;

          if (bt < 0.55) {
            final flashStrength = (1.0 - bt / 0.55) * 42.0 * _lastIntensity;
            flashCandidates.add(
              (
                flashStrength,
                burstPos,
                isDash ? linRgb(const Color(0xFF38BDF8), 1.4) : palette.$1,
              ),
            );
          }

          for (var i = 0; i < _burstSparkCount; i++) {
            final idx = baseIdx + _ascentSlots + i;
            if (transforms != null && mesh != null) {
              late final vm.Vector3 pos;
              late final vm.Vector3 col;
              if (isDash) {
                final sample = _dashTemplate[i];
                pos = vm.Vector3(
                  burstPos.x + sample.offset.x * dashScale,
                  burstPos.y + sample.offset.y * dashScale - 0.5 * gravity * bt * bt,
                  burstPos.z + sample.offset.z * dashScale,
                );
                col = sample.color;
              } else {
                final dir = _burstDirection(i, _burstSparkCount, pattern, s + shell.launchCount);
                final speed = _burstSpeed(i, pattern);
                pos = vm.Vector3(
                  burstPos.x + dir.x * speed * spreadDist,
                  burstPos.y + dir.y * speed * spreadDist - 0.5 * gravity * bt * bt,
                  burstPos.z + dir.z * speed * spreadDist,
                );
                col = (i % 3 == 0 || pattern == _ShellPattern.crownRing && i >= 36)
                    ? palette.$2
                    : palette.$1;
              }
              final twinkle = 0.72 + 0.28 * math.sin(bt * 24.0 + i * 1.9);
              final size = (isDash ? (0.19 + 0.12 * (1.0 - u)) : (0.14 + 0.14 * (1.0 - u))) *
                  twinkle *
                  _lastIntensity;
              transforms[idx].setFrom(trs(pos, scale: vm.Vector3.all(size)));

              final emberFade = fade * (0.68 + 0.32 * twinkle);
              mesh.setInstanceColor(
                idx,
                vm.Vector4(col.x * emberFade, col.y * emberFade, col.z * emberFade, 1.0),
              );
            }
            activeCount++;
          }
        } else if (transforms != null && mesh != null) {
          // Rest interval before next launch.
          for (var k = 0; k < _slotsPerShell; k++) {
            final idx = baseIdx + k;
            transforms[idx].setFrom(_parkedTransform);
            mesh.setInstanceColor(idx, _zeroColor);
          }
        }
      }
    }

    if (mesh != null) {
      mesh.updateInstanceTransforms(stepSimulation, recomputeWinding: false);
    } else {
      stepSimulation(null);
    }

    _visibleSparkCount = activeCount;
    flashCandidates.sort((a, b) => b.$1.compareTo(a.$1));
    for (var i = 0; i < _flashLights.length; i++) {
      if (i < flashCandidates.length) {
        final (strength, pos, col) = flashCandidates[i];
        _flashNodes[i].localTransform = trs(pos);
        _flashLights[i]
          ..color = col
          ..intensity = strength;
      } else {
        _flashLights[i].intensity = 0.0;
      }
    }
  }

  static _ShellPattern _patternFor(int shellIdx, int launchCount) {
    return switch (shellIdx) {
      0 => launchCount.isEven ? _ShellPattern.dashMascot : _ShellPattern.chrysanthemum,
      1 => launchCount.isOdd ? _ShellPattern.dashMascot : _ShellPattern.crownRing,
      2 => const [
        _ShellPattern.dashMascot,
        _ShellPattern.chrysanthemum,
        _ShellPattern.willow,
      ][launchCount % 3],
      5 => launchCount.isEven ? _ShellPattern.dashMascot : _ShellPattern.crownRing,
      _ => _ShellPattern.values[(shellIdx + launchCount) % _ShellPattern.values.length],
    };
  }

  /// Generates 64 spark offsets & linear HDR colors forming the unmistakable
  /// Flutter Dash silhouette in the XY plane facing `+Z`.
  static List<({vm.Vector3 offset, vm.Vector3 color})> buildDashSparkTemplate() {
    final sparks = <({vm.Vector3 offset, vm.Vector3 color})>[];
    final bodyBlue = linRgb(const Color(0xFF38BDF8), 1.45);
    final wingCyan = linRgb(const Color(0xFF67E8F9), 1.45);
    final tuftCyan = linRgb(const Color(0xFF7DD3FC), 1.50);
    final bellySky = linRgb(const Color(0xFFE0F2FE), 1.25);
    final eyeWhite = linRgb(const Color(0xFFFFFFFF), 1.65);
    final beakGold = linRgb(const Color(0xFFFBBF24), 1.60);
    final footAmber = linRgb(const Color(0xFFF59E0B), 1.50);

    // 25 rounded body & head contour sparks.
    for (var i = 0; i < 25; i++) {
      final a = (i / 25.0) * math.pi * 2.0;
      final rx = math.sin(a) < 0 ? 0.68 : 0.60;
      final x = math.cos(a) * rx;
      final y = math.sin(a) * 0.72;
      final z = math.sin(a * 2.0) * 0.08;
      sparks.add((offset: vm.Vector3(x, y, z), color: bodyBlue));
    }

    // 16 wing sparks (8 left + 8 right outstretched wings).
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 8; i++) {
        final u = i / 7.0;
        final x = side * (0.68 + u * 0.56);
        final y = 0.05 + math.sin(u * math.pi) * 0.22 - u * 0.08;
        final z = -0.05 * u;
        sparks.add((offset: vm.Vector3(x, y, z), color: wingCyan));
      }
    }

    // 4 top head crest feather sparks.
    for (var i = 0; i < 4; i++) {
      final fan = (i - 1.5) * 0.11;
      sparks.add((
        offset: vm.Vector3(fan, 0.76 + (i.isEven ? 0.10 : 0.04), 0.02),
        color: tuftCyan,
      ));
    }

    // 4 belly highlight sparks.
    for (var i = 0; i < 4; i++) {
      final u = i / 3.0;
      sparks.add((
        offset: vm.Vector3(-0.28 + u * 0.56, -0.34 - math.sin(u * math.pi) * 0.08, 0.08),
        color: bellySky,
      ));
    }

    // 8 white eye ring sparks (4 left + 4 right).
    for (final sx in [-1.0, 1.0]) {
      final cx = sx * 0.24;
      const cy = 0.24;
      for (var k = 0; k < 4; k++) {
        final a = k * (math.pi * 0.5);
        sparks.add((
          offset: vm.Vector3(cx + math.cos(a) * 0.11, cy + math.sin(a) * 0.11, 0.10),
          color: eyeWhite,
        ));
      }
    }

    // 3 golden beak sparks.
    sparks.add((offset: vm.Vector3(-0.07, 0.11, 0.14), color: beakGold));
    sparks.add((offset: vm.Vector3(0.07, 0.11, 0.14), color: beakGold));
    sparks.add((offset: vm.Vector3(0.0, 0.02, 0.16), color: beakGold));

    // 4 warm amber feet sparks (2 per foot).
    for (final sx in [-1.0, 1.0]) {
      sparks.add((offset: vm.Vector3(sx * 0.22 - 0.04, -0.78, 0.04), color: footAmber));
      sparks.add((offset: vm.Vector3(sx * 0.22 + 0.04, -0.78, 0.04), color: footAmber));
    }

    assert(sparks.length == _burstSparkCount);
    return sparks;
  }

  static vm.Vector3 _burstDirection(int i, int n, _ShellPattern pattern, int seed) {
    if (pattern == _ShellPattern.crownRing) {
      if (i < 36) {
        final angle = (i / 36.0) * math.pi * 2.0;
        final tilt = (seed % 2 == 0 ? 0.28 : -0.24);
        final flat = vm.Vector3(math.cos(angle), 0.12, math.sin(angle)).normalized();
        return vm.Quaternion.euler(0, tilt, tilt * 0.7).rotated(flat);
      }
      // Inner core Fibonacci sphere.
      return _fibonacciSphere(i - 36, n - 36, seed * 1.1);
    }
    return _fibonacciSphere(i, n, seed * 0.7);
  }

  static vm.Vector3 _fibonacciSphere(int i, int n, double twist) {
    final k = i + 0.5;
    final phi = math.acos(1.0 - 2.0 * k / n);
    final theta = math.pi * (1.0 + math.sqrt(5.0)) * k + twist;
    return vm.Vector3(
      math.sin(phi) * math.cos(theta),
      math.cos(phi),
      math.sin(phi) * math.sin(theta),
    );
  }

  static double _burstSpeed(int i, _ShellPattern pattern) {
    final jitter = 0.88 + (i % 5) * 0.055;
    return switch (pattern) {
      _ShellPattern.dashMascot => 8.2 * jitter,
      _ShellPattern.chrysanthemum => 10.5 * jitter,
      _ShellPattern.willow => 8.2 * jitter,
      _ShellPattern.crownRing => (i < 36 ? 11.4 : 5.8) * jitter,
    };
  }
}
