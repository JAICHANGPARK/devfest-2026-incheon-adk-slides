import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../world/math_helpers.dart';

/// Classic plain 2D keynote opening slides (`#FFFFFF` canvas, restrained ink
/// typography, progressive hand-drawn diagrams) before pulling back out of the
/// 3D laptop into ADK Agents City.
abstract final class IntroSlides {
  static const int count = 8;

  static const String speakerPhotoAsset = 'assets/images/speaker_profile.jpg';
  static const String linkedInUrl = 'https://www.linkedin.com/in/park-jaichang/';
  static const String linkedInQrAsset = 'assets/images/linkedin_qr.png';
  static const String devFestCoverBgAsset =
      'assets/images/devfest_2026_cover_bg.png';
  static const String devFestGdgBadgeAsset =
      'assets/images/devfest_2026_gdg_badge.png';

  static const Map<String, String> languageLogoAssets = <String, String>{
    'python': 'assets/images/logo_python.png',
    'javascript': 'assets/images/logo_javascript.png',
    'typescript': 'assets/images/logo_typescript.png',
    'java': 'assets/images/logo_java.png',
    'kotlin': 'assets/images/logo_kotlin.png',
    'go': 'assets/images/logo_go.png',
    'dart': 'assets/images/logo_dart.png',
    'flutter': 'assets/images/logo_flutter.png',
  };

  static ui.Image? _speakerPhoto;
  static ui.Image? _linkedInQr;
  static ui.Image? _devFestCoverBg;
  static ui.Image? _devFestGdgBadge;
  static final Map<String, ui.Image> _languageLogos = <String, ui.Image>{};
  static Future<void>? _loadFuture;

  /// Cached decoded portrait image once [loadAssets] completes.
  static ui.Image? get speakerPhoto => _speakerPhoto;

  /// Cached decoded LinkedIn QR image once [loadAssets] completes.
  static ui.Image? get linkedInQr => _linkedInQr;

  /// Preloads raster assets painted on 2D intro slides.
  static Future<void> loadAssets() {
    return _loadFuture ??= () async {
      Future<ui.Image?> decodeAsset(String path) async {
        try {
          final data = await rootBundle.load(path);
          final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
          final frame = await codec.getNextFrame();
          return frame.image;
        } catch (_) {
          // Leave null in headless tests when asset bundles are absent.
          return null;
        }
      }

      final logoEntries = languageLogoAssets.entries.toList();
      final results = await Future.wait<ui.Image?>(<Future<ui.Image?>>[
        decodeAsset(speakerPhotoAsset),
        decodeAsset(linkedInQrAsset),
        decodeAsset(devFestCoverBgAsset),
        decodeAsset(devFestGdgBadgeAsset),
        for (final entry in logoEntries) decodeAsset(entry.value),
      ]);
      _speakerPhoto = results[0];
      _linkedInQr = results[1];
      _devFestCoverBg = results[2];
      _devFestGdgBadge = results[3];
      for (var i = 0; i < logoEntries.length; i++) {
        final img = results[4 + i];
        if (img != null) {
          _languageLogos[logoEntries[i].key] = img;
        }
      }
    }();
  }

