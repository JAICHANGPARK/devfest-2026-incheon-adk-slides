import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'city_models.dart';
import 'glb_catalog.dart';
import 'math_helpers.dart';
import 'shapes.dart';
import 'songdo_plan.dart';

/// Current aspect color for a traffic signal axis.
enum SignalAspect { green, yellow, red }

/// Synchronized signal states for East-West and North-South traffic axes.
class TrafficSignalState {
  const TrafficSignalState({required this.ew, required this.ns});

  final SignalAspect ew;
  final SignalAspect ns;
}

/// Stop line position `(stopDist)` along a closed track for [isEastWest] traffic.
class TrafficStopLine {
  const TrafficStopLine({required this.stopDist, required this.isEastWest});

  final double stopDist;
  final bool isEastWest;
}

/// Closed polygonal lane track with precomputed segment lengths and stop lines.
class TrafficTrack {
  TrafficTrack({
    required this.id,
    required this.waypoints,
    required List<TrafficStopLine> stopLines,
  }) : stopLines = List<TrafficStopLine>.unmodifiable(stopLines) {
    final n = waypoints.length;
    var total = 0.0;
    for (var i = 0; i < n; i++) {
      final d = (waypoints[(i + 1) % n] - waypoints[i]).length;
      _segLens.add(d);
      total += d;
    }
    totalLength = total;
  }

  final String id;
  final List<vm.Vector2> waypoints;
  final List<TrafficStopLine> stopLines;
  final List<double> _segLens = <double>[];
  late final double totalLength;

  /// Samples world `(x, z, yaw)` at arc distance [dist] along this track.
  (double x, double z, double yaw) sampleAt(double dist) {
    final n = waypoints.length;
    if (totalLength < 1e-4) return (0.0, 0.0, 0.0);

    var dRem = dist % totalLength;
    if (dRem < 0) dRem += totalLength;
    var segIdx = 0;
    while (segIdx < n - 1 && dRem > _segLens[segIdx]) {
      dRem -= _segLens[segIdx];
      segIdx++;
    }

    final a = waypoints[segIdx];
    final b = waypoints[(segIdx + 1) % n];
    final segLen = math.max(1e-4, _segLens[segIdx]);
    final dir = (b - a) / segLen;

    // Smooth corner yaw easing across the last/first 1.6m of each segment.
    const cornerBlend = 1.6;
    final prevSeg = (segIdx - 1 + n) % n;
    final prevDir = (a - waypoints[prevSeg]).normalized();
    final nextDir = (waypoints[(segIdx + 2) % n] - b).normalized();

    vm.Vector2 headingDir = dir;
    if (dRem < cornerBlend && segLen > cornerBlend * 2) {
      final k = smoothstep(0.0, cornerBlend, dRem) * 0.5 + 0.5;
      headingDir = (prevDir * (1.0 - k) + dir * k).normalized();
    } else if (dRem > segLen - cornerBlend && segLen > cornerBlend * 2) {
      final k = smoothstep(segLen - cornerBlend, segLen, dRem) * 0.5;
      headingDir = (dir * (1.0 - k) + nextDir * k).normalized();
    }

    final x = a.x + dir.x * dRem;
    final z = a.y + dir.y * dRem;
    final yaw = math.atan2(headingDir.x, headingDir.y);
    return (x, z, yaw);
  }
}

/// Pure-Dart vehicle snapshot & runtime state inside [TrafficSimulation].
class SimulatedVehicle {
  SimulatedVehicle({
    required this.id,
    required this.asset,
    required this.tint,
    required this.trackIndex,
    required this.dist,
    required this.maxSpeed,
    required this.halfLength,
    this.scale = 1.0,
  }) : speed = maxSpeed;

  final String id;
  final String asset;
  final Color? tint;
  final int trackIndex;
  double dist;
  final double maxSpeed;
  final double halfLength;
  final double scale;
  double speed;
  double x = 0.0;
  double z = 0.0;
  double yaw = 0.0;
}

/// Deterministic, collision-free traffic simulation enforcing Korean
/// right-hand-lane driving, car-following headway, and signalized stop lines.
class TrafficSimulation {
  TrafficSimulation()
    : tracks = _buildDefaultTracks(),
      vehicles = _buildDefaultVehicles() {
    step(0.0, 0.0);
  }

  final List<TrafficTrack> tracks;
  final List<SimulatedVehicle> vehicles;

