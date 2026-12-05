import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'flutter_phone_app.dart';

/// Drives the live 3D evaluation scoreboard inside [DistrictId.evalLab]
/// (Pages 48-49), cycling through 18 prebuilt metric checks and 6 built-in
/// multi-run aggregation modes (`mean`, `min`, `pass_rate`, and optional
/// `pass@k` / `pass^k`).
class EvalBoardDisplay {
  /// Creates an [EvalBoardDisplay].
  EvalBoardDisplay();

  static const int texWidth = 768;
  static const int texHeight = 432;
  static const double cycleSeconds = 4.8;

  final UnlitMaterial screenMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  double _elapsed = 0.0;
  int _stage = 0;
  int _renderedStage = -1;
  bool _dirty = true;
  bool _baking = false;

  /// Active evaluation stage (`0..3`).
  int get stage => _stage;

  /// Advances the 4-stage evaluation board animation clock by [dt] seconds.
  ({int stage, double stageProgress}) step(double dt, {bool active = true}) {
    if (!active) {
      return (stage: _stage, stageProgress: 0.0);
    }

    _elapsed += dt;
    final cyclePos = _elapsed % cycleSeconds;
    final nextStage = (cyclePos / 1.2).floor().clamp(0, 3);
    final stageProgress = ((cyclePos % 1.2) / 1.2).clamp(0.0, 1.0);

    _stage = nextStage;
    if (_stage != _renderedStage) {
      _dirty = true;
    }

    return (stage: _stage, stageProgress: stageProgress);
  }

  /// Re-bakes the live scoreboard texture when [stage] changes.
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
    paintEvalBoard(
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

  /// Builds a `+Z`-facing scoreboard quad matching `flutter_scene`'s basis.
  static MeshGeometry buildBoardQuad(double width, double height) =>
      FlutterPhoneAppDisplay.buildScreenQuad(width, height);

  /// Paints the high-contrast `adk eval` scoreboard into [canvas] at [size].
  static void paintEvalBoard(
    ui.Canvas canvas,
    Size size, {
    required int activeStage,
  }) {
    final w = size.width;
    final h = size.height;
    final stage = activeStage.clamp(0, 3);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF0B1220),
    );

