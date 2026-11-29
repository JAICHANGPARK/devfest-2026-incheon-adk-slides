import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'flutter_phone_app.dart';

/// Drives the live 3D billboard in Section `04` (`tools_foundry`) showing the
/// active `FunctionCall -> Runner Exec -> FunctionResponse` pipeline stage in
/// real time.
class ToolPipelineDisplay {
  ToolPipelineDisplay();

  static const int texWidth = 420;
  static const int texHeight = 280;
  static const double cycleSeconds = 3.6;

  final UnlitMaterial screenMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  double _elapsed = 0.0;
  int _stage = 0;
  int _renderedStage = -1;
  bool _dirty = true;
  bool _baking = false;

  /// Active Tool Calling stage (`0 = FunctionCall`, `1 = Runner Exec`, `2 = FunctionResponse`).
  int get stage => _stage;

  /// Advances the 3-stage Tool pipeline animation clock by [dt] seconds.
  ({int stage, double stageProgress}) step(double dt, {bool active = true}) {
    if (!active) {
      return (stage: _stage, stageProgress: 0.0);
    }

    _elapsed += dt;
    final cyclePos = _elapsed % cycleSeconds;
    final nextStage = (cyclePos / 1.2).floor().clamp(0, 2);
    final stageProgress = ((cyclePos % 1.2) / 1.2).clamp(0.0, 1.0);

    _stage = nextStage;
    if (_stage != _renderedStage) {
      _dirty = true;
    }

    return (stage: _stage, stageProgress: stageProgress);
  }

  /// Re-bakes the live terminal pipeline screen when [stage] changes.
  Future<void> syncTextureIfNeeded({bool force = false}) async {
    if (_baking) return;
    if (!force && !_dirty && _renderedStage == _stage) return;

    _baking = true;
    final targetStage = _stage;
    _dirty = false;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      Rect.fromLTWH(0, 0, texWidth.toDouble(), texHeight.toDouble()),
    );
    paintPipelineScreen(
      canvas,
      Size(texWidth.toDouble(), texHeight.toDouble()),
      activeStage: targetStage,
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(texWidth, texHeight);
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
      screenMaterial.baseColorTexture = texture;
      _renderedStage = targetStage;
    } finally {
      image.dispose();
      _baking = false;
    }

    if (_stage != _renderedStage) {
      _dirty = true;
    }
  }

  /// Builds a `+Z`-facing screen quad matching `flutter_scene`'s north-facing camera basis.
  static MeshGeometry buildScreenQuad(double w, double h) =>
      FlutterPhoneAppDisplay.buildScreenQuad(w, h);

  /// Paints the high-contrast 3-stage `InMemoryRunner · Tool Pipeline` card into [size].
  static void paintPipelineScreen(
    Canvas canvas,
    Size size, {
    required int activeStage,
  }) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF0F172A),
    );

    // Header strip.
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 420, 44),
      Paint()..color = const Color(0xFF1E293B),
    );
    canvas.drawCircle(
      const Offset(22, 22),
      5.5,
      Paint()..color = const Color(0xFF38BDF8),
    );
    _drawText(
      canvas,
      'InMemoryRunner · Tool Pipeline',
      const Offset(38, 13),
      const TextStyle(
        color: Color(0xFFF8FAFC),
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
      ),
    );

    const rows = <(String, Color)>[
      ('1. FunctionCall  ->  get_weather("송도")', Color(0xFFF59E0B)),
      ('2. Runner Exec   ->  Dart fn / OpenAPI / Skill', Color(0xFF38BDF8)),
      ('3. Response      <-  {"temp": 21, "sky": "맑음"}', Color(0xFF34D399)),
    ];

    for (var i = 0; i < rows.length; i++) {
      final (label, accent) = rows[i];
      final isActive = i == activeStage;
      final top = 62.0 + i * 68.0;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(16, top, w - 32, 54),
        const Radius.circular(10),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = isActive
              ? accent.withValues(alpha: 0.22)
              : const Color(0xFF1E293B),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = isActive ? accent : const Color(0xFF334155)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isActive ? 2.2 : 1.0,
      );
      canvas.drawCircle(
        Offset(34, top + 27),
        5.0,
        Paint()..color = isActive ? accent : const Color(0xFF64748B),
      );
      _drawText(
        canvas,
        label,
        Offset(48, top + 17),
        TextStyle(
          color: isActive ? const Color(0xFFFFFFFF) : const Color(0xFF94A3B8),
          fontSize: 14.5,
          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
        ),
      );
    }
  }

  static void _drawText(
    Canvas canvas,
    String text,
    Offset topLeft,
    TextStyle style,
  ) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 360);
    tp.paint(canvas, topLeft);
    tp.dispose();
  }
}