  static const double cycleSeconds = 16.0;
  static const double stopLineOffsetFromCenter = 6.4;

  /// Canonical 8 signalized Songdo intersections matching `city_scenery.dart`
  /// crosswalks and stop bars.
  static const List<(double ix, double iz)> signalizedJunctions =
      <(double, double)>[
        (SongdoPlan.innerWestX, SongdoPlan.innerNorthZ),
        (SongdoPlan.innerEastX, SongdoPlan.innerNorthZ),
        (SongdoPlan.innerEastX, SongdoPlan.innerSouthZ),
        (SongdoPlan.innerWestX, SongdoPlan.innerSouthZ),
        (SongdoPlan.innerWestX, SongdoPlan.outerNorthZ),
        (SongdoPlan.innerEastX, SongdoPlan.outerNorthZ),
        (SongdoPlan.innerWestX, SongdoPlan.outerSouthZ),
        (SongdoPlan.innerEastX, SongdoPlan.outerSouthZ),
      ];

  /// Evaluates deterministic East-West and North-South traffic light aspects at [time].
  static TrafficSignalState signalStateAt(double time) {
    final phase = time % cycleSeconds;
    if (phase < 6.2) {
      return const TrafficSignalState(ew: SignalAspect.green, ns: SignalAspect.red);
    } else if (phase < 7.4) {
      return const TrafficSignalState(ew: SignalAspect.yellow, ns: SignalAspect.red);
    } else if (phase < 8.0) {
      return const TrafficSignalState(ew: SignalAspect.red, ns: SignalAspect.red);
    } else if (phase < 14.2) {
      return const TrafficSignalState(ew: SignalAspect.red, ns: SignalAspect.green);
    } else if (phase < 15.4) {
      return const TrafficSignalState(ew: SignalAspect.red, ns: SignalAspect.yellow);
    } else {
      return const TrafficSignalState(ew: SignalAspect.red, ns: SignalAspect.red);
    }
  }

