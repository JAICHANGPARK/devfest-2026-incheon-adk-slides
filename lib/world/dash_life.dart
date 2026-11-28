import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'city_models.dart';
import 'dash_mascot.dart';
import 'districts.dart';
import 'math_helpers.dart';
import 'songdo_plan.dart';

class _StreetWalker {
  _StreetWalker({
    required this.dash,
    required this.waypoints,
    required this.speed,
    required this.phase,
    required this.pauseInterval,
  });

  final DashInstance dash;
  final List<vm.Vector3> waypoints;
  final double speed;
  final double phase;
  final double pauseInterval;
}

class _SkyFlyer {
  _SkyFlyer({
    required this.dash,
    required this.center,
    required this.rx,
    required this.rz,
    required this.altitude,
    required this.bobAmp,
    required this.angularSpeed,
    required this.figureEight,
    required this.phase,
  });

  final DashInstance dash;
  final vm.Vector3 center;
  final double rx;
  final double rz;
  final double altitude;
  final double bobAmp;
  final double angularSpeed;
  final bool figureEight;
  final double phase;
}

/// Brings ADK Agents City to life with walking, jogging, flying, exercising,
/// and playfully interacting Dash citizens using `dash.glb` skeletal clips.
class DashLifeSystem {
  DashLifeSystem(CityAnimationHandles handles) {
    _buildWalkers(root, handles);
    _buildJoggers(root, handles);
    _buildSkyFlyers(root, handles);
    _buildOutdoorGym(root, handles);
    _buildPlayfulPairs(root, handles);
  }

  final Node root = Node(name: 'dash_city_life');
  final List<_StreetWalker> _walkers = <_StreetWalker>[];
  final List<DashInstance> _joggers = <DashInstance>[];
  final List<_SkyFlyer> _flyers = <_SkyFlyer>[];

  late final DashInstance _barbellLifter;
  late final DashInstance _cardioDash;
  late final DashInstance _coachDash;
  Node? _barbellNode;

  late final DashInstance _tagRunner;
  late final DashInstance _tagChaser;
  late final DashInstance _banterLeft;
  late final DashInstance _banterRight;

  /// All live citizen Dashes spawned across streets, skies, gyms, and parks.
  int get citizenCount =>
      _walkers.length + _joggers.length + _flyers.length + 7;

  void _buildWalkers(Node root, CityAnimationHandles handles) {
    const walkY = SongdoPlan.sidewalkY + 0.015;
    final routes = <(String, List<vm.Vector3>, double, Color, double)>[
      // 1. Central Park inner promenade stroller
      (
        'walker_plaza_promenade',
        [
          for (var i = 0; i < 12; i++)
            vm.Vector3(
              math.cos(i * math.pi / 6) * 8.4,
              0.035,
              math.sin(i * math.pi / 6) * 8.4,
            ),
        ],
        1.25,
        DeckPalette.cyan,
        0.0,
      ),
      // 2. Songdo North Canal & Gyeongwonjae Hanok promenade walker
      (
        'walker_canal_promenade',
        [
          vm.Vector3(-9.2, walkY, -28.0),
          vm.Vector3(9.2, walkY, -28.0),
          vm.Vector3(9.2, walkY, -20.8),
          vm.Vector3(-9.2, walkY, -20.8),
        ],
        1.30,
        DeckPalette.amber,
        2.4,
      ),
      // 3. Tools Foundry & East Park Outdoor Gym sidewalk walker
      (
        'walker_foundry_ave',
        [
          vm.Vector3(22.2, walkY, -8.8),
          vm.Vector3(28.5, walkY, -8.8),
          vm.Vector3(28.5, walkY, 2.0),
          vm.Vector3(22.2, walkY, 2.0),
        ],
        1.30,
        DeckPalette.indigo,
        4.7,
      ),
      // 4. West Sidewalk promenade outside Entry Gate (`x = -20.2`)
      (
        'walker_west_avenue',
        [
          vm.Vector3(-20.2, walkY, -9.0),
          vm.Vector3(-20.2, walkY, 9.0),
          vm.Vector3(-12.0, walkY, 9.0),
          vm.Vector3(-12.0, walkY, -9.0),
        ],
        1.18,
        DeckPalette.emerald,
        1.8,
      ),
      // 5. South Rooftop Cafe & Harbor sidewalk walker
      (
        'walker_south_cafe',
        [
          vm.Vector3(4.5, walkY, 21.0),
          vm.Vector3(9.6, walkY, 21.0),
          vm.Vector3(9.6, walkY, 35.0),
          vm.Vector3(4.5, walkY, 35.0),
        ],
        1.22,
        DeckPalette.coral,
        5.5,
      ),
    ];

    for (var i = 0; i < routes.length; i++) {
      final (name, pts, spd, badge, ph) = routes[i];
      final dash = DashMascot.create(
        name: name,
        position: pts.first,
        scale: 1.04,
        scarfColor: badge,
        withHalo: false,
        phaseOffset: i * 1.1,
      )..motionMode = DashMotionMode.walk;
      root.add(dash.root);
      handles.citizenDashes.add(dash);
      _walkers.add(
        _StreetWalker(
          dash: dash,
          waypoints: pts,
          speed: spd,
          phase: ph,
          pauseInterval: 11.0 + i * 2.5,
        ),
      );
    }
  }

