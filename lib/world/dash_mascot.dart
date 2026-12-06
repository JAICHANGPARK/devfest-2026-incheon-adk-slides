import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../theme/deck_theme.dart';
import 'districts.dart';
import 'math_helpers.dart';
import 'shapes.dart';
import 'songdo_plan.dart';

/// Primary movement/locomotion style driven by [DashInstance] skeletal clips.
enum DashMotionMode { idle, walk, run, jump, fly }

/// Handle to an animated 3D Flutter Dash mascot instance.
///
/// Renders a fast lightweight placeholder at startup and seamlessly swaps in the
/// official rigged `assets/models/dash.glb` model once loaded, blending across
/// `Idle`, `Walk`, `Run`, `Jump`, and `Blink`.
class DashInstance {
  DashInstance({
    required this.root,
    required this.bodyPivot,
    required this.leftWing,
    required this.rightWing,
    required this.fallbackVisual,
    required this.modelHost,
    required this.propAttach,
    required this.basePosition,
    this.halo,
    this.phaseOffset = 0.0,
  });

  final Node root;
  final Node bodyPivot;
  final Node leftWing;
  final Node rightWing;
  final Node fallbackVisual;
  final Node modelHost;
  final Node propAttach;
  final vm.Vector3 basePosition;
  final Node? halo;
  final double phaseOffset;

  AnimationClip? _idleClip;
  AnimationClip? _walkClip;
  AnimationClip? _runClip;
  AnimationClip? _jumpClip;
  AnimationClip? _blinkClip;

  static const double _blinkDuration = 0.30;
  double _blinkCooldown = 2.5;
  double _blinkActiveRemaining = 0.0;

  /// Active skeletal animation mode and playback speed multiplier.
  DashMotionMode motionMode = DashMotionMode.idle;
  double motionSpeed = 1.0;

  /// Dynamic pitch & bank roll applied to [bodyPivot] for flying/leaning poses.
  double pitch = 0.0;
  double roll = 0.0;

  /// Active excitation energy (`0..1`) triggered when this Dash's ADK agent runs.
  double energy = 0.0;

  bool get hasOfficialModel => modelHost.children.isNotEmpty;

  /// Attaches a cloned official `dash.glb` rig to this Dash instance and
  /// prepares `Idle`, `Walk`, `Run`, `Jump`, and `Blink` skeletal clips.
  void attachOfficialModel(Node template, {double phase = 0.0}) {
    if (hasOfficialModel) return;

    final clone = template.clone(recursive: true);
    // `flutter_scene` flips glTF +Z to -Z during import; rotating 180 deg around Y
    // aligns `dash.glb` back to +Z so all movement yaw, parcels, and camera-facing
    // poses walk/face forward cleanly.
    final normalizedRoot = Node(
      name: '${root.name}_glb_norm',
      localTransform: trs(
        vm.Vector3(0, 0.01, 0),
        rotY: math.pi,
        scale: vm.Vector3.all(0.36),
      ),
    )..add(clone);

    modelHost.add(normalizedRoot);
    fallbackVisual.visible = false;

    AnimationClip? startClip(String name, double weight, {double? seekPhase}) {
      final anim = clone.findAnimationByName(name);
      if (anim == null) return null;
      final clip = clone.createAnimationClip(anim)
        ..loop = true
        ..weight = weight
        ..play();
      if (seekPhase != null && anim.endTime > 0) {
        clip.seek((seekPhase * 0.37) % anim.endTime);
      }
      return clip;
    }

    _idleClip =
        startClip('Idle', 1.0, seekPhase: phase) ??
        startClip('Default', 1.0, seekPhase: phase);
    _walkClip = startClip('Walk', 0.0, seekPhase: phase * 1.1);
    _runClip = startClip('Run', 0.0, seekPhase: phase * 1.3);
    _jumpClip = startClip('Jump', 0.0, seekPhase: phase * 0.7);

    final blinkAnim = clone.findAnimationByName('Blink');
    if (blinkAnim != null) {
      _blinkClip = clone.createAnimationClip(blinkAnim)
        ..loop = false
        ..weight = 0.0;
    }
    _blinkCooldown = 1.6 + ((phase.abs() * 1.37) % 3.2);
    _blinkActiveRemaining = 0.0;
  }