  static const Color canvasBg = Color(0xFFF0F0F0);
  static const Color frameStroke = Color(0xFF1E1E1E);
  static const Color _bg = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF111827);
  static const Color _gray = Color(0xFF4B5563);
  static const Color _lightGray = Color(0xFFD1D5DB);
  static const Color _inkBlue = Color(0xFF0B63CE);
  static const Color _red = Color(0xFFD93025);
  static const Color _teal = Color(0xFF0F766E);

  /// Official DevFest 2026 inner white notched card path (`1600x900` space)
  /// leaving a rounded bottom-right cutout for the GDG badge.
  static Path buildDevFestContentFramePath() {
    const double left = 64;
    const double top = 56;
    const double right = 1536;
    const double bottom = 844;
    const double notchLeft = 1142;
    const double notchTop = 724;
    const double r = 36;

    return Path()
      ..moveTo(left + r, top)
      ..lineTo(right - r, top)
      ..arcToPoint(const Offset(right, top + r), radius: const Radius.circular(r))
      ..lineTo(right, notchTop - r)
      ..arcToPoint(
        const Offset(right - r, notchTop),
        radius: const Radius.circular(r),
      )
      ..lineTo(notchLeft + r, notchTop)
      ..arcToPoint(
        const Offset(notchLeft, notchTop + r),
        radius: const Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(notchLeft, bottom - r)
      ..arcToPoint(
        const Offset(notchLeft - r, bottom),
        radius: const Radius.circular(r),
      )
      ..lineTo(left + r, bottom)
      ..arcToPoint(
        const Offset(left, bottom - r),
        radius: const Radius.circular(r),
      )
      ..lineTo(left, top + r)
      ..arcToPoint(
        const Offset(left + r, top),
        radius: const Radius.circular(r),
      )
      ..close();
  }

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
      Paint()..color = safePage == 0 ? canvasBg : canvasBg,
    );

    if (safePage > 0) {
      paintDevFestContentFrame(canvas);
    }

    switch (safePage) {
      case 0:
        _paintTitleSlide(canvas);
      case 1:
        _paintSpeakerIntroSlide(canvas, t);
      case 2:
        _paintLlmVsAgentSlide(canvas, t);
      case 3:
        _paintWhyAgentSdkSlide(canvas, t);
      case 4:
        _paintWhyAdkSlide(canvas, t);
      case 5:
        _paintWhatIsAdkSlide(canvas, t);
      case 6:
        _paintWhyBuiltAdkDartSlide(canvas, t);
      case 7:
        _paintTwistInto3DSlide(canvas, t);
    }

    if (safePage > 0) {
      _drawText(
        canvas,
        '${safePage + 1}',
        const Offset(110, 796),
        _style(20, const Color(0xFF9CA3AF), weight: FontWeight.w500),
      );
    }
    canvas.restore();
  }

  /// Paints the DevFest 2026 inner white notched card + bottom-right GDG badge.
  static void paintDevFestContentFrame(Canvas canvas) {
    final framePath = buildDevFestContentFramePath();
    canvas.drawPath(framePath, Paint()..color = _bg);
    canvas.drawPath(
      framePath,
      Paint()
        ..color = frameStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    final badge = _devFestGdgBadge;
    if (badge != null) {
      final src = Rect.fromLTWH(
        0,
        0,
        badge.width.toDouble(),
        badge.height.toDouble(),
      );
      const dst = Rect.fromLTWH(1176, 738, 340, 114);
      canvas.drawImageRect(
        badge,
        src,
        dst,
        Paint()..filterQuality = FilterQuality.high,
      );
    } else {
      _drawText(
        canvas,
        'Google Developer Groups',
        const Offset(1210, 772),
        _style(22, frameStroke, weight: FontWeight.w600),
      );
    }
  }

  // Page 0: DevFest 2026 Presentation Template (Slide 7 Cover)
  static void _paintTitleSlide(Canvas canvas) {
    final coverBg = _devFestCoverBg;
    if (coverBg != null) {
      canvas.drawImageRect(
        coverBg,
        Rect.fromLTWH(
          0,
          0,
          coverBg.width.toDouble(),
          coverBg.height.toDouble(),
        ),
        const Rect.fromLTWH(0, 0, 1600, 900),
        Paint()..filterQuality = FilterQuality.high,
      );
    } else {
      paintDevFestContentFrame(canvas);
    }

    _drawCentered(
      canvas,
      'Incheon',
      const Offset(290, 169),
      _style(22, frameStroke, weight: FontWeight.w600),
      maxWidth: 270,
    );
    _drawCentered(
      canvas,
      '2026',
      const Offset(1334, 116),
      const TextStyle(
        fontSize: 82,
        color: frameStroke,
        fontWeight: FontWeight.w400,
        letterSpacing: 4.0,
        fontFamilyFallback: <String>['Roboto Mono', 'SF Mono', 'Menlo', 'monospace'],
      ),
      maxWidth: 320,
    );

    _drawText(
      canvas,
      'Dart와 Flutter로 끝내는\nAI 에이전트 개발',
      const Offset(140, 326),
      _style(66, frameStroke, weight: FontWeight.w800, height: 1.18),
    );
    _drawText(
      canvas,
      'ADK Dart 소개와 실전 활용기',
      const Offset(140, 502),
      _style(31, _inkBlue, weight: FontWeight.w700),
    );
    _drawText(
      canvas,
      '박제창 (Jaichang Park)\nGDE Dart & Flutter · GDG Golang Korea',
      const Offset(142, 668),
      const TextStyle(
        fontSize: 22,
        color: frameStroke,
        height: 1.48,
        fontWeight: FontWeight.w500,
        fontFamilyFallback: <String>['Roboto Mono', 'SF Mono', 'Menlo', 'monospace'],
      ),
    );
  }

  // Page 1: Speaker Self-Introduction
  static void _paintSpeakerIntroSlide(Canvas canvas, double t) {
    _drawHeader(canvas, '발표자 소개');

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
    ];

    for (var i = 0; i < lines.length; i++) {
      final (k, v) = lines[i];
      final a = smoothstep(0.15 + i * 0.22, 0.52 + i * 0.22, t);
      if (a <= 0.01) continue;
      final y = 248.0 + i * 102.0;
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

    final qrA = smoothstep(0.65, 1.15, t);
    if (qrA > 0.01) {
      const cardRect = Rect.fromLTWH(505, 468, 975, 194);
      _drawCardFrame(canvas, cardRect, borderColor: _lightGray, alpha: qrA);
      const qrRect = Rect.fromLTWH(524, 482, 166, 166);
      final qrRRect = RRect.fromRectAndRadius(qrRect, const Radius.circular(10));
      final qrImg = _linkedInQr;
      if (qrImg != null) {
        canvas.save();
        canvas.clipRRect(qrRRect);
        canvas.drawImageRect(
          qrImg,
          Rect.fromLTWH(0, 0, qrImg.width.toDouble(), qrImg.height.toDouble()),
          qrRect,
          Paint()
            ..filterQuality = FilterQuality.none
            ..color = Color.fromRGBO(255, 255, 255, qrA),
        );
        canvas.restore();
      }
      _drawText(
        canvas,
        'LinkedIn',
        const Offset(724, 514),
        _style(26, _inkBlue.withValues(alpha: qrA), weight: FontWeight.w700),
      );
      _drawText(
        canvas,
        'QR 코드로 연결하기',
        const Offset(724, 560),
        _style(22, _gray.withValues(alpha: qrA), weight: FontWeight.w500),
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

  // Page 2: What is an AI Agent vs Plain LLM?
  static void _paintLlmVsAgentSlide(Canvas canvas, double t) {
    _drawHeader(canvas, 'AI Agent란? 일반 LLM과 무엇이 다를까요?');

    final subA = smoothstep(0.05, 0.42, t);
    if (subA > 0) {
      _drawText(
        canvas,
        '단순히 텍스트를 생성하는 모델(LLM)을 넘어, 스스로 판단하고 도구를 사용해 목표를 달성하는 소프트웨어',
        const Offset(110, 178),
        _style(26, _gray.withValues(alpha: subA), weight: FontWeight.w500),
      );
    }

    const leftRect = Rect.fromLTWH(110, 236, 665, 488);
    const rightRect = Rect.fromLTWH(825, 236, 665, 488);

    // Left Card: Plain LLM (Single-Turn Text Generation)
    final leftA = smoothstep(0.15, 0.55, t);
    if (leftA > 0) {
      _drawCardFrame(canvas, leftRect, borderColor: _lightGray, alpha: leftA);
      _drawText(
        canvas,
        '일반 LLM (단발성 응답)',
        Offset(leftRect.left + 28, leftRect.top + 24),
        _style(26, _gray.withValues(alpha: leftA), weight: FontWeight.w700),
      );

      final diagP = smoothstep(0.25, 0.72, t);
      const llmBoxes = <String>['질문 입력', 'LLM 추론', '텍스트 답변'];
      for (var i = 0; i < llmBoxes.length; i++) {
        final bx = leftRect.left + 32 + i * 212.0;
        _drawSketchBox(
          canvas,
          Rect.fromLTWH(bx, 326, 174, 60),
          llmBoxes[i],
          _gray.withValues(alpha: leftA),
          progress: diagP,
          strokeWidth: 2.2,
          fontSize: 20,
        );
        if (i < llmBoxes.length - 1) {
          _drawArrow(
            canvas,
            Offset(bx + 180, 356),
            Offset(bx + 206, 356),
            _gray.withValues(alpha: leftA),
            progress: diagP,
          );
        }
      }

      canvas.drawLine(
        Offset(leftRect.left + 28, 456),
        Offset(leftRect.right - 28, 456),
        Paint()..color = _lightGray.withValues(alpha: leftA),
      );

      const llmPoints = <(String, String)>[
        ('단발성(Stateless)', '요청 한 번에 텍스트 한 번을 생성하고 즉시 종료'),
        ('닫힌 지식', '학습 시점 이후의 최신 정보 · 사내 DB · 외부 API 접근 불가'),
        ('실행 불가', '"이렇게 하세요"라고 조언할 뿐 실제 함수 · 작업 실행 불가'),
      ];
      _drawComparisonRows(
        canvas,
        left: leftRect.left + 28,
        top: 478,
        maxWidth: leftRect.width - 56,
        rows: llmPoints,
        labelColor: _black,
        alpha: leftA,
      );
    }

    // Right Card: AI Agent (Goal-Driven Think-Act-Observe Loop)
    final rightA = smoothstep(0.35, 0.78, t);
    if (rightA > 0) {
      _drawCardFrame(canvas, rightRect, borderColor: _black, alpha: rightA);
      _drawText(
        canvas,
        'AI Agent (목표 달성 루프)',
        Offset(rightRect.left + 28, rightRect.top + 24),
        _style(26, _inkBlue.withValues(alpha: rightA), weight: FontWeight.w700),
      );

      final diagP = smoothstep(0.45, 0.95, t);
      const agentTop = <String>['목표 입력', 'LLM 판단', '작업 완료'];
      for (var i = 0; i < agentTop.length; i++) {
        final bx = rightRect.left + 32 + i * 212.0;
        _drawSketchBox(
          canvas,
          Rect.fromLTWH(bx, 316, 174, 54),
          agentTop[i],
          (i == 1 ? _inkBlue : _black).withValues(alpha: rightA),
          progress: diagP,
          strokeWidth: 2.4,
          fontSize: 20,
        );
        if (i < agentTop.length - 1) {
          _drawArrow(
            canvas,
            Offset(bx + 180, 343),
            Offset(bx + 206, 343),
            _inkBlue.withValues(alpha: rightA),
            progress: diagP,
          );
        }
      }

      // Loop box below 'LLM 판단'
      const loopBox = Rect.fromLTWH(825 + 168, 392, 328, 46);
      _drawSketchBox(
        canvas,
        loopBox,
        'Tool 실행 · Memory / State',
        _teal.withValues(alpha: rightA),
        progress: diagP,
        strokeWidth: 2.2,
        fontSize: 18,
      );
      _drawVerticalArrow(
        canvas,
        const Offset(825 + 312, 372),
        const Offset(825 + 312, 390),
        _teal.withValues(alpha: rightA),
        progress: diagP,
      );
      _drawVerticalArrow(
        canvas,
        const Offset(825 + 350, 390),
        const Offset(825 + 350, 372),
        _inkBlue.withValues(alpha: rightA),
        progress: diagP,
      );

      canvas.drawLine(
        Offset(rightRect.left + 28, 456),
        Offset(rightRect.right - 28, 456),
        Paint()..color = _lightGray.withValues(alpha: rightA),
      );

      const agentPoints = <(String, String)>[
        ('자율 루프(Think -> Act)', '목표를 달성할 때까지 추론 · 실행 · 관찰을 스스로 반복'),
        ('도구 사용(Tools & API)', '날씨 · DB · 결제 · MCP 등 외부 시스템을 직접 호출'),
        ('기억과 상태(Session · State)', '이전 대화 맥락과 중간 결과를 유지하며 멀티 스텝 수행'),
      ];
      _drawComparisonRows(
        canvas,
        left: rightRect.left + 28,
        top: 478,
        maxWidth: rightRect.width - 56,
        rows: agentPoints,
        labelColor: _inkBlue,
        alpha: rightA,
      );
    }

    final footA = smoothstep(1.15, 1.65, t);
    if (footA > 0) {
      _drawCentered(
        canvas,
        '한 줄 요약: 일반 LLM은 "똑똑한 조언자", AI Agent는 "도구를 들고 직접 일하는 실행자"입니다.',
        const Offset(800, 758),
        _style(28, _inkBlue.withValues(alpha: footA), weight: FontWeight.w700),
        maxWidth: 1380,
      );
    }
  }

  // Page 3: Why We Need an Agent SDK
  static void _paintWhyAgentSdkSlide(Canvas canvas, double t) {
    _drawHeader(canvas, '나만의 에이전트, 왜 Agent SDK가 필요할까요?');

    final subA = smoothstep(0.05, 0.40, t);
    if (subA > 0) {
      _drawText(
        canvas,
        '도메인 특화 에이전트부터 코딩 에이전트까지, 모든 인프라를 매번 직접 구현하기는 어렵습니다.',
        const Offset(110, 174),
        _style(25, _gray.withValues(alpha: subA), weight: FontWeight.w500),
      );
    }

    const domainCards = <(String, String)>[
      ('도메인 특화 에이전트', '금융 · 사내 CS · 의료 · 커머스 등\n특정 업무 규칙과 API를 이해하는 에이전트'),
      ('코딩 · 개발 에이전트', '코드 탐색 · 테스트 실행 · PR 리뷰 · 리팩토링을\n자율적으로 수행하는 에이전트'),
      ('리서치 · 워크플로우 에이전트', '웹/문서 검색 · 데이터 분석 · 다단계 보고서를\n조합해 실행하는 에이전트'),
    ];

    final row1A = smoothstep(0.12, 0.52, t);
    if (row1A > 0) {
      for (var i = 0; i < domainCards.length; i++) {
        final left = 110.0 + i * 468.0;
        final rect = Rect.fromLTWH(left, 228, 444, 148);
        _drawCardFrame(canvas, rect, borderColor: _lightGray, alpha: row1A);
        _drawText(
          canvas,
          domainCards[i].$1,
          Offset(left + 26, rect.top + 22),
          _style(23, _black.withValues(alpha: row1A), weight: FontWeight.w700),
        );
        _drawWrappedText(
          canvas,
          domainCards[i].$2,
          Offset(left + 26, rect.top + 66),
          rect.width - 52,
          _style(19, _gray.withValues(alpha: row1A), weight: FontWeight.w500, height: 1.4),
        );
      }
    }

    final bridgeA = smoothstep(0.32, 0.72, t);
    if (bridgeA > 0) {
      const bridgeRect = Rect.fromLTWH(110, 394, 1380, 56);
      final bridgeRr = RRect.fromRectAndRadius(bridgeRect, const Radius.circular(12));
      canvas.drawRRect(
        bridgeRr,
        Paint()..color = const Color(0xFFF8FAFC).withValues(alpha: bridgeA),
      );
      canvas.drawRRect(
        bridgeRr,
        Paint()
          ..color = const Color(0xFFE2E8F0).withValues(alpha: bridgeA)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _drawCentered(
        canvas,
        '어떤 에이전트를 만들든 루프 · Tool 실행 · 세션 상태 · 스트리밍 · 에러 처리는 공통 -> 이를 쉽게 구현해 줄 Agent SDK가 필요합니다',
        const Offset(800, 422),
        _style(21, _black.withValues(alpha: bridgeA), weight: FontWeight.w700),
        maxWidth: 1330,
      );
    }

    const sdkCards = <(String, String, String, bool)>[
      (
        'OpenAI Agents SDK',
        'Python · TypeScript',
        'Handoffs · Guardrails · Tracing 중심으로\n멀티 에이전트 흐름을 간결하게 구성',
        false,
      ),
      (
        'Anthropic · Claude Agent SDK',
        'Python · TypeScript',
        '코딩 · 파일/터미널 도구 실행 ·\n컨텍스트 관리 및 MCP 네이티브 연동',
        false,
      ),
      (
        'ADK (Agent Development Kit)',
        'Python · TS · Java · Kotlin · Go',
        'Code-First · Workflow DAG · OpenAPI · MCP ·\nA2A · 정량 평가(eval)까지 한 번에 제공',
        true,
      ),
    ];

    final row2A = smoothstep(0.50, 0.95, t);
    if (row2A > 0) {
      for (var i = 0; i < sdkCards.length; i++) {
        final (name, langs, desc, isAdk) = sdkCards[i];
        final left = 110.0 + i * 468.0;
        final rect = Rect.fromLTWH(left, 470, 444, 252);
        _drawCardFrame(
          canvas,
          rect,
          borderColor: isAdk ? _black : _lightGray,
          alpha: row2A,
        );
        _drawText(
          canvas,
          name,
          Offset(left + 26, rect.top + 26),
          _style(
            24,
            (isAdk ? _inkBlue : _black).withValues(alpha: row2A),
            weight: FontWeight.w700,
          ),
        );
        _drawText(
          canvas,
          langs,
          Offset(left + 26, rect.top + 68),
          _style(
            17,
            (isAdk ? _inkBlue : _gray).withValues(alpha: row2A),
            weight: isAdk ? FontWeight.w700 : FontWeight.w600,
          ),
        );
        _drawWrappedText(
          canvas,
          desc,
          Offset(left + 26, rect.top + 114),
          rect.width - 52,
          _style(
            20,
            (isAdk ? _black : _gray).withValues(alpha: row2A),
            weight: FontWeight.w500,
            height: 1.45,
          ),
        );
      }
    }

    final footA = smoothstep(1.15, 1.65, t);
    if (footA > 0) {
      _drawCentered(
        canvas,
        '바닥부터 직접 구현하지 않고, 검증된 Agent SDK 위에서 내가 만들고 싶은 도메인 로직에 집중합니다.',
        const Offset(800, 758),
        _style(27, _inkBlue.withValues(alpha: footA), weight: FontWeight.w700),
        maxWidth: 1380,
      );
    }
  }

  static void _drawWrappedText(
    Canvas canvas,
    String text,
    Offset topLeft,
    double maxWidth,
    TextStyle style,
  ) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    tp.paint(canvas, topLeft);
    tp.dispose();
  }

  // Page 4: Why Do We Need ADK?
  static void _paintWhyAdkSlide(Canvas canvas, double t) {
    _drawHeader(canvas, '그런데 왜 ADK가 필요할까요?');

    final subA = smoothstep(0.05, 0.42, t);
    if (subA > 0) {
      _drawText(
        canvas,
        '직접 LLM API를 호출해 에이전트를 만들다 보면, 프로덕션 단계에서 반복되는 엔지니어링 벽에 부딪힙니다.',
        const Offset(110, 178),
        _style(26, _gray.withValues(alpha: subA), weight: FontWeight.w500),
      );
    }

    const leftRect = Rect.fromLTWH(110, 236, 665, 492);
    const rightRect = Rect.fromLTWH(825, 236, 665, 492);

    const rawApiRows = <(String, String)>[
      ('01 반복적인 루프 · 예외 처리', 'Function Call 파싱, 재시도, 무한 루프 방지를 매번 수동 구현'),
      ('02 흩어진 대화 기록 · 상태 관리', '대화 히스토리와 사용자 상태를 문자열 조합으로 불안정하게 관리'),
      ('03 거대한 단일 프롬프트 한계', '기능이 늘수록 프롬프트가 비대해져 디버깅과 단위 테스트 불가'),
      ('04 모델 교체 · 외부 연동 부담', '모델 교체, OpenAPI · MCP 툴 연결, 타 언어 협업마다 재작업'),
    ];
    const adkRows = <(String, String)>[
      ('01 검증된 실행 엔진 (Runner)', 'yield -> pause -> commit -> resume 루프와 스트리밍 기본 제공'),
      ('02 체계적인 Session · State', '대화 이벤트와 스코프별 상태(user:, app:, temp:)를 자동 관리'),
      ('03 모듈형 멀티 에이전트 · 평가', 'Sequential · Parallel · Loop · DAG 분리 설계 및 adk eval 정량 평가'),
      ('04 모델 비종속 · 표준 프로토콜', '모델 교체 자유 + OpenAPI · MCP · A2A 표준으로 즉시 확장'),
    ];

    final leftA = smoothstep(0.15, 0.55, t);
    if (leftA > 0) {
      _drawCardFrame(canvas, leftRect, borderColor: _lightGray, alpha: leftA);
      _drawText(
        canvas,
        '직접 LLM API로 구현할 때',
        Offset(leftRect.left + 28, leftRect.top + 24),
        _style(26, _gray.withValues(alpha: leftA), weight: FontWeight.w700),
      );
      _drawNumberedRows(
        canvas,
        left: leftRect.left + 28,
        top: 320,
        maxWidth: leftRect.width - 56,
        rows: rawApiRows,
        headingColor: _black,
        alpha: leftA,
      );
    }

    final rightA = smoothstep(0.35, 0.80, t);
    if (rightA > 0) {
      _drawCardFrame(canvas, rightRect, borderColor: _black, alpha: rightA);
      _drawText(
        canvas,
        'ADK를 사용하면 (Code-First)',
        Offset(rightRect.left + 28, rightRect.top + 24),
        _style(26, _inkBlue.withValues(alpha: rightA), weight: FontWeight.w700),
      );
      _drawNumberedRows(
        canvas,
        left: rightRect.left + 28,
        top: 320,
        maxWidth: rightRect.width - 56,
        rows: adkRows,
        headingColor: _inkBlue,
        alpha: rightA,
      );
    }

    final footA = smoothstep(1.15, 1.65, t);
    if (footA > 0) {
      _drawCentered(
        canvas,
        'ADK는 "프롬프트 실험"을 테스트 · 평가 · 배포 가능한 프로덕션 소프트웨어로 바꿔줍니다.',
        const Offset(800, 758),
        _style(28, _inkBlue.withValues(alpha: footA), weight: FontWeight.w700),
        maxWidth: 1380,
      );
    }
  }

  static void _drawCardFrame(
    Canvas canvas,
    Rect rect, {
    required Color borderColor,
    required double alpha,
  }) {
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(14));
    canvas.drawRRect(rr, Paint()..color = _bg.withValues(alpha: alpha));
    canvas.drawRRect(
      rr,
      Paint()
        ..color = borderColor.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  static void _drawComparisonRows(
    Canvas canvas, {
    required double left,
    required double top,
    required double maxWidth,
    required List<(String, String)> rows,
    required Color labelColor,
    required double alpha,
  }) {
    for (var i = 0; i < rows.length; i++) {
      final (label, desc) = rows[i];
      final y = top + i * 78.0;
      _drawText(
        canvas,
        label,
        Offset(left, y),
        _style(21, labelColor.withValues(alpha: alpha), weight: FontWeight.w700),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: desc,
          style: _style(19, _gray.withValues(alpha: alpha), weight: FontWeight.w500, height: 1.32),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth);
      tp.paint(canvas, Offset(left, y + 30));
      tp.dispose();
    }
  }

  static void _drawNumberedRows(
    Canvas canvas, {
    required double left,
    required double top,
    required double maxWidth,
    required List<(String, String)> rows,
    required Color headingColor,
    required double alpha,
  }) {
    for (var i = 0; i < rows.length; i++) {
      final (heading, desc) = rows[i];
      final y = top + i * 98.0;
      if (i > 0) {
        canvas.drawLine(
          Offset(left, y - 14),
          Offset(left + maxWidth, y - 14),
          Paint()..color = _lightGray.withValues(alpha: 0.7 * alpha),
        );
      }
      _drawText(
        canvas,
        heading,
        Offset(left, y),
        _style(21, headingColor.withValues(alpha: alpha), weight: FontWeight.w700),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: desc,
          style: _style(19, _gray.withValues(alpha: alpha), weight: FontWeight.w500, height: 1.32),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth);
      tp.paint(canvas, Offset(left, y + 31));
      tp.dispose();
    }
  }

  static void _drawVerticalArrow(
    Canvas canvas,
    Offset start,
    Offset end,
    Color color, {
    double progress = 1.0,
  }) {
    final p = progress.clamp(0.0, 1.0);
    final tip = Offset.lerp(start, end, p)!;
    final dir = (end.dy >= start.dy) ? 1.0 : -1.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(start, tip, paint);
    if (p > 0.85) {
      final head = Path()
        ..moveTo(tip.dx - 6, tip.dy - 7 * dir)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(tip.dx + 6, tip.dy - 7 * dir);
      canvas.drawPath(head, paint..style = PaintingStyle.stroke);
    }
  }

  // Page 5: What is ADK? (adk.dev / adk-docs)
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
      ('Agent', 'LLM 판단 · 흐름 제어', 120, _inkBlue),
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

  // Page 6: Why I Built ADK Dart
  static void _paintWhyBuiltAdkDartSlide(Canvas canvas, double t) {
    _drawHeader(canvas, '왜 adk_dart를 직접 만들었나요?');

    const langs = <(List<(String key, double w, double h)>, double gap, String name, double cx, bool supported)>[
      ([('python', 72, 72)], 0, 'Python', 175, true),
      ([('javascript', 58, 58), ('typescript', 58, 58)], 12, 'JS / TS', 415, true),
      ([('java', 74, 74)], 0, 'Java', 640, true),
      ([('kotlin', 66, 66)], 0, 'Kotlin', 865, true),
      ([('go', 88, 72)], 0, 'Go', 1075, true),
      ([('dart', 62, 62), ('flutter', 62, 62)], 14, 'Dart / Flutter', 1355, false),
    ];

    for (var i = 0; i < langs.length; i++) {
      final (logos, gap, name, cx, supported) = langs[i];
      final a = smoothstep(0.15 + i * 0.14, 0.45 + i * 0.14, t);
      if (a <= 0.01) continue;

      final totalW = logos.fold<double>(0, (s, e) => s + e.$2) +
          (logos.length > 1 ? gap * (logos.length - 1) : 0);
      var curX = cx - totalW * 0.5;
      const centerY = 275.0;
      for (final (key, w, h) in logos) {
        final img = _languageLogos[key];
        if (img != null) {
          _drawContainImage(
            canvas,
            img,
            Rect.fromLTWH(curX, centerY - h * 0.5, w, h),
            a,
          );
        }
        curX += w + gap;
      }

      final col = (supported ? _black : _red).withValues(alpha: a);
      final tp = _layoutCentered(name, _style(36, col, weight: FontWeight.w700), 280);
      tp.paint(canvas, Offset(cx - tp.width / 2, 338));

      final status = supported ? '공식 지원' : '미지원';
      final statusCol = (supported ? _teal : _red).withValues(alpha: a);
      final stp = _layoutCentered(status, _style(23, statusCol, weight: FontWeight.w600), 240);
      stp.paint(canvas, Offset(cx - stp.width / 2, 423));

      if (!supported) {
        final waveP = smoothstep(0.95, 1.45, t);
        if (waveP > 0) {
          _drawSquiggle(
            canvas,
            Offset(cx - tp.width / 2, 394),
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
        const Offset(800, 585),
        _style(32, _inkBlue.withValues(alpha: captionA), weight: FontWeight.w600, height: 1.45),
        maxWidth: 1360,
      );
    }
  }

  static void _drawContainImage(
    Canvas canvas,
    ui.Image img,
    Rect bounds,
    double alpha,
  ) {
    final imgW = img.width.toDouble();
    final imgH = img.height.toDouble();
    final scale = math.min(bounds.width / imgW, bounds.height / imgH);
    final w = imgW * scale;
    final h = imgH * scale;
    final dst = Rect.fromLTWH(
      bounds.center.dx - w * 0.5,
      bounds.center.dy - h * 0.5,
      w,
      h,
    );
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, imgW, imgH),
      dst,
      Paint()
        ..filterQuality = FilterQuality.high
        ..color = Color.fromRGBO(255, 255, 255, alpha),
    );
  }

  // Page 7: Session Agenda Preview
  static void _paintTwistInto3DSlide(Canvas canvas, double t) {
    _drawHeader(canvas, '오늘 살펴볼 내용');

    const cityStages = <(String, String, Color)>[
      ('01 핵심 아키텍처', 'Agent · Tool · Session · Runner\n기본 구조와 5개 패키지 구성', _inkBlue),
      ('02 멀티 에이전트', 'Sequential · Parallel · Loop ·\nWorkflow 2.0 협업 패턴', _teal),
      ('03 연동 · 평가 · Flutter', 'FunctionTool · OpenAPI · MCP ·\nA2A · adk eval · Flutter 통합', _black),
    ];

    final cardsAlpha = smoothstep(0.15, 0.65, t);
    if (cardsAlpha > 0) {
      for (var i = 0; i < cityStages.length; i++) {
        final left = 110.0 + i * 470.0;
        final rect = Rect.fromLTWH(left, 290, 442, 220);
        _drawCardFrame(
          canvas,
          rect,
          borderColor: i == 0 ? _black : _lightGray,
          alpha: cardsAlpha,
        );
        _drawText(
          canvas,
          cityStages[i].$1,
          Offset(left + 28, rect.top + 38),
          _style(28, cityStages[i].$3.withValues(alpha: cardsAlpha), weight: FontWeight.w700),
        );
        _drawWrappedText(
          canvas,
          cityStages[i].$2,
          Offset(left + 28, rect.top + 96),
          rect.width - 56,
          _style(22, _gray.withValues(alpha: cardsAlpha), weight: FontWeight.w500, height: 1.45),
        );
      }
    }

    final punchAlpha = smoothstep(0.95, 1.50, t);
    if (punchAlpha > 0) {
      _drawCentered(
        canvas,
        '핵심 아키텍처부터 실전 코드와 라이브 데모까지 순서대로 살펴보겠습니다.',
        const Offset(800, 625),
        _style(32, _inkBlue.withValues(alpha: punchAlpha), weight: FontWeight.w700, height: 1.45),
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
