import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_scene/scene.dart';

import '../demo/demo_scenarios.dart';
import '../theme/deck_theme.dart';
import '../world/math_helpers.dart';
import 'intro_slides.dart';
import 'talk_controller.dart';
import 'talk_models.dart';

/// Minimalist HUD layer floating over the 3D scene: top section bar, projected
/// world pins, left-side [TalkCard], bottom stop breadcrumbs, and blackout/help
/// overlays.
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

        return Stack(
          fit: StackFit.expand,
          children: [
            // Soft left-side mist so editorial cards remain crisp over daylight 3D geometry.
            if (!talk.isOverview && !talk.isIntro2d && beat.showCard)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 760,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          DeckPalette.bg.withValues(alpha: 0.62),
                          DeckPalette.bg.withValues(alpha: 0.24),
                          DeckPalette.bg.withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.56, 1.0],
                      ),
                    ),
                  ),
                ),
              ),

            // Projected 3D world-space pins (fade in smoothly after desk pullback).
            if (pins.isNotEmpty && chromeAlpha > 0.01)
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: chromeAlpha,
                    child: _WorldPinsLayer(pins: pins, camera: camera),
                  ),
                ),
              ),

            // Full-bleed plain 2D intro deck that fades seamlessly into the 3D laptop screen.
            if (introAlpha > 0.001)
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: introAlpha,
                    child: CustomPaint(
                      painter: _IntroSlidePainter(
                        page: talk.activeIntroPage,
                        time: talk.introSlideTime,
                      ),
                    ),
                  ),
                ),
              ),

            // Top segmented section progress bar (hidden during 2D opening).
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

            // Left-side TalkCard HUD.
            if (!talk.isOverview && !talk.isIntro2d && beat.showCard)
              Positioned(
                left: DeckLayout.margin,
                top: 62,
                width: DeckLayout.cardWidth,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 340),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(-0.04, 0),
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
                    onRunScenario: onRunScenario,
                  ),
                ),
              ),

            // Overview badge when flying above the whole city (`O`).
            if (talk.isOverview)
              Positioned(
                left: DeckLayout.margin,
                top: 64,
                child: _OverviewBanner(onReturn: talk.toggleOverview),
              ),

            // Bottom route breadcrumb & controls bar (hidden during 2D opening).
            if (chromeAlpha > 0.01)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 92,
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

class _TopProgressBar extends StatelessWidget {
  const _TopProgressBar({required this.talk});

