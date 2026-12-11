import 'package:material_ui/material_ui.dart';

/// Daylight architectural editorial palette for the DevFest 2026 Incheon deck.
abstract final class DeckPalette {
  static const Color bg = Color(0xFFEDF2F7);
  static const Color bgDeep = Color(0xFFE2E8F0);
  static const Color panel = Color(0xFFFFFFFF);
  static const Color panelElevated = Color(0xFFF8FAFC);
  static const Color ink = Color(0xFF0F172A);
  static const Color inkDim = Color(0xFF475569);
  static const Color inkMuted = Color(0xFF64748B);
  static const Color line = Color(0xFFCBD5E1);

  // Architectural & Flutter editorial accents (restrained, zero neon glare).
  static const Color cyan = Color(0xFF0B63CE); // Flutter blue
  static const Color amber = Color(0xFFB45309); // Warm ochre
  static const Color emerald = Color(0xFF0F766E); // Forest teal
  static const Color magenta = Color(0xFF9D174D); // Muted plum
  static const Color indigo = Color(0xFF3730A3); // Architectural indigo
  static const Color coral = Color(0xFFC2410C); // Terracotta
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

  static const List<String> _codeFallbacks = <String>[
    'JetBrains Mono',
    'Apple SD Gothic Neo',
    'Pretendard',
    'Noto Sans KR',
    'SF Mono',
    'Menlo',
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

  static TextStyle code(
    double size, {
    Color color = const Color(0xFFF1F5F9),
    FontWeight weight = FontWeight.w400,
    double letterSpacing = 0.0,
    double height = 1.34,
  }) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: letterSpacing,
    height: height,
    fontFamily: 'JetBrains Mono',
    fontFamilyFallback: _codeFallbacks,
  );
}
