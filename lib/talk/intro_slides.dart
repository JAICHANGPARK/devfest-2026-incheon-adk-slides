import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../world/math_helpers.dart';

/// Classic plain 2D keynote opening slides (`#FFFFFF` canvas, restrained ink
/// typography, progressive hand-drawn diagrams) before pulling back out of the
/// 3D laptop into ADK Agents City.
abstract final class IntroSlides {
  static const int count = 5;

  static const String speakerPhotoAsset = 'assets/images/speaker_profile.jpg';
  static ui.Image? _speakerPhoto;
  static Future<void>? _loadFuture;

  /// Cached decoded portrait image once [loadAssets] completes.
  static ui.Image? get speakerPhoto => _speakerPhoto;

  /// Preloads raster assets painted on 2D intro slides.
  static Future<void> loadAssets() {
    return _loadFuture ??= () async {
      try {
        final data = await rootBundle.load(speakerPhotoAsset);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        _speakerPhoto = frame.image;
      } catch (_) {
        // Leave null in headless tests when asset bundles are absent.
      }
    }();
  }

  static const Color _bg = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF111827);
  static const Color _gray = Color(0xFF4B5563);
  static const Color _lightGray = Color(0xFFD1D5DB);
  static const Color _inkBlue = Color(0xFF0B63CE);
  static const Color _red = Color(0xFFD93025);
  static const Color _teal = Color(0xFF0F766E);

  static const List<String> _fallbacks = <String>[
    'SF Pro Display',
    'Apple SD Gothic Neo',
    'Pretendard',
    'Noto Sans KR',
  ];

  static TextStyle _style(
    double size,
    Color color, {
    FontWeight weight = FontWeight.w600,
    double height = 1.25,
    double letterSpacing = -0.3,
  }) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
    letterSpacing: letterSpacing,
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
        _paintSpeakerIntroSlide(canvas, t);
      case 2:
        _paintWhatIsAdkSlide(canvas, t);
      case 3:
        _paintWhyBuiltAdkDartSlide(canvas, t);
      case 4:
        _paintTwistInto3DSlide(canvas, t);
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

  // Page 0: Talk Title
  static void _paintTitleSlide(Canvas canvas) {
    _drawCentered(
      canvas,
      'Dart와 Flutter로 끝내는\nAI 에이전트 개발',
      const Offset(800, 265),
      _style(76, _black, weight: FontWeight.w800, height: 1.18),
      maxWidth: 1320,
    );
    _drawCentered(
      canvas,
      'ADK Dart 소개와 실전 활용기',
      const Offset(800, 505),
      _style(40, _inkBlue, weight: FontWeight.w600),
      maxWidth: 1200,
    );
    _drawCentered(
      canvas,
      'GDG DevFest 2026 인천 · 박제창',
      const Offset(800, 770),
      _style(24, _gray, weight: FontWeight.w500),
      maxWidth: 1000,
    );
  }

  // Page 1: Speaker Self-Introduction
  static void _paintSpeakerIntroSlide(Canvas canvas, double t) {
    _drawHeader(canvas, '안녕하세요, 박제창입니다');

    final photoA = smoothstep(0.05, 0.45, t);
    if (photoA > 0.01) {
      const photoRect = Rect.fromLTWH(120, 220, 320, 320);
      final photoRRect = RRect.fromRectAndRadius(
        photoRect,
        const Radius.circular(28),
      );
      canvas.drawRRect(
        photoRRect.shift(const Offset(0, 10)),
        Paint()
          ..color = const Color(0xFF111827).withValues(alpha: 0.12 * photoA)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
      canvas.drawRRect(
        photoRRect,
        Paint()..color = const Color(0xFFF3F4F6).withValues(alpha: photoA),
      );
      final photo = _speakerPhoto;
      if (photo != null) {
        _drawCoverImage(canvas, photo, photoRRect, photoA);
      }
      canvas.drawRRect(
        photoRRect,
        Paint()
          ..color = const Color(0xFFE5E7EB).withValues(alpha: photoA)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      _drawCentered(
        canvas,
        '박제창 · Jaichang Park',
        const Offset(280, 558),
        _style(22, _gray.withValues(alpha: photoA), weight: FontWeight.w600),
        maxWidth: 340,
      );
    }

    const lines = <(String, String)>[
      ('GDE', 'Google Developer Expert · Dart & Flutter'),
      ('커뮤니티', 'GDG Golang Korea · Flutter Seoul 운영진'),
      ('오픈소스', 'adk_dart · flutter_adk 제작 및 메인테이너'),
    ];

    for (var i = 0; i < lines.length; i++) {
      final (k, v) = lines[i];
      final a = smoothstep(0.15 + i * 0.22, 0.52 + i * 0.22, t);
      if (a <= 0.01) continue;
      final y = 248.0 + i * 106.0;
      _drawText(
        canvas,
        k,
        Offset(505, y + 4),
        _style(26, _inkBlue.withValues(alpha: a), weight: FontWeight.w700),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: v,
          style: _style(34, _black.withValues(alpha: a), weight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 825);
      tp.paint(canvas, Offset(665, y));
      tp.dispose();
    }

    final noteA = smoothstep(1.05, 1.60, t);
    if (noteA > 0) {
      _drawCentered(
        canvas,
        '"Flutter 앱은 Dart로 만들고 있는데, AI 에이전트도 Dart로 바로 만들 수는 없을까?"',
        const Offset(800, 665),
        _style(30, _gray.withValues(alpha: noteA), weight: FontWeight.w500),
        maxWidth: 1360,
      );
    }
  }

  static void _drawCoverImage(
    Canvas canvas,
    ui.Image img,
    RRect dst,
    double alpha,
  ) {
    final imgW = img.width.toDouble();
    final imgH = img.height.toDouble();
    final srcAspect = imgW / imgH;
    final dstAspect = dst.width / dst.height;

    final Rect src;
    if (srcAspect > dstAspect) {
      final cropW = imgH * dstAspect;
      final cropX = (imgW - cropW) * 0.5;
      src = Rect.fromLTWH(cropX, 0, cropW, imgH);
    } else {
      final cropH = imgW / dstAspect;
      final cropY = (imgH - cropH) * 0.25;
      src = Rect.fromLTWH(0, cropY, imgW, cropH);
    }

    canvas.save();
    canvas.clipRRect(dst);
    canvas.drawImageRect(
      img,
      src,
      dst.outerRect,
      Paint()
        ..filterQuality = FilterQuality.high
        ..color = Color.fromRGBO(255, 255, 255, alpha),
    );
    canvas.restore();
  }

  // Page 2: What is ADK? (adk.dev / adk-docs)
  static void _paintWhatIsAdkSlide(Canvas canvas, double t) {
    _drawHeader(canvas, 'ADK (Agent Development Kit)란?');

    final subA = smoothstep(0.05, 0.45, t);
    if (subA > 0) {
      _drawText(
        canvas,
        'Code-First 오픈소스 AI 에이전트 프레임워크 (adk.dev)',
        const Offset(110, 195),
        _style(30, _gray.withValues(alpha: subA), weight: FontWeight.w500),
      );
    }

    const boxes = <(String, String, double, Color)>[
      ('Agent', 'LLM 추론 · 오케스트레이션', 120, _inkBlue),
      ('Tool', 'Function · OpenAPI · MCP', 475, _teal),
      ('Session · State', '대화 컨텍스트 · 상태 관리', 830, _black),
      ('Runner · Event', '실행 엔진 · 이벤트 스트리밍', 1185, _inkBlue),
    ];

    for (var i = 0; i < boxes.length; i++) {
      final (title, desc, x, col) = boxes[i];
      final p = smoothstep(0.25 + i * 0.22, 0.65 + i * 0.22, t);
      if (p <= 0) continue;
      _drawSketchBox(
        canvas,
        Rect.fromLTWH(x, 325, 295, 175),
        '$title\n$desc',
        col,
        progress: p,
        fontSize: 24,
      );
      if (i < boxes.length - 1) {
        final arrowP = smoothstep(0.45 + i * 0.22, 0.8 + i * 0.22, t);
        if (arrowP > 0) {
          _drawArrow(
            canvas,
            Offset(x + 305, 412),
            Offset(x + 345, 412),
            _gray,
            progress: arrowP,
          );
        }
      }
    }

    final footA = smoothstep(1.3, 1.85, t);
    if (footA > 0) {
      _drawCentered(
        canvas,
        '긴 프롬프트 한 덩어리가 아니라, 테스트·평가·배포가 가능한 코드로 에이전트를 설계합니다.',
        const Offset(800, 620),
        _style(32, _inkBlue.withValues(alpha: footA), weight: FontWeight.w600),
        maxWidth: 1360,
      );
    }
  }

  // Page 3: Why I Built ADK Dart
  static void _paintWhyBuiltAdkDartSlide(Canvas canvas, double t) {
    _drawHeader(canvas, '왜 adk_dart를 직접 만들었나요?');

    const langs = <(String, double, bool)>[
      ('Python', 175, true),
      ('JS / TS', 415, true),
      ('Java', 640, true),
      ('Kotlin', 865, true),
      ('Go', 1075, true),
      ('Dart / Flutter', 1355, false),
    ];

    for (var i = 0; i < langs.length; i++) {
      final (name, cx, supported) = langs[i];
      final a = smoothstep(0.15 + i * 0.14, 0.45 + i * 0.14, t);
      if (a <= 0.01) continue;
      final col = (supported ? _black : _red).withValues(alpha: a);
      final tp = _layoutCentered(name, _style(36, col, weight: FontWeight.w700), 280);
      tp.paint(canvas, Offset(cx - tp.width / 2, 330));

      final status = supported ? '공식 지원' : '미지원';
      final statusCol = (supported ? _teal : _red).withValues(alpha: a);
      final stp = _layoutCentered(status, _style(23, statusCol, weight: FontWeight.w600), 240);
      stp.paint(canvas, Offset(cx - stp.width / 2, 415));

      if (!supported) {
        final waveP = smoothstep(0.95, 1.45, t);
        if (waveP > 0) {
          _drawSquiggle(
            canvas,
            Offset(cx - tp.width / 2, 386),
            tp.width * waveP,
          );
        }
      }
      tp.dispose();
      stp.dispose();
    }

    final captionA = smoothstep(1.35, 1.95, t);
    if (captionA > 0) {
      _drawCentered(
        canvas,
        'Python, JS/TS, Java, Kotlin, Go 공식 SDK는 있지만 Dart와 Flutter용 패키지가 없었습니다.\n그래서 ADK 스펙과 아키텍처를 그대로 따르는 adk_dart를 직접 구현했습니다.',
        const Offset(800, 580),
        _style(32, _inkBlue.withValues(alpha: captionA), weight: FontWeight.w600, height: 1.45),
        maxWidth: 1360,
      );
    }
  }

  // Page 4: Bridge into the 3D Interactive World
  static void _paintTwistInto3DSlide(Canvas canvas, double t) {
    _drawHeader(canvas, '동작 원리를 직접 보여드리고 싶어서');

    const loopSteps = <(String, double, Color)>[
      ('User Input', 140, _black),
      ('Runner', 450, _inkBlue),
      ('Agent (LLM)', 760, _inkBlue),
      ('Tool Call', 1070, _teal),
      ('Stream<Event>', 1350, _teal),
    ];

    for (var i = 0; i < loopSteps.length; i++) {
      final (label, cx, col) = loopSteps[i];
      final p = smoothstep(0.1 + i * 0.16, 0.42 + i * 0.16, t);
      if (p <= 0) continue;
      _drawSketchBox(
        canvas,
        Rect.fromCenter(center: Offset(cx + 35, 380), width: 225, height: 100),
        label,
        col,
        progress: p,
        fontSize: 25,
      );
      if (i < loopSteps.length - 1) {
        final arrowP = smoothstep(0.25 + i * 0.16, 0.55 + i * 0.16, t);
        if (arrowP > 0) {
          _drawArrow(
            canvas,
            Offset(cx + 154, 380),
            Offset(cx + 190, 380),
            _gray,
            progress: arrowP,
          );
        }
      }
    }

    final punchAlpha = smoothstep(1.05, 1.6, t);
    if (punchAlpha > 0) {
      _drawCentered(
        canvas,
        '코드와 이벤트 스트림이 동작하는 과정을 현장에서 바로 보여드리려고,\n이 발표 자료 자체를 Flutter 3D와 adk_dart로 만들었습니다.',
        const Offset(800, 575),
        _style(33, _inkBlue.withValues(alpha: punchAlpha), weight: FontWeight.w700, height: 1.45),
        maxWidth: 1380,
      );
    }
  }

  static void _drawHeader(Canvas canvas, String title) {
    _drawText(
      canvas,
      title,
      const Offset(110, 72),
      _style(48, _black, weight: FontWeight.w700),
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
        _style(fontSize, color.withValues(alpha: textAlpha), weight: FontWeight.w700, height: 1.35),
        rect.width - 24,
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
      ..strokeWidth = 3.0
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
