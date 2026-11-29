import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'math_helpers.dart';

/// Named sky formations performed sequentially by [DroneShowSystem].
enum DroneFormation { adk, dash, gdg }

/// GPU-instanced 144-drone 3D LED festival show hovering over Songdo Central
/// Park during the evening and closing finale (`ADK` -> `Dash` -> `GDG`).
class DroneShowSystem {
  DroneShowSystem();

  static const int droneCount = 144;
  static const double _holdSeconds = 4.2;
  static const double _morphSeconds = 1.8;
  static const double _phaseSeconds = _holdSeconds + _morphSeconds;

  /// World-space center hovering high in open sky above Songdo Central Park,
  /// clear of downtown skyscrapers and separate from coastal fireworks.
  static final vm.Vector3 showCenter = vm.Vector3(-4.0, 26.5, -34.0);

  /// Converts a local formation [offset] into Songdo world coordinates.
  ///
  /// When the camera faces North (`-Z`), screen-left is `+X` and screen-right
  /// is `-X`, so local `offset.x` (authored left-to-right) is negated here to
  /// prevent horizontal mirroring of `ADK` and `GDG` formations.
  static vm.Vector3 worldPositionForOffset(
    vm.Vector3 offset, {
    double riseOffset = 0.0,
  }) => vm.Vector3(
    showCenter.x - offset.x * 0.85,
    showCenter.y + offset.y * 0.85 - riseOffset,
    showCenter.z + offset.z * 0.85,
  );

  static final vm.Matrix4 _parkedTransform = trs(
    vm.Vector3(0, -30, 0),
    scale: vm.Vector3.zero(),
  );
  static final vm.Vector4 _zeroColor = vm.Vector4(0, 0, 0, 1);

  static final List<List<({vm.Vector3 offset, vm.Vector3 color})>> _formations =
      <List<({vm.Vector3 offset, vm.Vector3 color})>>[
        buildFormation(DroneFormation.adk),
        buildFormation(DroneFormation.dash),
        buildFormation(DroneFormation.gdg),
      ];

  final Node root = Node(name: 'festival_drone_show');
  UnlitMaterial? _droneMaterial;
  InstancedMesh? _mesh;

  double _elapsed = 0.0;
  double _lastIntensity = 0.0;
  int _activeDroneCount = 0;
  DroneFormation _currentFormation = DroneFormation.adk;
  bool _parkedClean = true;

  /// Current normalized drone show visibility (`0..1`).
  double get activeIntensity => _lastIntensity;

  /// Number of illuminated drones rendered in the latest update tick.
  int get activeDroneCount => _activeDroneCount;

  /// Currently dominant formation in the choreography cycle.
  DroneFormation get currentFormation => _currentFormation;

  /// Allocates the GPU instanced LED drone geometry after
  /// `Scene.initializeStaticResources()` has completed.
  void init() {
    if (_mesh != null) return;
    _droneMaterial = UnlitMaterial()
      ..baseColorFactor = vm.Vector4(2.8, 2.8, 2.8, 1.0)
      ..vertexColorWeight = 1.0;

    final mesh = InstancedMesh(
      geometry: SphereGeometry(radius: 0.22, segments: 6, rings: 5),
      material: _droneMaterial!,
      cullInstances: false,
      sortTransparentInstances: false,
    );
    for (var i = 0; i < droneCount; i++) {
      mesh.addInstance(_parkedTransform, color: _zeroColor);
    }
    _mesh = mesh;

    root.add(
      Node(name: 'drone_swarm_lights')
        ..shadowCastingMode = ShadowCastingMode.off
        ..addComponent(InstancedMeshComponent(mesh)),
    );
  }

