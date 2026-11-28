import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'city_models.dart';
import 'math_helpers.dart';

class _VehicleAgent {
  _VehicleAgent({
    required this.node,
    required this.loop,
    required this.speed,
    required this.startDist,
    required this.laneOffset,
    required this.reverse,
  });

  final Node node;
  final List<vm.Vector2> loop;
  final double speed;
  final double startDist;
  final double laneOffset;
  final bool reverse;
}

/// Manages city buses, double-deckers, taxis, sedans, and shuttle vans cruising
/// cleanly along the orthogonal Central Park and Outer Ring boulevards.
class CityTrafficSystem {
  final Node root = Node(name: 'city_traffic');
  final List<_VehicleAgent> _vehicles = <_VehicleAgent>[];

  /// Clockwise Central Park Ring Boulevard loop.
  static final List<vm.Vector2> innerParkLoop = <vm.Vector2>[
    vm.Vector2(-11.6, -12.6),
    vm.Vector2(11.6, -12.6),
    vm.Vector2(11.6, 12.2),
    vm.Vector2(-11.6, 12.2),
  ];

  /// Clockwise Outer Metropolitan Ring Boulevard loop.
  static final List<vm.Vector2> outerCityLoop = <vm.Vector2>[
    vm.Vector2(-36.5, -36.5),
    vm.Vector2(38.5, -36.5),
    vm.Vector2(38.5, 36.5),
    vm.Vector2(-36.5, 36.5),
  ];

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

    // Smooth corner yaw easing across the last/first 1.6m of each segment.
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

  /// Loads sculpted vehicle GLBs and spawns 14 moving buses, vans, and sedans.
  Future<void> init(CityModelAssets models) async {
    final specs =
        <(
          String id,
          String asset,
          Color? tint,
          List<vm.Vector2> loop,
          double speed,
          double startDist,
          double laneOffset,
          bool reverse,
        )>[
          // Central Park Ring vehicles (slow, calm urban cruise)
          ('bus_inner_1', 'assets/models/vehicle_bus.glb', null, innerParkLoop, 3.6, 4.0, 0.96, false),
          ('dbl_inner_1', 'assets/models/vehicle_double_bus.glb', null, innerParkLoop, 3.4, 48.0, 0.96, false),
          ('car_inner_yellow', 'assets/models/vehicle_car.glb', const Color(0xFFF0B429), innerParkLoop, 4.4, 24.0, 0.96, true),
          ('car_inner_blue', 'assets/models/vehicle_car.glb', const Color(0xFF2B6CB0), innerParkLoop, 4.2, 66.0, 0.96, true),
          ('van_inner_mint', 'assets/models/vehicle_van.glb', const Color(0xFF56C2A3), innerParkLoop, 4.0, 38.0, 0.96, true),
          // Outer Metropolitan Ring vehicles
          ('bus_outer_1', 'assets/models/vehicle_bus.glb', null, outerCityLoop, 4.8, 12.0, 0.98, false),
          ('dbl_outer_1', 'assets/models/vehicle_double_bus.glb', null, outerCityLoop, 4.5, 130.0, 0.98, false),
          ('dbl_outer_2', 'assets/models/vehicle_double_bus.glb', null, outerCityLoop, 4.5, 225.0, 0.98, true),
          ('van_outer_blue', 'assets/models/vehicle_van.glb', const Color(0xFF4299E1), outerCityLoop, 5.2, 55.0, 0.98, false),
          ('van_outer_cream', 'assets/models/vehicle_van.glb', const Color(0xFFEADBC8), outerCityLoop, 5.0, 175.0, 0.98, true),
          ('car_outer_taxi', 'assets/models/vehicle_car.glb', const Color(0xFFF6AD3C), outerCityLoop, 5.8, 32.0, 0.98, true),
          ('car_outer_coral', 'assets/models/vehicle_car.glb', const Color(0xFFE05263), outerCityLoop, 5.6, 98.0, 0.98, false),
          ('car_outer_navy', 'assets/models/vehicle_car.glb', const Color(0xFF2C5282), outerCityLoop, 5.5, 195.0, 0.98, false),
          ('car_outer_sage', 'assets/models/vehicle_car.glb', const Color(0xFF48BB78), outerCityLoop, 5.7, 255.0, 0.98, true),
        ];

    await Future.wait(
      specs.map((spec) async {
        final (id, asset, tint, loop, speed, startDist, lane, rev) = spec;
        final node = await models.loadVehicleNode(
          asset,
          name: id,
          paintTint: tint,
        );
        if (node == null) return;
        root.add(node);
        _vehicles.add(
          _VehicleAgent(
            node: node,
            loop: loop,
            speed: speed,
            startDist: startDist,
            laneOffset: lane,
            reverse: rev,
          ),
        );
      }),
    );
    update(0.0);
  }

  /// Advances all vehicles along their avenue loops at elapsed [time] seconds.
  void update(double time) {
    for (final v in _vehicles) {
      final (x, z, yaw) = sampleRoadLoop(
        v.loop,
        v.startDist + time * v.speed,
        laneOffset: v.laneOffset,
        reverse: v.reverse,
      );
      v.node.localTransform = trs(vm.Vector3(x, 0.04, z), rotY: yaw);
    }
  }
}
