import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'math_helpers.dart';

/// GPU-instanced winter rooftop boiler exhaust steam plumes billowing gently
/// from building chimneys and HVAC vents across Songdo International City.
class BoilerSteamSystem {
  final Node root = Node(name: 'winter_boiler_steam');

  static const int corePuffsPerSource = 5;
  static const int wispPuffsPerSource = 4;

  static final vm.Matrix4 _parkedTransform = vm.Matrix4.translationValues(
    0.0,
    -50.0,
    0.0,
  )..scaleByVector3(vm.Vector3.all(0.001));

  final List<vm.Vector3> _sources = <vm.Vector3>[];
  InstancedMesh? _coreMesh;
  InstancedMesh? _wispMesh;
  UnlitMaterial? _coreMat;
  UnlitMaterial? _wispMat;
  double _time = 6.0;

  static double _hash01(int a, int b) {
    final x = math.sin((a + 1) * 19.317 + (b + 1) * 73.151) * 43758.5453;
    return x - x.floorToDouble();
  }

  /// Deterministically samples the world position and radius scale of a rising
  /// boiler steam puff at [time] for a given [source] chimney tip.
  static ({vm.Vector3 pos, double scale}) samplePuff(
    vm.Vector3 source,
    int sourceIdx,
    int puffIdx,
    int puffCount,
    double time, {
    bool outerWisp = false,
  }) {
    final speed =
        (outerWisp ? 0.14 : 0.18) + _hash01(sourceIdx, 3) * 0.06;
    final phase =
        (puffIdx / puffCount) + _hash01(sourceIdx, puffIdx + 11) * 0.12;
    final rawLife = time * speed + phase;
    final life = rawLife - rawLife.floorToDouble();

    final maxRise = outerWisp ? 7.8 : 6.2;
    final windFactor = math.pow(life, 1.35).toDouble();
    final curlPhase = life * math.pi * 2.5 + sourceIdx * 0.9 + puffIdx * 1.1;
    final curlX = math.sin(curlPhase) * (0.18 + life * 0.48);
    final curlZ = math.cos(curlPhase * 0.85) * (0.16 + life * 0.42);

    final pos = vm.Vector3(
      source.x + windFactor * (outerWisp ? 3.8 : 3.2) + curlX,
      source.y + life * maxRise,
      source.z - windFactor * (outerWisp ? 2.0 : 1.7) + curlZ,
    );

    final double scale;
    if (life < 0.12) {
      final t = life / 0.12;
      scale = (outerWisp ? 0.45 : 0.30) * (0.35 + 0.65 * t);
    } else if (life > 0.82) {
      final t = (1.0 - (life - 0.82) / 0.18).clamp(0.0, 1.0);
      final peak = outerWisp ? 1.85 : 1.35;
      scale = math.max(0.001, peak * t);
    } else {
      final t = (life - 0.12) / 0.70;
      final minS = outerWisp ? 0.45 : 0.30;
      final maxS = outerWisp ? 1.85 : 1.35;
      scale = minS + (maxS - minS) * t;
    }

    return (pos: pos, scale: scale);
  }

  /// Allocates the two GPU-instanced steam layers for all rooftop [sources].
  void init(List<vm.Vector3> sources) {
    if (_coreMesh != null || sources.isEmpty) return;
    _sources
      ..clear()
      ..addAll(sources.map((s) => s.clone()));

    _coreMat = UnlitMaterial()
      ..alphaMode = AlphaMode.blend
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.94, 0.96, 1.0, 0.42);

    _wispMat = UnlitMaterial()
      ..alphaMode = AlphaMode.blend
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(0.94, 0.96, 1.0, 0.22);

    final core = InstancedMesh(
      geometry: SphereGeometry(radius: 1.0, segments: 8, rings: 6),
      material: _coreMat!,
      cullInstances: false,
      sortTransparentInstances: false,
    );
    final wisp = InstancedMesh(
      geometry: SphereGeometry(radius: 1.0, segments: 8, rings: 6),
      material: _wispMat!,
      cullInstances: false,
      sortTransparentInstances: false,
    );

    final coreCount = _sources.length * corePuffsPerSource;
    final wispCount = _sources.length * wispPuffsPerSource;
    for (var i = 0; i < coreCount; i++) {
      core.addInstance(_parkedTransform);
    }
    for (var i = 0; i < wispCount; i++) {
      wisp.addInstance(_parkedTransform);
    }

    _coreMesh = core;
    _wispMesh = wisp;

    root.add(
      Node(name: 'boiler_steam_core')
        ..shadowCastingMode = ShadowCastingMode.off
        ..addComponent(InstancedMeshComponent(core)),
    );
    root.add(
      Node(name: 'boiler_steam_wisp')
        ..shadowCastingMode = ShadowCastingMode.off
        ..addComponent(InstancedMeshComponent(wisp)),
    );
  }

  /// Advances rising boiler steam plumes and adjusts vapor brightness for
  /// daylight vs dusk/night scenes.
  void update(
    double dt, {
    required double spaceFactor,
    double nightFactor = 0.0,
  }) {
    _time += dt;
    final visible = spaceFactor < 0.35;
    root.visible = visible;
    final core = _coreMesh;
    final wisp = _wispMesh;
    if (!visible || core == null || wisp == null || _sources.isEmpty) return;

    final r = 0.94 + (0.54 - 0.94) * nightFactor;
    final g = 0.96 + (0.60 - 0.96) * nightFactor;
    final b = 1.00 + (0.72 - 1.00) * nightFactor;
    _coreMat?.baseColorFactor = vm.Vector4(r, g, b, 0.42);
    _wispMat?.baseColorFactor = vm.Vector4(r, g, b, 0.22);

    core.updateInstanceTransforms((transforms) {
      var idx = 0;
      for (var s = 0; s < _sources.length; s++) {
        final src = _sources[s];
        for (var p = 0; p < corePuffsPerSource; p++) {
          final sample = samplePuff(
            src,
            s,
            p,
            corePuffsPerSource,
            _time,
            outerWisp: false,
          );
          transforms[idx++].setFrom(
            trs(sample.pos, scale: vm.Vector3.all(sample.scale)),
          );
        }
      }
    }, recomputeWinding: false);

    wisp.updateInstanceTransforms((transforms) {
      var idx = 0;
      for (var s = 0; s < _sources.length; s++) {
        final src = _sources[s];
        for (var p = 0; p < wispPuffsPerSource; p++) {
          final sample = samplePuff(
            src,
            s,
            p,
            wispPuffsPerSource,
            _time,
            outerWisp: true,
          );
          transforms[idx++].setFrom(
            trs(sample.pos, scale: vm.Vector3.all(sample.scale)),
          );
        }
      }
    }, recomputeWinding: false);
  }
}
