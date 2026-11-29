import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// Bakes crisp Flutter + ADK showcase screens featuring the official Google ADK
/// logo onto the 3 orbiting multi-platform devices around Flutter Plaza
/// (`device_mobile`, `device_desktop`, `device_web_wasm`).
class PlazaDeviceScreens {
  PlazaDeviceScreens();

  static const String logoAssetPath = 'assets/images/logo_adk.png';

  final UnlitMaterial mobileMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final UnlitMaterial desktopMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  final UnlitMaterial webWasmMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  /// Loads `assets/images/logo_adk.png` and bakes textures for all 3 orbiting
  /// devices. Gracefully falls back to a vector emblem if asset loading fails.
  Future<void> bakeAll() async {
    final logo = await _loadLogoImage();
    try {
      await Future.wait<void>(<Future<void>>[
        _bakeTexture(
          width: 360,
          height: 640,
          material: mobileMaterial,
          painter: (c, s) => paintMobileScreen(c, s, logo: logo),
        ),
        _bakeTexture(
          width: 640,
          height: 400,
          material: desktopMaterial,
          painter: (c, s) => paintDesktopScreen(c, s, logo: logo),
        ),
        _bakeTexture(
          width: 512,
          height: 512,
          material: webWasmMaterial,
          painter: (c, s) => paintWebWasmScreen(c, s, logo: logo),
        ),
      ]);
    } finally {
      logo?.dispose();
    }
  }