  void _buildJoggers(Node root, CityAnimationHandles handles) {
    final badges = [DeckPalette.emerald, DeckPalette.cyan];
    for (var i = 0; i < 2; i++) {
      final dash = DashMascot.create(
        name: 'jogger_plaza_$i',
        position: vm.Vector3(9.4, 0.04, 0),
        scale: 1.06,
        scarfColor: badges[i],
        withHalo: false,
        phaseOffset: i * 0.9,
      )
        ..motionMode = DashMotionMode.run
        ..motionSpeed = 1.05 + i * 0.08;
      root.add(dash.root);
      handles.citizenDashes.add(dash);
      _joggers.add(dash);
    }
  }

  void _buildSkyFlyers(Node root, CityAnimationHandles handles) {
    final configs = [
      (
        'sky_dash_plaza',
        vm.Vector3(0, 0, 0),
        16.0,
        13.0,
        8.6,
        0.9,
        0.24,
        true,
        0.0,
        DeckPalette.cyan,
      ),
      (
        'sky_dash_pair_a',
        vm.Vector3(-8.0, 0, 8.0),
        15.0,
        11.0,
        7.4,
        0.75,
        0.28,
        false,
        0.8,
        DeckPalette.amber,
      ),
      (
        'sky_dash_pair_b',
        vm.Vector3(-8.0, 0, 8.0),
        15.0,
        11.0,
        7.6,
        0.75,
        0.28,
        false,
        0.28,
        DeckPalette.coral,
      ),
      (
        'sky_dash_east_orchestra',
        vm.Vector3(12.0, 0, -4.0),
        17.5,
        15.0,
        10.2,
        1.1,
        -0.21,
        true,
        2.1,
        DeckPalette.indigo,
      ),
    ];

    for (var i = 0; i < configs.length; i++) {
      final (name, c, rx, rz, alt, bob, spd, fig8, ph, badge) = configs[i];
      final dash = DashMascot.create(
        name: name,
        position: c + vm.Vector3(rx, alt, 0),
        scale: 1.12,
        scarfColor: badge,
        withHalo: false,
        phaseOffset: i * 0.7,
      )..motionMode = DashMotionMode.fly;
      root.add(dash.root);
      handles.citizenDashes.add(dash);
      _flyers.add(
        _SkyFlyer(
          dash: dash,
          center: c,
          rx: rx,
          rz: rz,
          altitude: alt,
          bobAmp: bob,
          angularSpeed: spd,
          figureEight: fig8,
          phase: ph,
        ),
      );
    }
  }

