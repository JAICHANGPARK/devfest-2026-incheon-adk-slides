import 'dart:math' as math;

import 'package:vector_math/vector_math.dart' as vm;

/// Axis-aligned ground-plane rectangle `(x0..x1, z0..z1)` in world meters.
class PlanRect {
  const PlanRect(this.x0, this.z0, this.x1, this.z1);

  final double x0;
  final double z0;
  final double x1;
  final double z1;

  double get width => x1 - x0;
  double get depth => z1 - z0;
  double get cx => (x0 + x1) * 0.5;
  double get cz => (z0 + z1) * 0.5;

  bool contains(double x, double z, {double pad = 0.0}) =>
      x >= x0 - pad && x <= x1 + pad && z >= z0 - pad && z <= z1 + pad;

  bool overlaps(PlanRect other, {double pad = 0.0}) =>
      x1 + pad > other.x0 &&
      x0 - pad < other.x1 &&
      z1 + pad > other.z0 &&
      z0 - pad < other.z1;
}

/// Single-source-of-truth orthogonal Incheon Songdo International City masterplan.
///
/// Coordinates are meters (`+X` West / Screen-Left in default southward view,
/// `+Y` up, `-Z` North). All streets, sidewalks, curbs, traffic loops, crosswalks,
/// 7 ADK districts, Rooftop Cafe, Songdo Canal, and landmarks derive from these
/// exact constants so nothing ever overlaps or drifts out of alignment.
abstract final class SongdoPlan {
  // ── Vertical Elevation Hierarchy (real curb drop, zero Z-fighting) ─────────
  static const double grassBaseY = -0.10;
  static const double canalWaterY = -0.10;
  static const double roadY = -0.05;
  static const double roadMarkY = -0.042;
  static const double vehicleY = -0.045;
  static const double parkLawnY = 0.01;
  static const double sidewalkY = 0.02;
  static const double curbTopY = 0.045;

  // ── Orthogonal Songdo Avenue Grid ──────────────────────────────────────────
  static const double roadWidth = 6.4;
  static const double roadHalf = roadWidth * 0.5; // 3.2
  static const double sidewalkW = 2.2;
  static const double lotSetback = roadHalf + sidewalkW; // 5.4
  static const double laneOffset = 1.60;

  static const double horizonNorthZ = -106.0;
  static const double farNorthZ = -81.0;
  static const double outerNorthZ = -44.0;
  static const double innerNorthZ = -15.0;
  static const double innerSouthZ = 15.0;
  static const double outerSouthZ = 44.0;
  static const double coastalSouthZ = 82.5;
  static const List<double> ewZs = <double>[
    horizonNorthZ,
    farNorthZ,
    outerNorthZ,
    innerNorthZ,
    innerSouthZ,
    outerSouthZ,
    coastalSouthZ,
  ];

  static const double edgeWestX = -114.0;
  static const double farWestX = -91.5;
  static const double outerWestX = -49.0;
  static const double innerWestX = -16.0;
  static const double innerEastX = 16.0;
  static const double outerEastX = 49.0;
  static const double farEastX = 91.5;
  static const double edgeEastX = 128.0;
  static const List<double> nsXs = <double>[
    edgeWestX,
    farWestX,
    outerWestX,
    innerWestX,
    innerEastX,
    outerEastX,
    farEastX,
    edgeEastX,
  ];

  static const double roadWestEdge = edgeWestX - roadHalf; // -117.2
  static const double roadEastEdge = edgeEastX + roadHalf; // 131.2
  static const double roadNorthEdge = horizonNorthZ - roadHalf; // -109.2
  static const double roadSouthEdge = coastalSouthZ + roadHalf; // 85.7

