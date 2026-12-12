import 'package:material_ui/material_ui.dart';

import '../theme/deck_theme.dart';
import 'adk_markdown_view.dart';
import 'demo_adk_runtime.dart';
import 'demo_scenarios.dart';

/// Full-screen interactive Local LLM (LM Studio / Ollama + Gemma 4) and live
/// `web_search` FunctionTool workbench embedded inside Page 26/50 after the
/// camera zooms into the opened operator laptop inside the 3D Data Center room.
class LocalLlmStudioView extends StatefulWidget {
  const LocalLlmStudioView({
    super.key,
    required this.runtime,
    required this.inputFocusNode,
    this.onBackTo3d,
  });

  final DemoAdkRuntime runtime;
  final FocusNode inputFocusNode;
  final VoidCallback? onBackTo3d;

  @override
  State<LocalLlmStudioView> createState() => _LocalLlmStudioViewState();
}

class _LocalLlmStudioViewState extends State<LocalLlmStudioView> {
  final TextEditingController _promptCtrl = TextEditingController();
  final ScrollController _chatScrollCtrl = ScrollController();
  late final TextEditingController _urlCtrl;
  late final TextEditingController _modelCtrl;

  int _lastTurnCount = 0;
  int _lastAnswerLength = 0;
  bool _showCode = true;
  bool _probing = false;
  bool? _serverReachable;
  String? _probeMessage;
  List<String> _discoveredModels = const <String>[];

