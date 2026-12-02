import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'math_helpers.dart';

/// Named sky formations performed sequentially by [DroneShowSystem].
enum DroneFormation { adk, dash, gdg, devfest }

/// GPU-instanced 144-drone 3D LED festival show hovering over Songdo Central
/// Park during the evening and closing finale (`ADK` -> `Dash` -> `GDG` -> `DEVFEST`).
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
  /// prevent horizontal mirroring of `ADK`, `GDG`, and `DEVFEST` formations.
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
        buildFormation(DroneFormation.devfest),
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

        // Gentle tucked-wing flutter when Dash formation is active.
        final dashWeight = fromIdx == DroneFormation.dash.index
            ? (1.0 - morph)
            : toIdx == DroneFormation.dash.index
            ? morph
            : 0.0;
        if (dashWeight > 0.05 && ox.abs() > 4.75) {
          oy += math.sin(_elapsed * 4.2) * (ox.abs() - 4.65) * 0.22 * dashWeight;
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

        // Gentle celebratory shimmer wave for DEVFEST border drones (indices 94..143).
        final devfestWeight = fromIdx == DroneFormation.devfest.index
            ? (1.0 - morph)
            : toIdx == DroneFormation.devfest.index
            ? morph
            : 0.0;
        if (devfestWeight > 0.05 && i >= 94) {
          oy += math.sin(_elapsed * 3.2 + i * 0.45) * 0.16 * devfestWeight;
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
      DroneFormation.devfest => _buildDevfestFormation(),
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

  static (double, double) _squirclePoint(double angle, double exp) {
    final c = math.cos(angle);
    final s = math.sin(angle);
    return (
      math.pow(c.abs(), exp).toDouble() * (c < 0 ? -1.0 : 1.0),
      math.pow(s.abs(), exp).toDouble() * (s < 0 ? -1.0 : 1.0),
    );
  }

  static List<({vm.Vector3 offset, vm.Vector3 color})> _buildDashFormation() {
    final out = <({vm.Vector3 offset, vm.Vector3 color})>[];
    final bodySkyBlue = linRgb(const Color(0xFF54C5F8), 1.45);
    final wingRoyalBlue = linRgb(const Color(0xFF0288D1), 1.50);
    final maskDeepBlue = linRgb(const Color(0xFF1D63ED), 1.55);
    final eyeIrisTeal = linRgb(const Color(0xFF10B981), 1.60);
    final brightWhite = linRgb(const Color(0xFFFFFFFF), 1.65);
    final beakGold = linRgb(const Color(0xFFF59E0B), 1.60);
    final tuftCyan = linRgb(const Color(0xFF7DD3FC), 1.50);
    final footAmber = linRgb(const Color(0xFFD97706), 1.55);

    // 44 plump squircle body & head perimeter drones.
    for (var i = 0; i < 44; i++) {
      final a = (i / 44.0) * math.pi * 2.0;
      final (cx, cy) = _squirclePoint(a, 0.90);
      final rx = cy < 0 ? 4.78 : 4.58;
      const ry = 4.22;
      out.add((
        offset: vm.Vector3(cx * rx, cy * ry, math.sin(a * 2.0) * 0.25),
        color: bodySkyBlue,
      ));
    }

    // 20 tucked chubby teardrop side wings (10 left + 10 right).
    const wingProfile = <(double, double)>[
      (4.52, 1.75),
      (5.05, 1.92),
      (5.48, 1.42),
      (5.68, 0.65),
      (5.72, -0.10),
      (5.55, -0.82),
      (5.20, -1.28),
      (4.72, -1.18),
      (5.12, 0.75),
      (5.12, -0.25),
    ];
    for (final side in [-1.0, 1.0]) {
      for (final (wx, wy) in wingProfile) {
        out.add((offset: vm.Vector3(side * wx, wy, -0.15), color: wingRoyalBlue));
      }
    }

    // 24 heart / figure-8 eye mask drones across upper face.
    out.add((offset: vm.Vector3(0.0, 1.48, 0.40), color: maskDeepBlue));
    out.add((offset: vm.Vector3(0.0, 0.68, 0.40), color: maskDeepBlue));
    const halfMask = <(double, double)>[
      (0.66, 1.98),
      (1.42, 2.26),
      (2.18, 2.06),
      (2.70, 1.45),
      (2.82, 0.68),
      (2.64, -0.05),
      (2.12, -0.45),
      (1.42, -0.42),
      (0.82, -0.10),
      (0.68, 0.35),
      (2.25, 1.15),
    ];
    for (final side in [-1.0, 1.0]) {
      for (final (mx, my) in halfMask) {
        out.add((offset: vm.Vector3(side * mx, my, 0.40), color: maskDeepBlue));
      }
    }

    // 20 eye drones (10 per eye: 7 emerald-teal iris + 3 white catchlight sparkles).
    for (final sx in [-1.0, 1.0]) {
      final cx = sx * 1.48;
      const cy = 0.88;
      for (var k = 0; k < 7; k++) {
        final a = (k / 7.0) * math.pi * 2.0 - math.pi * 0.5;
        out.add((
          offset: vm.Vector3(cx + math.cos(a) * 0.68, cy + math.sin(a) * 0.68, 0.58),
          color: eyeIrisTeal,
        ));
      }
      out.add((offset: vm.Vector3(cx - 0.20, cy + 0.24, 0.70), color: brightWhite));
      out.add((offset: vm.Vector3(cx - 0.04, cy + 0.14, 0.70), color: brightWhite));
      out.add((offset: vm.Vector3(cx + 0.16, cy - 0.14, 0.70), color: brightWhite));
    }

    // 8 straight compact diamond beak drones.
    const beakPts = <(double, double)>[
      (0.0, 0.14),
      (-0.38, -0.14),
      (0.38, -0.14),
      (-0.68, -0.38),
      (0.0, -0.36),
      (0.68, -0.38),
      (-0.32, -0.66),
      (0.32, -0.66),
    ];
    for (final (bx, by) in beakPts) {
      out.add((offset: vm.Vector3(bx, by, 0.82), color: beakGold));
    }

    // 14 snow-white lower belly crescent drones.
    const bellyPts = <(double, double)>[
      (-3.22, -0.82),
      (-2.38, -1.42),
      (-1.28, -1.84),
      (0.0, -1.98),
      (1.28, -1.84),
      (2.38, -1.42),
      (3.22, -0.82),
      (-2.65, -2.42),
      (-1.50, -3.05),
      (0.0, -3.30),
      (1.50, -3.05),
      (2.65, -2.42),
      (-0.78, -2.55),
      (0.78, -2.55),
    ];
    for (final (bx, by) in bellyPts) {
      out.add((offset: vm.Vector3(bx, by, 0.45), color: brightWhite));
    }

    // 6 compact top head tuft crest drones.
    const tuftPts = <(double, double)>[
      (-0.58, 4.50),
      (-0.22, 4.92),
      (0.22, 4.92),
      (0.58, 4.50),
      (0.0, 5.15),
      (0.0, 4.55),
    ];
    for (final (tx, ty) in tuftPts) {
      out.add((offset: vm.Vector3(tx, ty, 0.10), color: tuftCyan));
    }

    // 8 tiny stubby 3-toed feet drones (4 per foot).
    for (final sx in [-1.0, 1.0]) {
      final fx = sx * 1.45;
      out.add((offset: vm.Vector3(fx, -4.45, 0.20), color: footAmber));
      out.add((offset: vm.Vector3(fx - 0.38, -4.98, 0.20), color: footAmber));
      out.add((offset: vm.Vector3(fx, -5.04, 0.20), color: footAmber));
      out.add((offset: vm.Vector3(fx + 0.38, -4.98, 0.20), color: footAmber));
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

  static List<({vm.Vector3 offset, vm.Vector3 color})> _buildDevfestFormation() {
    final out = <({vm.Vector3 offset, vm.Vector3 color})>[];
    final blue = linRgb(const Color(0xFF4285F4), 1.50);
    final red = linRgb(const Color(0xFFEA4335), 1.50);
    final yellow = linRgb(const Color(0xFFFBBC05), 1.50);
    final green = linRgb(const Color(0xFF34A853), 1.50);

    // 94 glyph pixels (1 drone each) spelling "DEVFEST":
    // D(16) + E(15) + V(13) + F(12) + E(15) + S(12) + T(11) = 94 drones.
    const letterGlyphs = <List<String>>[
      ['###.', '#..#', '#..#', '#..#', '#..#', '#..#', '###.'], // D (16)
      ['####', '#...', '#...', '###.', '#...', '#...', '####'], // E (15)
      ['#...#', '#...#', '#...#', '#...#', '.#.#.', '.#.#.', '..#..'], // V (13)
      ['####', '#...', '#...', '###.', '#...', '#...', '#...'], // F (12)
      ['####', '#...', '#...', '###.', '#...', '#...', '####'], // E (15)
      ['.###', '#...', '#...', '.##.', '...#', '...#', '###.'], // S (12)
      ['#####', '..#..', '..#..', '..#..', '..#..', '..#..', '..#..'], // T (11)
    ];
    final letterColors = <vm.Vector3>[
      blue,
      red,
      yellow,
      blue,
      green,
      red,
      yellow,
    ];
    const letterOffsetsX = <double>[
      -11.12,
      -7.62,
      -3.82,
      -0.02,
      3.48,
      6.98,
      10.78,
    ];

    for (var l = 0; l < letterGlyphs.length; l++) {
      final rows = letterGlyphs[l];
      final col = letterColors[l];
      final baseX = letterOffsetsX[l];
      final cols = rows[0].length;
      final colHalf = (cols - 1) * 0.5;
      for (var r = 0; r < rows.length; r++) {
        for (var c = 0; c < cols; c++) {
          if (rows[r][c] != '#') continue;
          final x = baseX + (c - colHalf) * 0.68;
          final y = (3.0 - r) * 0.86 + 0.25;
          final z = l.isEven ? 0.0 : 0.14;
          out.add((offset: vm.Vector3(x, y, z), color: col));
        }
      }
    }

    // 25 drones in an upper celebratory Google-color arc above "DEVFEST".
    final palette = <vm.Vector3>[blue, red, yellow, green];
    for (var i = 0; i < 25; i++) {
      final u = i / 24.0;
      final angle = math.pi * (0.12 + 0.76 * u);
      out.add((
        offset: vm.Vector3(
          -math.cos(angle) * 12.8,
          3.9 + math.sin(angle) * 1.9,
          -0.35,
        ),
        color: palette[i % palette.length],
      ));
    }

    // 25 drones forming a glowing marquee light bar beneath "DEVFEST".
    for (var i = 0; i < 25; i++) {
      final u = i / 24.0;
      out.add((
        offset: vm.Vector3(-12.2 + u * 24.4, -3.7, 0.15),
        color: palette[(i + 2) % palette.length],
      ));
    }
    return out;
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}