  // ── 9 Core Songdo Urban Lots (strictly inside sidewalk setbacks) ───────────
  static const PlanRect centerParkLot = PlanRect(-10.6, -9.6, 10.6, 9.6);
  static const PlanRect northCenterLot = PlanRect(-10.6, -38.6, 10.6, -20.4);
  static const PlanRect southCenterLot = PlanRect(-10.6, 20.4, 10.6, 38.6);
  static const PlanRect westCenterLot = PlanRect(-43.6, -9.6, -21.4, 9.6);
  static const PlanRect northWestLot = PlanRect(-43.6, -38.6, -21.4, -20.4);
  static const PlanRect northEastLot = PlanRect(21.4, -38.6, 43.6, -20.4);
  static const PlanRect eastCenterLot = PlanRect(21.4, -9.6, 43.6, 9.6);
  static const PlanRect southEastLot = PlanRect(21.4, 20.4, 43.6, 38.6);
  static const PlanRect southWestLot = PlanRect(-43.6, 20.4, -21.4, 38.6);

  static const List<PlanRect> coreLots = <PlanRect>[
    centerParkLot,
    northCenterLot,
    southCenterLot,
    westCenterLot,
    northWestLot,
    northEastLot,
    eastCenterLot,
    southEastLot,
    southWestLot,
  ];

  // ── 7 ADK District Centers + Songdo Cultural & Skyline Landmarks ───────────
  static final vm.Vector3 plazaCenter = vm.Vector3(0.0, 0.0, 0.0);
  static final vm.Vector3 entryGateCenter = vm.Vector3(-32.5, 0.0, 1.0);
  static final vm.Vector3 eventHighwayCenter = vm.Vector3(-32.5, 0.0, -29.5);
  static final vm.Vector3 orchestrationCenter = vm.Vector3(32.5, 0.0, -29.5);
  static final vm.Vector3 toolsFoundryCenter = vm.Vector3(35.0, 0.0, -2.5);
  static final vm.Vector3 eastGymCenter = vm.Vector3(25.0, 0.0, 5.4);
  static final vm.Vector3 protocolBridgesCenter = vm.Vector3(32.5, 0.0, 29.5);
  static final vm.Vector3 evalLabCenter = vm.Vector3(61.0, 0.0, 29.5);
  static final vm.Vector3 seesawCenter = vm.Vector3(-32.5, 0.0, 29.5);
  static final vm.Vector3 conferenceHallCenter = seesawCenter;
  static final vm.Vector3 dataCenterOrigin = vm.Vector3(-61.0, 0.0, -33.2);
  static final vm.Vector3 cafeDeckOrigin = vm.Vector3(-1.8, 8.8, 27.5);

  static const PlanRect canalRect = PlanRect(-10.2, -26.8, 10.2, -21.6);
  static final vm.Vector3 hanokCenter = vm.Vector3(-4.6, 0.0, -33.2);
  static final vm.Vector3 triBowlCenter = vm.Vector3(5.6, 0.0, -33.0);

  static final vm.Vector3 poscoCenter = vm.Vector3(0.0, 0.0, -58.5);
  static final vm.Vector3 gTowerCenter = vm.Vector3(-32.5, 0.0, -56.5);
  static final vm.Vector3 convensiaCenter = vm.Vector3(32.5, 0.0, -56.5);
  static final vm.Vector3 ferrisWheelCenter = vm.Vector3(76.0, 0.0, -68.0);
  static final vm.Vector3 launchStationCenter = vm.Vector3(61.5, 0.0, 57.5);
  static const PlanRect launchStationRect = PlanRect(55.2, 50.2, 67.8, 64.8);
  static final vm.Vector3 boosterRecoveryCenter = vm.Vector3(76.0, 0.0, 57.5);
  static const PlanRect boosterRecoveryRect = PlanRect(70.0, 51.0, 82.0, 64.0);