  void _buildOutdoorGym(Node root, CityAnimationHandles handles) {
    final gymCenter = SongdoPlan.eastGymCenter;
    const gymYaw = 0.0;
    vm.Vector3 localToWorld(double lx, double ly, double lz) {
      final c = math.cos(gymYaw);
      final s = math.sin(gymYaw);
      return vm.Vector3(
        gymCenter.x + lx * c + lz * s,
        gymCenter.y + ly,
        gymCenter.z - lx * s + lz * c,
      );
    }

    _barbellLifter = DashMascot.create(
      name: 'gym_barbell_dash',
      position: localToWorld(-0.7, 0.175, 0.0),
      rotY: gymYaw,
      scale: 1.12,
      scarfColor: DeckPalette.coral,
      withHalo: false,
      phaseOffset: 0.2,
    )..motionMode = DashMotionMode.jump;

    _cardioDash = DashMascot.create(
      name: 'gym_cardio_dash',
      position: localToWorld(1.15, 0.135, 0.15),
      rotY: gymYaw - 0.35,
      scale: 1.05,
      scarfColor: DeckPalette.emerald,
      withHalo: false,
      phaseOffset: 0.9,
    )..motionMode = DashMotionMode.jump;

    _coachDash = DashMascot.create(
      name: 'gym_coach_dash',
      position: localToWorld(0.25, 0.135, 1.35),
      rotY: gymYaw + math.pi,
      scale: 1.06,
      scarfColor: DeckPalette.amber,
      withHalo: false,
      phaseOffset: 1.7,
    )..motionMode = DashMotionMode.idle;

    for (final d in [_barbellLifter, _cardioDash, _coachDash]) {
      root.add(d.root);
      handles.citizenDashes.add(d);
    }
  }

  void _buildPlayfulPairs(Node root, CityAnimationHandles handles) {
    // 1. Tag / chase pair on Central Park South-West grass lawn (-7.2, 0.03, 7.0)
    _tagRunner = DashMascot.create(
      name: 'play_tag_runner',
      position: vm.Vector3(-7.2, 0.03, 7.0),
      scale: 1.05,
      scarfColor: DeckPalette.cyan,
      withHalo: false,
      phaseOffset: 0.4,
    )..motionMode = DashMotionMode.run;

    _tagChaser = DashMascot.create(
      name: 'play_tag_chaser',
      position: vm.Vector3(-8.2, 0.03, 7.0),
      scale: 1.05,
      scarfColor: DeckPalette.magenta,
      withHalo: false,
      phaseOffset: 1.2,
    )..motionMode = DashMotionMode.run;

    // 2. Cheerful banter & spin pair on Central Park North-West grass lawn (-7.2, 0.03, -7.0)
    _banterLeft = DashMascot.create(
      name: 'play_banter_left',
      position: vm.Vector3(-8.0, 0.03, -7.0),
      rotY: math.pi * 0.5,
      scale: 1.05,
      scarfColor: DeckPalette.indigo,
      withHalo: false,
      phaseOffset: 0.3,
    )..motionMode = DashMotionMode.idle;

    _banterRight = DashMascot.create(
      name: 'play_banter_right',
      position: vm.Vector3(-6.4, 0.03, -7.0),
      rotY: -math.pi * 0.5,
      scale: 1.05,
      scarfColor: DeckPalette.amber,
      withHalo: false,
      phaseOffset: 1.6,
    )..motionMode = DashMotionMode.idle;

    for (final d in [_tagRunner, _tagChaser, _banterLeft, _banterRight]) {
      root.add(d.root);
      handles.citizenDashes.add(d);
    }
  }

  /// Attaches sculpted Olympic barbell & rack dumbbells once GLBs finish loading.
  Future<void> attachGymProps(CityModelAssets models) async {
    final barbell = await models.loadBarbellNode();
    if (barbell != null) {
      barbell.position = vm.Vector3(0, 0.62, 0.28);
      _barbellLifter.propAttach.add(barbell);
      _barbellNode = barbell;
    }

    final gymCenter = SongdoPlan.eastGymCenter;
    const gymYaw = 0.0;
    final c = math.cos(gymYaw);
    final s = math.sin(gymYaw);
    for (var i = 0; i < 4; i++) {
      final db = await models.loadDumbbellNode();
      if (db == null) break;
      final lx = 1.05 + i * 0.33;
      const ly = 0.67;
      const lz = -1.05;
      db.localTransform = trs(
        vm.Vector3(
          gymCenter.x + lx * c + lz * s,
          gymCenter.y + ly,
          gymCenter.z - lx * s + lz * c,
        ),
        rotY: gymYaw + math.pi * 0.5,
      );
      root.add(db);
    }
  }

