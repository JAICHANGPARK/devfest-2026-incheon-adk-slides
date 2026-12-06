import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../demo/demo_scenarios.dart';
import '../theme/deck_theme.dart';
import '../world/districts.dart';
import '../world/shot.dart';

/// A 3D world-space label projected onto the 2D HUD overlay.
class TalkPin {
  const TalkPin(
    this.worldPos,
    this.label, {
    this.order,
    this.sub,
    this.color = DeckPalette.cyan,
  });

  final vm.Vector3 worldPos;
  final String label;
  final int? order;
  final String? sub;
  final Color color;
}

/// Base class for structured visual rows and diagrams inside a [TalkCard].
sealed class FactItem {
  const FactItem({this.beat = 0});

  /// Beat index (0-based within the stop) from which this item is active.
  final int beat;
}

/// A compact key-value fact row (`label` -> `value`).
class FactRow extends FactItem {
  const FactRow(
    this.label,
    this.value, {
    this.accent = false,
    this.accentColor,
    super.beat = 0,
  });

  final String label;
  final String value;
  final bool accent;
  final Color? accentColor;
}

/// A speaker bio strip with avatar photo inside a [TalkCard].
class FactSpeaker extends FactItem {
  const FactSpeaker({
    required this.name,
    required this.role,
    required this.avatarAsset,
    super.beat = 0,
  });

  final String name;
  final String role;
  final String avatarAsset;
}

/// Single step node inside a [FactFlow] architecture diagram, optionally
/// carrying concrete runtime payload flow, detail bullets, and ADK Dart code.
class FlowStep {
  const FlowStep(
    this.title,
    this.sub,
    this.color, {
    this.headline,
    this.dataFlow,
    this.details = const <String>[],
    this.apiSignature,
  });

  final String title;
  final String sub;
  final Color color;
  final String? headline;
  final String? dataFlow;
  final List<String> details;
  final String? apiSignature;
}

/// A connected horizontal pipeline/architecture flow diagram rendered inside a [TalkCard].
class FactFlow extends FactItem {
  const FactFlow(
    this.steps, {
    this.highlightActiveBeat = false,
    super.beat = 0,
  });

  /// Ordered flow nodes (`FlowStep`).
  final List<FlowStep> steps;

  /// When `true`, highlights the step matching `beatIndex` and renders its
  /// step-by-step detail panel beneath the diagram.
  final bool highlightActiveBeat;
}

/// A horizontal architectural trade-off scale (`FactScale`).
class FactScale extends FactItem {
  const FactScale(
    this.leftLabel,
    this.rightLabel,
    this.markers, {
    super.beat = 0,
  });

  final String leftLabel;
  final String rightLabel;

  /// Tuple of `(label, normalizedPosition [-1..1], isHighlighted)`.
  final List<(String label, double pos, bool highlight)> markers;
}

/// Minimalist HUD card displayed on the left side of the 3D stage.
class TalkCard {
  const TalkCard(
    this.title,
    this.summary,
    this.facts, {
    this.eyebrow,
    this.codeTitle,
    this.codeSnippet,
    this.runnableScenario,
    this.codeHighlights = const <int, List<int>>{},
    this.beatNotes = const <int, String>{},
  });

  final String title;
  final String summary;
  final List<FactItem> facts;
  final String? eyebrow;
  final String? codeTitle;
  final String? codeSnippet;
  final DemoScenarioId? runnableScenario;

  /// Optional 1-based line numbers to highlight for a given [TalkBeat] index.
  final Map<int, List<int>> codeHighlights;

  /// Concise 1-line Korean explanation shown below code for a given beat index.
  final Map<int, String> beatNotes;
}

/// Overlay presentation mode for a [TalkBeat].
enum SlideOverlayMode {
  /// Standard 3D scene + left-side HUD card.
  none,

  /// Full-bleed plain 2D opening slide (`IntroSlides`).
  intro2d,

  /// Seamless 2D->3D zoom-out pullback from the rooftop laptop screen.
  deskReveal,

  /// Full-bleed 2D architecture deep-dive slide (`AdkDeepDiveSlide`).
  deepDive2d,

  /// Full-bleed interactive LM Studio + Gemma 4 + Web Search studio (`LocalLlmStudioView`).
  localLlmStudio2d,

  /// Full-bleed orbital `adk web` monitor studio (`AdkWebStudioView`).
  adkWebStudio2d,

  /// Finale flight back to the rooftop laptop as its lid closes to end the talk.
  deskClosing,
}

/// Controls which portions of a [TalkCard] are shown on a given [TalkBeat] so
/// dense explanation flows and runnable Dart code fit cleanly without scrolling.
enum TalkCardDisplay {
  /// Show both facts and code snippet (default).
  full,

  /// Show only the header, summary, and facts/flow diagram.
  conceptOnly,

  /// Show only the header, summary, and runnable code block.
  codeOnly,
}

/// A single camera beat within a [TalkStop].
class TalkBeat {
  const TalkBeat({
    required this.shot,
    this.fly = 1.6,
    this.chapter = false,
    this.showCard = true,
    this.cardDisplay = TalkCardDisplay.full,
    this.stepIndex,
    this.cardOverride,
    this.district = DistrictId.overview,
    this.pins = const <TalkPin>[],
    this.showLivePanel = false,
    this.livePresetPrompt,
    this.overlayMode = SlideOverlayMode.none,
    this.introPage = 0,
    this.deepDivePage = 0,
    this.useDeskRevealFlight = false,
    this.useConferenceZoomFlight = false,
    this.useDataCenterEntryFlight = false,
    this.useDataCenterZoomFlight = false,
    this.useSpaceEntryFlight = false,
    this.useSpaceZoomFlight = false,
  });

  final Shot shot;
  final double fly;
  final bool chapter;
  final bool showCard;
  final TalkCardDisplay cardDisplay;
  final int? stepIndex;
  final TalkCard? cardOverride;
  final DistrictId district;
  final List<TalkPin> pins;
  final bool showLivePanel;
  final String? livePresetPrompt;
  final SlideOverlayMode overlayMode;
  final int introPage;
  final int deepDivePage;
  final bool useDeskRevealFlight;
  final bool useConferenceZoomFlight;
  final bool useDataCenterEntryFlight;
  final bool useDataCenterZoomFlight;
  final bool useSpaceEntryFlight;
  final bool useSpaceZoomFlight;
}

/// One stop along a section's route, pairing a [TalkCard] with 1+ camera beats.
class TalkStop {
  const TalkStop({
    required this.id,
    required this.label,
    required this.card,
    required this.beats,
  });

  final String id;
  final String label;
  final TalkCard card;
  final List<TalkBeat> beats;
}

/// Top-level presentation chapter (`00`–`07`) for keyboard jump & progress bar.
class TalkSection {
  const TalkSection({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.badges,
    required this.stops,
  });

  final String number;
  final String title;
  final String subtitle;
  final List<String> badges;
  final List<TalkStop> stops;
}
