import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// Drives the live interactive Flutter Counter + `adk_dart` display mounted on
/// the 3D After smartphone in Section `01` (`why_adk_dart`).
///
/// Each animation cycle, `entry_dash` hops onto a physical 3D `+` FAB button,
/// depressing it while incrementing the live counter and updating the GPU screen
/// texture.
class FlutterPhoneAppDisplay {
  FlutterPhoneAppDisplay();

  static const int texWidth = 360;
  static const int texHeight = 500;
  static const double cycleSeconds = 1.4;

  final UnlitMaterial screenMaterial = UnlitMaterial()
    ..displayReferred = true
    ..baseColorFactor = vm.Vector4(1, 1, 1, 1);

  int _count = 0;
  bool _pressed = false;
  double _elapsed = 0.0;
  int _lastIncrementCycle = -1;
  int _renderedCount = -1;
  bool _renderedPressed = false;
  bool _dirty = true;
  bool _baking = false;

  /// Current counter value shown on the 3D Flutter phone screen.
  int get count => _count;

  /// Whether the virtual/physical `+` FAB is currently pressed.
  bool get isPressed => _pressed;

  /// Explicitly updates the counter value from external UI clicks and marks
  /// the 3D screen texture dirty for immediate re-bake.
  void setCount(int newCount) {
    final clamped = newCount < 0 ? 0 : newCount;
    _count = clamped;
    _pressed = true;
    _dirty = true;
  }

  /// Increments the counter from a direct user interaction.
  void tapIncrement() => setCount((_count % 999) + 1);

  /// Advances the Dash tap cycle by [dt] seconds and returns per-frame
  /// kinematics for the 3D `+` button and `entry_dash`.
  ({
    double dashHopY,
    double buttonPress,
    bool isJumping,
    bool didIncrement,
  }) step(double dt, {bool active = true}) {
    if (!active) {
      _pressed = false;
      return (
        dashHopY: 0.0,
        buttonPress: 0.0,
        isJumping: false,
        didIncrement: false,
      );
    }

    _elapsed += dt;
    final cycleIndex = (_elapsed / cycleSeconds).floor();
    final phase = (_elapsed % cycleSeconds) / cycleSeconds;

    var dashHopY = 0.0;
    var buttonPress = 0.0;
    var isJumping = false;
    var didIncrement = false;

    if (phase < 0.38) {
      dashHopY = math.sin((phase / 0.38) * math.pi) * 0.72;
      isJumping = true;
    } else if (phase < 0.56) {
      buttonPress = math.sin(((phase - 0.38) / 0.18) * math.pi);
      if (cycleIndex > _lastIncrementCycle) {
        _lastIncrementCycle = cycleIndex;
        _count = (_count % 99) + 1;
        didIncrement = true;
      }
    }

    _pressed = buttonPress > 0.12;
    if (_count != _renderedCount || _pressed != _renderedPressed) {
      _dirty = true;
    }

    return (
      dashHopY: dashHopY,
      buttonPress: buttonPress,
      isJumping: isJumping,
      didIncrement: didIncrement,
    );
  }

  /// Re-bakes the Flutter Counter UI onto a GPU [Texture2D] when counter or
  /// press state has changed.
  Future<void> syncTextureIfNeeded({bool force = false}) async {
    if (_baking) return;
    if (!force &&
        !_dirty &&
        _renderedCount == _count &&
        _renderedPressed == _pressed) {
      return;
    }

    _baking = true;
    final targetCount = _count;
    final targetPressed = _pressed;
    _dirty = false;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      Rect.fromLTWH(0, 0, texWidth.toDouble(), texHeight.toDouble()),
    );
    paintCounterApp(
      canvas,
      Size(texWidth.toDouble(), texHeight.toDouble()),
      count: targetCount,
      pressed: targetPressed,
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
      _renderedCount = targetCount;
      _renderedPressed = targetPressed;
    } finally {
      image.dispose();
      _baking = false;
    }