  /// Samples a closed-loop sidewalk patrol route with natural scenic pauses.
  static (vm.Vector3 pos, double yaw, bool pausing) sampleClosedRoute(
    List<vm.Vector3> waypoints,
    double time, {
    required double speed,
    required double phase,
    required double pauseInterval,
  }) {
    final cycle = (time + phase) % pauseInterval;
    final pausing = cycle > pauseInterval - 2.3;
    final moveTime = time + phase;
    final n = waypoints.length;
    final lengths = <double>[];
    var totalLen = 0.0;
    for (var i = 0; i < n; i++) {
      final seg = (waypoints[(i + 1) % n] - waypoints[i]).length;
      lengths.add(seg);
      totalLen += seg;
    }
    final activeWalkTime =
        (moveTime - (moveTime / pauseInterval).floor() * 2.3) -
        (pausing ? (cycle - (pauseInterval - 2.3)) : 0.0);
    var dist = (activeWalkTime * speed) % math.max(1e-4, totalLen);
    var segIdx = 0;
    while (segIdx < n - 1 && dist > lengths[segIdx]) {
      dist -= lengths[segIdx];
      segIdx++;
    }
    final a = waypoints[segIdx];
    final b = waypoints[(segIdx + 1) % n];
    final segLen = math.max(1e-4, lengths[segIdx]);
    final frac = (dist / segLen).clamp(0.0, 1.0);
    final pos = a + (b - a) * frac;
    final dir = b - a;
    final yaw = dir.length2 > 1e-6 ? math.atan2(dir.x, dir.z) : 0.0;
    return (pos, yaw, pausing);
  }

  /// Samples a 3D orbital or figure-8 flight path for sky-flying Dashes.
  static vm.Vector3 sampleFlyerPoint(
    vm.Vector3 center,
    double rx,
    double rz,
    double altitude,
    double bobAmp,
    double angle, {
    required bool figureEight,
  }) {
    final x = center.x + math.cos(angle) * rx;
    final z = figureEight
        ? center.z + math.sin(angle * 2.0) * (rz * 0.62)
        : center.z + math.sin(angle) * rz;
    final y = altitude + math.sin(angle * 2.0 + 0.6) * bobAmp;
    return vm.Vector3(x, y, z);
  }

  /// Samples normalized overhead barbell press height in `[0, 1]` for a rep cycle.
  static double sampleWorkoutLift(double time) {
    final repPhase = (time * 0.52) % 1.0;
    final liftCurve = 0.5 - 0.5 * math.cos(repPhase * 2 * math.pi);
    return smoothstep(0.18, 0.62, liftCurve);
  }

  /// Samples the figure-8 playful tag/chase coordinate on the Central Park SW lawn.
  static vm.Vector3 sampleTagPoint(double phase) => vm.Vector3(
    -7.2 + math.cos(phase) * 1.35,
    0.03,
    7.0 + math.sin(phase * 2.0) * 0.95,
  );

  /// Advances all citizen Dashes (walk, jog, flight, workout reps, playful games).
  void update(double time, double dt) {
    _updateWalkers(time, dt);
    _updateJoggers(time, dt);
    _updateFlyers(time, dt);
    _updateOutdoorGym(time, dt);
    _updatePlayfulPairs(time, dt);
  }

  void _updateWalkers(double time, double dt) {
    for (final w in _walkers) {
      final (pos, yaw, pausing) = sampleClosedRoute(
        w.waypoints,
        time,
        speed: w.speed,
        phase: w.phase,
        pauseInterval: w.pauseInterval,
      );

      w.dash.motionMode = pausing ? DashMotionMode.idle : DashMotionMode.walk;
      w.dash.motionSpeed = 1.05;
      w.dash.root.position = pos;
      w.dash.root.rotation = vm.Quaternion.euler(
        yaw + (pausing ? math.sin(time * 2.2) * 0.35 : 0.0),
        0,
        0,
      );
      w.dash.animate(time, dt: dt, flapSpeed: 4.5, flapAmp: 0.2);
    }
  }

