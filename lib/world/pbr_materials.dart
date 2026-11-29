import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/painting.dart'
    show Alignment, Canvas, Color, LinearGradient, Offset, Paint, Rect, Size;
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'math_helpers.dart';

/// Normalized per-cell window layout and night-glow profile matching a repeating
/// `facade_*` PBR texture triplet so night emissive masks align strictly inside glass panes.
class FacadeWindowSpec {
  const FacadeWindowSpec({
    required this.id,
    required this.cols,
    required this.rows,
    required this.xMin,
    required this.xMax,
    required this.yMin,
    required this.yMax,
    required this.hasCenterMullion,
    required this.litRatio,
    required this.seed,
    required this.suiteGrouping,
    required this.palette,
    required this.maxStrength,
  });

  final String id;
  final int cols;
  final int rows;
  final double xMin;
  final double xMax;
  final double yMin;
  final double yMax;
  final bool hasCenterMullion;
  final double litRatio;
  final int seed;
  final int suiteGrouping;
  final List<Color> palette;
  final double maxStrength;
}

/// Shared Poly Haven CC0 PBR surface materials (`Albedo + Normal + ARM`)
/// loaded once and reused across every street, plaza, and building facade.
class CityPbrAssets {
  CityPbrAssets();

  static const TextureSampling _repeatSampling = TextureSampling(
    mipmaps: true,
    addressMode: gpu.SamplerAddressMode.repeat,
  );

  static const FacadeWindowSpec glassSpec = FacadeWindowSpec(
    id: 'facade_glass',
    cols: 8,
    rows: 8,
    xMin: 0.045,
    xMax: 0.955,
    yMin: 0.045,
    yMax: 0.745,
    hasCenterMullion: false,
    litRatio: 0.42,
    seed: 101,
    suiteGrouping: 2,
    palette: <Color>[
      Color(0xFFFFF0D4),
      Color(0xFFFFD999),
      Color(0xFFEEF5FF),
      Color(0xFFBEE4FF),
    ],
    maxStrength: 1.45,
  );

  static const FacadeWindowSpec glassGreenSpec = FacadeWindowSpec(
    id: 'facade_glass_green',
    cols: 8,
    rows: 8,
    xMin: 0.045,
    xMax: 0.955,
    yMin: 0.045,
    yMax: 0.745,
    hasCenterMullion: false,
    litRatio: 0.40,
    seed: 202,
    suiteGrouping: 2,
    palette: <Color>[
      Color(0xFFE4F6FF),
      Color(0xFFBAE8FF),
      Color(0xFFFFE3B3),
      Color(0xFFFFF4E0),
    ],
    maxStrength: 1.40,
  );

  static const FacadeWindowSpec panelSpec = FacadeWindowSpec(
    id: 'facade_panel',
    cols: 8,
    rows: 8,
    xMin: 0.110,
    xMax: 0.885,
    yMin: 0.110,
    yMax: 0.720,
    hasCenterMullion: true,
    litRatio: 0.34,
    seed: 303,
    suiteGrouping: 1,
    palette: <Color>[
      Color(0xFFFFE2B0),
      Color(0xFFFFD28C),
      Color(0xFFF2F6FF),
    ],
    maxStrength: 1.30,
  );

  static const FacadeWindowSpec cladSpec = FacadeWindowSpec(
    id: 'facade_clad',
    cols: 16,
    rows: 8,
    xMin: 0.060,
    xMax: 0.940,
    yMin: 0.255,
    yMax: 0.660,
    hasCenterMullion: false,
    litRatio: 0.36,
    seed: 404,
    suiteGrouping: 3,
    palette: <Color>[
      Color(0xFFFFE4B5),
      Color(0xFFFFF2DA),
      Color(0xFFD6ECFF),
    ],
    maxStrength: 1.25,
  );

  static const FacadeWindowSpec stoneSpec = FacadeWindowSpec(
    id: 'facade_stone',
    cols: 8,
    rows: 8,
    xMin: 0.250,
    xMax: 0.742,
    yMin: 0.110,
    yMax: 0.755,
    hasCenterMullion: true,
    litRatio: 0.30,
    seed: 505,
    suiteGrouping: 1,
    palette: <Color>[
      Color(0xFFFFDB9E),
      Color(0xFFFFC97D),
      Color(0xFFFFF0D6),
    ],
    maxStrength: 1.20,
  );

