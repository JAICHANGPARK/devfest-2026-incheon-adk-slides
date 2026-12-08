import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/deck_theme.dart';
import 'speaker_notes.dart';

/// Section summary entry displayed in the Presenter View quick-jump bar.
class PresenterSectionEntry {
  /// Creates a [PresenterSectionEntry].
  const PresenterSectionEntry({
    required this.number,
    required this.title,
    required this.startPage,
  });

  /// Two-digit section number (`00`..`07`).
  final String number;

  /// Human-readable section title.
  final String title;

  /// 1-based starting beat page of this section.
  final int startPage;

  factory PresenterSectionEntry.fromMap(Map<dynamic, dynamic> map) {
    return PresenterSectionEntry(
      number: (map['number'] as String?) ?? '00',
      title: (map['title'] as String?) ?? '',
      startPage: (map['startPage'] as int?) ?? 1,
    );
  }
}

/// Immutable snapshot of the main presentation window state rendered by
/// [PresenterWindowScreen].
class PresenterViewState {
  /// Creates a [PresenterViewState].
  const PresenterViewState({
    this.globalBeatIndex = 0,
    this.totalBeats = 77,
    this.sectionIndex = 0,
    this.sectionNumber = '00',
    this.sectionTitle = '시작하며',
    this.stopId = 'intro_2d',
    this.isOverview = false,
    this.isBlank = false,
    this.showLivePanel = false,
    this.hasRunnableScenario = false,
    this.companionUrl,
    this.companionClients = 0,
    this.sections = const <PresenterSectionEntry>[],
  });

  /// 0-based active beat index.
  final int globalBeatIndex;

  /// Total beat count across the deck.
  final int totalBeats;

  /// 0-based active section index.
  final int sectionIndex;

  /// Two-digit active section number.
  final String sectionNumber;

  /// Active section title.
  final String sectionTitle;

  /// Active stop identifier.
  final String stopId;

  /// Whether the 3D city overview mode is active.
  final bool isOverview;

  /// Whether blackout (`B` / `.`) is active.
  final bool isBlank;

  /// Whether the right-side live ADK panel (`L`) is open.
  final bool showLivePanel;

  /// Whether the active slide has a runnable `R` scenario.
  final bool hasRunnableScenario;

  /// Active loopback companion URL if started.
  final String? companionUrl;

  /// Number of connected SSE companion clients.
  final int companionClients;

  /// All presentation sections for quick-jump chips.
  final List<PresenterSectionEntry> sections;

  /// 1-based active page number.
  int get page => globalBeatIndex + 1;

  factory PresenterViewState.fromMap(Map<dynamic, dynamic> map) {
    final rawSections = map['sections'];
    final parsedSections = <PresenterSectionEntry>[];
    if (rawSections is List) {
      for (final item in rawSections) {
        if (item is Map) {
          parsedSections.add(PresenterSectionEntry.fromMap(item));
        }
      }
    }
    return PresenterViewState(
      globalBeatIndex: (map['globalBeatIndex'] as int?) ?? 0,
      totalBeats: (map['totalBeats'] as int?) ?? kSpeakerNotes.length,
      sectionIndex: (map['sectionIndex'] as int?) ?? 0,
      sectionNumber: (map['sectionNumber'] as String?) ?? '00',
      sectionTitle: (map['sectionTitle'] as String?) ?? '',
      stopId: (map['stopId'] as String?) ?? '',
      isOverview: (map['isOverview'] as bool?) ?? false,
      isBlank: (map['isBlank'] as bool?) ?? false,
      showLivePanel: (map['showLivePanel'] as bool?) ?? false,
      hasRunnableScenario: (map['hasRunnableScenario'] as bool?) ?? false,
      companionUrl: map['companionUrl'] as String?,
      companionClients: (map['companionClients'] as int?) ?? 0,
      sections: parsedSections,
    );
  }
}