    if (_count != _renderedCount || _pressed != _renderedPressed) {
      _dirty = true;
    }
  }

  /// Paints the crisp Flutter Counter + `adk_dart` local runner UI into [size].
  static void paintCounterApp(
    Canvas canvas,
    Size size, {
    required int count,
    required bool pressed,
  }) {
    final w = size.width;
    final h = size.height;

    // Clean Material 3 light canvas.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFFF8FAFC),
    );

    // Status bar + Flutter sky-blue AppBar.
    const appBarHeight = 82.0;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, appBarHeight),
      Paint()..color = const Color(0xFF0284C7),
    );
    _drawText(
      canvas,
      '9:41',
      const Offset(18, 8),
      const TextStyle(
        color: Color(0xFFE0F2FE),
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
    // Battery / signal glyphs.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w - 40, 10, 22, 11),
        const Radius.circular(3),
      ),
      Paint()
        ..color = const Color(0xFFE0F2FE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawRect(
      Rect.fromLTWH(w - 37.5, 12.5, 15, 6),
      Paint()..color = const Color(0xFFE0F2FE),
    );
    _drawText(
      canvas,
      'Flutter + adk_dart',
      const Offset(20, 38),
      const TextStyle(
        color: Color(0xFFFFFFFF),
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    );

    // In-App Agent Status Pill.
    final pillRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.5, 118), width: 220, height: 32),
      const Radius.circular(16),
    );
    canvas.drawRRect(
      pillRect,
      Paint()..color = const Color(0xFFDCFCE7),
    );
    canvas.drawRRect(
      pillRect,
      Paint()
        ..color = const Color(0xFF10B981).withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      Offset(w * 0.5 - 86, 118),
      5.0,
      Paint()..color = const Color(0xFF10B981),
    );
    _drawCenteredText(
      canvas,
      'In-App Agent · Local',
      Offset(w * 0.5 + 8, 118),
      const TextStyle(
        color: Color(0xFF065F46),
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
      ),
      maxWidth: 190,
    );

    // Counter Subtitle + Live Hero Counter.
    _drawCenteredText(
      canvas,
      'You have pushed the button:',
      Offset(w * 0.5, 182),
      const TextStyle(
        color: Color(0xFF475569),
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      maxWidth: w - 40,
    );
    _drawCenteredText(
      canvas,
      '$count',
      Offset(w * 0.5, 256),
      TextStyle(
        color: pressed ? const Color(0xFF0284C7) : const Color(0xFF0F172A),
        fontSize: pressed ? 102 : 96,
        fontWeight: FontWeight.w800,
        letterSpacing: -2.0,
      ),
      maxWidth: w - 40,
    );

    // Live Local Runner Card.
    final runnerCard = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.5, 358), width: w - 44, height: 64),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      runnerCard,
      Paint()..color = const Color(0xFFE0F2FE),
    );
    canvas.drawRRect(
      runnerCard,
      Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    _drawCenteredText(
      canvas,
      'adk_dart Runner · Stream<Event>',
      Offset(w * 0.5, 344),
      const TextStyle(
        color: Color(0xFF0369A1),
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
      ),
      maxWidth: w - 64,
    );
    _drawCenteredText(
      canvas,
      count == 0 ? 'Ready for Dash tap' : 'Event #$count -> 0ms (Local)',
      Offset(w * 0.5, 369),
      const TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      maxWidth: w - 64,
    );

    // Bottom-right Material 3 '+' FloatingActionButton.
    final fabCenter = Offset(w - 54, h - 62);
    if (pressed) {
      canvas.drawCircle(
        fabCenter,
        40,
        Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.34),
      );
    }
    canvas.drawCircle(
      fabCenter + const Offset(0, 3),
      28,
      Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.18),
    );
    canvas.drawCircle(
      fabCenter,
      pressed ? 25.5 : 28.0,
      Paint()
        ..color = pressed ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
    );
    final plusPaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      fabCenter + const Offset(-10, 0),
      fabCenter + const Offset(10, 0),
      plusPaint,
    );
    canvas.drawLine(
      fabCenter + const Offset(0, -10),
      fabCenter + const Offset(0, 10),
      plusPaint,
    );

    // Bottom home indicator bar.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.5, h - 14), width: 112, height: 5),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFF94A3B8),
    );
  }

  /// Builds a `+Z`-facing quad with upright UVs matching `flutter_scene`'s
  /// north-facing camera basis (`screen-left = +X`, `screen-right = -X`).
  static MeshGeometry buildScreenQuad(double w, double h) {
    final hw = w * 0.5;
    final hh = h * 0.5;
    final positions = Float32List.fromList([
      hw, -hh, 0.0,
      -hw, -hh, 0.0,
      -hw, hh, 0.0,
      hw, hh, 0.0,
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
    tp.paint(canvas, Offset(center.dx - tp.width * 0.5, center.dy - tp.height * 0.5));
    tp.dispose();
  }
}