  static TrafficTrack _makeRectTrack({
    required String id,
    required double x0,
    required double x1,
    required double z0,
    required double z1,
    required bool clockwise,
  }) {
    final pts = clockwise
        ? <vm.Vector2>[
            vm.Vector2(x0, z0),
            vm.Vector2(x1, z0),
            vm.Vector2(x1, z1),
            vm.Vector2(x0, z1),
          ]
        : <vm.Vector2>[
            vm.Vector2(x0, z0),
            vm.Vector2(x0, z1),
            vm.Vector2(x1, z1),
            vm.Vector2(x1, z0),
          ];
    final stopLines = <TrafficStopLine>[];
    var cum = 0.0;
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i];
      final b = pts[(i + 1) % pts.length];
      final len = (b - a).length;
      if (len > 1e-4) {
        final dir = (b - a) / len;
        final isEw = dir.x.abs() > dir.y.abs();
        for (final (ix, iz) in signalizedJunctions) {
          if (isEw) {
            if ((a.y - iz).abs() > SongdoPlan.roadHalf) continue;
            final stopX = ix - dir.x * stopLineOffsetFromCenter;
            final s = (stopX - a.x) * dir.x;
            if (s >= 1.0 && s <= len - 1.0) {
              stopLines.add(
                TrafficStopLine(stopDist: cum + s, isEastWest: true),
              );
            }
          } else {
            if ((a.x - ix).abs() > SongdoPlan.roadHalf) continue;
            final stopZ = iz - dir.y * stopLineOffsetFromCenter;
            final s = (stopZ - a.y) * dir.y;
            if (s >= 1.0 && s <= len - 1.0) {
              stopLines.add(
                TrafficStopLine(stopDist: cum + s, isEastWest: false),
              );
            }
          }
        }
      }
      cum += len;
    }
    stopLines.sort((a, b) => a.stopDist.compareTo(b.stopDist));
    return TrafficTrack(id: id, waypoints: pts, stopLines: stopLines);
  }

  static List<TrafficTrack> _buildDefaultTracks() {
    const lane = SongdoPlan.laneOffset;
    // Right-hand driving in Korea:
    // - Clockwise loop uses the INSIDE lane (`-lane`),
    // - Counter-clockwise loop uses the OUTSIDE lane (`+lane`),
    // guaranteeing >= 3.2m center separation with zero crossing between lanes.
    return <TrafficTrack>[
      _makeRectTrack(
        id: 'inner_cw',
        x0: SongdoPlan.innerWestX + lane,
        x1: SongdoPlan.innerEastX - lane,
        z0: SongdoPlan.innerNorthZ + lane,
        z1: SongdoPlan.innerSouthZ - lane,
        clockwise: true,
      ),
      _makeRectTrack(
        id: 'inner_ccw',
        x0: SongdoPlan.innerWestX - lane,
        x1: SongdoPlan.innerEastX + lane,
        z0: SongdoPlan.innerNorthZ - lane,
        z1: SongdoPlan.innerSouthZ + lane,
        clockwise: false,
      ),
      _makeRectTrack(
        id: 'outer_cw',
        x0: SongdoPlan.outerWestX + lane,
        x1: SongdoPlan.outerEastX - lane,
        z0: SongdoPlan.outerNorthZ + lane,
        z1: SongdoPlan.outerSouthZ - lane,
        clockwise: true,
      ),
      _makeRectTrack(
        id: 'outer_ccw',
        x0: SongdoPlan.outerWestX - lane,
        x1: SongdoPlan.outerEastX + lane,
        z0: SongdoPlan.outerNorthZ - lane,
        z1: SongdoPlan.outerSouthZ + lane,
        clockwise: false,
      ),
    ];
  }

  static List<SimulatedVehicle> _buildDefaultVehicles() => <SimulatedVehicle>[
    // Track 0: inner_cw (perimeter 111.2m, 3 well-spaced vehicles -> ~37m spacing)
    SimulatedVehicle(
      id: 'bus_inner_cw',
      asset: 'assets/models/vehicle_bus.glb',
      tint: null,
      trackIndex: 0,
      dist: 4.0,
      maxSpeed: 3.9,
      halfLength: 2.60,
    ),
    SimulatedVehicle(
      id: 'dbl_inner_cw',
      asset: 'assets/models/vehicle_double_bus.glb',
      tint: null,
      trackIndex: 0,
      dist: 40.0,
      maxSpeed: 3.7,
      halfLength: 2.52,
    ),
    SimulatedVehicle(
      id: 'car_inner_cw_yellow',
      asset: 'assets/models/car_taxi.glb',
      tint: null,
      trackIndex: 0,
      dist: 76.0,
      maxSpeed: 4.2,
      halfLength: 1.60,
      scale: 1.12,
    ),
    // Track 1: inner_ccw (perimeter 136.8m, 3 vehicles -> ~45m spacing)
    SimulatedVehicle(
      id: 'car_inner_ccw_blue',
      asset: 'assets/models/car_hatchback.glb',
      tint: null,
      trackIndex: 1,
      dist: 8.0,
      maxSpeed: 4.3,
      halfLength: 1.60,
      scale: 1.12,
    ),
    SimulatedVehicle(
      id: 'van_inner_ccw_mint',
      asset: 'assets/models/car_van.glb',
      tint: null,
      trackIndex: 1,
      dist: 52.0,
      maxSpeed: 4.0,
      halfLength: 1.75,
      scale: 1.15,
    ),
    SimulatedVehicle(
      id: 'car_inner_ccw_taxi',
      asset: 'assets/models/car_police.glb',
      tint: null,
      trackIndex: 1,
      dist: 98.0,
      maxSpeed: 4.3,
      halfLength: 1.70,
      scale: 1.12,
    ),
    // Track 2: outer_cw (perimeter 359.2m, 4 vehicles -> ~90m spacing)
    SimulatedVehicle(
      id: 'bus_outer_cw',
      asset: 'assets/models/vehicle_bus.glb',
      tint: null,
      trackIndex: 2,
      dist: 16.0,
      maxSpeed: 5.0,
      halfLength: 2.60,
    ),
    SimulatedVehicle(
      id: 'dbl_outer_cw',
      asset: 'assets/models/vehicle_double_bus.glb',
      tint: null,
      trackIndex: 2,
      dist: 106.0,
      maxSpeed: 4.8,
      halfLength: 2.52,
    ),
    SimulatedVehicle(
      id: 'van_outer_cw_blue',
      asset: 'assets/models/car_delivery.glb',
      tint: null,
      trackIndex: 2,
      dist: 196.0,
      maxSpeed: 5.2,
      halfLength: 1.85,
      scale: 1.12,
    ),
    SimulatedVehicle(
      id: 'car_outer_cw_coral',
      asset: 'assets/models/car_suv.glb',
      tint: null,
      trackIndex: 2,
      dist: 284.0,
      maxSpeed: 5.5,
      halfLength: 1.65,
      scale: 1.14,
    ),
    // Track 3: outer_ccw (perimeter 384.8m, 5 vehicles -> ~77m spacing)
    SimulatedVehicle(
      id: 'dbl_outer_ccw',
      asset: 'assets/models/vehicle_double_bus.glb',
      tint: null,
      trackIndex: 3,
      dist: 26.0,
      maxSpeed: 4.8,
      halfLength: 2.52,
    ),
    SimulatedVehicle(
      id: 'van_outer_ccw_cream',
      asset: 'assets/models/car_ambulance.glb',
      tint: null,
      trackIndex: 3,
      dist: 102.0,
      maxSpeed: 5.1,
      halfLength: 1.85,
      scale: 1.12,
    ),
    SimulatedVehicle(
      id: 'car_outer_ccw_taxi',
      asset: 'assets/models/car_taxi.glb',
      tint: null,
      trackIndex: 3,
      dist: 178.0,
      maxSpeed: 5.6,
      halfLength: 1.60,
      scale: 1.12,
    ),
    SimulatedVehicle(
      id: 'car_outer_ccw_navy',
      asset: 'assets/models/car_sedan.glb',
      tint: null,
      trackIndex: 3,
      dist: 254.0,
      maxSpeed: 5.4,
      halfLength: 1.60,
      scale: 1.14,
    ),
    SimulatedVehicle(
      id: 'car_outer_ccw_sage',
      asset: 'assets/models/car_suv.glb',
      tint: null,
      trackIndex: 3,
      dist: 330.0,
      maxSpeed: 5.5,
      halfLength: 1.65,
      scale: 1.14,
    ),
  ];

  /// Advances all vehicles by [dt] seconds at elapsed [time] while obeying
  /// synchronized traffic lights and safe bumper-to-bumper following gaps.
  void step(double dt, double time) {
    final signals = signalStateAt(time);

    // Group vehicles by track so car-following order is always clear.
    for (var ti = 0; ti < tracks.length; ti++) {
      final track = tracks[ti];
      final perim = track.totalLength;
      final laneVehicles = vehicles.where((v) => v.trackIndex == ti).toList();

      for (final v in laneVehicles) {
        final curDist = ((v.dist % perim) + perim) % perim;
        var targetSpeed = v.maxSpeed;

        // 1. Same-lane ahead vehicle headway check (never collide or overlap).
        SimulatedVehicle? leader;
        var minBumperGap = double.infinity;
        for (final other in laneVehicles) {
          if (identical(other, v)) continue;
          final oDist = ((other.dist % perim) + perim) % perim;
          var centerDelta = oDist - curDist;
          if (centerDelta <= 0) centerDelta += perim;
          final bumperGap = centerDelta - (v.halfLength + other.halfLength);
          if (bumperGap < minBumperGap) {
            minBumperGap = bumperGap;
            leader = other;
          }
        }
        if (leader != null && minBumperGap < 7.2) {
          if (minBumperGap <= 2.9) {
            targetSpeed = 0.0;
          } else {
            final ratio = ((minBumperGap - 2.9) / 4.3).clamp(0.0, 1.0);
            targetSpeed = math.min(
              targetSpeed,
              leader.speed + (v.maxSpeed - leader.speed) * ratio,
            );
          }
        }

        // 2. Red/Yellow traffic signal stop-line check on signalized intersections.
        for (final sl in track.stopLines) {
          final aspect = sl.isEastWest ? signals.ew : signals.ns;
          if (aspect == SignalAspect.green) continue;
          var toLine = (sl.stopDist - v.halfLength) - curDist;
          if (toLine <= -perim * 0.5) toLine += perim;
          if (toLine > perim * 0.5) toLine -= perim;

          final shouldStopOnAspect =
              aspect == SignalAspect.red ||
              (aspect == SignalAspect.yellow &&
                  (toLine >= 0.8 || v.speed <= 2.2));
          if (!shouldStopOnAspect) continue;

          if (toLine >= 0.0 && toLine <= 8.5) {
            if (toLine <= 0.8) {
              targetSpeed = 0.0;
            } else {
              final brakeRatio = ((toLine - 0.8) / 7.7).clamp(0.0, 1.0);
              targetSpeed = math.min(targetSpeed, v.maxSpeed * brakeRatio);
            }
          }
        }

        if (dt > 0.0) {
          final accel = targetSpeed < v.speed ? 14.0 : 5.5;
          v.speed = approach(v.speed, targetSpeed, accel, dt);
          var stepDelta = v.speed * dt;

          // Hard barrier clamp: never allow a vehicle behind a red (or stoppable yellow)
          // stop line to cross the stop bar within this frame.
          for (final sl in track.stopLines) {
            final aspect = sl.isEastWest ? signals.ew : signals.ns;
            if (aspect == SignalAspect.green) continue;
            var toLine = (sl.stopDist - v.halfLength) - curDist;
            if (toLine <= -perim * 0.5) toLine += perim;
            if (toLine > perim * 0.5) toLine -= perim;

            final hardBarrier =
                aspect == SignalAspect.red ||
                (aspect == SignalAspect.yellow && toLine >= 0.8);
            if (!hardBarrier) continue;

            if (toLine >= -0.05 && stepDelta > math.max(0.0, toLine)) {
              stepDelta = math.max(0.0, toLine);
              v.speed = 0.0;
            }
          }

          v.dist = (curDist + stepDelta) % perim;
        }
      }

      // Hard anti-overlap safeguard after integration along the track.
      if (laneVehicles.length > 1 && dt > 0.0) {
        laneVehicles.sort((a, b) => a.dist.compareTo(b.dist));
        const hardMinGap = 2.7;
        for (var i = 0; i < laneVehicles.length; i++) {
          final behind = laneVehicles[i];
          final ahead = laneVehicles[(i + 1) % laneVehicles.length];
          var centerDelta = ahead.dist - behind.dist;
          if (i == laneVehicles.length - 1) centerDelta += perim;
          final minCenter = behind.halfLength + ahead.halfLength + hardMinGap;
          if (centerDelta < minCenter) {
            behind.dist = ((ahead.dist - minCenter) % perim + perim) % perim;
            behind.speed = math.min(behind.speed, ahead.speed);
          }
        }
      }

      for (final v in laneVehicles) {
        final (vx, vz, vyaw) = track.sampleAt(v.dist);
        v.x = vx;
        v.z = vz;
        v.yaw = vyaw;
      }
    }
  }
}

