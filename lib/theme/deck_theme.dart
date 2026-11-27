import 'package:material_ui/material_ui.dart';

/// Color tokens and typography helpers for the DevFest 2026 Incheon 3D deck.
abstract final class DeckPalette {
  static const Color bg = Color(0xFF070C18);
  static const Color bgDeep = Color(0xFF040711);
  static const Color panel = Color(0xFF0E1729);
  static const Color panelElevated = Color(0xFF152238);
  static const Color ink = Color(0xFFF8FAFC);
  static const Color inkDim = Color(0xFF94A3B8);
  static const Color inkMuted = Color(0xFF64748B);
  static const Color line = Color(0xFF283548);

  static const Color cyan = Color(0xFF38BDF8);
  static const Color amber = Color(0xFFFBBF24);
  static const Color emerald = Color(0xFF34D399);
  static const Color magenta = Color(0xFFF472B6);
  static const Color indigo = Color(0xFF818CF8);
  static const Color coral = Color(0xFFFB7185);
}

/// Logical 16:9 stage dimensions matching projector-safe layout.
abstract final class DeckLayout {
  static const Size canvasSize = Size(1600, 900);
  static const double margin = 56;
  static const double cardWidth = 570;
}

/// Typography presets for Korean + technical English presentation UI.
abstract final class DeckText {
  static const List<String> _displayFallbacks = <String>[
    'SF Pro Display',
    'Apple SD Gothic Neo',
    'Pretendard',
    'Noto Sans KR',
  ];

  static const List<String> _monoFallbacks = <String>[
    'SF Mono',
    'Menlo',
    'JetBrains Mono',
    'monospace',
  ];

  static TextStyle display(
    double size, {
    Color color = DeckPalette.ink,
    FontWeight weight = FontWeight.w700,
    double height = 1.15,
    double letterSpacing = -0.5,
  }) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
    letterSpacing: letterSpacing,
    fontFamilyFallback: _displayFallbacks,
  );

  static TextStyle body(
    double size, {
    Color color = DeckPalette.inkDim,
    FontWeight weight = FontWeight.w400,
    double height = 1.45,
  }) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
    fontFamilyFallback: _displayFallbacks,
  );

  static TextStyle mono(
    double size, {
    Color color = DeckPalette.cyan,
    FontWeight weight = FontWeight.w600,
    double letterSpacing = 0.6,
    double height = 1.4,
  }) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: letterSpacing,
    height: height,
    fontFamily: 'SF Mono',
    fontFamilyFallback: _monoFallbacks,
  );
}
