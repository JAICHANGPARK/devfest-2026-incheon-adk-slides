import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/deck_theme.dart';
import 'presenter_companion_server.dart';
import 'speaker_notes.dart';
import 'talk_controller.dart';

/// Translucent dark teleprompter drawer (`N`) displaying live slide-synced
/// speaker notes, elapsed timer, dual-monitor companion controls, and Q&A.
class PresenterNotesPanel extends StatefulWidget {
  /// Creates a [PresenterNotesPanel] bound to [talk] and [companionServer].
  const PresenterNotesPanel({
    super.key,
    required this.talk,
    required this.companionServer,
    required this.onClose,
    this.dockLeft = false,
    this.onToggleDock,
    this.onOpenNativeWindow,
  });

  /// Slide deck controller providing the active beat index.
  final TalkController talk;

  /// Optional local HTTP/SSE server for dual-monitor browser presenter view.
  final PresenterCompanionServer companionServer;

  /// Callback to close the panel (`N` or `Esc`).
  final VoidCallback onClose;

  /// Whether the panel is currently docked on the left side.
  final bool dockLeft;

  /// Optional callback to toggle left/right docking.
  final VoidCallback? onToggleDock;

  /// Optional callback to pop out into the native macOS Presenter View window.
  final VoidCallback? onOpenNativeWindow;

  @override
  State<PresenterNotesPanel> createState() => _PresenterNotesPanelState();
}

class _PresenterNotesPanelState extends State<PresenterNotesPanel> {
  final ScrollController _scriptScroll = ScrollController();
  Timer? _timer;
  bool _timerRunning = false;
  int _elapsedSeconds = 0;
  double _scriptFontSize = 16.0;
  int _tabIndex = 0; // 0 = 현재 노트, 1 = Q&A · 체크
  int _lastBeat = -1;
  bool _copiedUrl = false;
  late final List<bool> _checkedItems = List<bool>.filled(
    kPreTalkChecklist.length,
    false,
  );

  @override
  void initState() {
    super.initState();
    _lastBeat = widget.talk.globalBeatIndex;
    widget.talk.addListener(_onTalkChanged);
  }

  @override
  void dispose() {
    widget.talk.removeListener(_onTalkChanged);
    _timer?.cancel();
    _scriptScroll.dispose();
    super.dispose();
  }

  void _onTalkChanged() {
    final current = widget.talk.globalBeatIndex;
    if (current != _lastBeat) {
      _lastBeat = current;
      if (_scriptScroll.hasClients) {
        _scriptScroll.jumpTo(0);
      }
    }
  }