class _VehicleBinding {
  _VehicleBinding({required this.sim, required this.node});

  final SimulatedVehicle sim;
  final Node node;
}

/// Placement specification for one 3D Korean cantilever traffic signal gantry.
class TrafficGantrySpec {
  const TrafficGantrySpec({
    required this.id,
    required this.x,
    required this.z,
    required this.yaw,
    required this.isEastWest,
  });

  final String id;
  final double x;
  final double z;
  final double yaw;
  final bool isEastWest;
}

/// Manages 3D Korean cantilever traffic signals and 15 collision-free city
/// buses, vans, and sedans obeying traffic lights along Songdo's right-hand boulevards.
class CityTrafficSystem {
  final Node root = Node(name: 'city_traffic');
  final TrafficSimulation simulation = TrafficSimulation();
  final List<_VehicleBinding> _bindings = <_VehicleBinding>[];

  // Shared emissive lamp materials updated live each frame for all intersection gantries.
  final PhysicallyBasedMaterial _ewRed = _signalMat(const Color(0xFFEF4444));
  final PhysicallyBasedMaterial _ewYellow = _signalMat(const Color(0xFFF59E0B));
  final PhysicallyBasedMaterial _ewGreen = _signalMat(const Color(0xFF22C55E));
  final PhysicallyBasedMaterial _nsRed = _signalMat(const Color(0xFFEF4444));
  final PhysicallyBasedMaterial _nsYellow = _signalMat(const Color(0xFFF59E0B));
  final PhysicallyBasedMaterial _nsGreen = _signalMat(const Color(0xFF22C55E));

