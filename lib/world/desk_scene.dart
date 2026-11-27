import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart' show Color, Size;
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../talk/intro_slides.dart';
import '../theme/deck_theme.dart';
import 'dash_mascot.dart';
import 'math_helpers.dart';
import 'shapes.dart';
import 'shot.dart';

/// Rooftop presenter desk + 3D laptop overlooking ADK Runtime City, inspired
/// by `Rahiche/text-rendering-3d-slides` `v_desk.dart`.
///
/// The presentation opens locked squarely on the laptop's 16:9 screen showing
/// the 2D opening deck, then pulls back along a logarithmic curve to reveal
/// the entire 3D city below.
class DeskScene {
  DeskScene(Scene scene) {
    _build(scene);
  }

  static final vm.Vector3 deckOrigin = vm.Vector3(0, 14.0, 36.0);
  static const double _tableTopY = 0.82;
  static const double _screenW = 0.64;
  static const double _screenH = 0.36;
  static const double _lidTiltX = -0.14;

  static const double _fov0 = 30.0;
  static const double _fov1 = 44.0;
  static final vm.Vector3 _endEye = vm.Vector3(0, 26, 44);
  static final vm.Vector3 _endTarget = vm.Vector3(0, 3.0, 0);

  // World-space center & outward normal (+Z toward viewer) of the laptop screen.
  static final vm.Vector3 _screenLocal = vm.Vector3(0, _tableTopY + 0.21, -0.14);
  static final vm.Vector3 screenMid = deckOrigin + _screenLocal;
  static final vm.Vector3 screenFacing =
      vm.Quaternion.euler(0, _lidTiltX, 0).rotated(vm.Vector3(0, 0, 1)).normalized();

  late final UnlitMaterial _screenMaterial;
  late final DashInstance deskDash;
  bool _baked = false;

  /// Framing locked squarely on the 16:9 laptop screen (progress = 0.0).
  static Shot get screenLockShot => computeRevealShot(0.0);

  /// Destination aerial city framing at the end of the pull-back (progress = 1.0).
  static Shot get revealEndShot => computeRevealShot(1.0);

  /// Evaluates the logarithmic pull-back camera shot for [progress] in `[0, 1]`.
  static Shot computeRevealShot(double progress) {
    final e = smoothstep(0.0, 1.0, progress.clamp(0.0, 1.0));
    final d0 = (_screenH * 0.5) / math.tan(_fov0 * math.pi / 360.0);
    final away = _endEye - screenMid;
    final far = away.length;
    final awayDir = far > 1e-6 ? away / far : screenFacing;

    final w = smoothstep(0.15, 0.9, e);
    final dir = (screenFacing * (1.0 - w) + awayDir * w)..normalize();
    final dist = d0 * math.pow(far / d0, e);
    final eye = screenMid + dir * dist;
    final target = screenMid + (_endTarget - screenMid) * smoothstep(0.4, 1.0, e);
    final fov = _fov0 + (_fov1 - _fov0) * smoothstep(0.3, 1.0, e);

    return Shot(
      eye,
      target,
      fovDegrees: fov,
      drift: 0.3 * smoothstep(0.7, 1.0, e),
    );
  }