  // ── Outer Urban Streetside Blocks & Building Exclusion Rectangles ──────────
  static const List<PlanRect> streetsideBuildingRects = <PlanRect>[
    // Outer North Promenade flanking G-Tower, POSCO Tower, and Songdo Convensia
    // (strictly clear of innerWestX/innerEastX = ±16.0 and outerWestX/outerEastX = ±49.0 sidewalks)
    PlanRect(-63.0, -61.0, -55.0, -52.5),
    PlanRect(55.0, -61.0, 63.0, -52.5),
    PlanRect(-42.8, -72.0, -33.2, -64.0),
    PlanRect(-31.4, -72.0, -22.0, -64.0),
    PlanRect(22.0, -72.0, 31.4, -64.0),
    PlanRect(33.2, -72.0, 42.8, -64.0),
    // Outer West Avenue storefront & tower row (facing East toward outerWestX; leaves (-67.4..-54.6, -38.6..-20.0) clear for Data Center)
    PlanRect(-63.0, -9.0, -55.0, -1.2),
    PlanRect(-63.0, 1.2, -55.0, 9.0),
    PlanRect(-63.0, 21.0, -55.0, 28.8),
    PlanRect(-63.0, 30.4, -55.0, 38.0),
    // Outer East Avenue storefront & tower row (facing West toward outerEastX; leaves (54.6..67.4, 20.5..38.5) clear for ADK Eval Lab)
    PlanRect(55.0, -38.0, 63.0, -30.2),
    PlanRect(55.0, -28.6, 63.0, -21.0),
    PlanRect(55.0, -9.0, 63.0, -1.2),
    PlanRect(55.0, 1.2, 63.0, 9.0),
    // Outer South Avenue framing corners (strictly clear of camera aisle |x| < 18 and outerWestX/outerEastX sidewalks)
    PlanRect(-43.0, 50.0, -33.4, 58.5),
    PlanRect(-31.6, 50.0, -22.0, 58.5),
    PlanRect(22.0, 50.0, 31.6, 58.5),
    PlanRect(33.4, 50.0, 43.0, 58.5),
  ];

  static const List<PlanRect> landmarkAndDistrictRects = <PlanRect>[
    // 6 outer ADK district pads & East Outdoor Gym
    PlanRect(-39.6, -4.1, -25.4, 6.1), // Entry Gate
    PlanRect(-42.8, -33.0, -22.2, -26.0), // Event Highway
    PlanRect(21.8, -37.5, 43.2, -21.5), // Orchestration Junction
    PlanRect(28.5, -9.0, 41.5, 4.0), // Tools Foundry
    PlanRect(22.0, 2.8, 28.0, 8.0), // East Outdoor Dash Gym
    PlanRect(21.7, 20.7, 43.3, 38.3), // Protocol Bridges Harbor Basin
    PlanRect(-40.2, 21.8, -24.8, 37.2), // Trade-off Seesaw Park
    // Songdo Canal + Hanok + Tri-bowl + Skyline Landmarks
    canalRect,
    PlanRect(-9.3, -37.1, 0.1, -29.3), // Gyeongwonjae Hanok
    PlanRect(1.4, -36.9, 9.8, -29.1), // Tri-bowl
    PlanRect(-6.4, -64.0, 6.4, -53.0), // POSCO Tower-Songdo
    PlanRect(-38.5, -61.5, -26.5, -51.5), // G-Tower
    PlanRect(24.5, -62.5, 40.5, -50.5), // Songdo Convensia
    PlanRect(66.0, -76.0, 86.0, -60.0), // Northeast Ferris Wheel plaza
    // ADK On-Premise Data Center & South approach
    PlanRect(-67.4, -38.6, -54.6, -20.0),
    // ADK Eval Lab (East Avenue opposite Protocol Bridges)
    PlanRect(54.6, 20.5, 67.4, 38.5),
    // Songdo Rocket Launch Station (Southeast Plaza across South Boulevard from Eval Lab)
    launchStationRect,
    // Songdo LZ-1 Reusable Booster Recovery Station (east of Launch Pad 01)
    boosterRecoveryRect,
    // ADK Rooftop Cafe & Reveal Camera Corridor
    PlanRect(-6.6, 22.8, 3.6, 32.4),
    PlanRect(-5.6, 32.4, 5.4, 58.0),
  ];

  /// Returns `true` if world `(x, z)` touches any asphalt roadway within [pad] meters.
  static bool isOnRoadAsphalt(double x, double z, {double pad = 0.0}) {
    final half = roadHalf + pad;
    if (x >= roadWestEdge - pad && x <= roadEastEdge + pad) {
      for (final ez in ewZs) {
        if ((z - ez).abs() < half) return true;
      }
    }
    if (z >= roadNorthEdge - pad && z <= roadSouthEdge + pad) {
      for (final nx in nsXs) {
        if ((x - nx).abs() < half) return true;
      }
    }
    return false;
  }