  static PhysicallyBasedMaterial _signalMat(Color c) => PhysicallyBasedMaterial()
    ..baseColorFactor = linColor(const Color(0xFF1F2937), 1.0)
    ..emissiveFactor = linColor(c, 1.0)
    ..emissiveStrength = 0.0
    ..roughnessFactor = 0.25;

  /// Clockwise Central Park Ring Boulevard centerline loop (kept for compatibility).
  static final List<vm.Vector2> innerParkLoop = <vm.Vector2>[
    vm.Vector2(SongdoPlan.innerWestX, SongdoPlan.innerNorthZ),
    vm.Vector2(SongdoPlan.innerEastX, SongdoPlan.innerNorthZ),
    vm.Vector2(SongdoPlan.innerEastX, SongdoPlan.innerSouthZ),
    vm.Vector2(SongdoPlan.innerWestX, SongdoPlan.innerSouthZ),
  ];

  /// Clockwise Outer Metropolitan Ring Boulevard centerline loop (kept for compatibility).
  static final List<vm.Vector2> outerCityLoop = <vm.Vector2>[
    vm.Vector2(SongdoPlan.outerWestX, SongdoPlan.outerNorthZ),
    vm.Vector2(SongdoPlan.outerEastX, SongdoPlan.outerNorthZ),
    vm.Vector2(SongdoPlan.outerEastX, SongdoPlan.outerSouthZ),
    vm.Vector2(SongdoPlan.outerWestX, SongdoPlan.outerSouthZ),
  ];