    // Top header strip
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, 58),
      Paint()..color = const Color(0xFF111C33),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 57, w, 2),
      Paint()..color = const Color(0xFF1E293B),
    );

    _drawText(
      canvas,
      'adk eval · devfest.evalset.json (평가 지표 18개)',
      const Offset(24, 15),
      const TextStyle(
        color: Color(0xFFF8FAFC),
        fontSize: 21,
        fontWeight: FontWeight.w800,
      ),
    );

    final isCiPassed = stage == 3;
    final badgeBg = isCiPassed
        ? const Color(0xFF065F46)
        : const Color(0xFF1E3A8A);
    final badgeFg = isCiPassed
        ? const Color(0xFF6EE7B7)
        : const Color(0xFF93C5FD);
    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w - 172, 12, 148, 34),
      const Radius.circular(999),
    );
    canvas.drawRRect(badgeRect, Paint()..color = badgeBg);
    _drawText(
      canvas,
      isCiPassed ? 'CI PASSED 5/5' : 'RUNNING · #${stage + 1}',
      Offset(w - 156, 19),
      TextStyle(
        color: badgeFg,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    );

    // Left panel: 18 prebuilt metrics breakdown
    final leftPanel = RRect.fromRectAndRadius(
      Rect.fromLTWH(22, 76, 366, h - 98),
      const Radius.circular(14),
    );
    canvas.drawRRect(leftPanel, Paint()..color = const Color(0xFF111827));
    canvas.drawRRect(
      leftPanel,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF1E293B),
    );

    _drawText(
      canvas,
      '도구 순서 / 정확도 / 환각 / 토큰',
      const Offset(40, 92),
      const TextStyle(
        color: Color(0xFF38BDF8),
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );

    const metrics = <(String, String, double, Color)>[
      ('도구 순서 (trajectory)', '1.00', 1.00, Color(0xFF38BDF8)),
      ('도구 인자 (param_match)', '0.96', 0.96, Color(0xFF34D399)),
      ('답변 정확도 (response_v2)', '0.94', 0.94, Color(0xFF818CF8)),
      ('환각 검증 (hallucinations)', '0.98', 0.98, Color(0xFF2DD4BF)),
      ('토큰 효율 (token_usage)', '412 tok', 0.84, Color(0xFFFBBF24)),
    ];

    for (var i = 0; i < metrics.length; i++) {
      final (label, val, ratio, color) = metrics[i];
      final y = 132.0 + i * 54.0;
      final activeRow = (stage == 0 && i < 2) ||
          (stage == 1 && (i == 2 || i == 3)) ||
          stage >= 2;
      _drawText(
        canvas,
        label,
        Offset(40, y),
        TextStyle(
          color: activeRow ? const Color(0xFFF1F5F9) : const Color(0xFF64748B),
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      );
      _drawText(
        canvas,
        val,
        Offset(312, y),
        TextStyle(
          color: activeRow ? color : const Color(0xFF64748B),
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      );
      final track = RRect.fromRectAndRadius(
        Rect.fromLTWH(40, y + 24, 330, 10),
        const Radius.circular(5),
      );
      canvas.drawRRect(track, Paint()..color = const Color(0xFF1E293B));
      final fill = RRect.fromRectAndRadius(
        Rect.fromLTWH(40, y + 24, 330 * ratio, 10),
        const Radius.circular(5),
      );
      canvas.drawRRect(
        fill,
        Paint()..color = activeRow ? color : color.withValues(alpha: 0.35),
      );
    }

    // Right panel: 6 built-in multi-run aggregations (default mean + optional pass@k/pass^k)
    final rightPanel = RRect.fromRectAndRadius(
      Rect.fromLTWH(406, 76, w - 428, h - 98),
      const Radius.circular(14),
    );
    canvas.drawRRect(rightPanel, Paint()..color = const Color(0xFF111827));
    canvas.drawRRect(
      rightPanel,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF1E293B),
    );

    _drawText(
      canvas,
      '반복 실행 집계 6가지 (5회 실행)',
      const Offset(424, 92),
      const TextStyle(
        color: Color(0xFF34D399),
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );

    // 5 Run slots
    for (var r = 0; r < 5; r++) {
      final rx = 424.0 + r * 62.0;
      const ry = 132.0;
      final bool isCompleted = stage >= 2 || (stage == 0 && r < 3) || (stage == 1 && r < 4);
      final bool isWarn = (stage == 1 || stage == 2) && r == 3;
      final Color slotColor = !isCompleted
          ? const Color(0xFF334155)
          : isWarn
          ? const Color(0xFFF59E0B)
          : const Color(0xFF10B981);

      final box = RRect.fromRectAndRadius(
        Rect.fromLTWH(rx, ry, 54, 68),
        const Radius.circular(10),
      );
      canvas.drawRRect(
        box,
        Paint()..color = slotColor.withValues(alpha: 0.18),
      );
      canvas.drawRRect(
        box,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = slotColor,
      );
      _drawText(
        canvas,
        '#${r + 1}',
        Offset(rx + 16, ry + 11),
        const TextStyle(
          color: Color(0xFFE2E8F0),
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      );
      _drawText(
        canvas,
        !isCompleted
            ? '...'
            : isWarn
            ? 'FAIL'
            : 'PASS',
        Offset(rx + (isWarn ? 10 : 9), ry + 38),
        TextStyle(
          color: slotColor,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
      );
    }

    // 2x2 balanced grid: default score/pass_rate + optional pass@5/pass^5
    const double leftX = 424.0;
    const double rightX = 581.0;
    const double topY = 216.0;
    const double bottomY = 310.0;
    const double cardW = 147.0;
    const double cardH = 84.0;

    _drawStatCard(
      canvas,
      rect: const Rect.fromLTWH(leftX, topY, cardW, cardH),
      label: '기본 평균 (mean)',
      value: stage == 3 ? '0.96' : '0.91',
      sub: '기본값, 최저(min) 지원',
      accent: const Color(0xFF38BDF8),
    );
    _drawStatCard(
      canvas,
      rect: const Rect.fromLTWH(rightX, topY, cardW, cardH),
      label: '통과율 (pass_rate)',
      value: stage == 3 ? '100%' : '80%',
      sub: stage == 3 ? '5회 모두 통과' : '5회 중 4회 통과',
      accent: const Color(0xFF34D399),
    );
    _drawStatCard(
      canvas,
      rect: const Rect.fromLTWH(leftX, bottomY, cardW, cardH),
      label: 'pass@5 (추가 옵션)',
      value: '100%',
      sub: '5회 중 1회 이상 성공',
      accent: const Color(0xFF818CF8),
    );
    _drawStatCard(
      canvas,
      rect: const Rect.fromLTWH(rightX, bottomY, cardW, cardH),
      label: 'pass^5 (추가 옵션)',
      value: stage == 3 ? '100%' : '33%',
      sub: stage == 3 ? '5회 연속 통과' : '0.8^5, 실서비스용',
      accent: stage == 3 ? const Color(0xFF34D399) : const Color(0xFFFBBF24),
    );
  }

  static void _drawStatCard(
    ui.Canvas canvas, {
    required Rect rect,
    required String label,
    required String value,
    String? sub,
    required Color accent,
  }) {
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(12));
    canvas.drawRRect(rr, Paint()..color = accent.withValues(alpha: 0.12));
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = accent.withValues(alpha: 0.55),
    );
    _drawText(
      canvas,
      label,
      Offset(rect.left + 11, rect.top + 9),
      const TextStyle(
        color: Color(0xFFCBD5E1),
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
    );
    _drawText(
      canvas,
      value,
      Offset(rect.left + 11, rect.top + 29),
      TextStyle(
        color: accent,
        fontSize: 23,
        fontWeight: FontWeight.w800,
      ),
    );
    if (sub != null) {
      _drawText(
        canvas,
        sub,
        Offset(rect.left + 11, rect.top + 61),
        const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      );
    }
  }

  static void _drawText(
    ui.Canvas canvas,
    String text,
    Offset offset,
    TextStyle style,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset);
    painter.dispose();
  }
}