  static const List<(String label, String prompt)> _presets =
      <(String label, String prompt)>[
        (
          '이름 묻기 (툴 미호출 · 바로 응답)',
          '이름이 무엇인가요?',
        ),
        (
          '인천 송도 젤라또 맛집 (웹 검색)',
          '인천 송도 근처 맛있는 젤라또 집 찾아줘',
        ),
        (
          'Flutter & adk_dart 최신 릴리즈 요약',
          '최신 Flutter 릴리즈와 adk_dart 패키지 정보를 웹 검색해서 3줄로 요약해줘',
        ),
        (
          'pub.dev adk_dart 패키지 조회',
          'pub.dev에서 adk_dart 최신 버전과 핵심 기능을 검색해줘',
        ),
        (
          'DevFest 인천 ADK·핸즈온 세션 검색',
          'DevFest 2026 인천에서 ADK나 핸즈온 세션 뭐가 있는지 찾아줘',
        ),
      ];

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(
      text: widget.runtime.localBaseUrl.isEmpty
          ? kDefaultLmStudioBaseUrl
          : widget.runtime.localBaseUrl,
    );
    _modelCtrl = TextEditingController(text: widget.runtime.localModel);
    widget.runtime.addListener(_onRuntimeChanged);
  }

  @override
  void dispose() {
    widget.runtime.removeListener(_onRuntimeChanged);
    _chatScrollCtrl.dispose();
    _promptCtrl.dispose();
    _urlCtrl.dispose();
    _modelCtrl.dispose();
    super.dispose();
  }

  void _onRuntimeChanged() {
    final turns = widget.runtime.localChatTurns;
    final turnCount = turns.length;
    final answerLen = turns.isEmpty ? 0 : turns.last.answer.length;
    if (turnCount != _lastTurnCount || answerLen != _lastAnswerLength) {
      _lastTurnCount = turnCount;
      _lastAnswerLength = answerLen;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_chatScrollCtrl.hasClients) return;
        _chatScrollCtrl.jumpTo(_chatScrollCtrl.position.maxScrollExtent);
      });
    }
  }

  void _applyConfig(LiveModelProvider provider) {
    FocusManager.instance.primaryFocus?.unfocus();
    widget.runtime.configure(
      apiKey: widget.runtime.apiKey,
      mcpUrl: widget.runtime.mcpUrl,
      provider: provider,
      localBaseUrl: _urlCtrl.text,
      localModel: _modelCtrl.text,
    );
  }

  Future<void> _probeServer() async {
    if (_probing) return;
    _applyConfig(LiveModelProvider.localOpenAi);
    setState(() {
      _probing = true;
      _probeMessage = '로컬 서버 확인 중...';
    });
    final res = await widget.runtime.probeLocalServer();
    if (!mounted) return;
    setState(() {
      _probing = false;
      _serverReachable = res.reachable;
      _discoveredModels = res.models;
      if (res.reachable) {
        _probeMessage = res.models.isEmpty
            ? '연결됨 (모델 로드 대기)'
            : '연결됨 · 모델 ${res.models.length}개';
        if (res.models.isNotEmpty) {
          final chatModels = res.models
              .where((m) => !m.toLowerCase().contains('embed'))
              .toList();
          final preferred = chatModels.firstWhere(
            (m) => m.toLowerCase().contains('gemma-4-e2b'),
            orElse: () => chatModels.firstWhere(
              (m) => m.toLowerCase().contains('gemma'),
              orElse: () => chatModels.isNotEmpty
                  ? chatModels.first
                  : res.models.first,
            ),
          );
          _modelCtrl.text = preferred;
          _applyConfig(LiveModelProvider.localOpenAi);
        }
      } else {
        _probeMessage = '미연결 (${res.error ?? "오프라인 폴백"})';
      }
    });
  }

  void _runPrompt([String? overridePrompt]) {
    final text = (overridePrompt ?? _promptCtrl.text).trim();
    if (text.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (overridePrompt == null) {
      _promptCtrl.clear();
    }
    widget.inputFocusNode.unfocus();
    widget.runtime.runScenario(
      DemoScenarioId.localLlm,
      customPrompt: text,
      restartIfRunning: true,
    );
  }

  String _runningStatusText(List<AdkTraceEntry> traces) {
    if (traces.any((t) => t.kind == 'FunctionResponse')) {
      return 'gemma_dash가 web_search 결과를 읽고 응답을 생성하고 있습니다...';
    }
    if (traces.any((t) => t.kind == 'FunctionCall')) {
      return 'web_search 도구를 실행해 실시간 정보를 조회하고 있습니다...';
    }
    return '로컬 Gemma 4(gemma_dash)가 질문을 분석하고 응답을 생성하고 있습니다...';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.runtime,
      builder: (context, _) {
        final rt = widget.runtime;
        final spec = DemoScenarios.of(DemoScenarioId.localLlm);
        final turns = rt.localChatTurns;
        final modelChoices = <String>{
          ...kPresetLocalModels,
          ..._discoveredModels,
        }.toList();

        final statusColor = _serverReachable == true
            ? const Color(0xFF10B981)
            : rt.lastRunUsedFallback
            ? const Color(0xFFF59E0B)
            : rt.isLiveLocal
            ? const Color(0xFF34D399)
            : const Color(0xFF38BDF8);
        final statusText = _probeMessage ??
            (rt.lastRunUsedFallback
                ? '내장 러너 (자동 폴백)'
                : rt.isLiveLocal
                ? 'Local · ${rt.localModel}'
                : 'LM Studio 준비 · ${rt.localModel}');

        return Container(
          color: const Color(0xFF090D16),
          child: Column(
            children: [
              // Top Full-Screen Studio Window Header
              Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 22),
                decoration: const BoxDecoration(
                  color: Color(0xFF090D16),
                  border: Border(
                    bottom: BorderSide(color: Color(0xFF1E293B), width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    _dot(const Color(0xFFFF5F56)),
                    const SizedBox(width: 8),
                    _dot(const Color(0xFFFFBD2E)),
                    const SizedBox(width: 8),
                    _dot(const Color(0xFF27C93F)),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Text(
                        'ADK Local Studio · LM Studio + Gemma 4 + Web Search',
                        overflow: TextOverflow.ellipsis,
                        style: DeckText.display(
                          19.0,
                          color: const Color(0xFFF1F5F9),
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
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
                            statusText,
                            style: DeckText.mono(
                              14.5,
                              color: statusColor,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: _probing ? null : _probeServer,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF6EE7B7),
                        side: const BorderSide(color: Color(0xFF1E293B)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      icon: Icon(
                        _probing ? Icons.sync : Icons.sensors_rounded,
                        size: 16,
                      ),
                      label: Text(
                        _probing ? '확인 중' : '서버 확인',
                        style: DeckText.mono(14.5, color: const Color(0xFF6EE7B7)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _showCode = !_showCode;
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFCBD5E1),
                        side: const BorderSide(color: Color(0xFF1E293B)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      icon: const Icon(Icons.code_rounded, size: 16),
                      label: Text(
                        _showCode ? '코드 숨기기' : '코드 보기',
                        style: DeckText.mono(14.5, color: const Color(0xFFCBD5E1)),
                      ),
                    ),
                    if (widget.onBackTo3d != null) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: widget.onBackTo3d,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF93C5FD),
                          side: const BorderSide(color: Color(0xFF1E293B)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        icon: const Icon(Icons.dns_outlined, size: 16),
                        label: Text(
                          '3D 데이터 센터',
                          style: DeckText.mono(
                            14.5,
                            color: const Color(0xFF93C5FD),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Main 3-Column Workbench Body
              Expanded(
                child: Row(
                  children: [
                    // 1. Left Control & Code Sidebar (360px)
                    SizedBox(
                      width: 360,
                      child: Container(
                        color: const Color(0xFF111827),
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Text(
                              '로컬 LLM 서버 설정',
                              style: DeckText.mono(
                                14.5,
                                color: const Color(0xFF6EE7B7),
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _serverPresetChip(
                                  label: 'LM Studio (:1234)',
                                  selected:
                                      rt.provider ==
                                          LiveModelProvider.localOpenAi &&
                                      _urlCtrl.text.trim() ==
                                          kDefaultLmStudioBaseUrl,
                                  onTap: () {
                                    setState(() {
                                      _urlCtrl.text = kDefaultLmStudioBaseUrl;
                                      if (!_modelCtrl.text.contains('google/')) {
                                        _modelCtrl.text = kDefaultLocalGemmaModel;
                                      }
                                    });
                                    _applyConfig(LiveModelProvider.localOpenAi);
                                  },
                                ),
                                _serverPresetChip(
                                  label: 'Ollama (:11434)',
                                  selected:
                                      rt.provider ==
                                          LiveModelProvider.localOpenAi &&
                                      _urlCtrl.text.trim() ==
                                          kDefaultOllamaBaseUrl,
                                  onTap: () {
                                    setState(() {
                                      _urlCtrl.text = kDefaultOllamaBaseUrl;
                                      if (_modelCtrl.text.contains('google/')) {
                                        _modelCtrl.text = 'gemma4:e4b';
                                      }
                                    });
                                    _applyConfig(LiveModelProvider.localOpenAi);
                                  },
                                ),
                                _serverPresetChip(
                                  label: 'Gemini API',
                                  selected:
                                      rt.provider == LiveModelProvider.gemini,
                                  onTap: () {
                                    _applyConfig(LiveModelProvider.gemini);
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _darkTextField(
                              controller: _urlCtrl,
                              label: 'Base URL',
                              hint: kDefaultLmStudioBaseUrl,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: _darkTextField(
                                    controller: _modelCtrl,
                                    label: '모델 ID',
                                    hint: kDefaultLocalGemmaModel,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton(
                                  onPressed: () {
                                    _applyConfig(LiveModelProvider.localOpenAi);
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF0F766E),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 14,
                                    ),
                                  ),
                                  child: const Text('적용'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final m in modelChoices)
                                  ChoiceChip(
                                    selected: rt.localModel == m,
                                    selectedColor: const Color(0xFF065F46),
                                    backgroundColor: const Color(0xFF1F2937),
                                    side: BorderSide(
                                      color: rt.localModel == m
                                          ? const Color(0xFF34D399)
                                          : const Color(0xFF374151),
                                    ),
                                    label: Text(
                                      m,
                                      style: DeckText.mono(
                                        11,
                                        color: rt.localModel == m
                                            ? const Color(0xFFECFDF5)
                                            : const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    onSelected: (_) {
                                      setState(() {
                                        _modelCtrl.text = m;
                                      });
                                      _applyConfig(LiveModelProvider.localOpenAi);
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Text(
                              '웹 검색 시나리오 프리셋 (1클릭 실행)',
                              style: DeckText.mono(
                                12,
                                color: const Color(0xFF93C5FD),
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (final (label, prompt) in _presets) ...[
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: rt.isRunning
                                    ? null
                                    : () => _runPrompt(prompt),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: rt.activeUserPrompt == prompt
                                        ? const Color(0xFF1E3A5F)
                                        : const Color(0xFF1E293B),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: rt.activeUserPrompt == prompt
                                          ? const Color(0xFF38BDF8)
                                          : const Color(0xFF334155),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.travel_explore_rounded,
                                        size: 16,
                                        color: Color(0xFF38BDF8),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          label,
                                          style: DeckText.body(
                                            15.5,
                                            color: const Color(0xFFE2E8F0),
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            if (_showCode) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF090D16),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFF1E293B),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      spec.codeTitle,
                                      style: DeckText.mono(
                                        14.0,
                                        color: const Color(0xFF6EE7B7),
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    SelectableText(
                                      spec.runnableCode,
                                      style: DeckText.mono(
                                        14.0,
                                        color: const Color(0xFFE2E8F0),
                                        weight: FontWeight.w500,
                                        letterSpacing: 0.1,
                                        height: 1.48,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // 2. Center Bright Chat & Markdown Response Stage
                    Expanded(
                      child: Container(
                        color: const Color(0xFFF8FAFC),
                        child: Column(
                          children: [
                            Expanded(
                              child: ListView(
                                controller: _chatScrollCtrl,
                                padding: const EdgeInsets.fromLTRB(
                                  28,
                                  22,
                                  28,
                                  20,
                                ),
                                children: [
                                  if (turns.isEmpty)
                                    _EmptyStudioHero(
                                      isRunning: rt.isRunning,
                                      onRunDefault: () =>
                                          _runPrompt(spec.defaultPrompt),
                                    ),
                                  for (var i = 0; i < turns.length; i++) ...[
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: Container(
                                        constraints: const BoxConstraints(
                                          maxWidth: 680,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 18,
                                          vertical: 14,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0B63CE),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                        child: Text(
                                          turns[i].userPrompt,
                                          style: DeckText.body(
                                            19.5,
                                            color: Colors.white,
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    if (turns[i].webSearchData != null) ...[
                                      _WebSearchResultCard(
                                        data: turns[i].webSearchData!,
                                      ),
                                      const SizedBox(height: 16),
                                    ],
                                    if (turns[i].isStreaming &&
                                        turns[i].answer.isEmpty &&
                                        rt.isRunning) ...[
                                      Row(
                                        children: [
                                          const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.4,
                                              color: DeckPalette.emerald,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              _runningStatusText(rt.traces),
                                              style: DeckText.body(
                                                18.0,
                                                color: DeckPalette.inkDim,
                                                weight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          OutlinedButton.icon(
                                            onPressed: rt.cancelRun,
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: const Color(
                                                0xFFDC2626,
                                              ),
                                              side: const BorderSide(
                                                color: Color(0xFFFCA5A5),
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 8,
                                                  ),
                                            ),
                                            icon: const Icon(
                                              Icons.stop_circle_outlined,
                                              size: 18,
                                            ),
                                            label: Text(
                                              '정지',
                                              style: DeckText.display(
                                                14.5,
                                                color: const Color(0xFFDC2626),
                                                weight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                    ],
                                    if (turns[i].answer.isNotEmpty) ...[
                                      Container(
                                        padding: const EdgeInsets.all(22),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFE2E8F0),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 4,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                      0xFFECFDF5,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    'gemma_dash · Markdown 응답',
                                                    style: DeckText.mono(
                                                      15.0,
                                                      color: DeckPalette.emerald,
                                                      weight: FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                const Spacer(),
                                                Text(
                                                  (turns[i].isStreaming &&
                                                          rt.isRunning)
                                                      ? '스트리밍 중...'
                                                      : '완료',
                                                  style: DeckText.mono(
                                                    14.0,
                                                    color: DeckPalette.inkMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 14),
                                            AdkMarkdownView(
                                              markdown: turns[i].answer,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (i < turns.length - 1)
                                        const SizedBox(height: 18),
                                    ],
                                  ],
                                ],
                              ),
                            ),

                            // Bottom Full-Width Prompt Input Bar
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                24,
                                12,
                                24,
                                16,
                              ),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                border: Border(
                                  top: BorderSide(
                                    color: Color(0xFFE2E8F0),
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _promptCtrl,
                                      focusNode: widget.inputFocusNode,
                                      style: DeckText.body(
                                        18.0,
                                        color: DeckPalette.ink,
                                      ),
                                      decoration: InputDecoration(
                                        hintText:
                                            '후속 질문을 이어서 입력해 보세요 · 이전 대화 맥락이 ADK Session에 유지됩니다',
                                        hintStyle: DeckText.body(
                                          16.5,
                                          color: DeckPalette.inkMuted,
                                        ),
                                        filled: true,
                                        fillColor: const Color(0xFFF1F5F9),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 14,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          borderSide: BorderSide.none,
                                        ),
                                      ),
                                      onSubmitted: (_) => _runPrompt(),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  if (!rt.isRunning && turns.isNotEmpty) ...[
                                    OutlinedButton.icon(
                                      onPressed: rt.resetLocalChatSession,
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: DeckPalette.inkDim,
                                        side: const BorderSide(
                                          color: DeckPalette.line,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 16,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.add_comment_outlined,
                                        size: 18,
                                      ),
                                      label: Text(
                                        '새 대화',
                                        style: DeckText.display(
                                          15.5,
                                          color: DeckPalette.inkDim,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  if (!rt.isRunning &&
                                      rt.activeUserPrompt.isNotEmpty) ...[
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _runPrompt(rt.activeUserPrompt),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: DeckPalette.ink,
                                        side: const BorderSide(
                                          color: DeckPalette.line,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 16,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        '다시 보내기',
                                        style: DeckText.display(
                                          15.5,
                                          color: DeckPalette.ink,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  if (rt.isRunning)
                                    FilledButton.icon(
                                      onPressed: rt.cancelRun,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFFDC2626,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 16,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.stop_rounded,
                                        size: 20,
                                      ),
                                      label: Text(
                                        '정지',
                                        style: DeckText.display(
                                          17.0,
                                          color: Colors.white,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    )
                                  else
                                    FilledButton.icon(
                                      onPressed: () => _runPrompt(),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: DeckPalette.emerald,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 16,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.play_arrow_rounded,
                                        size: 20,
                                      ),
                                      label: Text(
                                        '실행',
                                        style: DeckText.display(
                                          17.0,
                                          color: Colors.white,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 3. Right Runner Event Stream Inspector (395px)
                    SizedBox(
                      width: 395,
                      child: Container(
                        color: const Color(0xFF0F172A),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                14,
                                16,
                                12,
                              ),
                              decoration: const BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(color: Color(0xFF1E293B)),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.bolt_rounded,
                                    size: 18,
                                    color: Color(0xFFFBBF24),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Runner Event Stream',
                                      style: DeckText.mono(
                                        15.5,
                                        color: const Color(0xFFF1F5F9),
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    rt.activeAgentId ??
                                        (rt.isRunning ? 'gemma_dash' : 'idle'),
                                    style: DeckText.mono(
                                      14.0,
                                      color: rt.isRunning
                                          ? const Color(0xFFFBBF24)
                                          : const Color(0xFF94A3B8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: ListView(
                                padding: const EdgeInsets.all(14),
                                children: [
                                  if (rt.traces.isEmpty)
                                    Text(
                                      '프롬프트나 프리셋을 실행하면 Thought · FunctionCall · FunctionResponse · FinalText 이벤트가 실시간 기록됩니다.',
                                      style: DeckText.body(
                                        16.0,
                                        color: const Color(0xFF94A3B8),
                                      ),
                                    ),
                                  for (final entry in rt.traces) ...[
                                    _StudioTraceTile(entry: entry),
                                    const SizedBox(height: 8),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _dot(Color color) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );

  Widget _serverPresetChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) => ChoiceChip(
    selected: selected,
    selectedColor: const Color(0xFF065F46),
    backgroundColor: const Color(0xFF1E293B),
    side: BorderSide(
      color: selected ? const Color(0xFF34D399) : const Color(0xFF334155),
    ),
    label: Text(
      label,
      style: DeckText.mono(
        14.0,
        color: selected ? const Color(0xFFECFDF5) : const Color(0xFFCBD5E1),
      ),
    ),
    onSelected: (_) => onTap(),
  );

  Widget _darkTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) => TextField(
    controller: controller,
    style: DeckText.mono(15.0, color: const Color(0xFFF8FAFC)),
    decoration: InputDecoration(
      isDense: true,
      labelText: label,
      hintText: hint,
      labelStyle: DeckText.body(14.0, color: const Color(0xFF94A3B8)),
      hintStyle: DeckText.mono(13.5, color: const Color(0xFF64748B)),
      filled: true,
      fillColor: const Color(0xFF1E293B),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF334155)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF334155)),
      ),
    ),
  );
}

class _EmptyStudioHero extends StatelessWidget {
  const _EmptyStudioHero({
    required this.isRunning,
    required this.onRunDefault,
  });

  final bool isRunning;
  final VoidCallback onRunDefault;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '온프레미스 LM Studio + Gemma 4 로컬 웹 검색 에이전트',
            style: DeckText.display(28, color: DeckPalette.ink),
          ),
          const SizedBox(height: 10),
          Text(
            '로컬 모델(google/gemma-4-e2b-it)이 최신 정보를 직접 알 수 없을 때 web_search FunctionTool을 호출해 pub.dev · 웹 결과를 받아 한국어 Markdown으로 요약합니다.',
            style: DeckText.body(18.5, color: DeckPalette.inkDim),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: isRunning ? null : onRunDefault,
            style: FilledButton.styleFrom(
              backgroundColor: DeckPalette.emerald,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(
              '로컬 Gemma 4 + 웹 검색 데모 실행',
              style: DeckText.display(
                17.5,
                color: Colors.white,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WebSearchResultCard extends StatelessWidget {
  const _WebSearchResultCard({required this.data});

  final Map<String, Object?> data;

  @override
  Widget build(BuildContext context) {
    final query = (data['query'] as String? ?? '').trim();
    final source = (data['source'] as String? ?? 'web_search').trim();
    final results = data['results'] as List<Object?>? ?? const <Object?>[];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.travel_explore_rounded,
                size: 18,
                color: DeckPalette.cyan,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'web_search Tool 응답 · "$query"',
                  overflow: TextOverflow.ellipsis,
                  style: DeckText.mono(
                    15.5,
                    color: DeckPalette.cyan,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  source,
                  style: DeckText.mono(13.5, color: DeckPalette.inkDim),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in results.take(3))
            if (item is Map)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (item['title'] ?? '').toString(),
                        style: DeckText.body(
                          17.0,
                          color: DeckPalette.ink,
                          weight: FontWeight.w700,
                        ),
                      ),
                      if ((item['snippet'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          (item['snippet'] ?? '').toString(),
                          style: DeckText.body(15.5, color: DeckPalette.inkDim),
                        ),
                      ],
                      if ((item['url'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          (item['url'] ?? '').toString(),
                          style: DeckText.mono(13.5, color: DeckPalette.cyan),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _StudioTraceTile extends StatelessWidget {
  const _StudioTraceTile({required this.entry});

  final AdkTraceEntry entry;

  @override
  Widget build(BuildContext context) {
    final color = switch (entry.kind) {
      'UserContent' => const Color(0xFF60A5FA),
      'Thought' => const Color(0xFFA78BFA),
      'FunctionCall' => const Color(0xFFFBBF24),
      'FunctionResponse' => const Color(0xFF34D399),
      'Fallback' => const Color(0xFFFB923C),
      'Error' => const Color(0xFFF87171),
      _ => const Color(0xFF38BDF8),
    };

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  entry.kind,
                  style: DeckText.mono(13.5, color: color, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entry.author,
                  overflow: TextOverflow.ellipsis,
                  style: DeckText.mono(14.0, color: const Color(0xFFCBD5E1)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            entry.summary,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            style: DeckText.mono(
              14.5,
              color: const Color(0xFFE2E8F0),
              weight: FontWeight.w400,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