  /// Exposes [TrafficSimulation.signalStateAt] for tests and callers.
  static TrafficSignalState signalStateAt(double time) =>
      TrafficSimulation.signalStateAt(time);

  /// Yaw offset (`math.pi`) compensating for `Node.fromGlbAsset`'s Z-mirror
  /// import transform (`+Z` authored vehicle fronts face `-Z` after import).
  static const double glbHeadingOffset = math.pi;

  /// Samples position `(x, z)` and tangent heading `yaw` along a closed
  /// orthogonal [loop] at arc distance [dist], applying normal [laneOffset].
  static (double x, double z, double yaw) sampleRoadLoop(
    List<vm.Vector2> loop,
    double dist, {
    double laneOffset = 0.0,
    bool reverse = false,
  }) {
    final pts = reverse ? loop.reversed.toList(growable: false) : loop;
    final n = pts.length;
    final segLens = <double>[];
    var total = 0.0;
    for (var i = 0; i < n; i++) {
      final d = (pts[(i + 1) % n] - pts[i]).length;
      segLens.add(d);
      total += d;
    }
    if (total < 1e-4) return (0.0, 0.0, 0.0);

    var dRem = dist % total;
    if (dRem < 0) dRem += total;
    var segIdx = 0;
    while (segIdx < n - 1 && dRem > segLens[segIdx]) {
      dRem -= segLens[segIdx];
      segIdx++;
    }

    final a = pts[segIdx];
    final b = pts[(segIdx + 1) % n];
    final segLen = math.max(1e-4, segLens[segIdx]);
    final dir = (b - a) / segLen;
    final rightX = -dir.y;
    final rightZ = dir.x;

    const cornerBlend = 1.6;
    final prevSeg = (segIdx - 1 + n) % n;
    final prevDir = (a - pts[prevSeg]).normalized();
    final nextDir = (pts[(segIdx + 2) % n] - b).normalized();

    vm.Vector2 headingDir = dir;
    if (dRem < cornerBlend && segLen > cornerBlend * 2) {
      final k = smoothstep(0.0, cornerBlend, dRem) * 0.5 + 0.5;
      headingDir = (prevDir * (1.0 - k) + dir * k).normalized();
    } else if (dRem > segLen - cornerBlend && segLen > cornerBlend * 2) {
      final k = smoothstep(segLen - cornerBlend, segLen, dRem) * 0.5;
      headingDir = (dir * (1.0 - k) + nextDir * k).normalized();
    }

    final x = a.x + dir.x * dRem + rightX * laneOffset;
    final z = a.y + dir.y * dRem + rightZ * laneOffset;
    final yaw = math.atan2(headingDir.x, headingDir.y);
    return (x, z, yaw);
  }

  /// Loads sculpted vehicle GLBs, builds Korean cantilever traffic lights at
  /// Songdo intersections, and initializes vehicle bindings.
  Future<void> init(CityModelAssets models, [GlbCatalog? catalog]) async {
    _buildTrafficSignalGantries();

    await Future.wait(
      simulation.vehicles.map((sim) async {
        final Node? node;
        if (catalog != null && sim.asset.contains('car_')) {
          node = await catalog.instantiate(
            sim.asset,
            name: sim.id,
            tintFactor: sim.tint,
          );
        } else {
          node = await models.loadVehicleNode(
            sim.asset,
            name: sim.id,
            paintTint: sim.tint,
          );
        }
        if (node == null) return;
        root.add(node);
        _bindings.add(_VehicleBinding(sim: sim, node: node));
      }),
    );
    update(0.0, 0.0);
  }

  static const double _cOff = SongdoPlan.roadHalf + 0.9; // 4.1m