/// Root MaterialApp launched by `presenterMain()` inside the secondary macOS
/// Presenter View `NSWindow`.
class PresenterWindowApp extends StatelessWidget {
  /// Creates a [PresenterWindowApp].
  const PresenterWindowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '발표자 뷰 · ADK Dart (DevFest 2026 인천)',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _PresenterScrollBehavior(),
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B1220),
        colorScheme: const ColorScheme.dark(
          primary: DeckPalette.cyan,
          secondary: DeckPalette.emerald,
          surface: Color(0xFF111A2E),
        ),
      ),
      home: const PresenterWindowScreen(),
    );
  }
}

class _PresenterScrollBehavior extends MaterialScrollBehavior {
  const _PresenterScrollBehavior();

  @override
  Set<ui.PointerDeviceKind> get dragDevices => const <ui.PointerDeviceKind>{
    ui.PointerDeviceKind.touch,
    ui.PointerDeviceKind.mouse,
    ui.PointerDeviceKind.trackpad,
    ui.PointerDeviceKind.stylus,
    ui.PointerDeviceKind.invertedStylus,
  };
}

/// Dedicated Presenter View screen featuring live slide preview, next-slide
/// preview, presentation timer with reset/±1m controls, wall clock, speaker
/// notes, Q&A Top 6, checklist, and 77-slide quick-jump list.
class PresenterWindowScreen extends StatefulWidget {
  /// Creates a [PresenterWindowScreen].
  ///
  /// When [onAction] is omitted, the screen connects to the native macOS
  /// `adk_slides/presenter_window_peer` channel. Providing [initialState] and
  /// [onAction] enables standalone widget testing without a host channel.
  const PresenterWindowScreen({
    super.key,
    this.initialState,
    this.initialPreviewBytes,
    this.onAction,
  });

  /// Optional initial state snapshot (defaults to page 1).
  final PresenterViewState? initialState;

  /// Optional initial PNG preview bytes.
  final Uint8List? initialPreviewBytes;

  /// Optional action handler used in tests instead of [MethodChannel].
  final void Function(Map<String, Object?> payload)? onAction;

  @override
  State<PresenterWindowScreen> createState() => _PresenterWindowScreenState();
}

class _PresenterWindowScreenState extends State<PresenterWindowScreen> {
  static const MethodChannel _peerChannel = MethodChannel(
    'adk_slides/presenter_window_peer',
  );
  static const int _targetMinutes = 40;

  late PresenterViewState _state;
  Uint8List? _previewBytes;

  final ScrollController _scriptScroll = ScrollController();
  final ScrollController _allSlidesScroll = ScrollController();

  Timer? _ticker;
  DateTime _now = DateTime.now();
  bool _timerRunning = false;
  int _elapsedSeconds = 0;
  double _scriptFontSize = 21.0;
  int _rightTab = 0; // 0: 노트, 1: Q&A Top 6, 2: 체크리스트 · 외부 연결, 3: 전체 슬라이드
  bool _copiedUrl = false;

  late final List<bool> _checkedItems = List<bool>.filled(
    kPreTalkChecklist.length,
    false,
  );

  bool get _usesNativeChannel => widget.onAction == null;

