import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../world/math_helpers.dart';

/// Classic plain 2D opening slides (`#FFFFFF` background, clean typography,
/// hand-drawn progressive ink diagrams) before zooming out of the 3D laptop
/// into ADK Runtime City.
abstract final class IntroSlides {
  static const int count = 5;

  static const Color _bg = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF111827);
  static const Color _gray = Color(0xFF4B5563);
  static const Color _lightGray = Color(0xFFCBD5E1);
  static const Color _inkBlue = Color(0xFF16204A);
  static const Color _red = Color(0xFFD93025);
  static const Color _teal = Color(0xFF0F766E);

  static const List<String> _fallbacks = <String>[
    'SF Pro Display',
    'Apple SD Gothic Neo',
    'Pretendard',
    'Arial',
  ];

  static TextStyle _style(
    double size,
    Color color, {
    FontWeight weight = FontWeight.w600,
    double height = 1.2,
  }) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
    fontFamilyFallback: _fallbacks,
  );

  /// Paints slide [page] (`0..count-1`) into [size] at elapsed seconds [t].
  static void paint(Canvas canvas, Size size, int page, double t) {
    final safePage = page.clamp(0, count - 1);
    canvas.save();
    canvas.scale(size.width / 1600.0, size.height / 900.0);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1600, 900),
      Paint()..color = _bg,
    );

    switch (safePage) {
      case 0:
        _paintTitleSlide(canvas);
      case 1:
        _paintDualStackSlide(canvas, t);
      case 2:
        _paintArchitectureDiagramSlide(canvas, t);
      case 3:
        _paintDartUnifiedSlide(canvas, t);
      case 4:
        _paintProblemTwistSlide(canvas, t);
    }

    if (safePage > 0) {
      _drawText(
        canvas,
        '${safePage + 1}',
        const Offset(1490, 835),
        _style(22, const Color(0xFF9CA3AF), weight: FontWeight.w500),
        alignRight: true,
      );
    }
    canvas.restore();
  }

  static void _paintTitleSlide(Canvas canvas) {
    _drawCentered(
      canvas,
      'adk_dart',
      const Offset(800, 345),
      _style(104, _black, weight: FontWeight.w700),
      maxWidth: 1200,
    );
    _drawCentered(
      canvas,
      'Python · TypeScript 백엔드 없이 Dart로 구현하는 AI Agent 런타임',
      const Offset(800, 475),
      _style(34, _gray, weight: FontWeight.w400),
      maxWidth: 1200,
    );
    _drawCentered(
      canvas,
      'GDG DevFest 2026 Incheon · 세션 3 · 박제창',
      const Offset(800, 770),
      _style(22, const Color(0xFF9CA3AF), weight: FontWeight.w500),
      maxWidth: 1000,
    );
  }

  static void _paintDualStackSlide(Canvas canvas, double t) {
    _drawHeader(canvas, 'AI 에이전트를 앱에 붙이려면?');

    const names = ['Flutter', 'Python', 'FastAPI', 'REST / SSE'];
    const positions = [290.0, 620.0, 950.0, 1290.0];
    for (var i = 0; i < names.length; i++) {
      final appear = smoothstep(0.1 + i * 0.14, 0.35 + i * 0.14, t);
      if (appear <= 0.01) continue;
      final color = _black.withValues(alpha: appear);
      final tp = _layoutCentered(
        names[i],
        _style(52, color, weight: FontWeight.w700),
        340,
      );
      tp.paint(canvas, Offset(positions[i] - tp.width / 2, 360));
      if (i > 0) {
        final waveProgress = smoothstep(0.55 + i * 0.18, 0.95 + i * 0.18, t);
        if (waveProgress > 0) {
          _drawSquiggle(
            canvas,
            Offset(positions[i] - tp.width / 2, 428),
            tp.width * waveProgress,
          );
        }
      }
      tp.dispose();
    }

    final captionAlpha = smoothstep(1.3, 1.9, t);
    if (captionAlpha > 0) {
      _drawCentered(
        canvas,
        '매번 백엔드 하나 더, 타입 정의 두 번, 배포 파이프라인도 두 배.',
        const Offset(800, 610),
        _style(42, _inkBlue.withValues(alpha: captionAlpha), weight: FontWeight.w600),
        maxWidth: 1300,
      );
    }
  }

  static void _paintArchitectureDiagramSlide(Canvas canvas, double t) {
    _drawHeader(canvas, '익숙한 기존 아키텍처');

    const boxes = <(String, double, Color)>[
      ('Flutter 앱', 150, _inkBlue),
      ('API 게이트웨이', 475, _gray),
      ('Python / TS 서버', 800, _red),
      ('ADK + 툴', 1125, _red),
    ];

    for (var i = 0; i < boxes.length; i++) {
      final (label, x, color) = boxes[i];
      final p = smoothstep(0.15 + i * 0.25, 0.55 + i * 0.25, t);
      if (p <= 0) continue;
      _drawSketchBox(
        canvas,
        Rect.fromLTWH(x, 340, 260, 140),
        label,
        color,
        progress: p,
      );
      if (i < boxes.length - 1) {
        final arrowP = smoothstep(0.35 + i * 0.25, 0.7 + i * 0.25, t);
        if (arrowP > 0) {
          _drawArrow(
            canvas,
            Offset(x + 270, 410),
            Offset(x + 315, 410),
            _gray,
            progress: arrowP,
          );
        }
      }
    }

    final noteAlpha = smoothstep(1.2, 1.8, t);
    if (noteAlpha > 0) {
      _drawCentered(
        canvas,
        '네트워크 구간 추가  ·  API·타입 이중 관리  ·  운영 포인트 증가',
        const Offset(800, 595),
        _style(34, _red.withValues(alpha: noteAlpha), weight: FontWeight.w600),
        maxWidth: 1300,
      );
    }
  }

  static void _paintDartUnifiedSlide(Canvas canvas, double t) {
    _drawHeader(canvas, 'ADK 런타임 자체가 Dart라면?');

    final frameP = smoothstep(0.15, 0.85, t);
    if (frameP > 0) {
      _drawSketchBox(
        canvas,
        const Rect.fromLTWH(250, 250, 1100, 340),
        '',
        _inkBlue,
        progress: frameP,
        strokeWidth: 4,
      );
    }

    const inner = <(String, double, Color)>[
      ('Flutter UI', 310, _teal),
      ('adk_dart 러너', 640, _inkBlue),
      ('Stream<Event> · MCP', 970, _teal),
    ];
    for (var i = 0; i < inner.length; i++) {
      final (label, x, col) = inner[i];
      final p = smoothstep(0.55 + i * 0.22, 0.95 + i * 0.22, t);
      if (p <= 0) continue;
      _drawSketchBox(
        canvas,
        Rect.fromLTWH(x, 345, 300, 145),
        label,
        col,
        progress: p,
      );
    }

    final subAlpha = smoothstep(1.25, 1.85, t);
    if (subAlpha > 0) {
      _drawCentered(
        canvas,
        '별도 백엔드 없이, 앱 안에서 에이전트가 바로 동작합니다.',
        const Offset(800, 665),
        _style(38, _inkBlue.withValues(alpha: subAlpha), weight: FontWeight.w700),
        maxWidth: 1260,
      );
    }
  }

  static void _paintProblemTwistSlide(Canvas canvas, double t) {
    _drawHeader(canvas, '그런데 한 가지 문제가 있습니다');

    // Busy 2D grid of keywords trying to cram everything onto a flat slide.
    const chips = <(String, Offset, Color)>[
      ('Stream<Event>', Offset(240, 270), _inkBlue),
      ('Sequential', Offset(550, 250), _gray),
      ('Parallel', Offset(840, 270), _gray),
      ('Loop', Offset(1120, 250), _gray),
      ('Workflow 2.0 DAG', Offset(350, 410), _teal),
      ('FunctionTool', Offset(730, 395), _inkBlue),
      ('OpenAPI \$ref', Offset(1090, 410), _inkBlue),
      ('adk_mcp', Offset(300, 540), _red),
      ('A2A', Offset(670, 545), _red),
      ('flutter_adk WASM', Offset(1060, 535), _teal),
    ];

    for (var i = 0; i < chips.length; i++) {
      final (label, pos, col) = chips[i];
      final p = smoothstep(0.08 * i, 0.35 + 0.08 * i, t);
      if (p <= 0) continue;
      _drawSketchBox(
        canvas,
        Rect.fromCenter(center: pos + const Offset(95, 36), width: 255, height: 74),
        label,
        col.withValues(alpha: 0.78),
        progress: p,
        fontSize: 24,
      );
    }

    final punchAlpha = smoothstep(1.1, 1.65, t);
    if (punchAlpha > 0) {
      _drawCentered(
        canvas,
        '실시간으로 움직이는 멀티 에이전트 런타임… 평면 2D 슬라이드로는 다 못 보여드리겠더라고요.',
        const Offset(800, 710),
        _style(34, _inkBlue.withValues(alpha: punchAlpha), weight: FontWeight.w700),
        maxWidth: 1380,
      );
    }
  }

  static void _drawHeader(Canvas canvas, String title) {
    _drawText(
      canvas,
      title,
      const Offset(110, 72),
      _style(50, _black, weight: FontWeight.w700),
    );
    canvas.drawLine(
      const Offset(110, 152),
      const Offset(1490, 152),
      Paint()
        ..color = _lightGray
        ..strokeWidth = 2,
    );
  }

  static void _drawSketchBox(
    Canvas canvas,
    Rect rect,
    String label,
    Color color, {
    double progress = 1.0,
    double strokeWidth = 3.0,
    double fontSize = 27,
  }) {
    final p = progress.clamp(0.0, 1.0);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(14));
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      final extract = metric.extractPath(0, metric.length * p);
      canvas.drawPath(extract, paint);
    }
    if (label.isNotEmpty && p > 0.35) {
      final textAlpha = smoothstep(0.35, 0.8, p);
      final tp = _layoutCentered(
        label,
        _style(fontSize, color.withValues(alpha: textAlpha), weight: FontWeight.w700),
        rect.width - 20,
      );
      tp.paint(
        canvas,
        Offset(rect.center.dx - tp.width / 2, rect.center.dy - tp.height / 2),
      );
      tp.dispose();
    }
  }

  static void _drawArrow(
    Canvas canvas,
    Offset start,
    Offset end,
    Color color, {
    double progress = 1.0,
  }) {
    final p = progress.clamp(0.0, 1.0);
    final tip = Offset.lerp(start, end, p)!;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(start, tip, paint);
    if (p > 0.85) {
      final head = Path()
        ..moveTo(tip.dx - 10, tip.dy - 7)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(tip.dx - 10, tip.dy + 7);
      canvas.drawPath(head, paint..style = PaintingStyle.stroke);
    }
  }

  static void _drawSquiggle(Canvas canvas, Offset start, double width) {
    if (width <= 2) return;
    final path = Path()..moveTo(start.dx, start.dy);
    const step = 10.0;
    for (double x = 0; x <= width; x += step) {
      final y = start.dy + math.sin(x * 0.45) * 4.0;
      path.lineTo(start.dx + x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = _red
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
  }

  static TextPainter _layoutCentered(
    String text,
    TextStyle style,
    double maxWidth,
  ) => TextPainter(
    text: TextSpan(text: text, style: style),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);

  static void _drawCentered(
    Canvas canvas,
    String text,
    Offset center,
    TextStyle style, {
    double maxWidth = 1200,
  }) {
    final tp = _layoutCentered(text, style, maxWidth);
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy));
    tp.dispose();
  }

  static void _drawText(
    Canvas canvas,
    String text,
    Offset topLeft,
    TextStyle style, {
    bool alignRight = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      alignRight ? Offset(topLeft.dx - tp.width, topLeft.dy) : topLeft,
    );
    tp.dispose();
  }
}