  /// Triggers a cheerful jump + animation blend when this Dash's agent runs.
  void excite([double amount = 1.0]) {
    energy = amount.clamp(0.0, 1.0);
    _jumpClip?.replay();
  }

  /// Advances Dash animations and active jump/ground focus ring.
  void animate(
    double time, {
    double dt = 0.0,
    double phase = 0.0,
    double flapSpeed = 5.2,
    double flapAmp = 0.22,
    double bobAmp = 0.04,
  }) {
    if (dt > 0 && energy > 0) {
      energy = approach(energy, 0.0, 1.4, dt);
    }
    final t = time + phase + phaseOffset;

    if (hasOfficialModel) {
      final speed = motionSpeed.clamp(0.25, 2.6);
      switch (motionMode) {
        case DashMotionMode.idle:
          _idleClip?.weight = 1.0 - energy * 0.8;
          _idleClip?.playbackTimeScale = 1.0 + energy * 0.8;
          _walkClip?.weight = 0.0;
          _runClip?.weight = 0.0;
          _jumpClip?.weight = energy;
          _jumpClip?.playbackTimeScale = 1.15;
        case DashMotionMode.walk:
          _idleClip?.weight = 0.0;
          _walkClip?.weight = 1.0;
          _walkClip?.playbackTimeScale = speed;
          _runClip?.weight = 0.0;
          _jumpClip?.weight = energy * 0.6;
        case DashMotionMode.run:
          _idleClip?.weight = 0.0;
          _walkClip?.weight = 0.0;
          _runClip?.weight = 1.0;
          _runClip?.playbackTimeScale = speed;
          _jumpClip?.weight = energy * 0.5;
        case DashMotionMode.jump:
          _idleClip?.weight = 0.05;
          _walkClip?.weight = 0.0;
          _runClip?.weight = 0.0;
          _jumpClip?.weight = 1.0;
          _jumpClip?.playbackTimeScale = speed;
        case DashMotionMode.fly:
          _idleClip?.weight = 0.22;
          _walkClip?.weight = 0.0;
          _runClip?.weight = 0.0;
          _jumpClip?.weight = 0.78;
          _jumpClip?.playbackTimeScale = 1.35 * speed;
      }
      if (_blinkClip case final blink?) {
        if (_blinkActiveRemaining > 0.0) {
          _blinkActiveRemaining -= dt > 0 ? dt : 0.016;
          if (_blinkActiveRemaining <= 0.0) {
            _blinkActiveRemaining = 0.0;
            blink.weight = 0.0;
            blink.pause();
            _blinkCooldown = 3.2 + (((time + phaseOffset).abs() * 1.73) % 2.4);
          } else {
            blink.weight = 1.0;
          }
        } else if (dt > 0) {
          _blinkCooldown -= dt;
          if (_blinkCooldown <= 0.0) {
            _blinkActiveRemaining = _blinkDuration;
            blink
              ..weight = 1.0
              ..replay();
          }
        }
      }
      final hop = energy * (0.22 + 0.12 * math.sin(t * 11.0).abs());
      bodyPivot.position = vm.Vector3(0, hop, 0);
      bodyPivot.rotation = vm.Quaternion.euler(0, pitch, roll);
    } else {
      final modeMult = switch (motionMode) {
        DashMotionMode.idle => 1.0,
        DashMotionMode.walk => 1.4,
        DashMotionMode.run => 2.1,
        DashMotionMode.jump => 2.3,
        DashMotionMode.fly => 2.8,
      };
      final boostSpeed = (flapSpeed + energy * 8.0) * modeMult;
      final boostAmp = flapAmp + energy * 0.30;
      final flap = math.sin(t * boostSpeed) * boostAmp;
      leftWing.rotation = vm.Quaternion.euler(0, 0, flap);
      rightWing.rotation = vm.Quaternion.euler(0, 0, -flap);

      final jump = energy * (0.26 + 0.14 * math.sin(t * 13.0).abs());
      bodyPivot.position = vm.Vector3(
        0,
        math.sin(t * 2.2).abs() * bobAmp + jump,
        0,
      );
      bodyPivot.rotation = vm.Quaternion.euler(0, pitch, roll);
    }

    if (halo case final h?) {
      final active = energy > 0.04;
      h.visible = active;
      if (active) {
        final s = 0.94 + energy * 0.24;
        h.scale = vm.Vector3.all(s);
      }
    }
  }
}