  void _build(Scene scene) {
    final root = Node(name: 'rooftop_desk')..position = deckOrigin.clone();
    scene.add(root);

    final woodMat = WorldShapes.pbr(
      const Color(0xFF7B5233),
      metallic: 0.08,
      roughness: 0.62,
    );
    final darkSteel = WorldShapes.pbr(
      const Color(0xFF1F242D),
      metallic: 0.72,
      roughness: 0.35,
    );
    final slateDeck = WorldShapes.darkSlab(
      const Color(0xFF151E30),
      metallic: 0.25,
      roughness: 0.58,
    );
    final laptopMetal = WorldShapes.pbr(
      const Color(0xFF94A3B8),
      metallic: 0.85,
      roughness: 0.25,
    );

    // Rooftop terrace deck & low architectural support tower beneath it.
    root.add(
      WorldShapes.meshNode(
        name: 'deck_tower_core',
        geometry: CuboidGeometry(vm.Vector3(3.6, 13.8, 3.6)),
        material: WorldShapes.darkSlab(const Color(0xFF0E1729)),
        position: vm.Vector3(0, -6.95, 0.2),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'deck_floor',
        geometry: CuboidGeometry(vm.Vector3(4.2, 0.12, 3.4)),
        material: slateDeck,
        position: vm.Vector3(0, -0.06, 0),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'deck_rim_glow',
        geometry: CuboidGeometry(vm.Vector3(4.24, 0.05, 0.06)),
        material: WorldShapes.glow(DeckPalette.cyan, strength: 1.8),
        position: vm.Vector3(0, 0.02, -1.68),
        shadowMode: ShadowCastingMode.off,
      ),
    );

    // Presenter desk (teak top + steel legs).
    root.add(
      WorldShapes.meshNode(
        name: 'desk_top',
        geometry: CuboidGeometry(vm.Vector3(1.5, 0.05, 0.84)),
        material: woodMat,
        position: vm.Vector3(0, _tableTopY - 0.025, 0),
      ),
    );
    for (final (lx, lz) in [(-0.65, -0.34), (0.65, -0.34), (-0.65, 0.34), (0.65, 0.34)]) {
      root.add(
        WorldShapes.meshNode(
          name: 'desk_leg_${lx}_$lz',
          geometry: CuboidGeometry(vm.Vector3(0.05, _tableTopY - 0.05, 0.05)),
          material: darkSteel,
          position: vm.Vector3(lx, (_tableTopY - 0.05) * 0.5, lz),
        ),
      );
    }

    // Coffee mug + notebook + presenter clicker on the table.
    root.add(
      WorldShapes.meshNode(
        name: 'coffee_mug',
        geometry: CylinderGeometry(
          bottomRadius: 0.044,
          topRadius: 0.044,
          height: 0.1,
          radialSegments: 20,
        ),
        material: WorldShapes.pbr(const Color(0xFFF1F5F9), roughness: 0.25),
        position: vm.Vector3(-0.48, _tableTopY + 0.05, 0.08),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'notebook',
        geometry: CuboidGeometry(vm.Vector3(0.18, 0.016, 0.24)),
        material: WorldShapes.pbr(const Color(0xFF1E3A5F), roughness: 0.7),
        position: vm.Vector3(0.46, _tableTopY + 0.008, 0.06),
        rotY: -0.2,
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'clicker',
        geometry: CuboidGeometry(vm.Vector3(0.04, 0.016, 0.12)),
        material: darkSteel,
        position: vm.Vector3(0.32, _tableTopY + 0.008, 0.2),
        rotY: 0.18,
      ),
    );

    // Mini Dash desk figurine sitting next to the laptop.
    deskDash = DashMascot.create(
      name: 'desk_dash',
      position: vm.Vector3(-0.46, _tableTopY, -0.14),
      rotY: 0.35,
      scale: 0.16,
    );
    root.add(deskDash.root);

    // Laptop base.
    root.add(
      WorldShapes.meshNode(
        name: 'laptop_base',
        geometry: CuboidGeometry(vm.Vector3(_screenW + 0.03, 0.018, 0.42)),
        material: laptopMetal,
        position: vm.Vector3(0, _tableTopY + 0.009, 0.07),
      ),
    );
    root.add(
      WorldShapes.meshNode(
        name: 'laptop_keyboard',
        geometry: CuboidGeometry(vm.Vector3(_screenW - 0.05, 0.004, 0.22)),
        material: darkSteel,
        position: vm.Vector3(0, _tableTopY + 0.019, 0.02),
      ),
    );

    // Laptop lid + upright 16:9 screen quad facing +Z toward the camera.
    final lid = Node(
      name: 'laptop_lid',
      localTransform: trs(_screenLocal, rotX: _lidTiltX),
    );
    lid.add(
      WorldShapes.meshNode(
        name: 'laptop_lid_shell',
        geometry: CuboidGeometry(vm.Vector3(_screenW + 0.03, _screenH + 0.03, 0.014)),
        material: laptopMetal,
        position: vm.Vector3(0, 0, -0.009),
      ),
    );

    _screenMaterial = UnlitMaterial()
      ..displayReferred = true
      ..baseColorFactor = vm.Vector4(1, 1, 1, 1);
    lid.add(
      Node(
        name: 'laptop_screen',
        mesh: Mesh(_buildScreenQuad(_screenW, _screenH), _screenMaterial),
      )..shadowCastingMode = ShadowCastingMode.off,
    );
    root.add(lid);
  }

  /// Renders the final 2D intro slide onto a 1600×900 GPU texture and binds it
  /// to the 3D laptop screen so the 2D→3D zoom-out transition is seamless.
  Future<void> bakeSlideTexture() async {
    if (_baked) return;
    _baked = true;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      const ui.Rect.fromLTWH(0, 0, 1600, 900),
    );
    IntroSlides.paint(
      canvas,
      const Size(1600, 900),
      IntroSlides.count - 1,
      999.0,
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(1600, 900);
    picture.dispose();
    try {
      final texture = await Texture2D.fromImage(
        image,
        opaque: true,
        sampling: const TextureSampling(
          mipmaps: false,
          addressMode: gpu.SamplerAddressMode.clampToEdge,
        ),
      );
      _screenMaterial.baseColorTexture = texture;
    } finally {
      image.dispose();
    }
  }

  /// Builds a +Z facing quad with upright UVs matching `flutter_scene`'s
  /// camera basis (screen-left = +X, screen-right = -X when looking -Z).
  static MeshGeometry _buildScreenQuad(double w, double h) {
    final hw = w * 0.5;
    final hh = h * 0.5;
    final positions = Float32List.fromList([
      hw, -hh, 0.0, // bottom-left on screen
      -hw, -hh, 0.0, // bottom-right on screen
      -hw, hh, 0.0, // top-right on screen
      hw, hh, 0.0, // top-left on screen
    ]);
    final normals = Float32List.fromList([
      0, 0, 1,
      0, 0, 1,
      0, 0, 1,
      0, 0, 1,
    ]);
    final texCoords = Float32List.fromList([
      0, 1,
      1, 1,
      1, 0,
      0, 0,
    ]);
    return MeshGeometry.fromArrays(
      positions: positions,
      normals: normals,
      texCoords: texCoords,
      indices: const [0, 3, 1, 3, 2, 1],
    );
  }
}