  /// All 12 Korean cantilever traffic lights at Songdo's 8 signalized junctions.
  ///
  /// Local gantry arm extends along `+X` and signal faces point along `±Z`:
  /// - `yaw = 0.0` / `math.pi` -> arm spans X over a North-South road (`isEastWest: false`)
  /// - `yaw = ±math.pi * 0.5` -> arm spans Z over an East-West road (`isEastWest: true`)
  static const List<TrafficGantrySpec> gantrySpecs = <TrafficGantrySpec>[
    // 4 Central Park Ring junctions (EW + NS each)
    TrafficGantrySpec(
      id: 'nw_ns',
      x: SongdoPlan.innerWestX - _cOff,
      z: SongdoPlan.innerNorthZ - _cOff,
      yaw: 0.0,
      isEastWest: false,
    ),
    TrafficGantrySpec(
      id: 'nw_ew',
      x: SongdoPlan.innerWestX - _cOff,
      z: SongdoPlan.innerNorthZ - _cOff,
      yaw: -math.pi * 0.5,
      isEastWest: true,
    ),
    TrafficGantrySpec(
      id: 'ne_ns',
      x: SongdoPlan.innerEastX + _cOff,
      z: SongdoPlan.innerNorthZ - _cOff,
      yaw: math.pi,
      isEastWest: false,
    ),
    TrafficGantrySpec(
      id: 'ne_ew',
      x: SongdoPlan.innerEastX + _cOff,
      z: SongdoPlan.innerNorthZ - _cOff,
      yaw: -math.pi * 0.5,
      isEastWest: true,
    ),
    TrafficGantrySpec(
      id: 'se_ns',
      x: SongdoPlan.innerEastX + _cOff,
      z: SongdoPlan.innerSouthZ + _cOff,
      yaw: math.pi,
      isEastWest: false,
    ),
    TrafficGantrySpec(
      id: 'se_ew',
      x: SongdoPlan.innerEastX + _cOff,
      z: SongdoPlan.innerSouthZ + _cOff,
      yaw: math.pi * 0.5,
      isEastWest: true,
    ),
    TrafficGantrySpec(
      id: 'sw_ns',
      x: SongdoPlan.innerWestX - _cOff,
      z: SongdoPlan.innerSouthZ + _cOff,
      yaw: 0.0,
      isEastWest: false,
    ),
    TrafficGantrySpec(
      id: 'sw_ew',
      x: SongdoPlan.innerWestX - _cOff,
      z: SongdoPlan.innerSouthZ + _cOff,
      yaw: math.pi * 0.5,
      isEastWest: true,
    ),
    // 4 Outer North & South Boulevard signalized junctions (`(±16, ±44)`)
    TrafficGantrySpec(
      id: 'outer_nw_ew',
      x: SongdoPlan.innerWestX - _cOff,
      z: SongdoPlan.outerNorthZ - _cOff,
      yaw: -math.pi * 0.5,
      isEastWest: true,
    ),
    TrafficGantrySpec(
      id: 'outer_ne_ew',
      x: SongdoPlan.innerEastX + _cOff,
      z: SongdoPlan.outerNorthZ - _cOff,
      yaw: -math.pi * 0.5,
      isEastWest: true,
    ),
    TrafficGantrySpec(
      id: 'outer_sw_ew',
      x: SongdoPlan.innerWestX - _cOff,
      z: SongdoPlan.outerSouthZ - _cOff,
      yaw: -math.pi * 0.5,
      isEastWest: true,
    ),
    TrafficGantrySpec(
      id: 'outer_se_ew',
      x: SongdoPlan.innerEastX + _cOff,
      z: SongdoPlan.outerSouthZ - _cOff,
      yaw: -math.pi * 0.5,
      isEastWest: true,
    ),
  ];