/// Hovering world-space perch coordinates for the flying Guide Dash per district.
vm.Vector3 dashPerchFor(DistrictId district) => switch (district) {
  DistrictId.overview => vm.Vector3(4.2, 6.8, 4.0),
  DistrictId.entryGate => vm.Vector3(-32.5, 7.6, 1.2),
  DistrictId.eventHighway => vm.Vector3(-29.5, 6.4, -26.0),
  DistrictId.dataCenter => SongdoPlan.dataCenterOrigin + vm.Vector3(-3.8, 6.4, 5.2),
  DistrictId.orchestration => vm.Vector3(34.5, 7.6, -24.0),
  DistrictId.toolsFoundry => vm.Vector3(35.2, 7.6, -1.0),
  DistrictId.protocolBridges => vm.Vector3(32.0, 7.2, 27.0),
  DistrictId.evalLab => SongdoPlan.evalLabCenter + vm.Vector3(-1.5, 7.2, 2.0),
  DistrictId.spaceStation => vm.Vector3(-2.6, 520.9, -38.8),
  DistrictId.flutterPlaza => vm.Vector3(3.6, 6.4, 3.6),
  DistrictId.conferenceHall => vm.Vector3(-32.5, 8.2, 31.0),
  DistrictId.tradeOffSeesaw => vm.Vector3(-30.0, 7.2, 28.0),
};

/// Loads and instantiates official 3D `dash.glb` mascots across the scene.
abstract final class DashMascot {
  static const Color defaultBlue = Color(0xFF58C4F6);
  static const Color deepBlue = Color(0xFF2492E8);
  static const Color bellyWhite = Color(0xFFF8FAFC);
  static const Color beakBrown = Color(0xFF8C5A32);

  static Node? _cachedOfficialTemplate;
  static Future<Node?>? _loadingFuture;

  /// Loads `assets/models/dash.glb` once and caches its node hierarchy + skins.
  static Future<Node?> loadOfficialTemplate() {
    if (_cachedOfficialTemplate != null) {
      return Future<Node?>.value(_cachedOfficialTemplate);
    }
    return _loadingFuture ??= _loadInternal();
  }

  static Future<Node?> _loadInternal() async {
    try {
      final node = await Node.fromGlbAsset(
        'assets/models/dash.glb',
        maxTextureSize: 512,
      );
      _cachedOfficialTemplate = node;
      return node;
    } catch (error) {
      debugPrint('DashMascot: failed to load dash.glb ($error); using fallback.');
      return null;
    }
  }