  static const FacadeWindowSpec tileSpec = FacadeWindowSpec(
    id: 'facade_tile',
    cols: 8,
    rows: 8,
    xMin: 0.220,
    xMax: 0.772,
    yMin: 0.172,
    yMax: 0.656,
    hasCenterMullion: true,
    litRatio: 0.34,
    seed: 606,
    suiteGrouping: 1,
    palette: <Color>[
      Color(0xFFFFE3B2),
      Color(0xFFFFD18A),
      Color(0xFFE6F1FF),
    ],
    maxStrength: 1.30,
  );

  /// Ordered specs for all 6 architectural building facade materials.
  static const List<FacadeWindowSpec> facadeWindowSpecs = <FacadeWindowSpec>[
    glassSpec,
    glassGreenSpec,
    panelSpec,
    cladSpec,
    stoneSpec,
    tileSpec,
  ];

  final PhysicallyBasedMaterial facadeGlass = _fallback(
    const Color(0xFF3E617C),
    metallic: 0.55,
    roughness: 0.22,
  );
  final PhysicallyBasedMaterial facadeGlassGreen = _fallback(
    const Color(0xFF47727D),
    metallic: 0.55,
    roughness: 0.22,
  );
  final PhysicallyBasedMaterial facadePanel = _fallback(
    const Color(0xFFD5DADF),
    roughness: 0.55,
  );
  final PhysicallyBasedMaterial facadeClad = _fallback(
    const Color(0xFFE7E2D8),
    roughness: 0.65,
  );
  final PhysicallyBasedMaterial facadeStone = _fallback(
    const Color(0xFFDCD5CA),
    roughness: 0.78,
  );
  final PhysicallyBasedMaterial facadeTile = _fallback(
    const Color(0xFFE4E6E8),
    roughness: 0.70,
  );
  final PhysicallyBasedMaterial asphalt = _fallback(
    const Color(0xFF262C35),
    roughness: 0.88,
  );
  final PhysicallyBasedMaterial pavement = _fallback(
    const Color(0xFFE1DFD8),
    roughness: 0.84,
  );
  final PhysicallyBasedMaterial plazaTiles = _fallback(
    const Color(0xFFE5DFD5),
    roughness: 0.76,
  );
  final PhysicallyBasedMaterial grass = _fallback(
    const Color(0xFF537846),
    roughness: 0.92,
  );

  double _lastNightFactor = 0.0;

  /// Adds crisp masked interior window glow to skyscraper & urban facades at dusk/night.
  void setNightGlow(double nightFactor) {
    final n = nightFactor.clamp(0.0, 1.0);
    _lastNightFactor = n;
    final glow = smoothstep(0.08, 1.0, n);
    _applyFacadeNightGlow(facadeGlass, glassSpec.maxStrength * glow);
    _applyFacadeNightGlow(facadeGlassGreen, glassGreenSpec.maxStrength * glow);
    _applyFacadeNightGlow(facadePanel, panelSpec.maxStrength * glow);
    _applyFacadeNightGlow(facadeClad, cladSpec.maxStrength * glow);
    _applyFacadeNightGlow(facadeStone, stoneSpec.maxStrength * glow);
    _applyFacadeNightGlow(facadeTile, tileSpec.maxStrength * glow);
  }