  void _buildTrafficSignalGantries() {
    final steelMat = WorldShapes.pbr(
      const Color(0xFF94A3B8),
      metallic: 0.6,
      roughness: 0.35,
    );
    final housingMat = WorldShapes.darkSlab(const Color(0xFF1E293B), roughness: 0.45);

    void addGantry(TrafficGantrySpec spec) {
      final id = spec.id;
      final g = Node(
        name: 'gantry_$id',
        localTransform: trs(vm.Vector3(spec.x, 0, spec.z), rotY: spec.yaw),
      );
      // Tall galvanized vertical post
      g.add(
        WorldShapes.meshNode(
          name: '${id}_pole',
          geometry: CylinderGeometry(bottomRadius: 0.11, topRadius: 0.08, height: 4.6, radialSegments: 10),
          material: steelMat,
          position: vm.Vector3(0, 2.3, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      // Horizontal cantilever arm extending out over the lane (`+X` in local gantry frame)
      g.add(
        WorldShapes.meshNode(
          name: '${id}_arm',
          geometry: CylinderGeometry(bottomRadius: 0.065, topRadius: 0.055, height: 3.4, radialSegments: 8),
          material: steelMat,
          position: vm.Vector3(1.65, 4.35, 0),
          rotZ: math.pi * 0.5,
          shadowMode: ShadowCastingMode.off,
        ),
      );
      // Horizontal Korean 3-lamp signal housing (`적-황-녹`)
      g.add(
        WorldShapes.meshNode(
          name: '${id}_box',
          geometry: CuboidGeometry(vm.Vector3(1.55, 0.46, 0.32)),
          material: housingMat,
          position: vm.Vector3(2.25, 4.18, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      final rMat = spec.isEastWest ? _ewRed : _nsRed;
      final yMat = spec.isEastWest ? _ewYellow : _nsYellow;
      final gMat = spec.isEastWest ? _ewGreen : _nsGreen;
      for (final (lx, mat, suffix) in [
        (1.80, rMat, 'r'),
        (2.25, yMat, 'y'),
        (2.70, gMat, 'g'),
      ]) {
        for (final lz in [-0.15, 0.15]) {
          g.add(
            WorldShapes.meshNode(
              name: '${id}_${suffix}_$lz',
              geometry: SphereGeometry(radius: 0.125, segments: 10, rings: 8),
              material: mat,
              position: vm.Vector3(lx, 4.18, lz),
              shadowMode: ShadowCastingMode.off,
            ),
          );
        }
      }
      // Sidewalk pedestrian signal box halfway up the pole (cross-street green phase)
      g.add(
        WorldShapes.meshNode(
          name: '${id}_ped',
          geometry: CuboidGeometry(vm.Vector3(0.24, 0.48, 0.22)),
          material: housingMat,
          position: vm.Vector3(0.18, 2.35, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
      g.add(
        WorldShapes.meshNode(
          name: '${id}_ped_lamp',
          geometry: SphereGeometry(radius: 0.07, segments: 8, rings: 6),
          material: spec.isEastWest ? _nsGreen : _ewGreen,
          position: vm.Vector3(0.28, 2.24, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );

      root.add(g);
    }

    for (final spec in gantrySpecs) {
      addGantry(spec);
    }
  }

  static void _applyLampAxis(
    SignalAspect aspect,
    PhysicallyBasedMaterial red,
    PhysicallyBasedMaterial yellow,
    PhysicallyBasedMaterial green,
  ) {
    red
      ..baseColorFactor = linColor(
        aspect == SignalAspect.red ? const Color(0xFFEF4444) : const Color(0xFF281818),
        1.0,
      )
      ..emissiveStrength = aspect == SignalAspect.red ? 2.4 : 0.0;
    yellow
      ..baseColorFactor = linColor(
        aspect == SignalAspect.yellow ? const Color(0xFFF59E0B) : const Color(0xFF2A2414),
        1.0,
      )
      ..emissiveStrength = aspect == SignalAspect.yellow ? 2.4 : 0.0;
    green
      ..baseColorFactor = linColor(
        aspect == SignalAspect.green ? const Color(0xFF22C55E) : const Color(0xFF14281B),
        1.0,
      )
      ..emissiveStrength = aspect == SignalAspect.green ? 2.4 : 0.0;
  }

  /// Advances signal phases, runs vehicle AI for [dt] seconds at elapsed
  /// [time] seconds, and applies transforms to all 3D vehicle nodes.
  void update(double dt, double time) {
    final signals = TrafficSimulation.signalStateAt(time);
    _applyLampAxis(signals.ew, _ewRed, _ewYellow, _ewGreen);
    _applyLampAxis(signals.ns, _nsRed, _nsYellow, _nsGreen);

    simulation.step(dt, time);

    for (final b in _bindings) {
      b.node.localTransform = trs(
        vm.Vector3(b.sim.x, SongdoPlan.vehicleY, b.sim.z),
        rotY: b.sim.yaw + glbHeadingOffset,
        scale: vm.Vector3.all(b.sim.scale),
      );
    }
  }
}