  /// Instantiates a 3D Dash at [position] facing `+Z` (`rotY`), wearing an
  /// optional matte role-colored base disc [scarfColor] so agent roles stand out.
  static DashInstance create({
    String name = 'dash',
    vm.Vector3? position,
    double rotY = 0.0,
    double scale = 1.0,
    Color bodyColor = defaultBlue,
    Color wingColor = deepBlue,
    Color? scarfColor,
    Color haloColor = DeckPalette.cyan,
    bool withHalo = true,
    double phaseOffset = 0.0,
  }) {
    final pos = position ?? vm.Vector3.zero();
    final root = Node(
      name: name,
      localTransform: trs(
        pos,
        rotY: rotY,
        scale: vm.Vector3.all(scale),
      ),
    );
    final bodyPivot = Node(name: '${name}_body_pivot');
    root.add(bodyPivot);

    final modelHost = Node(name: '${name}_glb_host');
    bodyPivot.add(modelHost);

    final propAttach = Node(name: '${name}_prop_attach');
    bodyPivot.add(propAttach);

    // Lightweight geometric placeholder displayed only until `dash.glb` finishes loading.
    final fallbackVisual = Node(name: '${name}_fallback');
    final bodyMat = WorldShapes.pbr(bodyColor, metallic: 0.0, roughness: 0.72);
    final wingMat = WorldShapes.pbr(wingColor, metallic: 0.0, roughness: 0.70);
    final whiteMat = WorldShapes.pbr(bellyWhite, metallic: 0.0, roughness: 0.76);
    final beakMat = WorldShapes.pbr(beakBrown, metallic: 0.0, roughness: 0.64);

    fallbackVisual.add(
      WorldShapes.meshNode(
        name: '${name}_fb_body',
        geometry: SphereGeometry(radius: 1.0, segments: 14, rings: 10),
        material: bodyMat,
        position: vm.Vector3(0, 0.44, 0),
        scale: vm.Vector3(0.42, 0.42, 0.40),
      ),
    );
    fallbackVisual.add(
      WorldShapes.meshNode(
        name: '${name}_fb_belly',
        geometry: SphereGeometry(radius: 1.0, segments: 12, rings: 8),
        material: whiteMat,
        position: vm.Vector3(0, 0.36, 0.14),
        scale: vm.Vector3(0.28, 0.28, 0.28),
      ),
    );
    fallbackVisual.add(
      WorldShapes.meshNode(
        name: '${name}_fb_beak',
        geometry: SphereGeometry(radius: 1.0, segments: 10, rings: 8),
        material: beakMat,
        position: vm.Vector3(0, 0.50, 0.36),
        scale: vm.Vector3(0.07, 0.05, 0.08),
      ),
    );

    final leftWing = Node(
      name: '${name}_wing_L',
      localTransform: trs(vm.Vector3(0.36, 0.44, -0.02)),
    );
    leftWing.add(
      WorldShapes.meshNode(
        name: '${name}_wing_L_mesh',
        geometry: SphereGeometry(radius: 1.0, segments: 10, rings: 8),
        material: wingMat,
        position: vm.Vector3(0.05, -0.05, -0.02),
        scale: vm.Vector3(0.10, 0.18, 0.18),
      ),
    );
    fallbackVisual.add(leftWing);

    final rightWing = Node(
      name: '${name}_wing_R',
      localTransform: trs(vm.Vector3(-0.36, 0.44, -0.02)),
    );
    rightWing.add(
      WorldShapes.meshNode(
        name: '${name}_wing_R_mesh',
        geometry: SphereGeometry(radius: 1.0, segments: 10, rings: 8),
        material: wingMat,
        position: vm.Vector3(-0.05, -0.05, -0.02),
        scale: vm.Vector3(0.10, 0.18, 0.18),
      ),
    );
    fallbackVisual.add(rightWing);
    bodyPivot.add(fallbackVisual);

    // Subtle matte role-colored plinth disc under agent Dashes (zero clipping with rig).
    if (scarfColor != null) {
      root.add(
        WorldShapes.meshNode(
          name: '${name}_role_disc',
          geometry: CylinderGeometry(
            bottomRadius: 0.48,
            topRadius: 0.45,
            height: 0.04,
            radialSegments: 24,
          ),
          material: WorldShapes.pbr(scarfColor, metallic: 0.05, roughness: 0.55),
          position: vm.Vector3(0, 0.02, 0),
          shadowMode: ShadowCastingMode.off,
        ),
      );
    }

    Node? halo;
    if (withHalo) {
      halo = WorldShapes.meshNode(
        name: '${name}_active_ring',
        geometry: TorusGeometry(radius: 0.62, tubeRadius: 0.036, radialSegments: 28),
        material: WorldShapes.pbr(haloColor, metallic: 0.05, roughness: 0.4),
        position: vm.Vector3(0, 0.04, 0),
        shadowMode: ShadowCastingMode.off,
      )..visible = false;
      root.add(halo);
    }

    final instance = DashInstance(
      root: root,
      bodyPivot: bodyPivot,
      leftWing: leftWing,
      rightWing: rightWing,
      fallbackVisual: fallbackVisual,
      modelHost: modelHost,
      propAttach: propAttach,
      basePosition: pos.clone(),
      halo: halo,
      phaseOffset: phaseOffset,
    );

    if (_cachedOfficialTemplate case final cached?) {
      instance.attachOfficialModel(cached, phase: phaseOffset);
    }

    return instance;
  }
}