  static void _applyFacadeNightGlow(
    PhysicallyBasedMaterial mat,
    double strength,
  ) {
    // Never emit uniform solid color over walls when the window mask texture is absent.
    if (mat.emissiveTexture == null) {
      mat.emissiveStrength = 0.0;
      return;
    }
    mat
      ..emissiveFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0)
      ..emissiveStrength = strength;
  }

  bool _loaded = false;

  /// All 6 architectural building facade materials in visual variety order.
  List<PhysicallyBasedMaterial> get facades => <PhysicallyBasedMaterial>[
    facadeGlass,
    facadePanel,
    facadeClad,
    facadeStone,
    facadeTile,
    facadeGlassGreen,
  ];

  static PhysicallyBasedMaterial _fallback(
    Color c, {
    double metallic = 0.04,
    double roughness = 0.72,
  }) => PhysicallyBasedMaterial()
    ..baseColorFactor = linColor(c, 1.0)
    ..metallicFactor = metallic
    ..roughnessFactor = roughness;

  /// Uploads all PBR texture triplets and window emissive masks onto the shared materials.
  Future<void> loadTextures() async {
    if (_loaded) return;
    _loaded = true;
    try {
      await Future.wait<void>(<Future<void>>[
        _applyTriplet(facadeGlass, 'facade_glass', tint: vm.Vector4(0.92, 0.96, 1.0, 1.0)),
        _applyTriplet(facadeGlassGreen, 'facade_glass', tint: vm.Vector4(0.84, 0.94, 0.92, 1.0)),
        _applyTriplet(facadePanel, 'facade_panel'),
        _applyTriplet(facadeClad, 'facade_clad', tint: vm.Vector4(0.97, 0.96, 0.93, 1.0)),
        _applyTriplet(facadeStone, 'facade_stone'),
        _applyTriplet(facadeTile, 'facade_tile'),
        _attachWindowEmissiveMask(facadeGlass, glassSpec),
        _attachWindowEmissiveMask(facadeGlassGreen, glassGreenSpec),
        _attachWindowEmissiveMask(facadePanel, panelSpec),
        _attachWindowEmissiveMask(facadeClad, cladSpec),
        _attachWindowEmissiveMask(facadeStone, stoneSpec),
        _attachWindowEmissiveMask(facadeTile, tileSpec),
        _applyTriplet(
          asphalt,
          'asphalt',
          tint: vm.Vector4(0.36, 0.39, 0.44, 1.0),
          normalScale: 1.2,
        ),
        _applyTriplet(pavement, 'pavement', tint: vm.Vector4(0.98, 0.97, 0.95, 1.0)),
        _applyTriplet(plazaTiles, 'plaza_tiles'),
        _applyTriplet(
          grass,
          'grass',
          tint: vm.Vector4(0.74, 0.88, 0.60, 1.0),
          normalScale: 1.0,
        ),
      ]);
      setNightGlow(_lastNightFactor);
    } catch (error) {
      debugPrint('CityPbrAssets: failed to load textures ($error)');
    }
  }

  static Future<void> _attachWindowEmissiveMask(
    PhysicallyBasedMaterial mat,
    FacadeWindowSpec spec,
  ) async {
    mat.emissiveTexture = await _bakeWindowEmissiveTexture(spec);
  }

  static Future<Texture2D> _bakeWindowEmissiveTexture(
    FacadeWindowSpec spec, {
    int textureSize = 512,
  }) async {
    final size = Size(textureSize.toDouble(), textureSize.toDouble());
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Offset.zero & size);
    paintWindowEmissiveMask(canvas, size, spec);
    final picture = recorder.endRecording();
    final image = await picture.toImage(textureSize, textureSize);
    picture.dispose();
    try {
      return await Texture2D.fromImage(
        image,
        content: TextureContent.color,
        sampling: _repeatSampling,
        opaque: true,
      );
    } finally {
      image.dispose();
    }
  }

  /// Paints a tiled night-window emissive mask onto [canvas] with pure black walls,
  /// mullions, spandrels, and unlit bays, lighting only selected interior window panes.
  static void paintWindowEmissiveMask(
    Canvas canvas,
    Size size,
    FacadeWindowSpec spec,
  ) {
    final blackPaint = Paint()..color = const Color(0xFF000000);
    canvas.drawRect(Offset.zero & size, blackPaint);

    final rng = math.Random(spec.seed);
    final cellW = size.width / spec.cols;
    final cellH = size.height / spec.rows;
    final maxSuite = math.max(1, spec.suiteGrouping);

    for (var r = 0; r < spec.rows; r++) {
      var c = 0;
      while (c < spec.cols) {
        final span = maxSuite == 1 ? 1 : math.min(spec.cols - c, 1 + rng.nextInt(maxSuite));
        final suiteLit = rng.nextDouble() < spec.litRatio;
        final suiteColor = spec.palette[rng.nextInt(spec.palette.length)];

        for (var k = 0; k < span; k++) {
          final col = c + k;
          // Allow slight room-by-room variation within an occupied suite.
          final bayLit = suiteLit && rng.nextDouble() < 0.88;
          if (!bayLit) {
            rng.nextDouble();
            continue;
          }

          final isNormalBright = rng.nextDouble() < 0.70;
          final baseAlpha = isNormalBright
              ? 0.72 + rng.nextDouble() * 0.28
              : 0.28 + rng.nextDouble() * 0.24;

          final baseColor = rng.nextDouble() < 0.82
              ? suiteColor
              : spec.palette[rng.nextInt(spec.palette.length)];

          final cellLeft = col * cellW;
          final cellTop = r * cellH;
          final paneRect = Rect.fromLTRB(
            cellLeft + cellW * spec.xMin,
            cellTop + cellH * spec.yMin,
            cellLeft + cellW * spec.xMax,
            cellTop + cellH * spec.yMax,
          );

          final topColor = _scaleColor(baseColor, baseAlpha);
          final bottomColor = _scaleColor(baseColor, baseAlpha * 0.68);
          final panePaint = Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[topColor, bottomColor],
            ).createShader(paneRect);
          canvas.drawRect(paneRect, panePaint);

          if (rng.nextDouble() < 0.18) {
            final blindFraction = 0.24 + rng.nextDouble() * 0.10;
            final blindOpacity = 0.65 + rng.nextDouble() * 0.15;
            final blindRect = Rect.fromLTWH(
              paneRect.left,
              paneRect.top,
              paneRect.width,
              paneRect.height * blindFraction,
            );
            canvas.drawRect(
              blindRect,
              Paint()..color = Color.fromRGBO(0, 0, 0, blindOpacity),
            );
          }

          if (spec.hasCenterMullion) {
            final mullionRect = Rect.fromLTRB(
              cellLeft + cellW * 0.475,
              paneRect.top,
              cellLeft + cellW * 0.525,
              paneRect.bottom,
            );
            canvas.drawRect(mullionRect, blackPaint);
          }
        }

        c += span;
      }
    }
  }

  static Color _scaleColor(Color c, double factor) {
    final s = factor.clamp(0.0, 1.0);
    return Color.fromARGB(
      255,
      ((c.r * 255.0) * s).round().clamp(0, 255),
      ((c.g * 255.0) * s).round().clamp(0, 255),
      ((c.b * 255.0) * s).round().clamp(0, 255),
    );
  }

  static Future<void> _applyTriplet(
    PhysicallyBasedMaterial mat,
    String name, {
    vm.Vector4? tint,
    double normalScale = 1.0,
  }) async {
    final (albedo, normal, arm) = await (
      Texture2D.fromAsset(
        'assets/textures/${name}_albedo.jpg',
        content: TextureContent.color,
        sampling: _repeatSampling,
      ),
      Texture2D.fromAsset(
        'assets/textures/${name}_normal.jpg',
        content: TextureContent.normal,
        sampling: _repeatSampling,
      ),
      Texture2D.fromAsset(
        'assets/textures/${name}_arm.jpg',
        content: TextureContent.data,
        sampling: _repeatSampling,
      ),
    ).wait;

    mat
      ..baseColorTexture = albedo
      ..baseColorFactor = tint ?? vm.Vector4(1.0, 1.0, 1.0, 1.0)
      ..normalTexture = normal
      ..normalScale = normalScale
      ..metallicRoughnessTexture = arm
      ..metallicFactor = 1.0
      ..roughnessFactor = 1.0
      ..occlusionTexture = arm
      ..occlusionStrength = 1.0;
  }
}