  @override
  void initState() {
    super.initState();
    _state = widget.initialState ?? const PresenterViewState();
    _previewBytes = widget.initialPreviewBytes;
    _now = DateTime.now();

    HardwareKeyboard.instance.addHandler(_onKey);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _now = DateTime.now();
        if (_timerRunning) {
          _elapsedSeconds++;
        }
      });
    });

    if (_usesNativeChannel) {
      _peerChannel.setMethodCallHandler(_handleHostCall);
      unawaited(_notifyHostReady());
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _ticker?.cancel();
    _scriptScroll.dispose();
    _allSlidesScroll.dispose();
    if (_usesNativeChannel) {
      _peerChannel.setMethodCallHandler(null);
    }
    super.dispose();
  }

  Future<void> _notifyHostReady() async {
    try {
      final res = await _peerChannel.invokeMethod<dynamic>('ready');
      if (!mounted || res is! Map) return;
      final stateMap = res['state'];
      final preview = res['preview'];
      setState(() {
        if (stateMap is Map) {
          _state = PresenterViewState.fromMap(stateMap);
        }
        if (preview is Uint8List && preview.isNotEmpty) {
          _previewBytes = preview;
        }
      });
    } on MissingPluginException {
      // Allow standalone widget tests without native host.
    } on PlatformException {
      // Ignore transient startup errors.
    }
  }

  Future<dynamic> _handleHostCall(MethodCall call) async {
    if (!mounted) return null;
    switch (call.method) {
      case 'onStateUpdate':
        final args = call.arguments;
        if (args is Map) {
          final prevBeat = _state.globalBeatIndex;
          final nextState = PresenterViewState.fromMap(args);
          setState(() {
            _state = nextState;
          });
          if (nextState.globalBeatIndex != prevBeat &&
              _scriptScroll.hasClients) {
            _scriptScroll.jumpTo(0);
          }
        }
        return null;
      case 'onPreviewUpdate':
        final args = call.arguments;
        if (args is Uint8List && args.isNotEmpty) {
          setState(() {
            _previewBytes = args;
          });
        }
        return null;
      default:
        return null;
    }
  }

  void _sendAction(String action, {int? page}) {
    final payload = <String, Object?>{'action': action};
    if (page != null) {
      payload['page'] = page;
    }
    if (widget.onAction != null) {
      widget.onAction!(payload);
      return;
    }
    unawaited(_invokeActionInternal(payload));
  }

  Future<void> _invokeActionInternal(Map<String, Object?> payload) async {
    try {
      await _peerChannel.invokeMethod<bool>('action', payload);
    } on MissingPluginException {
      // Ignore in standalone tests.
    } on PlatformException {
      // Ignore transient errors.
    }
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    final key = event.logicalKey;

    if (HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isAltPressed) {
      return false;
    }

    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.pageDown ||
        key == LogicalKeyboardKey.space) {
      _sendAction('next');
      return true;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.pageUp ||
        key == LogicalKeyboardKey.backspace) {
      _sendAction('back');
      return true;
    }
    if (key == LogicalKeyboardKey.keyB || key == LogicalKeyboardKey.period) {
      _sendAction('blank');
      return true;
    }
    if (key == LogicalKeyboardKey.keyO) {
      _sendAction('overview');
      return true;
    }
    if (key == LogicalKeyboardKey.keyL) {
      _sendAction('live');
      return true;
    }
    if (key == LogicalKeyboardKey.keyR) {
      _sendAction('runScenario');
      return true;
    }
    if (key == LogicalKeyboardKey.keyT) {
      _toggleTimer();
      return true;
    }
    if (key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.add ||
        key == LogicalKeyboardKey.numpadAdd) {
      _adjustFont(1.5);
      return true;
    }
    if (key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract) {
      _adjustFont(-1.5);
      return true;
    }
    return false;
  }

  void _toggleTimer() {
    setState(() {
      _timerRunning = !_timerRunning;
    });
  }

  void _resetTimer() {
    setState(() {
      _timerRunning = false;
      _elapsedSeconds = 0;
    });
  }

  void _shiftTimerSeconds(int deltaSeconds) {
    setState(() {
      _elapsedSeconds = (_elapsedSeconds + deltaSeconds).clamp(0, 999 * 60);
    });
  }

  void _adjustFont(double delta) {
    setState(() {
      _scriptFontSize = (_scriptFontSize + delta).clamp(15.0, 36.0);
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

  static String _formatMmSs(int totalSeconds) {
    final absSecs = totalSeconds.abs();
    final mins = (absSecs ~/ 60).toString().padLeft(2, '0');
    final secs = (absSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  static String _formatClock(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final idx = _state.globalBeatIndex.clamp(0, kSpeakerNotes.length - 1);
    final total = _state.totalBeats > 0 ? _state.totalBeats : kSpeakerNotes.length;
    final note = speakerNoteForIndex(idx);
    final nextNote = idx + 1 < kSpeakerNotes.length ? kSpeakerNotes[idx + 1] : null;

    final targetSeconds = _targetMinutes * 60;
    final remainingSeconds = targetSeconds - _elapsedSeconds;
    final remainingLabel = remainingSeconds >= 0
        ? '-${_formatMmSs(remainingSeconds)}'
        : '+${_formatMmSs(-remainingSeconds)}';
    final timerColor = _elapsedSeconds >= 38 * 60
        ? DeckPalette.coral
        : _elapsedSeconds >= 33 * 60
        ? DeckPalette.amber
        : DeckPalette.emerald;

    return Scaffold(
      backgroundColor: const Color(0xFF0B1220),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopControlBar(
              note: note,
              total: total,
              timerColor: timerColor,
              remainingLabel: remainingLabel,
            ),
            _buildSectionProgressBar(note: note, total: total),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 42,
                      child: _buildLeftPreviewPane(
                        note: note,
                        nextNote: nextNote,
                        total: total,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 58,
                      child: _buildRightNotesPane(
                        note: note,
                        total: total,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopControlBar({
    required SpeakerNote note,
    required int total,
    required Color timerColor,
    required String remainingLabel,
  }) {
    final pageText = '${note.page.toString().padLeft(2, '0')} / $total';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF111A2E),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 1140;
          return Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      pageText,
                      style: DeckText.mono(
                        13.5,
                        color: Colors.white,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (!compact)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                      child: Text(
                        '[${note.sectionLabel}]',
                        style: DeckText.mono(
                          11.5,
                          color: const Color(0xFF7DD3FC),
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: DeckPalette.amber.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      note.durationLabel,
                      style: DeckText.mono(
                        11.5,
                        color: const Color(0xFFFCD34D),
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _BarButton(
                    label: '← 이전',
                    onTap: () => _sendAction('back'),
                  ),
                  _BarButton(
                    label: '다음 →',
                    accent: const Color(0xFF38BDF8),
                    filled: true,
                    onTap: () => _sendAction('next'),
                  ),
                  _BarButton(
                    label: '전체 맵 (O)',
                    active: _state.isOverview,
                    accent: DeckPalette.amber,
                    onTap: () => _sendAction('overview'),
                  ),
                  _BarButton(
                    label: '블랙아웃 (B)',
                    active: _state.isBlank,
                    accent: DeckPalette.coral,
                    onTap: () => _sendAction('blank'),
                  ),
                  _BarButton(
                    label: '라이브 데모 (L)',
                    active: _state.showLivePanel,
                    accent: DeckPalette.emerald,
                    onTap: () => _sendAction('live'),
                  ),
                  _BarButton(
                    label: '코드 실행 (R)',
                    active: _state.hasRunnableScenario,
                    accent: const Color(0xFFA78BFA),
                    onTap: () => _sendAction('runScenario'),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 13.5,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _formatClock(_now),
                          style: DeckText.mono(
                            12.0,
                            color: const Color(0xFFCBD5E1),
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: timerColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: timerColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.timer_outlined, size: 15, color: timerColor),
                        const SizedBox(width: 6),
                        Text(
                          _formatMmSs(_elapsedSeconds),
                          style: DeckText.mono(
                            16.5,
                            color: timerColor,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '/ 40:00 ($remainingLabel)',
                          style: DeckText.mono(
                            11.5,
                            color: timerColor.withValues(alpha: 0.88),
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _BarButton(
                    label: _timerRunning ? '일시정지' : '시작',
                    active: _timerRunning,
                    accent: timerColor,
                    onTap: _toggleTimer,
                  ),
                  _BarButton(
                    label: '리셋',
                    onTap: _resetTimer,
                  ),
                  _BarButton(
                    label: '-1분',
                    onTap: () => _shiftTimerSeconds(-60),
                  ),
                  _BarButton(
                    label: '+1분',
                    onTap: () => _shiftTimerSeconds(60),
                  ),
                  const SizedBox(width: 2),
                  _BarButton(
                    label: 'A-',
                    onTap: () => _adjustFont(-1.5),
                  ),
                  _BarButton(
                    label: 'A+',
                    onTap: () => _adjustFont(1.5),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionProgressBar({
    required SpeakerNote note,
    required int total,
  }) {
    final progress = total > 0 ? (note.page / total).clamp(0.0, 1.0) : 0.0;
    final sections = _state.sections.isNotEmpty
        ? _state.sections
        : const <PresenterSectionEntry>[
            PresenterSectionEntry(number: '00', title: '시작 · 구조', startPage: 1),
            PresenterSectionEntry(number: '01', title: '왜 Dart', startPage: 17),
            PresenterSectionEntry(number: '02', title: '동작 원리', startPage: 20),
            PresenterSectionEntry(number: '03', title: '멀티 · DAG', startPage: 31),
            PresenterSectionEntry(number: '04', title: 'Tool', startPage: 56),
            PresenterSectionEntry(number: '05', title: 'MCP · A2A · 평가', startPage: 62),
            PresenterSectionEntry(number: '06', title: 'adk web · UI', startPage: 73),
            PresenterSectionEntry(number: '07', title: '마무리', startPage: 76),
          ];

    return Container(
      color: const Color(0xFF0E1729),
      child: Column(
        children: [
          LinearProgressIndicator(
            value: progress,
            minHeight: 3,
            backgroundColor: Colors.white.withValues(alpha: 0.06),
            valueColor: const AlwaysStoppedAnimation<Color>(DeckPalette.cyan),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < sections.length; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          _SectionChip(
                            number: sections[i].number,
                            title: sections[i].title,
                            active:
                                _state.sectionNumber == sections[i].number ||
                                _state.sectionIndex == i,
                            onTap: () => _sendAction(
                              'jump',
                              page: sections[i].startPage,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '체크포인트 · 01종료 12:00 · 03종료 25:00 · 06종료 34:40',
                  style: DeckText.mono(
                    11.0,
                    color: const Color(0xFF94A3B8),
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeftPreviewPane({
    required SpeakerNote note,
    required SpeakerNote? nextNote,
    required int total,
  }) {
    final statusText = _state.isBlank
        ? 'BLACKOUT'
        : _state.isOverview
        ? 'OVERVIEW'
        : 'LIVE';
    final statusColor = _state.isBlank
        ? DeckPalette.coral
        : _state.isOverview
        ? DeckPalette.amber
        : DeckPalette.emerald;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '현재 송출 화면 (${note.page} / $total)',
                      style: DeckText.mono(
                        12.0,
                        color: const Color(0xFFCBD5E1),
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        statusText,
                        style: DeckText.mono(
                          10.5,
                          color: statusColor,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: '화면 미리보기 새로고침',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _sendAction('requestPreview'),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        size: 17,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF060B14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.45),
                        width: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _state.isBlank
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.visibility_off_rounded,
                                  color: DeckPalette.coral.withValues(
                                    alpha: 0.85,
                                  ),
                                  size: 32,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '청중 화면 블랙아웃 중 (B 키로 복귀)',
                                  style: DeckText.body(
                                    13.5,
                                    color: const Color(0xFFFDA4AF),
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : _previewBytes != null
                        ? Image.memory(
                            _previewBytes!,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                          )
                        : _FallbackSlideCard(note: note, total: total),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111A2E),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  child: nextNote == null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '다음 슬라이드',
                              style: DeckText.mono(
                                11.5,
                                color: const Color(0xFF94A3B8),
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '마지막 슬라이드입니다 · Q&A 준비',
                              style: DeckText.display(
                                15.5,
                                color: Colors.white,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '다음 슬라이드 · ${nextNote.page} / $total',
                                  style: DeckText.mono(
                                    11.5,
                                    color: const Color(0xFF7DD3FC),
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    nextNote.durationLabel,
                                    style: DeckText.mono(
                                      10.5,
                                      color: const Color(0xFFCBD5E1),
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '[${nextNote.sectionLabel}]',
                                    textAlign: TextAlign.right,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: DeckText.mono(
                                      11.0,
                                      color: const Color(0xFF94A3B8),
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              nextNote.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: DeckText.display(
                                15.5,
                                color: Colors.white,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '화면/동작: ${nextNote.cue}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: DeckText.body(
                                12.5,
                                color: const Color(0xFF94A3B8),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF111A2E),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Row(
            children: [
              Text(
                '빠른 이동',
                style: DeckText.mono(
                  11.5,
                  color: const Color(0xFF94A3B8),
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6.5,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 12,
                    ),
                  ),
                  child: Slider(
                    value: note.page.toDouble().clamp(1.0, total.toDouble()),
                    min: 1.0,
                    max: total.toDouble(),
                    divisions: total > 1 ? total - 1 : null,
                    activeColor: DeckPalette.cyan,
                    inactiveColor: Colors.white.withValues(alpha: 0.14),
                    onChanged: (val) =>
                        _sendAction('jump', page: val.round()),
                  ),
                ),
              ),
              Text(
                '${note.page} / $total',
                style: DeckText.mono(
                  12.0,
                  color: Colors.white,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRightNotesPane({
    required SpeakerNote note,
    required int total,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _PaneTab(
                  label: '발표자 노트',
                  selected: _rightTab == 0,
                  onTap: () => setState(() => _rightTab = 0),
                ),
                _PaneTab(
                  label: '예상 Q&A Top ${kExpectedQa.length}',
                  selected: _rightTab == 1,
                  onTap: () => setState(() => _rightTab = 1),
                ),
                _PaneTab(
                  label: '체크리스트 · 외부 연결',
                  selected: _rightTab == 2,
                  onTap: () => setState(() => _rightTab = 2),
                ),
                _PaneTab(
                  label: '전체 슬라이드 ($total)',
                  selected: _rightTab == 3,
                  onTap: () => setState(() => _rightTab = 3),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          Expanded(
            child: switch (_rightTab) {
              0 => _buildScriptTab(note),
              1 => _buildQaTab(),
              2 => _buildChecklistTab(),
              _ => _buildAllSlidesTab(note.page),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildScriptTab(SpeakerNote note) {
    return SelectionArea(
      child: Scrollbar(
        controller: _scriptScroll,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _scriptScroll,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                note.title,
                style: DeckText.display(
                  21.0,
                  color: Colors.white,
                  weight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF0EA5E9).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.movie_filter_outlined,
                      size: 16,
                      color: Color(0xFF7DD3FC),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '화면/동작: ${note.cue}',
                        style: DeckText.body(
                          13.5,
                          color: const Color(0xFFE0F2FE),
                          weight: FontWeight.w600,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (note.demoTip != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: DeckPalette.emerald.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: DeckPalette.emerald.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.tips_and_updates_outlined,
                        size: 16,
                        color: DeckPalette.emerald,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '데모 팁: ${note.demoTip!}',
                          style: DeckText.body(
                            13.5,
                            color: const Color(0xFFD1FAE5),
                            weight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                note.script,
                style: DeckText.body(
                  _scriptFontSize,
                  color: const Color(0xFFF8FAFC),
                  weight: FontWeight.w500,
                  height: 1.68,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQaTab() {
    return SelectionArea(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
        itemCount: kExpectedQa.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final item = kExpectedQa[i];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF16223B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.question,
                  style: DeckText.display(
                    15.0,
                    color: const Color(0xFF7DD3FC),
                    weight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.answer,
                  style: DeckText.body(
                    14.0,
                    color: const Color(0xFFE2E8F0),
                    height: 1.55,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildChecklistTab() {
    final url = _state.companionUrl;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF16223B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.cast_connected_rounded,
                    size: 17,
                    color: Color(0xFF7DD3FC),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '아이패드 / 외부 브라우저 발표자 뷰 서버',
                    style: DeckText.display(
                      14.5,
                      color: Colors.white,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  if (url == null)
                    _BarButton(
                      label: '서버 켜기',
                      accent: const Color(0xFF38BDF8),
                      filled: true,
                      onTap: () => _sendAction('startCompanion'),
                    )
                  else ...[
                    _BarButton(
                      label: _copiedUrl ? '복사됨!' : 'URL 복사',
                      accent: DeckPalette.emerald,
                      onTap: () => unawaited(_copyCompanionUrl(url)),
                    ),
                    const SizedBox(width: 6),
                    _BarButton(
                      label: '서버 끄기',
                      accent: DeckPalette.coral,
                      onTap: () => _sendAction('stopCompanion'),
                    ),
                  ],
                ],
              ),
              if (url != null) ...[
                const SizedBox(height: 8),
                Text(
                  '$url · 연결된 클라이언트 ${_state.companionClients}개',
                  style: DeckText.mono(
                    12.5,
                    color: const Color(0xFF6EE7B7),
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '발표 전 1분 체크리스트',
          style: DeckText.mono(
            12.5,
            color: const Color(0xFF7DD3FC),
            weight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < kPreTalkChecklist.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                setState(() {
                  _checkedItems[i] = !_checkedItems[i];
                });
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _checkedItems[i]
                      ? DeckPalette.emerald.withValues(alpha: 0.12)
                      : const Color(0xFF16223B),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _checkedItems[i]
                        ? DeckPalette.emerald.withValues(alpha: 0.45)
                        : Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _checkedItems[i]
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      size: 18,
                      color: _checkedItems[i]
                          ? DeckPalette.emerald
                          : const Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        kPreTalkChecklist[i],
                        style: DeckText.body(
                          13.5,
                          color: _checkedItems[i]
                              ? const Color(0xFFD1FAE5)
                              : const Color(0xFFE2E8F0),
                          height: 1.45,
                        ),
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

  Widget _buildAllSlidesTab(int currentPage) {
    return Scrollbar(
      controller: _allSlidesScroll,
      thumbVisibility: true,
      child: ListView.separated(
        controller: _allSlidesScroll,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        itemCount: kSpeakerNotes.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (context, idx) {
          final item = kSpeakerNotes[idx];
          final active = item.page == currentPage;
          return InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _sendAction('jump', page: item.page),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: active
                    ? const Color(0xFF0284C7).withValues(alpha: 0.24)
                    : const Color(0xFF16223B),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: active
                      ? DeckPalette.cyan
                      : Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    decoration: BoxDecoration(
                      color: active
                          ? const Color(0xFF0284C7)
                          : Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      item.page.toString().padLeft(2, '0'),
                      style: DeckText.mono(
                        12.0,
                        color: Colors.white,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DeckText.body(
                            13.5,
                            color: Colors.white,
                            weight: active ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                        Text(
                          '[${item.sectionLabel}] ${item.cue}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DeckText.body(
                            11.5,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.durationLabel,
                    style: DeckText.mono(
                      11.0,
                      color: const Color(0xFFFCD34D),
                      weight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FallbackSlideCard extends StatelessWidget {
  const _FallbackSlideCard({required this.note, required this.total});

  final SpeakerNote note;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '[${note.sectionLabel}] · ${note.page} / $total',
            style: DeckText.mono(
              12.0,
              color: const Color(0xFF7DD3FC),
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            note.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: DeckText.display(
              18.0,
              color: Colors.white,
              weight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Text(
            note.cue,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: DeckText.body(
              13.0,
              color: const Color(0xFF94A3B8),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.label,
    required this.onTap,
    this.active = false,
    this.filled = false,
    this.accent = const Color(0xFF94A3B8),
  });

  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool filled;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final bgColor = filled
        ? accent.withValues(alpha: 0.24)
        : active
        ? accent.withValues(alpha: 0.22)
        : Colors.white.withValues(alpha: 0.06);
    final borderColor = (filled || active)
        ? accent.withValues(alpha: 0.7)
        : Colors.white.withValues(alpha: 0.14);
    final textColor = (filled || active) ? Colors.white : const Color(0xFFE2E8F0);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            label,
            style: DeckText.mono(
              11.5,
              color: textColor,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionChip extends StatelessWidget {
  const _SectionChip({
    required this.number,
    required this.title,
    required this.active,
    required this.onTap,
  });

  final String number;
  final String title;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? DeckPalette.cyan.withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active
                ? DeckPalette.cyan.withValues(alpha: 0.7)
                : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Text(
          '$number $title',
          style: DeckText.mono(
            11.0,
            color: active ? const Color(0xFF7DD3FC) : const Color(0xFF94A3B8),
            weight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _PaneTab extends StatelessWidget {
  const _PaneTab({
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF0284C7).withValues(alpha: 0.28)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? const Color(0xFF38BDF8)
                : Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Text(
          label,
          style: DeckText.mono(
            12.0,
            color: selected ? Colors.white : const Color(0xFF94A3B8),
            weight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