  Future<ui.Image?> _loadLogoImage() async {
    try {
      final data = await rootBundle.load(logoAssetPath);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  Future<void> _bakeTexture({
    required int width,
    required int height,
    required UnlitMaterial material,
    required void Function(Canvas, Size) painter,
  }) async {
    final size = Size(width.toDouble(), height.toDouble());
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, Offset.zero & size);
    painter(canvas, size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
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
      material.baseColorTexture = texture;
    } finally {
      image.dispose();
    }
  }

  /// Paints the Mobile (`360 x 640`) ADK Flutter app screen.
  static void paintMobileScreen(
    Canvas canvas,
    Size size, {
    ui.Image? logo,
  }) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF8FAFC),
    );

    // Status bar + cyan header bar.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, 92),
      Paint()..color = const Color(0xFF0284C7),
    );
    _drawText(
      canvas,
      '9:41',
      const Offset(20, 12),
      const TextStyle(
        color: Color(0xFFE0F2FE),
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.5, 20), width: 72, height: 12),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF0F172A),
    );
    _drawText(
      canvas,
      'flutter_adk · Mobile',
      const Offset(20, 46),
      const TextStyle(
        color: Color(0xFFFFFFFF),
        fontSize: 22,
        fontWeight: FontWeight.w800,
      ),
    );

    // Official ADK logo showcase card.
    final logoCard = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.5, 214), width: w - 48, height: 196),
      const Radius.circular(24),
    );
    canvas.drawRRect(logoCard, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawRRect(
      logoCard,
      Paint()
        ..color = const Color(0xFFBAE6FD)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    _drawAdkEmblem(
      canvas,
      Offset(w * 0.5, 192),
      118,
      logo: logo,
    );
    _drawCenteredText(
      canvas,
      'ADK Dart',
      Offset(w * 0.5, 278),
      const TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 24,
        fontWeight: FontWeight.w800,
      ),
      maxWidth: w - 72,
    );

    // Platform pill.
    _drawPill(
      canvas,
      Offset(w * 0.5, 344),
      width: 170,
      height: 34,
      bg: const Color(0xFFE0F2FE),
      border: const Color(0xFF38BDF8),
      label: 'iOS · Android',
      textColor: const Color(0xFF0369A1),
      fontSize: 14.5,
    );

    // Mini agent conversation bubbles.
    final userBubble = RRect.fromRectAndRadius(
      Rect.fromLTWH(w - 178, 386, 154, 44),
      const Radius.circular(14),
    );
    canvas.drawRRect(userBubble, Paint()..color = const Color(0xFF0284C7));
    _drawText(
      canvas,
      '송도 날씨 알려줘',
      Offset(w - 156, 399),
      const TextStyle(
        color: Color(0xFFFFFFFF),
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );

    final botBubble = RRect.fromRectAndRadius(
      Rect.fromLTWH(24, 446, w - 58, 92),
      const Radius.circular(16),
    );
    canvas.drawRRect(botBubble, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawRRect(
      botBubble,
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    _drawPill(
      canvas,
      const Offset(132, 472),
      width: 192,
      height: 26,
      bg: const Color(0xFFFEF3C7),
      border: const Color(0xFFF59E0B),
      label: 'get_weather() -> 18°C',
      textColor: const Color(0xFFB45309),
      fontSize: 12,
    );
    _drawText(
      canvas,
      '맑음 · 바람 잔잔함 (인앱 ADK)',
      const Offset(40, 498),
      const TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
      ),
    );

    // Bottom input bar.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(24, h - 72, w - 48, 46),
        const Radius.circular(23),
      ),
      Paint()..color = const Color(0xFFE2E8F0),
    );
    _drawText(
      canvas,
      'Ask adk_dart agent...',
      Offset(44, h - 58),
      const TextStyle(
        color: Color(0xFF475569),
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
    canvas.drawCircle(
      Offset(w - 48, h - 49),
      16,
      Paint()..color = const Color(0xFF0284C7),
    );
  }

  /// Paints the Desktop (`640 x 400`) macOS/Windows/Linux studio screen.
  static void paintDesktopScreen(
    Canvas canvas,
    Size size, {
    ui.Image? logo,
  }) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0F172A),
    );

    // Title bar with macOS traffic lights.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, 46),
      Paint()..color = const Color(0xFF1E293B),
    );
    const dotColors = [
      Color(0xFFEF4444),
      Color(0xFFF59E0B),
      Color(0xFF10B981),
    ];
    for (var i = 0; i < dotColors.length; i++) {
      canvas.drawCircle(
        Offset(24 + i * 20.0, 23),
        6.5,
        Paint()..color = dotColors[i],
      );
    }
    _drawText(
      canvas,
      'adk_dart Desktop Studio',
      const Offset(96, 13),
      const TextStyle(
        color: Color(0xFFF8FAFC),
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
    _drawPill(
      canvas,
      Offset(w - 118, 23),
      width: 204,
      height: 28,
      bg: const Color(0xFF065F46),
      border: const Color(0xFF10B981),
      label: 'macOS · Windows · Linux',
      textColor: const Color(0xFFD1FAE5),
      fontSize: 12,
    );

    // Left sidebar with bright white ADK logo card + agent list.
    canvas.drawRect(
      Rect.fromLTWH(0, 46, 224, h - 46),
      Paint()..color = const Color(0xFF162033),
    );
    final logoBadge = RRect.fromRectAndRadius(
      const Rect.fromLTWH(20, 66, 184, 152),
      const Radius.circular(18),
    );
    canvas.drawRRect(logoBadge, Paint()..color = const Color(0xFFFFFFFF));
    _drawAdkEmblem(canvas, const Offset(112, 126), 96, logo: logo);
    _drawCenteredText(
      canvas,
      'ADK Desktop',
      const Offset(112, 194),
      const TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 16,
        fontWeight: FontWeight.w800,
      ),
      maxWidth: 160,
    );

    const agents = [
      ('root_agent', Color(0xFF38BDF8)),
      ('tool_agent', Color(0xFFF59E0B)),
      ('gemma_4', Color(0xFF10B981)),
    ];
    for (var i = 0; i < agents.length; i++) {
      final (label, color) = agents[i];
      final y = 236.0 + i * 48.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(20, y, 184, 38),
          const Radius.circular(10),
        ),
        Paint()..color = const Color(0xFF1E293B),
      );
      canvas.drawCircle(Offset(38, y + 19), 5.5, Paint()..color = color);
      _drawText(
        canvas,
        label,
        Offset(54, y + 9),
        const TextStyle(
          color: Color(0xFFE2E8F0),
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    // Right live Runner.runAsync() event stream pane.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(244, 66, w - 264, h - 86),
        const Radius.circular(18),
      ),
      Paint()..color = const Color(0xFFF8FAFC),
    );
    _drawText(
      canvas,
      'Runner.runAsync() Live Stream',
      const Offset(266, 86),
      const TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
    );

    const events = [
      ('FunctionCall', 'web_search(query: "adk_dart")', Color(0xFFD97706), Color(0xFFFEF3C7)),
      ('Stream<Event>', 'Model token delta streaming...', Color(0xFF0284C7), Color(0xFFE0F2FE)),
      ('0ms Local', 'Shared Dart memory · Zero JSON hop', Color(0xFF059669), Color(0xFFD1FAE5)),
    ];
    for (var i = 0; i < events.length; i++) {
      final (tag, desc, fg, bg) = events[i];
      final y = 128.0 + i * 76.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(264, y, w - 304, 62),
          const Radius.circular(14),
        ),
        Paint()..color = bg,
      );
      _drawText(
        canvas,
        tag,
        Offset(282, y + 10),
        TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w800),
      );
      _drawText(
        canvas,
        desc,
        Offset(282, y + 32),
        const TextStyle(
          color: Color(0xFF0F172A),
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      );
    }
  }

  /// Paints the Web WASM (`512 x 512`) browser client-side screen.
  static void paintWebWasmScreen(
    Canvas canvas,
    Size size, {
    ui.Image? logo,
  }) {
    final w = size.width;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF8FAFC),
    );

    // Browser bar.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, 72),
      Paint()..color = const Color(0xFF312E81),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(18, 16, w - 126, 40),
        const Radius.circular(20),
      ),
      Paint()..color = const Color(0xFF1E1B4B),
    );
    _drawText(
      canvas,
      'https://adk-dart.dev/wasm',
      const Offset(36, 26),
      const TextStyle(
        color: Color(0xFFE0E7FF),
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    );
    _drawPill(
      canvas,
      Offset(w - 58, 36),
      width: 80,
      height: 34,
      bg: const Color(0xFF10B981),
      border: const Color(0xFF34D399),
      label: 'WASM',
      textColor: const Color(0xFFFFFFFF),
      fontSize: 14,
    );

    // Centered white card with official ADK logo.
    final heroCard = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.5, 224), width: w - 64, height: 220),
      const Radius.circular(26),
    );
    canvas.drawRRect(heroCard, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawRRect(
      heroCard,
      Paint()
        ..color = const Color(0xFFC7D2FE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    _drawAdkEmblem(canvas, Offset(w * 0.5, 194), 132, logo: logo);
    _drawCenteredText(
      canvas,
      'flutter_adk · Web',
      Offset(w * 0.5, 294),
      const TextStyle(
        color: Color(0xFF1E1B4B),
        fontSize: 28,
        fontWeight: FontWeight.w800,
      ),
      maxWidth: w - 96,
    );

    // 3-step pipeline boxes: Agent -> Tool -> UI.
    const steps = [
      ('Agent', Color(0xFF4285F4)),
      ('Tool', Color(0xFFFBBC04)),
      ('UI', Color(0xFF34A853)),
    ];
    final boxW = (w - 116) / 3;
    for (var i = 0; i < steps.length; i++) {
      final (label, color) = steps[i];
      final x = 32.0 + i * (boxW + 26);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 358, boxW, 66),
          const Radius.circular(16),
        ),
        Paint()..color = color.withValues(alpha: 0.14),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 358, boxW, 66),
          const Radius.circular(16),
        ),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      _drawCenteredText(
        canvas,
        label,
        Offset(x + boxW * 0.5, 391),
        const TextStyle(
          color: Color(0xFF0F172A),
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        maxWidth: boxW - 12,
      );
      if (i < steps.length - 1) {
        _drawCenteredText(
          canvas,
          '->',
          Offset(x + boxW + 13, 391),
          const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
          maxWidth: 26,
        );
      }
    }

    _drawPill(
      canvas,
      Offset(w * 0.5, 464),
      width: 280,
      height: 36,
      bg: const Color(0xFFE0E7FF),
      border: const Color(0xFF6366F1),
      label: 'Zero Server · Client-Side',
      textColor: const Color(0xFF312E81),
      fontSize: 15,
    );
  }

  static void _drawAdkEmblem(
    Canvas canvas,
    Offset center,
    double size, {
    ui.Image? logo,
  }) {
    final dst = Rect.fromCenter(center: center, width: size, height: size);
    if (logo != null) {
      final src = Rect.fromLTWH(
        0,
        0,
        logo.width.toDouble(),
        logo.height.toDouble(),
      );
      canvas.drawImageRect(
        logo,
        src,
        dst,
        Paint()..filterQuality = FilterQuality.high,
      );
      return;
    }

    // Crisp Google-color vector fallback matching the official ADK badge.
    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - size * 0.18),
        width: size * 0.78,
        height: size * 0.44,
      ),
      Radius.circular(size * 0.22),
    );
    canvas.drawRRect(
      pill,
      Paint()
        ..color = const Color(0xFF4285F4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.09,
    );
    canvas.drawCircle(
      Offset(center.dx - size * 0.14, center.dy - size * 0.18),
      size * 0.045,
      Paint()..color = const Color(0xFF4285F4),
    );
    canvas.drawCircle(
      Offset(center.dx + size * 0.14, center.dy - size * 0.18),
      size * 0.045,
      Paint()..color = const Color(0xFF34A853),
    );
    _drawCenteredText(
      canvas,
      '[ <  >',
      Offset(center.dx, center.dy + size * 0.22),
      TextStyle(
        color: const Color(0xFFEA4335),
        fontSize: size * 0.28,
        fontWeight: FontWeight.w800,
      ),
      maxWidth: size,
    );
  }

  static void _drawPill(
    Canvas canvas,
    Offset center, {
    required double width,
    required double height,
    required Color bg,
    required Color border,
    required String label,
    required Color textColor,
    required double fontSize,
  }) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: width, height: height),
      Radius.circular(height * 0.5),
    );
    canvas.drawRRect(rect, Paint()..color = bg);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = border.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    _drawCenteredText(
      canvas,
      label,
      center,
      TextStyle(
        color: textColor,
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
      ),
      maxWidth: width - 16,
    );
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
    )..layout();
    tp.paint(canvas, topLeft);
    tp.dispose();
  }

  static void _drawCenteredText(
    Canvas canvas,
    String text,
    Offset center,
    TextStyle style, {
    required double maxWidth,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    tp.paint(
      canvas,
      Offset(center.dx - tp.width * 0.5, center.dy - tp.height * 0.5),
    );
    tp.dispose();
  }
}