/// Builds a 4-walled architectural building shaft (`w x h x d`) standing on `y = 0`
/// with world-scaled repeating UVs matching `8 x 8` bay facade textures (`1.7m x 2.6m` bays).
MeshGeometry tiledFacadeBox(
  double w,
  double h,
  double d, {
  double tileW = 13.6,
  double tileH = 20.8,
  double uOffset = 0.0,
  double vOffset = 0.0,
}) {
  final hw = w * 0.5;
  final hd = d * 0.5;
  final uW = w / tileW;
  final uD = d / tileW;
  final vH = h / tileH;

  final positions = <double>[];
  final normals = <double>[];
  final uvs = <double>[];
  final indices = <int>[];

  void addQuad(
    vm.Vector3 p0,
    vm.Vector3 p1,
    vm.Vector3 p2,
    vm.Vector3 p3,
    vm.Vector3 n,
    double uMax,
    double vMax,
  ) {
    final base = positions.length ~/ 3;
    for (final p in [p0, p1, p2, p3]) {
      positions.addAll([p.x, p.y, p.z]);
      normals.addAll([n.x, n.y, n.z]);
    }
    // v = 0 at top of texture so top window rows align upright.
    uvs.addAll([
      uOffset, vOffset + vMax,
      uOffset + uMax, vOffset + vMax,
      uOffset + uMax, vOffset,
      uOffset, vOffset,
    ]);
    indices.addAll([base, base + 1, base + 2, base, base + 2, base + 3]);
  }

  // +Z front face.
  addQuad(
    vm.Vector3(-hw, 0, hd),
    vm.Vector3(hw, 0, hd),
    vm.Vector3(hw, h, hd),
    vm.Vector3(-hw, h, hd),
    vm.Vector3(0, 0, 1),
    uW,
    vH,
  );
  // -Z back face.
  addQuad(
    vm.Vector3(hw, 0, -hd),
    vm.Vector3(-hw, 0, -hd),
    vm.Vector3(-hw, h, -hd),
    vm.Vector3(hw, h, -hd),
    vm.Vector3(0, 0, -1),
    uW,
    vH,
  );
  // +X right face.
  addQuad(
    vm.Vector3(hw, 0, hd),
    vm.Vector3(hw, 0, -hd),
    vm.Vector3(hw, h, -hd),
    vm.Vector3(hw, h, hd),
    vm.Vector3(1, 0, 0),
    uD,
    vH,
  );
  // -X left face.
  addQuad(
    vm.Vector3(-hw, 0, -hd),
    vm.Vector3(-hw, 0, hd),
    vm.Vector3(-hw, h, hd),
    vm.Vector3(-hw, h, -hd),
    vm.Vector3(-1, 0, 0),
    uD,
    vH,
  );

  return MeshGeometry.fromArrays(
    positions: Float32List.fromList(positions),
    normals: Float32List.fromList(normals),
    texCoords: Float32List.fromList(uvs),
    indices: indices,
  );
}