  /// Advances the 144-drone LED choreography by [dt] seconds at normalized [intensity].
  void update(double dt, {required double intensity}) {
    _lastIntensity = intensity.clamp(0.0, 1.0);
    final mesh = _mesh;

    if (_lastIntensity <= 0.005) {
      _activeDroneCount = 0;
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
    _elapsed += dt;

    final totalCycle = _phaseSeconds * _formations.length;
    final cyclePos = _elapsed % totalCycle;
    final fromIdx = (cyclePos ~/ _phaseSeconds) % _formations.length;
    final toIdx = (fromIdx + 1) % _formations.length;
    final localT = cyclePos - fromIdx * _phaseSeconds;
    final morph = localT <= _holdSeconds
        ? 0.0
        : smoothstep(_holdSeconds, _phaseSeconds, localT);

    _currentFormation = DroneFormation.values[morph < 0.5 ? fromIdx : toIdx];
    final fromPts = _formations[fromIdx];
    final toPts = _formations[toIdx];
    final riseOffset = (1.0 - _lastIntensity) * 7.5;

    void stepDrones(List<vm.Matrix4>? transforms) {
      for (var i = 0; i < droneCount; i++) {
        final a = fromPts[i];
        final b = toPts[i];
        var ox = _lerp(a.offset.x, b.offset.x, morph);
        var oy = _lerp(a.offset.y, b.offset.y, morph);
        var oz = _lerp(a.offset.z, b.offset.z, morph);

        // Organic 3D swirl during formation morphs.
        if (morph > 0.001 && morph < 0.999) {
          final swirl = math.sin(morph * math.pi);
          oz += math.cos(i * 0.72 + _elapsed * 1.4) * 2.2 * swirl;
          oy += math.sin(i * 0.53) * 0.9 * swirl;
        }

        // Gentle wing flap when Dash formation is active.
        final dashWeight = fromIdx == DroneFormation.dash.index
            ? (1.0 - morph)
            : toIdx == DroneFormation.dash.index
            ? morph
            : 0.0;
        if (dashWeight > 0.05 && ox.abs() > 4.6) {
          oy += math.sin(_elapsed * 4.2) * (ox.abs() - 4.4) * 0.24 * dashWeight;
        }

        // Gentle orbital shimmer for GDG outer ring drones (indices 104..143).
        final gdgWeight = fromIdx == DroneFormation.gdg.index
            ? (1.0 - morph)
            : toIdx == DroneFormation.gdg.index
            ? morph
            : 0.0;
        final isRingDrone = gdgWeight > 0.05 && i >= 104;
        if (isRingDrone) {
          final idxInRing = i - 104;
          final angle = (idxInRing / 40.0) * math.pi * 2.0 + _elapsed * 0.45 * gdgWeight;
          final ringX = math.cos(angle) * 11.2;
          final ringY = math.sin(angle) * 5.2;
          ox = _lerp(ox, ringX, gdgWeight);
          oy = _lerp(oy, ringY, gdgWeight);
        }

        if (transforms != null && mesh != null) {
          final hoverY = isRingDrone
              ? math.sin(_elapsed * 2.1 + i * 0.35) * 0.14
              : math.sin(_elapsed * 1.9 + i * 0.28) * 0.12;
          final pos = worldPositionForOffset(
            vm.Vector3(ox, oy, oz),
            riseOffset: riseOffset,
          )..y += hoverY;
          final pulse = isRingDrone
              ? 0.85 + 0.25 * math.sin(_elapsed * 4.0 + i * 0.9)
              : 0.88 + 0.16 * math.sin(_elapsed * 3.5 + i * 0.7);
          transforms[i].setFrom(
            trs(pos, scale: vm.Vector3.all(pulse * _lastIntensity)),
          );
          _applyBlendedColor(mesh, i, a.color, b.color, morph, pulse);
        }
      }
    }

    if (mesh != null) {
      mesh.updateInstanceTransforms(stepDrones, recomputeWinding: false);
    } else {
      stepDrones(null);
    }
    _activeDroneCount = droneCount;
  }

  void _applyBlendedColor(
    InstancedMesh mesh,
    int idx,
    vm.Vector3 ca,
    vm.Vector3 cb,
    double morph,
    double pulse,
  ) {
    final gain = _lastIntensity * (0.85 + 0.25 * pulse);
    mesh.setInstanceColor(
      idx,
      vm.Vector4(
        _lerp(ca.x, cb.x, morph) * gain,
        _lerp(ca.y, cb.y, morph) * gain,
        _lerp(ca.z, cb.z, morph) * gain,
        1.0,
      ),
    );
  }

  /// Generates the deterministic 144-drone `(offset, color)` template for
  /// [formation]. Useful for both rendering and geometry unit tests.
  static List<({vm.Vector3 offset, vm.Vector3 color})> buildFormation(
    DroneFormation formation,
  ) {
    final pts = switch (formation) {
      DroneFormation.adk => _buildAdkFormation(),
      DroneFormation.dash => _buildDashFormation(),
      DroneFormation.gdg => _buildGdgFormation(),
    };
    assert(
      pts.length == droneCount,
      'DroneFormation.$formation produced ${pts.length} drones (expected $droneCount)',
    );
    return pts;
  }

  static List<({vm.Vector3 offset, vm.Vector3 color})> _buildAdkFormation() {
    final out = <({vm.Vector3 offset, vm.Vector3 color})>[];
    final cyan = linRgb(const Color(0xFF38BDF8), 1.45);
    final skyWhite = linRgb(const Color(0xFFE0F2FE), 1.35);
    final mint = linRgb(const Color(0xFF34D399), 1.45);
    final gold = linRgb(const Color(0xFFFDE047), 1.45);

    // 50 glyph pixels x 2 drones each = 100 drones spelling "ADK".
    const letterGlyphs = <List<String>>[
      ['.###.', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'], // A (18)
      ['####.', '#...#', '#...#', '#...#', '#...#', '#...#', '####.'], // D (18)
      ['#...#', '#..#.', '#.#..', '##...', '#.#..', '#..#.', '#...#'], // K (14)
    ];
    final letterColors = <vm.Vector3>[cyan, skyWhite, mint];
    const letterOffsetsX = <double>[-6.8, 0.0, 6.8];

    for (var l = 0; l < letterGlyphs.length; l++) {
      final rows = letterGlyphs[l];
      final col = letterColors[l];
      final baseX = letterOffsetsX[l];
      for (var r = 0; r < 7; r++) {
        for (var c = 0; c < 5; c++) {
          if (rows[r][c] != '#') continue;
          final x = baseX + (c - 2.0) * 0.96;
          final y = (3.0 - r) * 0.96 + 0.4;
          out.add((offset: vm.Vector3(x - 0.14, y, 0.0), color: col));
          out.add((offset: vm.Vector3(x + 0.14, y, 0.25), color: col));
        }
      }
    }

    // 20 drones in an upper celebratory arc above "ADK".
    for (var i = 0; i < 20; i++) {
      final u = i / 19.0;
      final angle = math.pi * (0.14 + 0.72 * u);
      out.add((
        offset: vm.Vector3(
          -math.cos(angle) * 10.6,
          4.2 + math.sin(angle) * 1.9,
          -0.4,
        ),
        color: i.isEven ? gold : cyan,
      ));
    }

    // 24 drones forming a sleek base light bar beneath "ADK".
    for (var i = 0; i < 24; i++) {
      final u = i / 23.0;
      out.add((
        offset: vm.Vector3(-9.4 + u * 18.8, -3.9, 0.1),
        color: i.isEven ? cyan : skyWhite,
      ));
    }
    return out;
  }

  static List<({vm.Vector3 offset, vm.Vector3 color})> _buildDashFormation() {
    final out = <({vm.Vector3 offset, vm.Vector3 color})>[];
    final skyBlue = linRgb(const Color(0xFF38BDF8), 1.45);
    final cyan = linRgb(const Color(0xFF67E8F9), 1.45);
    final lightBelly = linRgb(const Color(0xFFE0F2FE), 1.30);
    final white = linRgb(const Color(0xFFFFFFFF), 1.65);
    final gold = linRgb(const Color(0xFFFBBF24), 1.60);
    final amber = linRgb(const Color(0xFFF59E0B), 1.50);

    // 46 outer rounded Dash body & head perimeter drones.
    for (var i = 0; i < 46; i++) {
      final a = (i / 46.0) * math.pi * 2.0;
      final rx = math.sin(a) < 0 ? 4.35 : 3.95; // Chubbier lower body, rounder head
      final x = math.cos(a) * rx;
      final y = math.sin(a) * 4.55 - 0.15;
      final z = math.sin(a * 2.0) * 0.35;
      out.add((offset: vm.Vector3(x, y, z), color: skyBlue));
    }

    // 18 inner chest/belly glow drones.
    for (var i = 0; i < 18; i++) {
      final a = (i / 18.0) * math.pi * 2.0;
      final x = math.cos(a) * 2.45;
      final y = math.sin(a) * 1.95 - 1.55;
      out.add((offset: vm.Vector3(x, y, 0.45), color: lightBelly));
    }

    // 8 top head crest feather tuft drones.
    for (var i = 0; i < 8; i++) {
      final fan = (i - 3.5) * 0.32;
      final h = 4.65 + (i % 3) * 0.42;
      out.add((offset: vm.Vector3(fan, h, 0.1), color: cyan));
    }

    // 24 wing drones (12 left + 12 right outstretched flapping wings).
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 12; i++) {
        final u = i / 11.0;
        final x = side * (4.35 + u * 3.7);
        final arcY = 0.25 + math.sin(u * math.pi) * 1.15 - u * 0.45 + (i.isOdd ? -0.35 : 0.35);
        out.add((offset: vm.Vector3(x, arcY, -0.2), color: cyan));
      }
    }

    // 20 white eye ring drones (10 per eye) + 6 inner iris core drones.
    for (final sx in [-1.0, 1.0]) {
      final cx = sx * 1.38;
      final cy = 1.48;
      for (var i = 0; i < 10; i++) {
        final a = (i / 10.0) * math.pi * 2.0;
        out.add((
          offset: vm.Vector3(cx + math.cos(a) * 0.78, cy + math.sin(a) * 0.78, 0.65),
          color: white,
        ));
      }
      for (var k = 0; k < 3; k++) {
        final a = (k / 3.0) * math.pi * 2.0;
        out.add((
          offset: vm.Vector3(cx + math.cos(a) * 0.25, cy + math.sin(a) * 0.25, 0.75),
          color: skyBlue,
        ));
      }
    }

    // 10 golden beak drones.
    const beakOffsets = <(double, double)>[
      (0.0, 1.10),
      (-0.34, 0.86),
      (0.34, 0.86),
      (-0.56, 0.60),
      (0.0, 0.62),
      (0.56, 0.60),
      (-0.28, 0.36),
      (0.28, 0.36),
      (0.0, 0.14),
      (0.0, 0.86),
    ];
    for (final (bx, by) in beakOffsets) {
      out.add((offset: vm.Vector3(bx, by, 0.85), color: gold));
    }

    // 12 warm amber foot drones (6 per foot).
    for (final sx in [-1.0, 1.0]) {
      for (var i = 0; i < 6; i++) {
        final fx = sx * 1.42 + (i - 2.5) * 0.28;
        final fy = -4.95 - (i % 2) * 0.25;
        out.add((offset: vm.Vector3(fx, fy, 0.2), color: amber));
      }
    }
    return out;
  }