  void _updateJoggers(double time, double dt) {
    for (var i = 0; i < _joggers.length; i++) {
      final dash = _joggers[i];
      final r = 9.0 + i * 0.65;
      final a = time * 0.28 - i * 0.14;
      final x = math.cos(a) * r;
      final z = math.sin(a) * r;
      final vx = -math.sin(a) * r;
      final vz = math.cos(a) * r;
      final yaw = math.atan2(vx, vz);
      dash.motionMode = DashMotionMode.run;
      dash.motionSpeed = 1.15;
      dash.roll = 0.08;
      dash.pitch = 0.10;
      dash.root.position = vm.Vector3(x, 0.04, z);
      dash.root.rotation = vm.Quaternion.euler(yaw, 0, 0);
      dash.animate(time, dt: dt, flapSpeed: 7.5, flapAmp: 0.32);
    }
  }

  void _updateFlyers(double time, double dt) {
    for (final f in _flyers) {
      final a = time * f.angularSpeed + f.phase;
      final pos = sampleFlyerPoint(
        f.center,
        f.rx,
        f.rz,
        f.altitude,
        f.bobAmp,
        a,
        figureEight: f.figureEight,
      );
      final next = sampleFlyerPoint(
        f.center,
        f.rx,
        f.rz,
        f.altitude,
        f.bobAmp,
        a + 0.04 * f.angularSpeed.sign,
        figureEight: f.figureEight,
      );
      final vel = next - pos;
      final yaw = vel.length2 > 1e-6 ? math.atan2(vel.x, vel.z) : 0.0;
      final horiz = math.sqrt(vel.x * vel.x + vel.z * vel.z);
      final climbPitch = horiz > 1e-5
          ? (-math.atan2(vel.y, horiz)).clamp(-0.32, 0.32)
          : 0.0;

      f.dash.motionMode = DashMotionMode.fly;
      f.dash.motionSpeed = 1.2;
      f.dash.pitch = climbPitch + 0.18;
      f.dash.roll = math.sin(a * 1.5) * 0.22;
      f.dash.root.position = pos;
      f.dash.root.rotation = vm.Quaternion.euler(yaw, 0, 0);
      f.dash.animate(time, dt: dt, flapSpeed: 11.5, flapAmp: 0.62, bobAmp: 0.08);
    }
  }

  void _updateOutdoorGym(double time, double dt) {
    // 1. Barbell Lifter: rhythmic clean-and-press cycles (squat -> stand -> press overhead).
    final repPhase = (time * 0.52) % 1.0;
    final liftCurve = 0.5 - 0.5 * math.cos(repPhase * 2 * math.pi);
    final pressHeight = sampleWorkoutLift(time);
    final lockPeak = pressHeight > 0.85 ? 1.0 : 0.0;

    _barbellLifter.motionMode =
        lockPeak > 0.5 ? DashMotionMode.jump : DashMotionMode.idle;
    _barbellLifter.motionSpeed = 0.95;
    _barbellLifter.pitch = (1.0 - pressHeight) * 0.14;
    _barbellLifter.root.position = vm.Vector3(
      _barbellLifter.basePosition.x,
      _barbellLifter.basePosition.y + pressHeight * 0.12,
      _barbellLifter.basePosition.z,
    );
    _barbellLifter.animate(time, dt: dt, flapSpeed: 6.0, flapAmp: 0.35);

    if (_barbellNode case final bar?) {
      bar.position = vm.Vector3(0.0, 0.44 + pressHeight * 0.82, 0.24 - pressHeight * 0.08);
      bar.rotation = vm.Quaternion.euler(0, 0, math.sin(time * 3.0) * 0.025);
    }

    // 2. Cardio Jump-Squat Dash bouncing & twisting rhythmically.
    final cardioBounce = math.sin(time * 4.4).abs();
    _cardioDash.motionMode = DashMotionMode.jump;
    _cardioDash.motionSpeed = 1.25;
    _cardioDash.root.position = vm.Vector3(
      _cardioDash.basePosition.x,
      _cardioDash.basePosition.y + cardioBounce * 0.24,
      _cardioDash.basePosition.z,
    );
    _cardioDash.root.rotation = vm.Quaternion.euler(
      -0.60 + math.sin(time * 2.2) * 0.45,
      0,
      0,
    );
    _cardioDash.animate(time, dt: dt, flapSpeed: 8.5, flapAmp: 0.48);

    // 3. Coach / Spotter Dash cheering on every barbell lockout peak!
    final cheerWave = smoothstep(0.55, 0.95, liftCurve);
    _coachDash.motionMode =
        cheerWave > 0.45 ? DashMotionMode.jump : DashMotionMode.idle;
    _coachDash.motionSpeed = 1.3;
    _coachDash.root.position = vm.Vector3(
      _coachDash.basePosition.x,
      _coachDash.basePosition.y + cheerWave * math.sin(time * 9.0).abs() * 0.18,
      _coachDash.basePosition.z,
    );
    _coachDash.animate(time, dt: dt, flapSpeed: 7.5, flapAmp: 0.42);
  }

