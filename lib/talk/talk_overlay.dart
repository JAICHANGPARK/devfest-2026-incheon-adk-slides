import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_scene/scene.dart';

import '../demo/adk_web_studio_view.dart';
import '../demo/demo_adk_runtime.dart';
import '../demo/demo_scenarios.dart';
import '../demo/local_llm_studio_view.dart';
import '../theme/deck_theme.dart';
import '../world/math_helpers.dart';
import 'adk_deep_dive_slides.dart';
import 'intro_slide_view.dart';
import 'talk_controller.dart';
import 'talk_models.dart';

/// Restrained keynote overlay layer floating above the 3D scene: thin top
/// progress track, crisp world pins, readable editorial card with large
/// syntax-highlighted code, and minimalist bottom stop track.
class TalkOverlay extends StatelessWidget {
  const TalkOverlay({
    super.key,
    required this.talk,
    required this.camera,
    this.onRunScenario,
    this.runtime,
    this.liveInputFocus,
    this.disableNativeWebView = false,
    this.hideAdkWebStudio = false,
    this.notesActiveOverride,
    this.onToggleNotes,
    this.enablePresenterNotes = true,
  });

  final TalkController talk;
  final PerspectiveCamera camera;
  final void Function(DemoScenarioId scenario)? onRunScenario;
  final DemoAdkRuntime? runtime;
  final FocusNode? liveInputFocus;
  final bool disableNativeWebView;
  final bool hideAdkWebStudio;
  final bool? notesActiveOverride;
  final VoidCallback? onToggleNotes;
  final bool enablePresenterNotes;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: talk,
      builder: (context, _) {
        final section = talk.section;
        final card = talk.card;
        final beat = talk.beat;
        final introAlpha = talk.introFadeOpacity;
        final deepDiveAlpha = talk.deepDiveFadeOpacity;
        final localStudioAlpha = talk.localStudioFadeOpacity;
        final adkWebStudioAlpha = talk.adkWebStudioFadeOpacity;
        final cardAlpha = talk.hudCardOpacity;
        final chromeAlpha = talk.chromeOpacity;
        final nightFactor = smoothstep(0.75, 0.96, talk.dayProgress);
        final mistColor =
            Color.lerp(DeckPalette.bg, const Color(0xFF0A1124), nightFactor)!;
        final mistTopAlpha = 0.70 - 0.22 * nightFactor;
        final mistMidAlpha = 0.30 - 0.12 * nightFactor;
        final pins = talk.isOverview
            ? talk.sections.first.stops.first.beats.last.pins
            : beat.pins;

        final showFacts =
            beat.cardDisplay != TalkCardDisplay.codeOnly &&
            card.facts.isNotEmpty;
        final showCode =
            beat.cardDisplay != TalkCardDisplay.conceptOnly &&
            card.codeSnippet != null;
        final hasFlowFact =
            showFacts && card.facts.any((f) => f is FactFlow);
        final cardWidth = (showCode && !talk.showLivePanel)
            ? 820.0
            : (hasFlowFact && !talk.showLivePanel)
            ? 760.0
            : 630.0;
        final effectiveStep = beat.stepIndex ?? talk.beatIndex;

        return Stack(
          fit: StackFit.expand,
          children: [
            // Soft left-side atmospheric mist so white editorial cards stay legible.
            if (!talk.isOverview &&
                !talk.isIntro2d &&
                !talk.isDeepDive2d &&
                !talk.isLocalLlmStudio2d &&
                !talk.isAdkWebStudio2d &&
                beat.showCard &&
                cardAlpha > 0.01)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: cardWidth + 190,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: cardAlpha,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            mistColor.withValues(alpha: mistTopAlpha),
                            mistColor.withValues(alpha: mistMidAlpha),
                            mistColor.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.58, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Projected 3D world-space labels (clamped cleanly outside left HUD card).
            if (pins.isNotEmpty &&
                chromeAlpha * cardAlpha > 0.01 &&
                !talk.isDeepDive2d &&
                !talk.isLocalLlmStudio2d &&
                !talk.isAdkWebStudio2d)
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: chromeAlpha * cardAlpha,
                    child: _WorldPinsLayer(
                      pins: pins,
                      camera: camera,
                      spacious: talk.isOverview || !beat.showCard || pins.length <= 4,
                      occludedCardRect: (!talk.isOverview && !talk.isIntro2d && beat.showCard)
                          ? Rect.fromLTWH(DeckLayout.margin, 26, cardWidth, 784)
                          : null,
                    ),
                  ),
                ),
              ),