  final TalkController talk;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(DeckLayout.margin, 14, DeckLayout.margin, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            DeckPalette.bg.withValues(alpha: 0.85),
            DeckPalette.bg.withValues(alpha: 0.0),
          ],
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < talk.sections.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: InkWell(
                onTap: () => talk.jumpToSection(i),
                borderRadius: BorderRadius.circular(4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: i < talk.sectionIndex
                            ? DeckPalette.cyan.withValues(alpha: 0.7)
                            : i == talk.sectionIndex
                            ? DeckPalette.cyan
                            : DeckPalette.line.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${talk.sections[i].number} ${talk.sections[i].title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DeckText.mono(
                        10.5,
                        color: i == talk.sectionIndex
                            ? DeckPalette.ink
                            : DeckPalette.inkMuted,
                        weight: i == talk.sectionIndex
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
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
    this.onRunScenario,
  });

  final TalkSection section;
  final TalkCard card;
  final int beatIndex;
  final void Function(DemoScenarioId scenario)? onRunScenario;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: DeckPalette.panel.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: DeckPalette.line,
              width: 1.2,
            ),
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
              // Eyebrow + section badges.
              Row(
                children: [
                  Expanded(
                    child: Text(
                      card.eyebrow ?? '${section.number} · ${section.title.toUpperCase()}',
                      style: DeckText.mono(11.5, color: DeckPalette.cyan),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(card.title, style: DeckText.display(30)),
              const SizedBox(height: 10),
              Text(
                card.summary,
                style: DeckText.body(14.5, color: DeckPalette.inkDim),
              ),
              const SizedBox(height: 18),
              Container(height: 1, color: DeckPalette.line),
              const SizedBox(height: 16),

              // Fact items (FactRow & FactScale).
              for (final item in card.facts) ...[
                _buildFact(item),
                const SizedBox(height: 10),
              ],

              // Optional concise code block (with live Run button when runnable).
              if (card.codeSnippet != null) ...[
                const SizedBox(height: 6),
                _CodeBlock(
                  title: card.codeTitle ?? 'example.dart',
                  code: card.codeSnippet!,
                  onRun: card.runnableScenario != null && onRunScenario != null
                      ? () => onRunScenario!(card.runnableScenario!)
                      : null,
                ),
              ] else if (card.runnableScenario != null && onRunScenario != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: () => onRunScenario!(card.runnableScenario!),
                    style: FilledButton.styleFrom(
                      backgroundColor: DeckPalette.emerald,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: Text(
                      '바로 실행 (R)',
                      style: DeckText.mono(12, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFact(FactItem item) {
    final active = beatIndex >= item.beat;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 260),
      opacity: active ? 1.0 : 0.35,
      child: switch (item) {
        FactRow() => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 112,
              child: Text(
                item.label,
                style: DeckText.mono(
                  12,
                  color: item.accent
                      ? (item.accentColor ?? DeckPalette.cyan)
                      : DeckPalette.inkMuted,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.value,
                style: DeckText.body(
                  14,
                  color: item.accent ? DeckPalette.ink : DeckPalette.inkDim,
                  weight: item.accent ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        FactScale() => _FactScaleBar(scale: item),
      },
    );
  }
}

class _FactScaleBar extends StatelessWidget {
  const _FactScaleBar({required this.scale});

  final FactScale scale;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: DeckPalette.bgDeep.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: DeckPalette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(scale.leftLabel, style: DeckText.mono(11, color: DeckPalette.cyan)),
              Text(scale.rightLabel, style: DeckText.mono(11, color: DeckPalette.amber)),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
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
                        left: ((pos + 1.0) * 0.5 * (w - 86)).clamp(0.0, w - 86),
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
                                9.5,
                                color: highlight ? DeckPalette.ink : DeckPalette.inkMuted,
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
    this.onRun,
  });

  final String title;
  final String code;
  final VoidCallback? onRun;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF334155))),
            ),
            child: Row(
              children: [
                const Icon(Icons.code, size: 14, color: Color(0xFF93C5FD)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: DeckText.mono(11, color: const Color(0xFFCBD5E1)),
                  ),
                ),
                if (onRun != null)
                  InkWell(
                    onTap: onRun,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: DeckPalette.emerald,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.play_arrow, size: 13, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            '바로 실행 (R)',
                            style: DeckText.mono(10.5, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              code,
              style: DeckText.mono(
                11.5,
                color: const Color(0xFFE2E8F0),
                weight: FontWeight.w400,
                letterSpacing: 0.1,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorldPinsLayer extends StatelessWidget {
  const _WorldPinsLayer({required this.pins, required this.camera});

  final List<TalkPin> pins;
  final PerspectiveCamera camera;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (final pin in pins)
          if (projectToScreen(pin.worldPos, camera, DeckLayout.canvasSize)
              case final pos?)
            Positioned(
              left: pos.dx - 75,
              top: pos.dy - 26,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: pin.color.withValues(alpha: 0.48)),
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
                        width: 17,
                        height: 17,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: pin.color,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${pin.order}',
                          style: DeckText.mono(10, color: Colors.white),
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
                          style: DeckText.mono(10.5, color: DeckPalette.ink),
                        ),
                        if (pin.sub != null)
                          Text(
                            pin.sub!,
                            style: DeckText.mono(
                              9.5,
                              color: pin.color,
                              weight: FontWeight.w500,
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

class _BottomRouteBar extends StatelessWidget {
  const _BottomRouteBar({required this.talk});

  final TalkController talk;

  @override
  Widget build(BuildContext context) {
    final section = talk.section;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DeckLayout.margin, vertical: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            DeckPalette.bg.withValues(alpha: 0.0),
            DeckPalette.bg.withValues(alpha: 0.9),
          ],
        ),
      ),
      child: Row(
        children: [
          // DevFest 2026 Incheon event pill.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: DeckPalette.panelElevated.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: DeckPalette.line),
            ),
            child: Text(
              'DEVFEST 2026 인천 · 세션 3 · 박제창',
              style: DeckText.mono(10.5, color: DeckPalette.inkDim),
            ),
          ),
          const SizedBox(width: 16),

          // Stop route breadcrumbs within the current section.
          for (var i = 0; i < section.stops.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('→', style: DeckText.mono(12, color: DeckPalette.inkMuted)),
              ),
            InkWell(
              onTap: () => talk.jumpToStop(i),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: i == talk.stopIndex
                      ? DeckPalette.cyan.withValues(alpha: 0.18)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: i == talk.stopIndex
                        ? DeckPalette.cyan
                        : DeckPalette.line,
                  ),
                ),
                child: Text(
                  section.stops[i].label,
                  style: DeckText.mono(
                    11,
                    color: i == talk.stopIndex ? DeckPalette.cyan : DeckPalette.inkDim,
                  ),
                ),
              ),
            ),
          ],

          const Spacer(),

          // Quick action chips (Live ADK, Overview, Shortcuts, Prev/Next).
          _ActionPill(
            label: talk.showLivePanel ? 'L · 데모 닫기' : 'L · 라이브 데모',
            active: talk.showLivePanel,
            color: DeckPalette.emerald,
            onTap: talk.toggleLivePanel,
          ),
          const SizedBox(width: 8),
          _ActionPill(
            label: talk.isOverview ? 'O · 원래 시점' : 'O · 전체 지도',
            active: talk.isOverview,
            color: DeckPalette.amber,
            onTap: talk.toggleOverview,
          ),
          const SizedBox(width: 8),
          _ActionPill(
            label: 'H · 단축키',
            active: talk.helpVisible,
            color: DeckPalette.inkDim,
            onTap: talk.toggleHelp,
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: '이전 (←)',
            onPressed: talk.back,
            icon: const Icon(Icons.chevron_left, color: DeckPalette.ink),
          ),
          Text(
            '${talk.globalBeatIndex + 1}/${talk.totalBeats}',
            style: DeckText.mono(11.5, color: DeckPalette.inkDim),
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

class _ActionPill extends StatelessWidget {
  const _ActionPill({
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
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? color.withValues(alpha: 0.2)
              : DeckPalette.panel.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? color : DeckPalette.line,
          ),
        ),
        child: Text(
          label,
          style: DeckText.mono(11, color: active ? color : DeckPalette.inkDim),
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
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: DeckPalette.panel.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DeckPalette.amber.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.map_outlined, color: DeckPalette.amber, size: 18),
          const SizedBox(width: 10),
          Text(
            'ADK 런타임 시티 · 전체 지도 (마우스 드래그로 둘러보기 · O 복귀)',
            style: DeckText.mono(12, color: DeckPalette.ink),
          ),
          const SizedBox(width: 12),
          TextButton(
            onPressed: onReturn,
            child: Text('복귀', style: DeckText.mono(11.5, color: DeckPalette.amber)),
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
      ('→ / Space / PageDown', '다음 슬라이드 / 단계'),
      ('← / Backspace / PageUp', '이전 슬라이드 / 뒤로 가기'),
      ('0 – 7', '해당 섹션(00~07)으로 바로 이동'),
      ('Home / End', '현재 섹션 처음 / 끝으로'),
      ('O', '전체 3D 지도 보기'),
      ('L', '실시간 flutter_adk 데모 패널 열기/닫기'),
      ('R', '현재 슬라이드 예제 코드 바로 실행'),
      ('B / .', '화면 끄기 / 켜기 (블랙아웃)'),
      ('마우스 드래그', '현재 3D 화면 주변 둘러보기'),
    ];
    return GestureDetector(
      onTap: onClose,
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.28),
        child: Center(
          child: Container(
            width: 520,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: DeckPalette.panel,
              borderRadius: BorderRadius.circular(20),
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
                Text('발표 컨트롤 단축키', style: DeckText.display(24)),
                const SizedBox(height: 16),
                for (final (k, desc) in shortcuts) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 190,
                          child: Text(k, style: DeckText.mono(12, color: DeckPalette.cyan)),
                        ),
                        Expanded(
                          child: Text(desc, style: DeckText.body(13.5, color: DeckPalette.ink)),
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
                    child: Text('닫기 (H / Esc)', style: DeckText.mono(12, color: DeckPalette.amber)),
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
  const _IntroSlidePainter({required this.page, required this.time});

  final int page;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    IntroSlides.paint(canvas, size, page, time);
  }

  @override
  bool shouldRepaint(_IntroSlidePainter oldDelegate) =>
      oldDelegate.page != page || (oldDelegate.time - time).abs() > 1e-4;
}