  /// Returns `true` if world `(x, z)` falls on any roadway OR sidewalk corridor.
  static bool isOnRoadOrSidewalk(double x, double z, {double pad = 0.0}) {
    final half = lotSetback + pad;
    if (x >= roadWestEdge - pad && x <= roadEastEdge + pad) {
      for (final ez in ewZs) {
        if ((z - ez).abs() < half) return true;
      }
    }
    if (z >= roadNorthEdge - pad && z <= roadSouthEdge + pad) {
      for (final nx in nsXs) {
        if ((x - nx).abs() < half) return true;
      }
    }
    return false;
  }

  /// Returns `true` if axis-aligned rectangle `(x0..x1, z0..z1)` overlaps any
  /// road asphalt corridor within [pad] meters.
  static bool rectOverlapsRoadAsphalt(
    double x0,
    double z0,
    double x1,
    double z1, {
    double pad = 0.0,
  }) {
    final half = roadHalf + pad;
    if (x1 > roadWestEdge - pad && x0 < roadEastEdge + pad) {
      for (final ez in ewZs) {
        if (z1 > ez - half && z0 < ez + half) return true;
      }
    }
    if (z1 > roadNorthEdge - pad && z0 < roadSouthEdge + pad) {
      for (final nx in nsXs) {
        if (x1 > nx - half && x0 < nx + half) return true;
      }
    }
    return false;
  }

  /// Returns `true` if axis-aligned rectangle `(x0..x1, z0..z1)` overlaps any
  /// road OR sidewalk corridor within [pad] meters.
  static bool rectOverlapsRoadOrSidewalk(
    double x0,
    double z0,
    double x1,
    double z1, {
    double pad = 0.0,
  }) {
    final half = lotSetback + pad;
    if (x1 > roadWestEdge - pad && x0 < roadEastEdge + pad) {
      for (final ez in ewZs) {
        if (z1 > ez - half && z0 < ez + half) return true;
      }
    }
    if (z1 > roadNorthEdge - pad && z0 < roadSouthEdge + pad) {
      for (final nx in nsXs) {
        if (x1 > nx - half && x0 < nx + half) return true;
      }
    }
    return false;
  }

  /// Returns `true` if world `(x, z)` is blocked for tree planting with clearance [pad].
  static bool isBlockedForTree(
    double x,
    double z, {
    double pad = 1.45,
    bool allowSidewalkPlanter = false,
  }) {
    // 1. Central Plaza stone pedestal & circular promenade (`r = 8.6`)
    if (math.sqrt(x * x + z * z) < 8.65 + pad * 0.45) return true;

    // 2. Roadways (or road + sidewalk corridors)
    if (allowSidewalkPlanter) {
      if (isOnRoadAsphalt(x, z, pad: pad)) return true;
    } else {
      if (isOnRoadOrSidewalk(x, z, pad: pad)) return true;
    }

    // 3. ADK districts, landmarks, canal, Rooftop Cafe & streetside buildings
    for (final rect in landmarkAndDistrictRects) {
      if (rect.contains(x, z, pad: pad)) return true;
    }
    for (final rect in streetsideBuildingRects) {
      if (rect.contains(x, z, pad: pad)) return true;
    }

    // 4. Outer urban infill cells & foothill villages (keeping South Waterfront
    // Central Park |x| < 12.8 open for park trees)
    if ((x >= -109.0 - pad && x <= -55.0 + pad) &&
        (z >= -136.0 - pad && z <= 76.0 + pad)) {
      return true;
    }
    if ((x >= 68.0 - pad && x <= 146.0 + pad) &&
        (z >= -136.0 - pad && z <= 76.0 + pad)) {
      return true;
    }
    if (z <= -64.0 + pad && z >= -136.0 - pad && x >= -112.0 - pad && x <= 146.0 + pad) {
      return true;
    }
    if ((x.abs() >= 21.0 - pad && x.abs() <= 44.5 + pad) &&
        (z >= 64.5 - pad && z <= 76.5 + pad)) {
      return true;
    }

    return false;
  }
}
