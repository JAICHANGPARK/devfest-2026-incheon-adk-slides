import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_scene/scene.dart';

import '../demo/demo_scenarios.dart';
import '../theme/deck_theme.dart';
import '../world/math_helpers.dart';
import 'intro_slides.dart';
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
  });

  final TalkController talk;
  final PerspectiveCamera camera;
  final void Function(DemoScenarioId scenario)? onRunScenario;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: talk,
      builder: (context, _) {
        final section = talk.section;
        final card = talk.card;
        final beat = talk.beat;
        final introAlpha = talk.introFadeOpacity;
        final chromeAlpha = talk.chromeOpacity;
        final pins = talk.isOverview
            ? talk.sections.first.stops[1].beats.first.pins
            : beat.pins;

        final hasCode = card.codeSnippet != null;
        final hasWideFlow = card.facts.any(
          (f) => f is FactFlow && f.steps.length >= 4,
        );
        final cardWidth = (hasCode && !talk.showLivePanel)
            ? 810.0
            : (hasWideFlow && !talk.showLivePanel)
            ? 750.0
            : 630.0;

        return Stack(
          fit: StackFit.expand,
          children: [
            // Soft left-side atmospheric mist so white editorial cards stay legible.
            if (!talk.isOverview && !talk.isIntro2d && beat.showCard)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: cardWidth + 190,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          DeckPalette.bg.withValues(alpha: 0.70),
                          DeckPalette.bg.withValues(alpha: 0.30),
                          DeckPalette.bg.withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.58, 1.0],
                      ),
                    ),
                  ),
                ),
              ),

            // Projected 3D world-space labels (hidden when covered by left HUD card).
            if (pins.isNotEmpty && chromeAlpha > 0.01)
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: chromeAlpha,
                    child: _WorldPinsLayer(
                      pins: pins,
                      camera: camera,
                      occludedCardRect: (!talk.isOverview && !talk.isIntro2d && beat.showCard)
                          ? Rect.fromLTWH(DeckLayout.margin - 20, 20, cardWidth + 95, 580)
                          : null,
                    ),
                  ),
                ),
              ),

            // Full-bleed plain 2D opening deck fading into the 3D laptop reveal.
            if (introAlpha > 0.001)
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: introAlpha,
                    child: CustomPaint(
                      painter: _IntroSlidePainter(
                        page: talk.activeIntroPage,
                        time: talk.introSlideTime,
                        speakerPhotoToken: IntroSlides.speakerPhoto,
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
            if (!talk.isOverview && !talk.isIntro2d && beat.showCard)
              Positioned(
                left: DeckLayout.margin,
                top: 38,
                width: cardWidth,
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
                  child: _HudCard(
                    key: ValueKey('${section.number}_${talk.stop.id}'),
                    section: section,
                    card: card,
                    beatIndex: talk.beatIndex,
                    compactWidth: talk.showLivePanel,
                    onSelectBeat: talk.jumpToBeat,
                    onRunScenario: onRunScenario,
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
                  child: _BottomRouteBar(talk: talk),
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
                child: _HelpModal(onClose: talk.toggleHelp),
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
    super.key,
    required this.section,
    required this.card,
    required this.beatIndex,
    required this.compactWidth,
    this.onSelectBeat,
    this.onRunScenario,
  });

  final TalkSection section;
  final TalkCard card;
  final int beatIndex;
  final bool compactWidth;
  final void Function(int beatIndex)? onSelectBeat;
  final void Function(DemoScenarioId scenario)? onRunScenario;

  @override
  Widget build(BuildContext context) {
    final hasCode = card.codeSnippet != null;
    final highlighted = card.codeHighlights[beatIndex] ?? const <int>[];
    final beatNote = card.beatNotes[beatIndex];

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 760),
          child: SingleChildScrollView(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                30,
                hasCode ? 22 : 28,
                30,
                hasCode ? 22 : 28,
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
                    card.eyebrow ?? section.title,
                    style: DeckText.mono(
                      13.5,
                      color: DeckPalette.cyan,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    card.title,
                    style: DeckText.display(
                      hasCode ? 34 : 40,
                      height: 1.15,
                      weight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    card.summary,
                    style: DeckText.body(
                      hasCode ? 17.5 : 19.5,
                      color: DeckPalette.inkDim,
                      height: 1.45,
                    ),
                  ),
                  if (card.facts.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(height: 1, color: DeckPalette.line),
                    const SizedBox(height: 14),
                    for (var i = 0; i < card.facts.length; i++) ...[
                      if (i > 0) const SizedBox(height: 11),
                      _buildFact(card.facts[i]),
                    ],
                  ],
                  if (card.codeSnippet != null) ...[
                    const SizedBox(height: 16),
                    _CodeBlock(
                      title: card.codeTitle ?? 'example.dart',
                      code: card.codeSnippet!,
                      fontSize: compactWidth ? 14.5 : 18.0,
                      highlightLines: highlighted,
                      beatNote: beatNote,
                      onRun: card.runnableScenario != null && onRunScenario != null
                          ? () => onRunScenario!(card.runnableScenario!)
                          : null,
                    ),
                  ] else if (card.runnableScenario != null && onRunScenario != null) ...[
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
                        style: DeckText.mono(13.5, color: Colors.white),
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

  Widget _buildFact(FactItem item) {
    final active = beatIndex >= item.beat;
    final isCurrentBeatHighlight = item.beat > 0 && beatIndex == item.beat;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 240),
      opacity: active ? 1.0 : 0.34,
      child: switch (item) {
        FactRow() => Container(
          padding: EdgeInsets.only(left: isCurrentBeatHighlight ? 12 : 0),
          decoration: isCurrentBeatHighlight
              ? BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: item.accentColor ?? DeckPalette.cyan,
                      width: 3,
                    ),
                  ),
                )
              : null,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              SizedBox(
                width: 124,
                child: Text(
                  item.label,
                  style: DeckText.mono(
                    14.5,
                    color: item.accent
                        ? (item.accentColor ?? DeckPalette.cyan)
                        : DeckPalette.inkMuted,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.value,
                  style: DeckText.body(
                    18.0,
                    color: item.accent ? DeckPalette.ink : DeckPalette.inkDim,
                    weight: item.accent ? FontWeight.w600 : FontWeight.w400,
                    height: 1.38,
                  ),
                ),
              ),
            ],
          ),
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
  });

  final FactFlow flow;
  final int beatIndex;
  final void Function(int beatIndex)? onSelectBeat;

  @override
  Widget build(BuildContext context) {
    final stepCount = flow.steps.length;
    final activeIdx = flow.highlightActiveBeat && stepCount > 0
        ? beatIndex.clamp(0, stepCount - 1)
        : -1;
    final activeStep = activeIdx >= 0 ? flow.steps[activeIdx] : null;
    final hasDetailPanel =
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
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _ActiveStepDetailPanel(
              key: ValueKey('step_detail_$activeIdx'),
              stepNumber: activeIdx + 1,
              totalSteps: stepCount,
              step: activeStep,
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
      opacity: isFuture ? 0.48 : (isPast ? 0.84 : 1.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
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
                color: Color.alphaBlend(
                  step.color.withValues(alpha: isActive ? 0.14 : 0.06),
                  Colors.white,
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: step.color.withValues(alpha: isActive ? 0.92 : 0.32),
                  width: isActive ? 2.0 : 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: isActive ? 4.0 : 3.0,
                    color: step.color,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(9, 7, 9, 9),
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
                                  13.5,
                                  color: step.color,
                                  weight: FontWeight.w700,
                                  letterSpacing: 0.0,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            if (isPast)
                              Icon(
                                Icons.check_circle,
                                size: 13,
                                color: step.color.withValues(alpha: 0.75),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          step.sub,
                          maxLines: 2,
                          softWrap: true,
                          style: DeckText.body(
                            12.0,
                            color: isActive ? DeckPalette.ink : DeckPalette.inkDim,
                            weight: isActive ? FontWeight.w600 : FontWeight.w500,
                            height: 1.25,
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
  });

  final int stepNumber;
  final int totalSteps;
  final FlowStep step;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          step.color.withValues(alpha: 0.06),
          const Color(0xFFF8FAFC),
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: step.color.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: step.color,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'STEP $stepNumber / $totalSteps',
                  style: DeckText.mono(
                    11.0,
                    color: Colors.white,
                    weight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  step.headline ?? '${step.title} · ${step.sub}',
                  style: DeckText.display(
                    18.5,
                    color: DeckPalette.ink,
                    weight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          if (step.details.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (var i = 0; i < step.details.length; i++) ...[
              if (i > 0) const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(top: 7.5, right: 9),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: step.color,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      step.details[i],
                      style: DeckText.body(
                        16.5,
                        color: const Color(0xFF1E293B),
                        weight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
          if (step.apiSignature != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF141B29),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                step.apiSignature!,
                style: DeckText.mono(
                  13.0,
                  color: const Color(0xFF93C5FD),
                  weight: FontWeight.w500,
                  letterSpacing: 0.0,
                  height: 1.35,
                ),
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

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({
    required this.title,
    required this.code,
    required this.fontSize,
    this.highlightLines = const <int>[],
    this.beatNote,
    this.onRun,
  });

  final String title;
  final String code;
  final double fontSize;
  final List<int> highlightLines;
  final String? beatNote;
  final VoidCallback? onRun;

  @override
  Widget build(BuildContext context) {
    final lines = code.split('\n');
    final hasFocus = highlightLines.isNotEmpty;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF141B29),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2B364B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF2B364B))),
            ),
            child: Row(
              children: [
                const Icon(Icons.code, size: 15, color: Color(0xFF93C5FD)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: DeckText.mono(
                      12.5,
                      color: const Color(0xFFCBD5E1),
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                if (onRun != null)
                  InkWell(
                    onTap: onRun,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: DeckPalette.emerald,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.play_arrow, size: 15, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            '코드 실행 (R)',
                            style: DeckText.mono(
                              12.0,
                              color: Colors.white,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var idx = 0; idx < lines.length; idx++)
                  _CodeLine(
                    lineNumber: idx + 1,
                    line: lines[idx],
                    fontSize: fontSize,
                    highlighted: highlightLines.contains(idx + 1),
                    dimmed: hasFocus && !highlightLines.contains(idx + 1),
                  ),
              ],
            ),
          ),
          if (beatNote != null)
            Container(
              padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
              decoration: const BoxDecoration(
                color: Color(0xFF1A2438),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(11)),
                border: Border(top: BorderSide(color: Color(0xFF2B364B))),
              ),
              child: Text(
                beatNote!,
                style: DeckText.body(
                  15.5,
                  color: const Color(0xFF93C5FD),
                  weight: FontWeight.w500,
                  height: 1.35,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CodeLine extends StatelessWidget {
  const _CodeLine({
    required this.lineNumber,
    required this.line,
    required this.fontSize,
    required this.highlighted,
    required this.dimmed,
  });

  final int lineNumber;
  final String line;
  final double fontSize;
  final bool highlighted;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final baseStyle = DeckText.mono(
      fontSize,
      color: const Color(0xFFF1F5F9),
      weight: FontWeight.w400,
      letterSpacing: 0.0,
      height: 1.48,
    );

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: dimmed ? 0.38 : 1.0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 1),
        decoration: highlighted
            ? BoxDecoration(
                color: const Color(0xFF3B82F6).withValues(alpha: 0.22),
                border: const Border(
                  left: BorderSide(color: Color(0xFF60A5FA), width: 3),
                ),
              )
            : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              child: Text(
                '$lineNumber',
                textAlign: TextAlign.right,
                style: baseStyle.copyWith(
                  fontSize: fontSize * 0.72,
                  color: highlighted
                      ? const Color(0xFF93C5FD)
                      : const Color(0xFF475569),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(children: _tokenizeDartLine(line, baseStyle)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final RegExp _dartTokenPattern = RegExp(
  r'''//.*$|'[^']*'|"[^"]*"|\b(?:final|await|for|in|async|return|const|var)\b|\b(?:Agent|SequentialAgent|ParallelAgent|LoopAgent|Workflow|InMemoryRunner|FunctionTool|OpenApiToolset|McpToolset|RemoteA2aAgent|StreamableHTTPConnectionParams|Gemini|Content|Edge|JoinNode|Event|Stream)\b''',
);

List<InlineSpan> _tokenizeDartLine(String line, TextStyle base) {
  final spans = <InlineSpan>[];
  var cursor = 0;

  for (final m in _dartTokenPattern.allMatches(line)) {
    if (m.start > cursor) {
      spans.add(TextSpan(text: line.substring(cursor, m.start), style: base));
    }
    final token = m.group(0)!;
    final Color color;
    if (token.startsWith('//')) {
      color = const Color(0xFF64748B);
    } else if (token.startsWith("'") || token.startsWith('"')) {
      color = const Color(0xFF6EE7B7);
    } else if (const {
      'final',
      'await',
      'for',
      'in',
      'async',
      'return',
      'const',
      'var',
    }.contains(token)) {
      color = const Color(0xFFC084FC);
    } else {
      color = const Color(0xFF60A5FA);
    }
    spans.add(
      TextSpan(
        text: token,
        style: base.copyWith(color: color, fontWeight: FontWeight.w500),
      ),
    );
    cursor = m.end;
  }

  if (cursor < line.length) {
    spans.add(TextSpan(text: line.substring(cursor), style: base));
  }
  if (spans.isEmpty) {
    spans.add(TextSpan(text: ' ', style: base));
  }
  return spans;
}

class _WorldPinsLayer extends StatelessWidget {
  const _WorldPinsLayer({
    required this.pins,
    required this.camera,
    this.occludedCardRect,
  });

  final List<TalkPin> pins;
  final PerspectiveCamera camera;
  final Rect? occludedCardRect;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (final pin in pins)
          if (projectToScreen(pin.worldPos, camera, DeckLayout.canvasSize)
              case final pos?)
            if (occludedCardRect == null || !occludedCardRect!.contains(pos))
              Positioned(
              left: pos.dx - 75,
              top: pos.dy - 26,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: pin.color.withValues(alpha: 0.45)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (pin.order != null) ...[
                      Container(
                        width: 18,
                        height: 18,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: pin.color,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${pin.order}',
                          style: DeckText.mono(10.5, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pin.label,
                          style: DeckText.mono(
                            11.5,
                            color: DeckPalette.ink,
                            letterSpacing: 0.2,
                          ),
                        ),
                        if (pin.sub != null)
                          Text(
                            pin.sub!,
                            style: DeckText.mono(
                              10.0,
                              color: pin.color,
                              weight: FontWeight.w500,
                              letterSpacing: 0.1,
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
  }
}

/// Minimalist bottom route bar: dotted stop trail (`●──●──◉──○`) + crisp tools.
class _BottomRouteBar extends StatelessWidget {
  const _BottomRouteBar({required this.talk});

  final TalkController talk;

  @override
  Widget build(BuildContext context) {
    final section = talk.section;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DeckLayout.margin, vertical: 14),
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
              13.0,
              color: DeckPalette.ink,
              weight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(width: 22),
          for (var i = 0; i < section.stops.length; i++) ...[
            if (i > 0)
              Container(
                width: 18,
                height: 1.5,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                color: i <= talk.stopIndex
                    ? DeckPalette.cyan.withValues(alpha: 0.65)
                    : DeckPalette.line,
              ),
            InkWell(
              onTap: () => talk.jumpToStop(i),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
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
                    const SizedBox(width: 6),
                    Text(
                      section.stops[i].label,
                      style: DeckText.body(
                        13.5,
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
          const Spacer(),
          _QuietLink(
            label: talk.showLivePanel ? '데모 닫기 (L)' : '라이브 데모 (L)',
            active: talk.showLivePanel,
            color: DeckPalette.emerald,
            onTap: talk.toggleLivePanel,
          ),
          const SizedBox(width: 10),
          _QuietLink(
            label: talk.isOverview ? '돌아가기 (O)' : '전체 맵 (O)',
            active: talk.isOverview,
            color: DeckPalette.amber,
            onTap: talk.toggleOverview,
          ),
          const SizedBox(width: 10),
          _QuietLink(
            label: '단축키 (H)',
            active: talk.helpVisible,
            color: DeckPalette.cyan,
            onTap: talk.toggleHelp,
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: '이전 (←)',
            onPressed: talk.back,
            icon: const Icon(Icons.chevron_left, color: DeckPalette.ink),
          ),
          Text(
            '${talk.globalBeatIndex + 1} / ${talk.totalBeats}',
            style: DeckText.mono(
              13.0,
              color: DeckPalette.ink,
              weight: FontWeight.w600,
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
            13.0,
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
          const Icon(Icons.map_outlined, color: DeckPalette.cyan, size: 18),
          const SizedBox(width: 10),
          Text(
            'ADK City 전체 맵 (드래그: 회전 · O: 복귀)',
            style: DeckText.body(14.5, color: DeckPalette.ink, weight: FontWeight.w600),
          ),
          const SizedBox(width: 12),
          TextButton(
            onPressed: onReturn,
            child: Text('복귀', style: DeckText.mono(12.5, color: DeckPalette.cyan)),
          ),
        ],
      ),
    );
  }
}

class _HelpModal extends StatelessWidget {
  const _HelpModal({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    const shortcuts = <(String, String)>[
      ('→ / Space / PageDown', '다음 슬라이드 / 스텝'),
      ('← / Backspace / PageUp', '이전 슬라이드 / 스텝'),
      ('0 – 7', '섹션 00~07 바로 이동'),
      ('Home / End', '현재 섹션 처음 / 끝'),
      ('O', '전체 3D 맵 토글'),
      ('L', '우측 라이브 데모 패널 토글'),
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

class _IntroSlidePainter extends CustomPainter {
  const _IntroSlidePainter({
    required this.page,
    required this.time,
    required this.speakerPhotoToken,
  });

  final int page;
  final double time;
  final Object? speakerPhotoToken;

  @override
  void paint(Canvas canvas, Size size) {
    IntroSlides.paint(canvas, size, page, time);
  }

  @override
  bool shouldRepaint(_IntroSlidePainter oldDelegate) =>
      oldDelegate.page != page ||
      (oldDelegate.time - time).abs() > 1e-4 ||
      oldDelegate.speakerPhotoToken != speakerPhotoToken;
}