  void _toggleTimer() {
    setState(() {
      _timerRunning = !_timerRunning;
      if (_timerRunning) {
        _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
          if (!mounted || !_timerRunning) return;
          setState(() {
            _elapsedSeconds++;
          });
        });
      }
    });
  }

  void _resetTimer() {
    setState(() {
      _timerRunning = false;
      _elapsedSeconds = 0;
    });
  }

  void _adjustFont(double delta) {
    setState(() {
      _scriptFontSize = (_scriptFontSize + delta).clamp(13.5, 24.0);
    });
  }

  Future<void> _copyCompanionUrl(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    setState(() {
      _copiedUrl = true;
    });
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _copiedUrl = false;
        });
      }
    });
  }

  String _formatTimer(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final panelWidth = (screenWidth - 48).clamp(320.0, 440.0);

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        widget.talk,
        widget.companionServer,
      ]),
      builder: (context, _) {
        final idx = widget.talk.globalBeatIndex;
        final total = widget.talk.totalBeats;
        final note = speakerNoteForIndex(idx);
        final nextNote = idx + 1 < kSpeakerNotes.length
            ? kSpeakerNotes[idx + 1]
            : null;
        final timerColor = _elapsedSeconds >= 38 * 60
            ? DeckPalette.coral
            : _elapsedSeconds >= 33 * 60
            ? DeckPalette.amber
            : DeckPalette.emerald;

        return Material(
          color: Colors.transparent,
          child: Container(
            width: panelWidth,
            decoration: BoxDecoration(
              color: const Color(0xFF0B1220).withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.42),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: SelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(note, total),
                  _buildToolbar(timerColor),
                  if (widget.companionServer.isSupported) _buildCompanionBar(),
                  _buildTabs(),
                  Expanded(
                    child: _tabIndex == 0
                        ? _buildNoteBody(note, nextNote, total)
                        : _buildQaChecklistBody(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(SpeakerNote note, int total) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: const Color(0xFF38BDF8).withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              '발표자 노트',
              style: DeckText.mono(
                11.5,
                color: const Color(0xFF7DD3FC),
                weight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${note.page} / $total',
            style: DeckText.mono(
              13.0,
              color: Colors.white,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: DeckPalette.amber.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              note.durationLabel,
              style: DeckText.mono(
                11.0,
                color: const Color(0xFFFCD34D),
                weight: FontWeight.w700,
              ),
            ),
          ),
          const Spacer(),
          if (widget.onToggleDock != null)
            IconButton(
              tooltip: widget.dockLeft ? '오른쪽으로 이동' : '왼쪽으로 이동',
              onPressed: widget.onToggleDock,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                widget.dockLeft
                    ? Icons.align_horizontal_right_rounded
                    : Icons.align_horizontal_left_rounded,
                color: const Color(0xFF94A3B8),
                size: 18,
              ),
            ),
          IconButton(
            tooltip: '닫기 (N / Esc)',
            onPressed: widget.onClose,
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.close_rounded,
              color: Color(0xFF94A3B8),
              size: 19,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(Color timerColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 15, color: timerColor),
          const SizedBox(width: 6),
          Text(
            '${_formatTimer(_elapsedSeconds)} / 40:00',
            style: DeckText.mono(
              13.0,
              color: timerColor,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 6),
          _MiniActionBtn(
            label: _timerRunning ? '일시정지' : '시작',
            onTap: _toggleTimer,
          ),
          const SizedBox(width: 4),
          _MiniActionBtn(label: '리셋', onTap: _resetTimer),
          const Spacer(),
          _MiniActionBtn(label: 'A-', onTap: () => _adjustFont(-1.5)),
          const SizedBox(width: 4),
          _MiniActionBtn(label: 'A+', onTap: () => _adjustFont(1.5)),
        ],
      ),
    );
  }

  Widget _buildCompanionBar() {
    final srv = widget.companionServer;
    final url = srv.url;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF111C33),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: url == null
          ? Row(
              children: [
                const Icon(
                  Icons.cast_connected_rounded,
                  size: 15,
                  color: Color(0xFF7DD3FC),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '듀얼 모니터용 로컬 브라우저 뷰',
                    style: DeckText.body(
                      12.0,
                      color: const Color(0xFFCBD5E1),
                    ),
                  ),
                ),
                _MiniActionBtn(
                  label: '창 서버 켜기',
                  accent: const Color(0xFF38BDF8),
                  onTap: () => unawaited(srv.start()),
                ),
                if (widget.onOpenNativeWindow != null) ...[
                  const SizedBox(width: 4),
                  _MiniActionBtn(
                    label: '별도 창 열기',
                    accent: DeckPalette.emerald,
                    onTap: widget.onOpenNativeWindow!,
                  ),
                ],
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF34D399),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        url,
                        overflow: TextOverflow.ellipsis,
                        style: DeckText.mono(
                          12.0,
                          color: const Color(0xFF6EE7B7),
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _MiniActionBtn(
                      label: _copiedUrl ? '복사됨!' : 'URL 복사',
                      accent: const Color(0xFF34D399),
                      onTap: () => unawaited(_copyCompanionUrl(url)),
                    ),
                    const SizedBox(width: 4),
                    _MiniActionBtn(
                      label: '끄기',
                      onTap: () => unawaited(srv.stop()),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '노트북 브라우저에 URL을 열고 N으로 이 창을 닫으면 청중 화면이 깔끔합니다.',
                  style: DeckText.body(
                    11.0,
                    color: const Color(0xFF94A3B8),
                    height: 1.3,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Row(
        children: [
          Expanded(
            child: _TabPill(
              label: '현재 노트',
              selected: _tabIndex == 0,
              onTap: () => setState(() => _tabIndex = 0),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _TabPill(
              label: 'Q&A · 체크',
              selected: _tabIndex == 1,
              onTap: () => setState(() => _tabIndex = 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteBody(SpeakerNote note, SpeakerNote? nextNote, int total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            controller: _scriptScroll,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note.sectionLabel,
                  style: DeckText.mono(
                    11.5,
                    color: const Color(0xFF7DD3FC),
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  note.title,
                  style: DeckText.display(
                    17.5,
                    color: Colors.white,
                    weight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF38BDF8).withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '화면 / 동작',
                        style: DeckText.mono(
                          10.5,
                          color: const Color(0xFF7DD3FC),
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        note.cue,
                        style: DeckText.body(
                          13.0,
                          color: const Color(0xFFE2E8F0),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                if (note.demoTip != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF34D399).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF34D399).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '데모 팁',
                          style: DeckText.mono(
                            10.5,
                            color: const Color(0xFF6EE7B7),
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          note.demoTip!,
                          style: DeckText.body(
                            12.5,
                            color: const Color(0xFFD1FAE5),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  note.script,
                  style: DeckText.body(
                    _scriptFontSize,
                    color: const Color(0xFFF8FAFC),
                    height: 1.65,
                  ),
                ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.045),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nextNote != null
                    ? '다음 슬라이드 (${nextNote.page} / $total)'
                    : '마지막 슬라이드입니다',
                style: DeckText.mono(
                  11.0,
                  color: const Color(0xFF94A3B8),
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                nextNote?.title ?? 'Q&A 마무리 후 감사 인사로 종료합니다.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DeckText.body(
                  13.5,
                  color: Colors.white,
                  weight: FontWeight.w700,
                ),
              ),
              if (nextNote != null) ...[
                const SizedBox(height: 2),
                Text(
                  nextNote.cue,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DeckText.body(
                    12.0,
                    color: const Color(0xFF94A3B8),
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQaChecklistBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '발표 전 1분 사전 체크리스트',
            style: DeckText.mono(
              11.5,
              color: const Color(0xFF7DD3FC),
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < kPreTalkChecklist.length; i++)
            InkWell(
              onTap: () {
                setState(() {
                  _checkedItems[i] = !_checkedItems[i];
                });
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _checkedItems[i]
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      size: 18,
                      color: _checkedItems[i]
                          ? const Color(0xFF34D399)
                          : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        kPreTalkChecklist[i],
                        style: DeckText.body(
                          12.5,
                          color: _checkedItems[i]
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFFE2E8F0),
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          Text(
            '예상 Q&A Top 5',
            style: DeckText.mono(
              11.5,
              color: const Color(0xFFFCD34D),
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (final qa in kExpectedQa) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.045),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    qa.question,
                    style: DeckText.body(
                      13.0,
                      color: const Color(0xFF7DD3FC),
                      weight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    qa.answer,
                    style: DeckText.body(
                      12.5,
                      color: const Color(0xFFE2E8F0),
                      height: 1.45,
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

class _MiniActionBtn extends StatelessWidget {
  const _MiniActionBtn({
    required this.label,
    required this.onTap,
    this.accent,
  });

  final String label;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final c = accent ?? const Color(0xFFCBD5E1);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: c.withValues(alpha: 0.28)),
        ),
        child: Text(
          label,
          style: DeckText.mono(11.0, color: c, weight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF38BDF8).withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? const Color(0xFF38BDF8).withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Text(
          label,
          style: DeckText.body(
            12.5,
            color: selected ? Colors.white : const Color(0xFF94A3B8),
            weight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