/// Builds a horizontal `+Y`-facing quad (`w x d`) at `y = 0` with tiled UVs.
MeshGeometry tiledFlatRect(
  double w,
  double d, {
  double tileW = 4.0,
  double tileD = 4.0,
}) {
  final hw = w * 0.5;
  final hd = d * 0.5;
  final uMax = w / tileW;
  final vMax = d / tileD;
  return MeshGeometry.fromArrays(
    positions: Float32List.fromList([
      -hw, 0.0, hd,
      hw, 0.0, hd,
      hw, 0.0, -hd,
      -hw, 0.0, -hd,
    ]),
    normals: Float32List.fromList([
      0, 1, 0,
      0, 1, 0,
      0, 1, 0,
      0, 1, 0,
    ]),
    texCoords: Float32List.fromList([
      0.0, vMax,
      uMax, vMax,
      uMax, 0.0,
      0.0, 0.0,
    ]),
    indices: const [0, 1, 2, 0, 2, 3],
  );
}

/// Builds a horizontal `+Y`-facing circular disc with planar tiled UVs.
MeshGeometry tiledFlatDisc(
  double radius, {
  double tileSize = 4.0,
  int segments = 48,
}) {
  final positions = <double>[0.0, 0.0, 0.0];
  final normals = <double>[0.0, 1.0, 0.0];
  final uvs = <double>[0.0, 0.0];
  final indices = <int>[];

  for (var i = 0; i <= segments; i++) {
    final a = i * (2 * math.pi / segments);
    final x = math.cos(a) * radius;
    final z = math.sin(a) * radius;
    positions.addAll([x, 0.0, z]);
    normals.addAll([0.0, 1.0, 0.0]);
    uvs.addAll([x / tileSize, z / tileSize]);
  }
  for (var i = 1; i <= segments; i++) {
    indices.addAll([0, i + 1, i]);
  }

  return MeshGeometry.fromArrays(
    positions: Float32List.fromList(positions),
    normals: Float32List.fromList(normals),
    texCoords: Float32List.fromList(uvs),
    indices: indices,
  );
}