            // Full-bleed plain 2D architecture deep-dive slides (`00 -> ADK란?`),
            // cross-fading in after zooming into the 3D conference room monitor.
            if (deepDiveAlpha > 0.001)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: 74,
                child: IgnorePointer(
                  ignoring: deepDiveAlpha < 0.9,
                  child: Opacity(
                    opacity: deepDiveAlpha,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: SelectionArea(
                        key: ValueKey('deep_dive_${talk.activeDeepDivePage}'),
                        child: AdkDeepDiveSlide(
                          page: talk.activeDeepDivePage,
                          onSelectStep: (idx) => talk.jumpToBeat(idx),
                          onBackTo3d: talk.toggleOverview,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Full-bleed interactive LM Studio + Gemma 4 + Web Search workbench,
            // cross-fading in after zooming into the opened Data Center laptop.
            if (localStudioAlpha > 0.001 &&
                runtime != null &&
                liveInputFocus != null)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: 74,
                child: IgnorePointer(
                  ignoring: localStudioAlpha < 0.9,
                  child: Opacity(
                    opacity: localStudioAlpha,
                    child: LocalLlmStudioView(
                      runtime: runtime!,
                      inputFocusNode: liveInputFocus!,
                      onBackTo3d: () => talk.jumpToBeat(0),
                    ),
                  ),
                ),
              ),

            // Full-bleed orbital `adk web` monitor studio, cross-fading in
            // after zooming into the spaceship command bridge console.
            if (!hideAdkWebStudio &&
                adkWebStudioAlpha > 0.001 &&
                runtime != null &&
                liveInputFocus != null)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: 74,
                child: IgnorePointer(
                  ignoring: adkWebStudioAlpha < 0.9,
                  child: Opacity(
                    opacity: adkWebStudioAlpha,
                    child: AdkWebStudioView(
                      runtime: runtime!,
                      inputFocusNode: liveInputFocus!,
                      disableNativeWebView: disableNativeWebView,
                      onBackTo3d: () => talk.jumpToBeat(0),
                    ),
                  ),
                ),
              ),

            // Full-bleed plain 2D opening deck fading into the 3D laptop reveal.
            if (introAlpha > 0.001)
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: !talk.isIntro2d,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragEnd: (details) {
                      final vx = details.primaryVelocity ?? 0.0;
                      if (vx < -260) {
                        talk.next();
                      } else if (vx > 260) {
                        talk.back();
                      }
                    },
                    child: Opacity(
                      opacity: introAlpha,
                      child: IntroSlideView(
                        page: talk.activeIntroPage,
                        time: talk.introSlideTime,
                      ),
                    ),
                  ),
                ),
              ),

            // Quiet 4px top hairline progress bar (no heavy header chrome).
            if (chromeAlpha > 0.01)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: Opacity(
                  opacity: chromeAlpha,
                  child: _TopProgressBar(talk: talk),
                ),
              ),

            // Left-side Editorial Keynote Card.
            if (!talk.isOverview &&
                !talk.isIntro2d &&
                !talk.isDeepDive2d &&
                !talk.isLocalLlmStudio2d &&
                !talk.isAdkWebStudio2d &&
                beat.showCard &&
                cardAlpha > 0.01)
              Positioned(
                left: DeckLayout.margin,
                top: 26,
                width: cardWidth,
                child: IgnorePointer(
                  ignoring: cardAlpha < 0.9,
                  child: Opacity(
                    opacity: cardAlpha,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(-0.03, 0),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: SelectionArea(
                        key: ValueKey(
                          '${section.number}_${talk.stop.id}_${beat.cardDisplay.name}_${effectiveStep}_${beat.cardOverride != null}',
                        ),
                        child: _HudCard(
                          section: section,
                          card: card,
                          cardDisplay: beat.cardDisplay,
                          beatIndex: effectiveStep,
                          compactWidth: talk.showLivePanel,
                          onSelectBeat: (step) {
                            final beats = talk.stop.beats;
                            var targetIdx = beats.indexWhere(
                              (b) =>
                                  (b.stepIndex ?? beats.indexOf(b)) == step &&
                                  b.cardDisplay == beat.cardDisplay,
                            );
                            if (targetIdx < 0) {
                              targetIdx = beats.indexWhere(
                                (b) => (b.stepIndex ?? beats.indexOf(b)) == step,
                              );
                            }
                            if (targetIdx >= 0) {
                              talk.jumpToBeat(targetIdx);
                            }
                          },
                          onRunScenario: onRunScenario,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Overview banner when flying above the whole city (`O`).
            if (talk.isOverview)
              Positioned(
                left: DeckLayout.margin,
                top: 38,
                child: _OverviewBanner(onReturn: talk.toggleOverview),
              ),

            // Quiet bottom dotted route bar (`●──●──◉──○`).
            if (chromeAlpha > 0.01)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 74,
                child: Opacity(
                  opacity: chromeAlpha,
                  child: _BottomRouteBar(
                    talk: talk,
                    notesActiveOverride: notesActiveOverride,
                    onToggleNotes: onToggleNotes,
                    enablePresenterNotes: enablePresenterNotes,
                  ),
                ),
              ),

            // Closing Quick Start + Q&A + Dual QR overlay after the rooftop laptop lid closes.
            if (talk.closingBannerOpacity > 0.01)
              Positioned(
                top: 26,
                left: 36,
                right: 36,
                child: Opacity(
                  opacity: talk.closingBannerOpacity,
                  child: SelectionArea(
                    child: _ClosingSignOffBanner(card: talk.card),
                  ),
                ),
              ),

            // Blackout overlay (`B` or `.`).
            if (talk.isBlank)
              Positioned.fill(
                child: GestureDetector(
                  onTap: talk.toggleBlank,
                  child: Container(color: Colors.black),
                ),
              ),

            // Keyboard shortcut reference (`H`).
            if (talk.helpVisible)
              Positioned.fill(
                child: _HelpModal(
                  onClose: talk.toggleHelp,
                  enablePresenterNotes: enablePresenterNotes,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Thin 4px clickable progress track along the top edge (`Rahiche` style).
class _TopProgressBar extends StatelessWidget {
  const _TopProgressBar({required this.talk});

  final TalkController talk;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 12,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < talk.sections.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => talk.jumpToSection(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: i == talk.sectionIndex ? 5 : 4,
                  margin: EdgeInsets.only(right: i < talk.sections.length - 1 ? 2 : 0),
                  color: i < talk.sectionIndex
                      ? DeckPalette.cyan.withValues(alpha: 0.45)
                      : i == talk.sectionIndex
                      ? DeckPalette.cyan
                      : DeckPalette.line.withValues(alpha: 0.7),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HudCard extends StatelessWidget {
  const _HudCard({
    required this.section,
    required this.card,
    required this.cardDisplay,
    required this.beatIndex,
    required this.compactWidth,
    this.onSelectBeat,
    this.onRunScenario,
  });

  final TalkSection section;
  final TalkCard card;
  final TalkCardDisplay cardDisplay;
  final int beatIndex;
  final bool compactWidth;
  final void Function(int beatIndex)? onSelectBeat;
  final void Function(DemoScenarioId scenario)? onRunScenario;

  @override
  Widget build(BuildContext context) {
    final showFacts =
        cardDisplay != TalkCardDisplay.codeOnly && card.facts.isNotEmpty;
    final showCode =
        cardDisplay != TalkCardDisplay.conceptOnly && card.codeSnippet != null;
    final flowFact = card.facts.whereType<FactFlow>().firstOrNull;
    final hasApiFlow =
        showFacts &&
        flowFact != null &&
        flowFact.steps.any((s) => s.apiSignature != null);
    final isSplitConcept =
        cardDisplay == TalkCardDisplay.conceptOnly && flowFact != null;
    final hasDenseFlow =
        isSplitConcept &&
        flowFact.steps.any((s) => s.dataFlow != null) &&
        card.facts.length > 1;
    final isSplitCode =
        cardDisplay == TalkCardDisplay.codeOnly && flowFact != null;
    final compactVertical = showCode || hasApiFlow;
    final highlighted = card.codeHighlights[beatIndex] ?? const <int>[];
    final beatNote = card.beatNotes[beatIndex];
    final eyebrowBase = card.eyebrow ?? section.title;
    final String eyebrowText;
    if (isSplitCode) {
      final safeStep = beatIndex.clamp(0, flowFact.steps.length - 1);
      final stepTitle = flowFact.steps[safeStep].title;
      eyebrowText =
          '$eyebrowBase · ${safeStep + 1}/${flowFact.steps.length}단계 코드 ($stepTitle)';
    } else if (cardDisplay == TalkCardDisplay.codeOnly) {
      eyebrowText = '$eyebrowBase · 실제 코드';
    } else if (isSplitConcept) {
      eyebrowText = '$eyebrowBase · 단계별 설명';
    } else {
      eyebrowText = eyebrowBase;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 784),
          child: SingleChildScrollView(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                30,
                hasApiFlow ? 16 : (isSplitConcept ? 24 : (compactVertical ? 22 : 28)),
                30,
                hasApiFlow ? 16 : (isSplitConcept ? 24 : (compactVertical ? 22 : 28)),
              ),
              decoration: BoxDecoration(
                color: DeckPalette.panel.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: DeckPalette.line, width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    eyebrowText,
                    style: DeckText.mono(
                      hasApiFlow ? 14.5 : 15.5,
                      color: DeckPalette.inkMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  SizedBox(height: hasApiFlow ? 5 : 7),
                  Text(
                    card.title,
                    style: DeckText.display(
                      hasApiFlow
                          ? 32.0
                          : (isSplitConcept ? 36.0 : (showCode ? 34.0 : 40.0)),
                      height: 1.15,
                      weight: FontWeight.w800,
                    ),
                  ),
                  if (!isSplitCode) ...[
                    SizedBox(height: hasApiFlow ? 6 : 9),
                    Text(
                      card.summary,
                      style: DeckText.body(
                        hasApiFlow
                            ? 17.5
                            : (isSplitConcept
                                ? 19.5
                                : (showCode ? 18.5 : 20.5)),
                        color: DeckPalette.inkDim,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (showFacts) ...[
                    SizedBox(height: hasApiFlow ? 8 : 14),
                    Container(height: 1, color: DeckPalette.line),
                    SizedBox(height: hasApiFlow ? 8 : 14),
                    for (var i = 0; i < card.facts.length; i++) ...[
                      if (i > 0) SizedBox(height: hasApiFlow ? 9 : (hasDenseFlow ? 8 : 12)),
                      _buildFact(
                        card.facts[i],
                        largeDetail: !hasApiFlow && !hasDenseFlow,
                        mediumDetail: hasDenseFlow,
                      ),
                    ],
                  ],
                  if (isSplitCode) ...[
                    const SizedBox(height: 12),
                    _FactFlowDiagram(
                      flow: flowFact,
                      beatIndex: beatIndex,
                      onSelectBeat: onSelectBeat,
                      compact: true,
                      showDetailPanel: false,
                    ),
                  ],
                  if (showCode) ...[
                    SizedBox(height: isSplitCode ? 10 : 14),
                    Builder(
                      builder: (context) {
                        final codeLines = card.codeSnippet!.split('\n').length;
                        final double codeFontSize;
                        if (compactWidth) {
                          codeFontSize = codeLines >= 13
                              ? 13.0
                              : (codeLines >= 10 ? 14.5 : 15.5);
                        } else if (isSplitCode) {
                          codeFontSize = codeLines >= 12
                              ? 16.5
                              : (codeLines >= 10 ? 16.5 : 18.0);
                        } else if (showFacts) {
                          codeFontSize = codeLines >= 13
                              ? 15.0
                              : (codeLines >= 10 ? 16.0 : 17.5);
                        } else {
                          codeFontSize = codeLines >= 13
                              ? 15.0
                              : (codeLines >= 10 ? 17.5 : 19.0);
                        }
                        return AdkCodeBlock(
                          title: card.codeTitle ?? 'example.dart',
                          code: card.codeSnippet!,
                          fontSize: codeFontSize,
                          highlightLines: highlighted,
                          beatNote: beatNote,
                          onRun: card.runnableScenario != null && onRunScenario != null
                              ? () => onRunScenario!(card.runnableScenario!)
                              : null,
                        );
                      },
                    ),
                  ] else if (cardDisplay == TalkCardDisplay.full &&
                      card.runnableScenario != null &&
                      onRunScenario != null) ...[
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () => onRunScenario!(card.runnableScenario!),
                      style: FilledButton.styleFrom(
                        backgroundColor: DeckPalette.emerald,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      ),
                      icon: const Icon(Icons.play_arrow, size: 18),
                      label: Text(
                        '코드 실행 (R)',
                        style: DeckText.mono(15.5, color: Colors.white),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFact(
    FactItem item, {
    bool largeDetail = false,
    bool mediumDetail = false,
  }) {
    final active = beatIndex >= item.beat;
    final isCurrentBeatHighlight = item.beat > 0 && beatIndex == item.beat;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 240),
      opacity: active ? 1.0 : 0.34,
      child: switch (item) {
        FactRow() => Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            SizedBox(
              width: 136,
              child: Text(
                item.label,
                style: DeckText.mono(
                  largeDetail ? 16.5 : 16.0,
                  color: (item.accent || isCurrentBeatHighlight)
                      ? DeckPalette.ink
                      : DeckPalette.inkMuted,
                  weight: isCurrentBeatHighlight ? FontWeight.w700 : FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.value,
                style: DeckText.body(
                  mediumDetail ? 17.5 : 19.5,
                  color: (item.accent || isCurrentBeatHighlight)
                      ? DeckPalette.ink
                      : DeckPalette.inkDim,
                  weight: (item.accent || isCurrentBeatHighlight)
                      ? FontWeight.w600
                      : FontWeight.w400,
                  height: mediumDetail ? 1.32 : 1.38,
                ),
              ),
            ),
          ],
        ),
        FactSpeaker() => Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: DeckPalette.line, width: 1.0),
                color: DeckPalette.panelElevated,
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                item.avatarAsset,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.15),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.name,
                    style: DeckText.display(20, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.role,
                    style: DeckText.body(
                      15.5,
                      color: DeckPalette.inkDim,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        FactFlow() => _FactFlowDiagram(
          flow: item,
          beatIndex: beatIndex,
          onSelectBeat: onSelectBeat,
          largeDetail: largeDetail,
          mediumDetail: mediumDetail,
        ),
        FactScale() => _FactScaleBar(scale: item),
      },
    );
  }
}

class _FactFlowDiagram extends StatelessWidget {
  const _FactFlowDiagram({
    required this.flow,
    required this.beatIndex,
    this.onSelectBeat,
    this.compact = false,
    this.showDetailPanel = true,
    this.largeDetail = false,
    this.mediumDetail = false,
  });

  final FactFlow flow;
  final int beatIndex;
  final void Function(int beatIndex)? onSelectBeat;
  final bool compact;
  final bool showDetailPanel;
  final bool largeDetail;
  final bool mediumDetail;

  @override
  Widget build(BuildContext context) {
    final stepCount = flow.steps.length;
    final activeIdx = flow.highlightActiveBeat && stepCount > 0
        ? beatIndex.clamp(0, stepCount - 1)
        : -1;
    final activeStep = activeIdx >= 0 ? flow.steps[activeIdx] : null;
    final hasDetailPanel =
        showDetailPanel &&
        activeStep != null &&
        (activeStep.headline != null ||
            activeStep.details.isNotEmpty ||
            activeStep.apiSignature != null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < stepCount; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Center(
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: DeckPalette.inkDim,
                      ),
                    ),
                  ),
                Expanded(
                  child: _buildStepBox(flow.steps[i], i, activeIdx),
                ),
              ],
            ],
          ),
        ),
        if (hasDetailPanel) ...[
          SizedBox(height: compact ? 6 : 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _ActiveStepDetailPanel(
              key: ValueKey('step_detail_$activeIdx'),
              stepNumber: activeIdx + 1,
              totalSteps: stepCount,
              step: activeStep,
              compact: compact,
              large: largeDetail,
              medium: mediumDetail,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStepBox(FlowStep step, int index, int activeIdx) {
    final isStepping = activeIdx >= 0;
    final isActive = index == activeIdx;
    final isPast = isStepping && index < activeIdx;
    final isFuture = isStepping && index > activeIdx;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: isFuture ? 0.48 : (isPast ? 0.85 : 1.0),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isStepping && onSelectBeat != null
            ? () => onSelectBeat!(index)
            : null,
        child: MouseRegion(
          cursor: isStepping && onSelectBeat != null
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isActive ? const Color(0xFF111827) : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isActive
                    ? const Color(0xFF111827)
                    : const Color(0xFFE2E8F0),
                width: 1.0,
              ),
            ),
            child: Padding(
              padding: compact
                  ? const EdgeInsets.fromLTRB(9, 6, 9, 6)
                  : const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          step.title,
                          maxLines: 2,
                          softWrap: true,
                          style: DeckText.mono(
                            compact ? 13.5 : 16.0,
                            color: isActive ? Colors.white : DeckPalette.ink,
                            weight: FontWeight.w700,
                            letterSpacing: 0.0,
                            height: 1.2,
                          ),
                        ),
                      ),
                      if (isPast)
                        const Icon(
                          Icons.check,
                          size: 13,
                          color: DeckPalette.inkMuted,
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    step.sub,
                    maxLines: 2,
                    softWrap: true,
                    style: DeckText.body(
                      compact ? 12.5 : 14.5,
                      color: isActive
                          ? const Color(0xFFCBD5E1)
                          : DeckPalette.inkDim,
                      weight: isActive ? FontWeight.w500 : FontWeight.w400,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveStepDetailPanel extends StatelessWidget {
  const _ActiveStepDetailPanel({
    super.key,
    required this.stepNumber,
    required this.totalSteps,
    required this.step,
    this.compact = false,
    this.large = false,
    this.medium = false,
  });

  final int stepNumber;
  final int totalSteps;
  final FlowStep step;
  final bool compact;
  final bool large;
  final bool medium;

  @override
  Widget build(BuildContext context) {
    final stepNum = stepNumber.toString().padLeft(2, '0');
    final totalStr = totalSteps.toString().padLeft(2, '0');

    return Container(
      padding: large
          ? const EdgeInsets.fromLTRB(16, 14, 16, 14)
          : (medium
              ? const EdgeInsets.fromLTRB(14, 10, 14, 10)
              : (compact
                  ? const EdgeInsets.fromLTRB(12, 6, 12, 6)
                  : const EdgeInsets.fromLTRB(14, 8, 14, 8))),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$stepNum / $totalStr',
                style: DeckText.mono(
                  large ? 15.0 : (compact ? 12.5 : 13.5),
                  color: DeckPalette.inkMuted,
                  weight: FontWeight.w600,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  step.headline ?? '${step.title} · ${step.sub}',
                  style: DeckText.display(
                    large ? 21.0 : (medium ? 19.0 : (compact ? 15.5 : 17.0)),
                    color: DeckPalette.ink,
                    weight: FontWeight.w700,
                    height: large ? 1.25 : (compact ? 1.18 : 1.2),
                  ),
                ),
              ),
            ],
          ),
          if (step.dataFlow != null) ...[
            SizedBox(height: large ? 10 : (medium ? 7 : (compact ? 4 : 5))),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: large ? 12 : (compact ? 8 : 10),
                vertical: large ? 8 : (compact ? 4 : 6),
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFBFDBFE), width: 1.0),
              ),
              child: Text(
                step.dataFlow!,
                style: DeckText.body(
                  large ? 16.5 : (medium ? 15.5 : (compact ? 13.0 : 14.0)),
                  color: const Color(0xFF1E3A8A),
                  weight: FontWeight.w600,
                  height: large ? 1.35 : (compact ? 1.22 : 1.25),
                ),
              ),
            ),
          ],
          if (step.details.isNotEmpty) ...[
            SizedBox(height: large ? 10 : (medium ? 7 : (compact ? 3 : 5))),
            for (var i = 0; i < step.details.length; i++) ...[
              if (i > 0) SizedBox(height: large ? 7 : (medium ? 4 : (compact ? 1.5 : 4))),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      '-',
                      style: DeckText.mono(
                        large ? 17.0 : (medium ? 16.0 : (compact ? 13.5 : 15.0)),
                        color: DeckPalette.inkMuted,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      step.details[i],
                      style: DeckText.body(
                        large ? 18.5 : (medium ? 16.8 : (compact ? 13.5 : 14.5)),
                        color: const Color(0xFF1E293B),
                        weight: FontWeight.w500,
                        height: large ? 1.4 : (medium ? 1.32 : (compact ? 1.22 : 1.28)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
          if (step.apiSignature != null) ...[
            const SizedBox(height: 5),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'adk_dart 실제 호출 흐름',
                    style: DeckText.mono(
                      12.5,
                      color: const Color(0xFF94A3B8),
                      weight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    step.apiSignature!,
                    style: DeckText.code(
                      13.5,
                      color: const Color(0xFFE2E8F0),
                      weight: FontWeight.w500,
                      letterSpacing: 0.0,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FactScaleBar extends StatelessWidget {
  const _FactScaleBar({required this.scale});

  final FactScale scale;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: DeckPalette.panelElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: DeckPalette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(scale.leftLabel, style: DeckText.mono(13, color: DeckPalette.cyan)),
              Text(scale.rightLabel, style: DeckText.mono(13, color: DeckPalette.amber)),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            child: LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 10,
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          gradient: const LinearGradient(
                            colors: [DeckPalette.cyan, DeckPalette.emerald, DeckPalette.amber],
                          ),
                        ),
                      ),
                    ),
                    for (final (label, pos, highlight) in scale.markers)
                      Positioned(
                        left: ((pos + 1.0) * 0.5 * (w - 96)).clamp(0.0, w - 96),
                        top: 2,
                        child: Column(
                          children: [
                            Container(
                              width: highlight ? 14 : 10,
                              height: highlight ? 14 : 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: highlight ? DeckPalette.cyan : DeckPalette.inkDim,
                                border: Border.all(color: DeckPalette.bg, width: 2),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              label,
                              style: DeckText.mono(
                                10.5,
                                color: highlight ? DeckPalette.ink : DeckPalette.inkMuted,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Resolved on-screen placement for one projected [TalkPin] guaranteed not to
/// clip behind the left HUD card or overflow the viewport edges.
class PlacedWorldPin {
  const PlacedWorldPin({
    required this.pin,
    required this.rect,
    required this.maxWidth,
  });

  final TalkPin pin;
  final Rect rect;
  final double maxWidth;
}

double _estimatePinTextWidth(String text, double fontSize) {
  var width = 0.0;
  for (final codeUnit in text.codeUnits) {
    if (codeUnit >= 0x1100) {
      width += fontSize * 1.02;
    } else if (codeUnit == 0x20) {
      width += fontSize * 0.36;
    } else {
      width += fontSize * 0.62;
    }
  }
  return width;
}

/// Computes non-overlapping, unclipped screen rects for [pins] given their
/// projected 2D anchor positions. Exposed for layout verification tests.
List<PlacedWorldPin> computeWorldPinLayouts({
  required List<TalkPin> pins,
  required List<Offset?> projectedPositions,
  required Size canvasSize,
  required bool spacious,
  Rect? occludedCardRect,
  double bottomReserved = 92.0,
}) {
  final double edgeMargin = 16.0;
  final double safeMinLeft = occludedCardRect != null
      ? (occludedCardRect.right + 16.0).clamp(
          edgeMargin,
          canvasSize.width - 140.0,
        )
      : edgeMargin;
  final double availableWidth =
      (canvasSize.width - safeMinLeft - edgeMargin).clamp(120.0, 560.0);
  final double labelFontSize = spacious ? 20.0 : 17.5;
  final double subFontSize = spacious ? 16.0 : 14.5;
  final double padH = spacious ? 34.0 : 28.0;
  final double orderW = spacious ? 38.0 : 32.0;

  final placed = <PlacedWorldPin>[];

  for (var i = 0; i < pins.length; i++) {
    final pos = i < projectedPositions.length ? projectedPositions[i] : null;
    if (pos == null) continue;

    // Skip pins whose 3D anchor is deeply hidden behind the far-left HUD card.
    if (occludedCardRect != null &&
        pos.dx < occludedCardRect.right - 220.0 &&
        pos.dy >= occludedCardRect.top - 20.0 &&
        pos.dy <= occludedCardRect.bottom + 20.0) {
      continue;
    }

    final pin = pins[i];
    final labelW = _estimatePinTextWidth(pin.label, labelFontSize);
    final subW = pin.sub != null
        ? _estimatePinTextWidth(pin.sub!, subFontSize)
        : 0.0;
    final textW = labelW > subW ? labelW : subW;
    final estWidth = (textW + padH + (pin.order != null ? orderW : 0.0) + 12.0)
        .clamp(84.0, availableWidth);
    final estHeight = pin.sub != null
        ? (spacious ? 68.0 : 58.0)
        : (spacious ? 48.0 : 42.0);

    final maxLeft = (canvasSize.width - estWidth - edgeMargin).clamp(
      safeMinLeft,
      canvasSize.width - edgeMargin,
    );
    final maxTop = (canvasSize.height - bottomReserved - estHeight).clamp(
      edgeMargin,
      canvasSize.height - edgeMargin,
    );

    final left = (pos.dx - estWidth * 0.5).clamp(safeMinLeft, maxLeft);
    var top = (pos.dy - estHeight * 0.78).clamp(edgeMargin, maxTop);

    // Nudge vertically if this pill would collide with an already-placed pill.
    for (var attempt = 0; attempt < 6; attempt++) {
      final candidate = Rect.fromLTWH(left, top, estWidth, estHeight);
      Rect? collision;
      for (final existing in placed) {
        if (existing.rect.inflate(6.0).overlaps(candidate)) {
          collision = existing.rect;
          break;
        }
      }
      if (collision == null) break;
      final tryAbove = collision.top - estHeight - 10.0;
      final tryBelow = collision.bottom + 10.0;
      if (tryBelow <= maxTop) {
        top = tryBelow;
      } else if (tryAbove >= edgeMargin) {
        top = tryAbove;
      } else {
        break;
      }
    }

    placed.add(
      PlacedWorldPin(
        pin: pin,
        rect: Rect.fromLTWH(left, top, estWidth, estHeight),
        maxWidth: availableWidth,
      ),
    );
  }

  return placed;
}

class _WorldPinsLayer extends StatelessWidget {
  const _WorldPinsLayer({
    required this.pins,
    required this.camera,
    this.spacious = true,
    this.occludedCardRect,
  });

  final List<TalkPin> pins;
  final PerspectiveCamera camera;
  final bool spacious;
  final Rect? occludedCardRect;

  @override
  Widget build(BuildContext context) {
    final projected = <Offset?>[
      for (final pin in pins)
        projectToScreen(pin.worldPos, camera, DeckLayout.canvasSize),
    ];
    final placedPins = computeWorldPinLayouts(
      pins: pins,
      projectedPositions: projected,
      canvasSize: DeckLayout.canvasSize,
      spacious: spacious,
      occludedCardRect: occludedCardRect,
    );

    return Stack(
      children: [
        for (final item in placedPins)
          Positioned(
            left: item.rect.left,
            top: item.rect.top,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: item.maxWidth),
              child: Container(
                padding: spacious
                    ? const EdgeInsets.symmetric(horizontal: 16, vertical: 9)
                    : const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(spacious ? 12 : 10),
                  border: Border.all(
                    color: item.pin.color.withValues(alpha: 0.72),
                    width: 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.pin.order != null) ...[
                      Container(
                        width: spacious ? 28 : 24,
                        height: spacious ? 28 : 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: item.pin.color,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${item.pin.order}',
                          style: DeckText.mono(
                            spacious ? 16.5 : 15.0,
                            color: Colors.white,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ),
                      SizedBox(width: spacious ? 10 : 8),
                    ],
                    Flexible(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.pin.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DeckText.display(
                              spacious ? 20.0 : 17.5,
                              color: DeckPalette.ink,
                              weight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                          if (item.pin.sub != null)
                            Text(
                              item.pin.sub!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DeckText.body(
                                spacious ? 16.0 : 14.5,
                                color: item.pin.color,
                                weight: FontWeight.w700,
                                height: 1.2,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Minimalist bottom route bar: dotted stop trail (`●──●──◉──○`) + crisp tools.
class _BottomRouteBar extends StatelessWidget {
  const _BottomRouteBar({
    required this.talk,
    this.notesActiveOverride,
    this.onToggleNotes,
    this.enablePresenterNotes = true,
  });

  final TalkController talk;
  final bool? notesActiveOverride;
  final VoidCallback? onToggleNotes;
  final bool enablePresenterNotes;

  @override
  Widget build(BuildContext context) {
    final section = talk.section;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DeckLayout.margin, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        border: const Border(top: BorderSide(color: DeckPalette.line)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(
            '${section.number}  ${section.title}',
            style: DeckText.mono(
              15.0,
              color: DeckPalette.ink,
              weight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < section.stops.length; i++) ...[
                    if (i > 0)
                      Container(
                        width: 12,
                        height: 1.5,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        color: i <= talk.stopIndex
                            ? DeckPalette.cyan.withValues(alpha: 0.65)
                            : DeckPalette.line,
                      ),
                    InkWell(
                      onTap: () => talk.jumpToStop(i),
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: i == talk.stopIndex ? 9 : 7,
                              height: i == talk.stopIndex ? 9 : 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == talk.stopIndex
                                    ? DeckPalette.cyan
                                    : i < talk.stopIndex
                                    ? DeckPalette.cyan.withValues(alpha: 0.45)
                                    : Colors.transparent,
                                border: Border.all(
                                  color: i <= talk.stopIndex
                                      ? DeckPalette.cyan
                                      : DeckPalette.inkMuted,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              section.stops[i].label,
                              style: DeckText.body(
                                15.0,
                                color: i == talk.stopIndex
                                    ? DeckPalette.ink
                                    : DeckPalette.inkDim,
                                weight: i == talk.stopIndex
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          if (!talk.isLocalLlmStudio2d) ...[
            _QuietLink(
              label: talk.showLivePanel ? '데모 닫기 (L)' : '라이브 데모 (L)',
              active: talk.showLivePanel,
              color: DeckPalette.emerald,
              onTap: talk.toggleLivePanel,
            ),
            const SizedBox(width: 8),
          ],
          if (enablePresenterNotes) ...[
            _QuietLink(
              label: (notesActiveOverride ?? talk.notesVisible)
                  ? '발표자 뷰 닫기 (N)'
                  : '발표자 뷰 (N)',
              active: notesActiveOverride ?? talk.notesVisible,
              color: DeckPalette.indigo,
              onTap: onToggleNotes ?? talk.toggleNotes,
            ),
            const SizedBox(width: 8),
          ],
          _QuietLink(
            label: talk.isOverview ? '돌아가기 (O)' : '전체 맵 (O)',
            active: talk.isOverview,
            color: DeckPalette.amber,
            onTap: talk.toggleOverview,
          ),
          const SizedBox(width: 8),
          _QuietLink(
            label: '단축키 (H)',
            active: talk.helpVisible,
            color: DeckPalette.cyan,
            onTap: talk.toggleHelp,
          ),
          const SizedBox(width: 10),
          IconButton(
            tooltip: '이전 (←)',
            onPressed: talk.back,
            icon: const Icon(Icons.chevron_left, color: DeckPalette.ink),
          ),
          Text(
            '${talk.globalBeatIndex + 1} / ${talk.totalBeats}',
            style: DeckText.mono(
              15.0,
              color: DeckPalette.ink,
              weight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
          IconButton(
            tooltip: '다음 (→ / Space)',
            onPressed: talk.next,
            icon: const Icon(Icons.chevron_right, color: DeckPalette.cyan),
          ),
        ],
      ),
    );
  }
}

class _QuietLink extends StatelessWidget {
  const _QuietLink({
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? color.withValues(alpha: 0.12)
              : Colors.black.withValues(alpha: 0.045),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? color.withValues(alpha: 0.4) : DeckPalette.line,
          ),
        ),
        child: Text(
          label,
          style: DeckText.mono(
            14.0,
            color: active ? color : DeckPalette.ink,
            weight: active ? FontWeight.w700 : FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

class _OverviewBanner extends StatelessWidget {
  const _OverviewBanner({required this.onReturn});

  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      decoration: BoxDecoration(
        color: DeckPalette.panel.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: DeckPalette.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.map_outlined, color: DeckPalette.cyan, size: 20),
          const SizedBox(width: 10),
          Text(
            'ADK City 전체 맵 (드래그: 회전 · O: 복귀)',
            style: DeckText.body(16.5, color: DeckPalette.ink, weight: FontWeight.w700),
          ),
          const SizedBox(width: 12),
          TextButton(
            onPressed: onReturn,
            child: Text(
              '복귀',
              style: DeckText.mono(14.5, color: DeckPalette.cyan, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpModal extends StatelessWidget {
  const _HelpModal({required this.onClose, this.enablePresenterNotes = true});

  final VoidCallback onClose;
  final bool enablePresenterNotes;

  @override
  Widget build(BuildContext context) {
    final shortcuts = <(String, String)>[
      ('→ / Space / PageDown', '다음 슬라이드 / 스텝'),
      ('← / Backspace / PageUp', '이전 슬라이드 / 스텝'),
      ('0 – 7', '섹션 00~07 바로 이동'),
      ('Home / End', '현재 섹션 처음 / 끝'),
      ('O', '전체 3D 맵 토글'),
      ('L', '우측 라이브 데모 패널 토글'),
      if (enablePresenterNotes)
        ('N', '발표자 뷰 별도 창 토글 (Shift+N: 인앱 오버레이)'),
      ('R', '현재 슬라이드 코드 실행'),
      ('B / .', '화면 가리기 / 복귀 (블랙아웃)'),
      ('마우스 드래그', '3D 씬 자유 회전'),
    ];
    return GestureDetector(
      onTap: onClose,
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.28),
        child: Center(
          child: Container(
            width: 540,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: DeckPalette.panel,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: DeckPalette.line),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('발표 컨트롤 단축키', style: DeckText.display(26)),
                const SizedBox(height: 16),
                for (final (k, desc) in shortcuts) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 205,
                          child: Text(k, style: DeckText.mono(13, color: DeckPalette.cyan)),
                        ),
                        Expanded(
                          child: Text(desc, style: DeckText.body(15, color: DeckPalette.ink)),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: onClose,
                    child: Text('닫기 (H / Esc)', style: DeckText.mono(13, color: DeckPalette.cyan)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClosingSignOffBanner extends StatelessWidget {
  const _ClosingSignOffBanner({required this.card});

  final TalkCard card;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final isWide = maxWidth >= 1360;
        final isCompact = maxWidth < 1040;
        final leftWidth = isWide
            ? 590.0
            : (!isCompact ? 500.0 : (maxWidth * 0.54).clamp(240.0, 500.0));
        final rightWidth = isWide
            ? 448.0
            : (!isCompact ? 392.0 : (maxWidth * 0.43).clamp(200.0, 392.0));
        final qrSize = isWide ? 152.0 : (!isCompact ? 126.0 : 96.0);
        final cardPadding = isWide
            ? const EdgeInsets.symmetric(horizontal: 28, vertical: 22)
            : const EdgeInsets.symmetric(horizontal: 20, vertical: 18);

        final infoRows = <({String label, String value, bool isCode, Color? accent})>[
          (
            label: '패키지',
            value: 'dart pub add adk_dart  /  flutter pub add flutter_adk',
            isCode: true,
            accent: const Color(0xFF7DD3FC),
          ),
          (
            label: 'CLI',
            value: 'adk create my_agent -> adk run . / adk web .',
            isCode: true,
            accent: const Color(0xFFCBD5E1),
          ),
          (
            label: '오픈소스',
            value: 'github.com/adk-labs/adk_dart  |  adk.dev',
            isCode: false,
            accent: const Color(0xFF5EEAD4),
          ),
          (
            label: '발표자',
            value: '박제창 · GDE Dart & Flutter / GDG Golang Korea / Flutter Seoul',
            isCode: false,
            accent: const Color(0xFFE2E8F0),
          ),
        ];

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: leftWidth,
              child: _ClosingGlassCard(
                padding: cardPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.eyebrow ?? 'GDG DEVFEST 2026 인천 · QUICK START · Q&A',
                      style: DeckText.mono(
                        isWide ? 12.0 : 11.0,
                        color: const Color(0xFF7DD3FC),
                        weight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      card.title,
                      style: DeckText.display(
                        isWide ? 30.0 : (isCompact ? 22.0 : 26.0),
                        color: Colors.white,
                        weight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Dart와 Flutter로 끝내는 AI 에이전트 개발 · ADK Dart',
                      style: DeckText.body(
                        isWide ? 14.5 : 13.0,
                        color: const Color(0xFFCBD5E1),
                        weight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < infoRows.length; i++) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: isCompact ? 58 : 70,
                            child: Text(
                              infoRows[i].label,
                              style: DeckText.body(
                                isWide ? 13.0 : 12.0,
                                color: const Color(0xFF94A3B8),
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              infoRows[i].value,
                              style: infoRows[i].isCode
                                  ? DeckText.code(
                                      isWide ? 12.5 : 11.5,
                                      color: infoRows[i].accent!,
                                      weight: FontWeight.w600,
                                      height: 1.35,
                                    )
                                  : DeckText.body(
                                      isWide ? 13.0 : 12.0,
                                      color: infoRows[i].accent!,
                                      weight: FontWeight.w600,
                                      height: 1.35,
                                    ),
                            ),
                          ),
                        ],
                      ),
                      if (i < infoRows.length - 1) const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
            SizedBox(
              width: rightWidth,
              child: _ClosingGlassCard(
                padding: cardPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'QR 코드로 바로 연결 · 발표 영상 다시보기',
                      style: DeckText.mono(
                        isWide ? 12.0 : 11.0,
                        color: const Color(0xFF7DD3FC),
                        weight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _ClosingQrTile(
                            assetPath: 'assets/images/linkedin_qr.png',
                            qrSize: qrSize,
                            title: 'LinkedIn',
                            subtitle: '박제창 · 프로필 연결',
                            caption: 'linkedin.com/in/park-jaichang',
                            isCompact: isCompact,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _ClosingQrTile(
                            assetPath: 'assets/images/youtube_talk_qr.png',
                            qrSize: qrSize,
                            title: '발표 영상 (YouTube)',
                            subtitle: '전체 발표 영상 다시보기',
                            caption: 'youtu.be/75k5dS2EWgk',
                            isCompact: isCompact,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ClosingGlassCard extends StatelessWidget {
  const _ClosingGlassCard({
    required this.padding,
    required this.child,
  });

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: const Color(0xFF0A1124).withValues(alpha: 0.84),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.18),
              width: 1.0,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _ClosingQrTile extends StatelessWidget {
  const _ClosingQrTile({
    required this.assetPath,
    required this.qrSize,
    required this.title,
    required this.subtitle,
    required this.caption,
    required this.isCompact,
  });

  final String assetPath;
  final double qrSize;
  final String title;
  final String subtitle;
  final String caption;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: EdgeInsets.all(isCompact ? 7 : 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Image.asset(
            assetPath,
            width: qrSize,
            height: qrSize,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.none,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          textAlign: TextAlign.center,
          style: DeckText.body(
            isCompact ? 13.0 : 14.5,
            color: Colors.white,
            weight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: DeckText.body(
            isCompact ? 11.0 : 12.0,
            color: const Color(0xFFCBD5E1),
            weight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          caption,
          textAlign: TextAlign.center,
          style: DeckText.mono(
            isCompact ? 10.0 : 10.5,
            color: const Color(0xFF7DD3FC),
            weight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