  void _updatePlayfulPairs(double time, double dt) {
    // 1. Tag / Chase figure-8 on Village South-West Lawn (-11.4, 0.08, 20.6).
    final swapCycle = ((time / 10.0).floor().isOdd) ? -1.0 : 1.0;

    final phaseLead = time * 1.35 * swapCycle;
    final phaseTrail = phaseLead - 0.58 * swapCycle;

    for (final (dash, ph, isChaser) in [
      (_tagRunner, phaseLead, swapCycle < 0),
      (_tagChaser, phaseTrail, swapCycle > 0),
    ]) {
      final pos = sampleTagPoint(ph);
      final ahead = sampleTagPoint(ph + 0.06 * swapCycle);
      final vel = ahead - pos;
      final yaw = vel.length2 > 1e-6 ? math.atan2(vel.x, vel.z) : 0.0;
      final hop = isChaser ? math.sin(time * 8.0).abs() * 0.12 : 0.0;

      dash.motionMode = DashMotionMode.run;
      dash.motionSpeed = isChaser ? 1.35 : 1.25;
      dash.roll = math.sin(ph * 2.0) * 0.16;
      dash.root.position = vm.Vector3(pos.x, pos.y + hop, pos.z);
      dash.root.rotation = vm.Quaternion.euler(yaw, 0, 0);
      dash.animate(time, dt: dt, flapSpeed: 9.0, flapAmp: 0.42);
    }

    // 2. Playful banter & cheeky 360-degree twirls on Plaza NW Lawn (-10.6, 0.08, -9.6).
    final turnPhase = (time * 0.45) % 2.0;
    final leftExcited = turnPhase < 1.0;
    final rightExcited = !leftExcited;

    final spinL = leftExcited
        ? smoothstep(0.25, 0.85, turnPhase) * 2 * math.pi
        : 0.0;
    final spinR = rightExcited
        ? smoothstep(0.25, 0.85, turnPhase - 1.0) * 2 * math.pi
        : 0.0;

    _banterLeft.motionMode =
        leftExcited ? DashMotionMode.jump : DashMotionMode.idle;
    _banterLeft.motionSpeed = 1.2;
    _banterLeft.root.position = vm.Vector3(
      _banterLeft.basePosition.x + (leftExcited ? 0.16 : 0.0),
      0.08 + (leftExcited ? math.sin(time * 9.5).abs() * 0.22 : 0.0),
      _banterLeft.basePosition.z,
    );
    _banterLeft.root.rotation = vm.Quaternion.euler(math.pi * 0.5 + spinL, 0, 0);
    _banterLeft.animate(time, dt: dt, flapSpeed: 8.0, flapAmp: 0.4);

    _banterRight.motionMode =
        rightExcited ? DashMotionMode.jump : DashMotionMode.idle;
    _banterRight.motionSpeed = 1.2;
    _banterRight.root.position = vm.Vector3(
      _banterRight.basePosition.x - (rightExcited ? 0.16 : 0.0),
      0.08 + (rightExcited ? math.sin(time * 9.5).abs() * 0.22 : 0.0),
      _banterRight.basePosition.z,
    );
    _banterRight.root.rotation = vm.Quaternion.euler(-math.pi * 0.5 - spinR, 0, 0);
    _banterRight.animate(time, dt: dt, flapSpeed: 8.0, flapAmp: 0.4);
  }
}