  static List<({vm.Vector3 offset, vm.Vector3 color})> _buildGdgFormation() {
    final out = <({vm.Vector3 offset, vm.Vector3 color})>[];
    final blue = linRgb(const Color(0xFF4285F4), 1.45);
    final coral = linRgb(const Color(0xFFFB7185), 1.45);
    final yellow = linRgb(const Color(0xFFFBBF24), 1.45);
    final green = linRgb(const Color(0xFF34D399), 1.45);

    // 52 glyph pixels x 2 drones each = 104 drones spelling "GDG".
    const glyphs = <List<String>>[
      ['.####', '#....', '#....', '#.###', '#...#', '#...#', '.###.'], // G (17)
      ['####.', '#...#', '#...#', '#...#', '#...#', '#...#', '####.'], // D (18)
      ['.####', '#....', '#....', '#.###', '#...#', '#...#', '.###.'], // G (17)
    ];
    final glyphColors = <(vm.Vector3, vm.Vector3)>[
      (blue, blue),
      (coral, yellow),
      (green, green),
    ];
    const xPos = <double>[-6.8, 0.0, 6.8];

    for (var l = 0; l < glyphs.length; l++) {
      final rows = glyphs[l];
      final (c1, c2) = glyphColors[l];
      final baseX = xPos[l];
      for (var r = 0; r < 7; r++) {
        for (var c = 0; c < 5; c++) {
          if (rows[r][c] != '#') continue;
          final x = baseX + (c - 2.0) * 0.94;
          final y = (3.0 - r) * 0.94 + 0.1;
          out.add((offset: vm.Vector3(x - 0.14, y, 0.0), color: c1));
          out.add((offset: vm.Vector3(x + 0.14, y, 0.22), color: c2));
        }
      }
    }

    // 40 outer festival halo ring drones circling "GDG".
    final ringPalette = <vm.Vector3>[blue, coral, yellow, green];
    for (var i = 0; i < 40; i++) {
      final a = (i / 40.0) * math.pi * 2.0;
      out.add((
        offset: vm.Vector3(math.cos(a) * 11.2, math.sin(a) * 5.2, -0.35),
        color: ringPalette[i % ringPalette.length],
      ));
    }
    return out;
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}
