import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/painting.dart'
    show
        Alignment,
        Canvas,
        Color,
        FontWeight,
        LinearGradient,
        Offset,
        Paint,
        PaintingStyle,
        Path,
        Radius,
        Rect,
        RRect,
        Size,
        TextDirection,
        TextPainter,
        TextSpan,
        TextStyle;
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
    const Color(0xFF7ACBF4),
    metallic: 0.05,
    roughness: 0.36,
  );
  final PhysicallyBasedMaterial facadeGlassGreen = _fallback(
    const Color(0xFF6ED9BE),
    metallic: 0.05,
    roughness: 0.36,
  );
  final PhysicallyBasedMaterial facadePanel = _fallback(
    const Color(0xFFFBF3E4),
    metallic: 0.03,
    roughness: 0.64,
  );
  final PhysicallyBasedMaterial facadeClad = _fallback(
    const Color(0xFFEE966E),
    metallic: 0.03,
    roughness: 0.68,
  );
  final PhysicallyBasedMaterial facadeStone = _fallback(
    const Color(0xFFF4CF78),
    metallic: 0.03,
    roughness: 0.72,
  );
  final PhysicallyBasedMaterial facadeTile = _fallback(
    const Color(0xFFF29FA6),
    metallic: 0.03,
    roughness: 0.66,
  );
  final PhysicallyBasedMaterial asphalt = _fallback(
    const Color(0xFF334155),
    metallic: 0.02,
    roughness: 0.86,
  );
  final PhysicallyBasedMaterial pavement = _fallback(
    const Color(0xFFF5E9D6),
    metallic: 0.02,
    roughness: 0.80,
  );
  final PhysicallyBasedMaterial plazaTiles = _fallback(
    const Color(0xFFF3E6D0),
    metallic: 0.02,
    roughness: 0.76,
  );
  final PhysicallyBasedMaterial grass = _fallback(
    const Color(0xFFE8F1FA),
    metallic: 0.02,
    roughness: 0.88,
  );

  /// Display-referred cartoon festival billboard material (`LIVE · INCHEON`).
  final UnlitMaterial liveIncheonBillboard = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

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

  /// Bakes procedural Cartoon / Cel-Shaded surface textures and window emissive
  /// masks onto every shared city material.
  Future<void> loadTextures() async {
    if (_loaded) return;
    _loaded = true;
    try {
      await Future.wait<void>(<Future<void>>[
        _applyCartoonAlbedo(
          facadeGlass,
          512,
          512,
          (c, s) => paintCartoonGlassFacade(
            c,
            s,
            glassSpec,
            glassBase: const Color(0xFF6BC7F2),
            skySlash: const Color(0xFFE0F5FF),
            mullion: const Color(0xFF233860),
            spandrel: const Color(0xFFFAF4EB),
          ),
          metallic: 0.05,
          roughness: 0.36,
        ),
        _applyCartoonAlbedo(
          facadeGlassGreen,
          512,
          512,
          (c, s) => paintCartoonGlassFacade(
            c,
            s,
            glassGreenSpec,
            glassBase: const Color(0xFF5FD3B8),
            skySlash: const Color(0xFFD7FFF2),
            mullion: const Color(0xFF1E4E4A),
            spandrel: const Color(0xFFF7F2E8),
          ),
          metallic: 0.05,
          roughness: 0.36,
        ),
        _applyCartoonAlbedo(
          facadePanel,
          512,
          512,
          (c, s) => paintCartoonWallFacade(
            c,
            s,
            panelSpec,
            wallColor: const Color(0xFFFBF3E4),
            seamColor: const Color(0xFFE0CBA8),
          ),
          metallic: 0.03,
          roughness: 0.64,
        ),
        _applyCartoonAlbedo(
          facadeClad,
          512,
          512,
          (c, s) => paintCartoonWallFacade(
            c,
            s,
            cladSpec,
            wallColor: const Color(0xFFEE966E),
            seamColor: const Color(0xFFCC704A),
          ),
          metallic: 0.03,
          roughness: 0.68,
        ),
        _applyCartoonAlbedo(
          facadeStone,
          512,
          512,
          (c, s) => paintCartoonWallFacade(
            c,
            s,
            stoneSpec,
            wallColor: const Color(0xFFF4CF78),
            seamColor: const Color(0xFFD4A74B),
          ),
          metallic: 0.03,
          roughness: 0.72,
        ),
        _applyCartoonAlbedo(
          facadeTile,
          512,
          512,
          (c, s) => paintCartoonWallFacade(
            c,
            s,
            tileSpec,
            wallColor: const Color(0xFFF29FA6),
            seamColor: const Color(0xFFD07A84),
          ),
          metallic: 0.03,
          roughness: 0.66,
        ),
        _attachWindowEmissiveMask(facadeGlass, glassSpec),
        _attachWindowEmissiveMask(facadeGlassGreen, glassGreenSpec),
        _attachWindowEmissiveMask(facadePanel, panelSpec),
        _attachWindowEmissiveMask(facadeClad, cladSpec),
        _attachWindowEmissiveMask(facadeStone, stoneSpec),
        _attachWindowEmissiveMask(facadeTile, tileSpec),
        _applyCartoonAlbedo(
          asphalt,
          256,
          256,
          paintCartoonAsphalt,
          metallic: 0.02,
          roughness: 0.86,
        ),
        _applyCartoonAlbedo(
          pavement,
          256,
          256,
          paintCartoonPlaza,
          metallic: 0.02,
          roughness: 0.80,
        ),
        _applyCartoonAlbedo(
          plazaTiles,
          256,
          256,
          paintCartoonPlaza,
          metallic: 0.02,
          roughness: 0.76,
        ),
        _applyCartoonAlbedo(
          grass,
          256,
          256,
          paintCartoonGrass,
          metallic: 0.02,
          roughness: 0.88,
        ),
        _bakeLiveIncheonBillboard(),
      ]);
      setNightGlow(_lastNightFactor);
    } catch (error) {
      debugPrint('CityPbrAssets: failed to load textures ($error)');
    }
  }

  Future<void> _bakeLiveIncheonBillboard() async {
    final tex = await _bakeProceduralTexture(
      1024,
      384,
      paintLiveIncheonBillboard,
      sampling: const TextureSampling(
        mipmaps: false,
        addressMode: gpu.SamplerAddressMode.clampToEdge,
      ),
    );
    liveIncheonBillboard.baseColorTexture = tex;
  }

  static Future<void> _applyCartoonAlbedo(
    PhysicallyBasedMaterial mat,
    int width,
    int height,
    void Function(Canvas canvas, Size size) painter, {
    double metallic = 0.04,
    double roughness = 0.68,
  }) async {
    final tex = await _bakeProceduralTexture(width, height, painter);
    mat
      ..baseColorTexture = tex
      ..baseColorFactor = vm.Vector4(1.0, 1.0, 1.0, 1.0)
      ..normalTexture = null
      ..metallicRoughnessTexture = null
      ..occlusionTexture = null
      ..metallicFactor = metallic
      ..roughnessFactor = roughness;
  }

  static Future<Texture2D> _bakeProceduralTexture(
    int width,
    int height,
    void Function(Canvas canvas, Size size) painter, {
    TextureSampling sampling = _repeatSampling,
  }) async {
    final size = Size(width.toDouble(), height.toDouble());
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Offset.zero & size);
    painter(canvas, size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    picture.dispose();
    try {
      return await Texture2D.fromImage(
        image,
        content: TextureContent.color,
        sampling: sampling,
        opaque: true,
      );
    } finally {
      image.dispose();
    }
  }

  /// Paints a cel-shaded glass curtain-wall facade with bold diagonal sky
  /// reflection slashes and crisp dark-navy mullions aligned to [spec].
  static void paintCartoonGlassFacade(
    Canvas canvas,
    Size size,
    FacadeWindowSpec spec, {
    required Color glassBase,
    required Color skySlash,
    required Color mullion,
    required Color spandrel,
  }) {
    canvas.drawRect(Offset.zero & size, Paint()..color = glassBase);

    // Bold diagonal anime sky reflection bands across the glass wall.
    final slashPaint = Paint()..color = skySlash.withValues(alpha: 0.72);
    for (final (x0, w) in const [(0.05, 0.14), (0.36, 0.09), (0.64, 0.16)]) {
      final path = Path()
        ..moveTo(size.width * x0, 0)
        ..lineTo(size.width * (x0 + w), 0)
        ..lineTo(size.width * (x0 + w - 0.24), size.height)
        ..lineTo(size.width * (x0 - 0.24), size.height)
        ..close();
      canvas.drawPath(path, slashPaint);
    }

    final cellW = size.width / spec.cols;
    final cellH = size.height / spec.rows;
    final mullionPaint = Paint()..color = mullion;
    final spandrelPaint = Paint()..color = spandrel;

    for (var r = 0; r < spec.rows; r++) {
      final top = r * cellH;
      final spandrelTop = top + cellH * spec.yMax;
      final spandrelH = (r + 1) * cellH - spandrelTop;
      if (spandrelH > 0.5) {
        canvas.drawRect(
          Rect.fromLTWH(0, spandrelTop, size.width, spandrelH),
          spandrelPaint,
        );
      }
      canvas.drawRect(Rect.fromLTWH(0, top, size.width, 2.5), mullionPaint);
    }
    for (var c = 0; c < spec.cols; c++) {
      canvas.drawRect(
        Rect.fromLTWH(c * cellW, 0, 2.5, size.height),
        mullionPaint,
      );
    }
  }

  /// Paints a clean flat-toned cartoon architectural facade with cream window
  /// trims, varied webtoon panes, and dark ink frames aligned to [spec].
  static void paintCartoonWallFacade(
    Canvas canvas,
    Size size,
    FacadeWindowSpec spec, {
    required Color wallColor,
    required Color seamColor,
  }) {
    canvas.drawRect(Offset.zero & size, Paint()..color = wallColor);
    final cellW = size.width / spec.cols;
    final cellH = size.height / spec.rows;
    final seamPaint = Paint()..color = seamColor;
    final corniceShadowPaint = Paint()
      ..color = const Color(0xFF1E293B).withValues(alpha: 0.10);
    final trimPaint = Paint()..color = const Color(0xFFFFFBF4);
    final skyPanePaint = Paint()..color = const Color(0xFF70B5DB);
    final slatePanePaint = Paint()..color = const Color(0xFF4B6480);
    final blindPanePaint = Paint()..color = const Color(0xFFFDE8BE);
    final shinePaint = Paint()..color = const Color(0xFFEAF7FF);
    final framePaint = Paint()
      ..color = const Color(0xFF1F2437)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (var r = 0; r < spec.rows; r++) {
      final seamY = r * cellH;
      canvas.drawRect(
        Rect.fromLTWH(0, seamY, size.width, 3.5),
        seamPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH(0, seamY + 3.5, size.width, 2.0),
        corniceShadowPaint,
      );
      for (var c = 0; c < spec.cols; c++) {
        final rect = Rect.fromLTRB(
          c * cellW + cellW * spec.xMin,
          r * cellH + cellH * spec.yMin,
          c * cellW + cellW * spec.xMax,
          r * cellH + cellH * spec.yMax,
        );
        canvas.drawRect(rect.inflate(2.5), trimPaint);
        final hash = (r * 31 + c * 17 + spec.seed) % 9;
        final panePaint = switch (hash) {
          0 || 4 => blindPanePaint,
          2 || 6 || 8 => slatePanePaint,
          _ => skyPanePaint,
        };
        canvas.drawRect(rect, panePaint);
        final shine = Path()
          ..moveTo(rect.left, rect.top)
          ..lineTo(rect.left + rect.width * 0.42, rect.top)
          ..lineTo(rect.left, rect.top + rect.height * 0.54)
          ..close();
        canvas.drawPath(shine, shinePaint);
        canvas.drawRect(rect, framePaint);
      }
    }
  }

  /// Paints snowy winter turf with deep glacial-white snowbanks and frosted pine peeking through.
  static void paintCartoonGrass(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFF4F9FE));
    const cols = 4;
    const rows = 4;
    final cw = size.width / cols;
    final ch = size.height / rows;
    const palette = <Color>[
      Color(0xFFF7FBFF),
      Color(0xFFEDF5FC),
      Color(0xFFE4EFFA),
      Color(0xFFD6E7EB),
    ];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final idx = (r * 3 + c * 5) % palette.length;
        canvas.drawRect(
          Rect.fromLTWH(c * cw, r * ch, cw, ch),
          Paint()..color = palette[idx],
        );
      }
    }
    final driftPaint = Paint()..color = const Color(0xE8FFFFFF);
    for (final rect in <Rect>[
      Rect.fromLTWH(size.width * 0.04, size.height * 0.08, cw * 1.65, ch * 1.3),
      Rect.fromLTWH(size.width * 0.44, size.height * 0.05, cw * 1.75, ch * 1.35),
      Rect.fromLTWH(size.width * 0.14, size.height * 0.50, cw * 1.80, ch * 1.3),
      Rect.fromLTWH(size.width * 0.52, size.height * 0.54, cw * 1.65, ch * 1.35),
      Rect.fromLTWH(size.width * 0.30, size.height * 0.28, cw * 1.35, ch * 1.1),
    ]) {
      canvas.drawOval(rect, driftPaint);
    }
  }

  /// Paints crisp winter frost-stone plaza/sidewalk tiles with abundant accumulated snow patches.
  static void paintCartoonPlaza(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFF5F9FD));
    final alt = Paint()..color = const Color(0xFFEAF1F8);
    final grout = Paint()..color = const Color(0xFFC5D1DE);
    final snowHeavy = Paint()..color = const Color(0xEBF9FCFF);
    final snowSoft = Paint()..color = const Color(0xD4F1F8FF);
    const cols = 4;
    const rows = 4;
    final cw = size.width / cols;
    final ch = size.height / rows;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if ((r + c).isOdd) {
          canvas.drawRect(Rect.fromLTWH(c * cw, r * ch, cw, ch), alt);
        }
        if ((r + c) % 2 == 0) {
          canvas.drawOval(
            Rect.fromLTWH(c * cw + 2, r * ch + 2, cw * 0.78, ch * 0.65),
            snowHeavy,
          );
        } else if ((r * 3 + c) % 3 == 0) {
          canvas.drawOval(
            Rect.fromLTWH(c * cw + cw * 0.15, r * ch + ch * 0.18, cw * 0.68, ch * 0.58),
            snowSoft,
          );
        }
        canvas.drawRect(Rect.fromLTWH(0, r * ch, size.width, 2.0), grout);
      }
      canvas.drawRect(Rect.fromLTWH(r * cw, 0, 2.0, size.height), grout);
    }
  }

  /// Paints clean matte cool-slate cartoon asphalt road surface with snowy curb edges.
  static void paintCartoonAsphalt(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF344256));
    final band = Paint()..color = const Color(0xFF3E4E65);
    canvas.drawRect(Rect.fromLTWH(0, size.height * 0.25, size.width, 6), band);
    canvas.drawRect(Rect.fromLTWH(0, size.height * 0.72, size.width, 6), band);
    final curbSnow = Paint()..color = const Color(0xCCF4F9FF);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.07), curbSnow);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.93, size.width, size.height * 0.07),
      curbSnow,
    );
  }

  /// Paints the graphic purple-striped `LIVE · INCHEON` cartoon billboard.
  static void paintLiveIncheonBillboard(Canvas c, Size size) {
    final w = size.width;
    final h = size.height;

    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFF111827));

    // Bold diagonal purple stripes framing the outer border.
    final purple = Paint()..color = const Color(0xFF9333EA);
    const stripeW = 28.0;
    for (var x = -h; x < w + h; x += stripeW * 2) {
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + stripeW, 0)
        ..lineTo(x + stripeW - h * 0.42, h)
        ..lineTo(x - h * 0.42, h)
        ..close();
      c.drawPath(path, purple);
    }

    // Inner off-white comic sign face with crisp dark outline.
    final inner = RRect.fromRectAndRadius(
      Rect.fromLTWH(34, 30, w - 68, h - 60),
      const Radius.circular(14),
    );
    c.drawRRect(inner, Paint()..color = const Color(0xFFF5F3EE));
    c.drawRRect(
      inner,
      Paint()
        ..color = const Color(0xFF111827)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0,
    );

    // LIVE red indicator + headline text.
    c.drawCircle(const Offset(96, 86), 11, Paint()..color = const Color(0xFFEF4444));
    _paintBillboardText(
      c,
      'LIVE',
      const Offset(118, 66),
      32,
      const Color(0xFF111827),
      FontWeight.w900,
    );
    _paintBillboardText(
      c,
      'INCHEON',
      const Offset(84, 108),
      138,
      const Color(0xFF111827),
      FontWeight.w900,
    );
    _paintBillboardText(
      c,
      'GDG DEVFEST 2026  ·  ADK DART LIVE CITY',
      const Offset(90, 278),
      28,
      const Color(0xFF4F46E5),
      FontWeight.w800,
    );
  }

  static void _paintBillboardText(
    Canvas canvas,
    String text,
    Offset offset,
    double size,
    Color color,
    FontWeight weight,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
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
