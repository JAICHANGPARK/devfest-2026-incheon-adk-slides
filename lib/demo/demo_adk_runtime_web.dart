import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'demo_adk_runtime_types.dart';
import 'demo_scenarios.dart';
import 'devfest_timetable_catalog.dart';
import 'offline_prompt_router.dart';
import 'weather_tool.dart';
import 'web_search_tool.dart';

/// Web-compatible ADK showcase runtime (no `dart:io` or `dart:ffi` dependencies)
/// so the interactive 3D slides compile and run smoothly on GitHub Pages while
/// pulsing the exact same 3D Dash agents and streaming structured event traces.
class DemoAdkRuntime extends ChangeNotifier {
  DemoAdkRuntime({
    String initialApiKey = const String.fromEnvironment('GEMINI_API_KEY'),
    String initialModel = const String.fromEnvironment(
      'GEMINI_MODEL',
      defaultValue: kDefaultGeminiModel,
    ),
    String initialMcpUrl = '',
    LiveModelProvider? initialProvider,
    String? initialLocalBaseUrl,
    String? initialLocalModel,
    String initialLocalApiKey = 'lm-studio',
    this._autoFallback = true,
    this._liveTimeout = kDefaultLiveTimeout,
    bool readProcessEnv = true,
    this.onAgentPulse,
  }) : _apiKey = initialApiKey.trim(),
       _model = initialModel.trim().isEmpty
           ? kDefaultGeminiModel
           : initialModel.trim(),
       _mcpUrl = initialMcpUrl.trim(),
       _provider =
           initialProvider ??
           (const String.fromEnvironment('LOCAL_LLM_URL').isNotEmpty
               ? LiveModelProvider.localOpenAi
               : LiveModelProvider.gemini),
       _localBaseUrl =
           (initialLocalBaseUrl ??
                   (const String.fromEnvironment('LOCAL_LLM_URL').isNotEmpty
                       ? const String.fromEnvironment('LOCAL_LLM_URL')
                       : kDefaultLmStudioBaseUrl))
               .trim(),
       _localModel =
           (initialLocalModel ??
                   (const String.fromEnvironment('LOCAL_LLM_MODEL').isNotEmpty
                       ? const String.fromEnvironment('LOCAL_LLM_MODEL')
                       : kDefaultLocalGemmaModel))
               .trim(),
       _localApiKey = initialLocalApiKey.trim().isEmpty
           ? 'lm-studio'
           : initialLocalApiKey.trim(),
       _allowLocalScenarioAutoConnect = readProcessEnv;

  final void Function(String agentId)? onAgentPulse;
  final bool _allowLocalScenarioAutoConnect;

  String _apiKey;
  String _model;
  String _mcpUrl;
  LiveModelProvider _provider;
  String _localBaseUrl;
  String _localModel;
  String _localApiKey;
  bool _autoFallback;
  Duration _liveTimeout;
  bool _lastRunUsedFallback = false;
  String? _lastFallbackReason;
  DemoScenarioId _activeScenario = DemoScenarioId.streamSingle;
  String? _activeAgentId;
  bool _running = false;
  int _runGeneration = 0;
  String _streamedAnswer = '';
  String? _finalAnswerAuthor;
  String _activeUserPrompt = '';
  int _inAppCounter = 0;
  final List<AdkTraceEntry> _traces = <AdkTraceEntry>[];
  final List<LocalChatTurn> _localChatTurns = <LocalChatTurn>[];

  String get apiKey => _apiKey;
  String get model => _model;
  String get mcpUrl => _mcpUrl;
  LiveModelProvider get provider => _provider;
  String get localBaseUrl => _localBaseUrl;
  String get localModel => _localModel;
  String get localApiKey => _localApiKey;
  bool get autoFallback => _autoFallback;
  Duration get liveTimeout => _liveTimeout;
  bool get lastRunUsedFallback => _lastRunUsedFallback;
  String? get lastFallbackReason => _lastFallbackReason;
  bool get isLiveLocal =>
      _provider == LiveModelProvider.localOpenAi && _localBaseUrl.isNotEmpty;
  bool get isLiveGemini =>
      _provider == LiveModelProvider.gemini && _apiKey.isNotEmpty;
  DemoScenarioId get activeScenario => _activeScenario;
  String? get activeAgentId => _activeAgentId;
  bool get isRunning => _running;
  String get streamedAnswer => _streamedAnswer;
  String? get finalAnswerAuthor => _finalAnswerAuthor;
  String get activeUserPrompt => _activeUserPrompt;
  int get inAppCounter => _inAppCounter;
  List<AdkTraceEntry> get traces => List<AdkTraceEntry>.unmodifiable(_traces);
  List<LocalChatTurn> get localChatTurns =>
      List<LocalChatTurn>.unmodifiable(_localChatTurns);
  String? get localLlmSessionId =>
      _localChatTurns.isEmpty ? null : 'web_local_session';

  /// Clears the Slide 30 Local Gemma 4 multi-turn thread.
  void resetLocalChatSession() {
    if (_running && _activeScenario == DemoScenarioId.localLlm) {
      cancelRun(notify: false);
    }
    _localChatTurns.clear();
    if (_activeScenario == DemoScenarioId.localLlm) {
      _traces.clear();
      _streamedAnswer = '';
      _activeUserPrompt = '';
      _finalAnswerAuthor = null;
      _lastRunUsedFallback = false;
      _lastFallbackReason = null;
    }
    notifyListeners();
  }

  /// Updates the live in-app Flutter counter value exposed via `get_counter_state`.
  void setInAppCounter(int count) {
    final safe = count < 0 ? 0 : count;
    if (_inAppCounter == safe) return;
    _inAppCounter = safe;
  }

  /// Updates Gemini API key, model ID, local LLM endpoint/model, MCP URL,
  /// and fallback settings.
  void configure({
    required String apiKey,
    required String mcpUrl,
    String? model,
    LiveModelProvider? provider,
    String? localBaseUrl,
    String? localModel,
    String? localApiKey,
    bool? autoFallback,
    int? timeoutSeconds,
  }) {
    _apiKey = apiKey.trim();
    _mcpUrl = mcpUrl.trim();
    if (model != null && model.trim().isNotEmpty) {
      _model = model.trim();
    }
    if (provider != null) {
      _provider = provider;
    }
    if (localBaseUrl != null) {
      _localBaseUrl = localBaseUrl.trim();
    }
    if (localModel != null && localModel.trim().isNotEmpty) {
      _localModel = localModel.trim();
    }
    if (localApiKey != null && localApiKey.trim().isNotEmpty) {
      _localApiKey = localApiKey.trim();
    }
    if (autoFallback != null) {
      _autoFallback = autoFallback;
    }
    if (timeoutSeconds != null && timeoutSeconds > 0) {
      _liveTimeout = Duration(seconds: timeoutSeconds);
    }
    notifyListeners();
  }

  /// Probes the configured OpenAI-compatible local server (`/models`).
  Future<({bool reachable, List<String> models, String? error})>
  probeLocalServer() async {
    final base = _localBaseUrl.endsWith('/')
        ? _localBaseUrl.substring(0, _localBaseUrl.length - 1)
        : _localBaseUrl;
    if (base.isEmpty) {
      return (reachable: false, models: const <String>[], error: 'URL이 비어 있습니다');
    }
    try {
      final res = await http
          .get(
            Uri.parse('$base/models'),
            headers: _localApiKey.isNotEmpty
                ? <String, String>{'Authorization': 'Bearer $_localApiKey'}
                : const <String, String>{},
          )
          .timeout(const Duration(milliseconds: 2500));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return (
          reachable: false,
          models: const <String>[],
          error: 'HTTP ${res.statusCode}',
        );
      }
      final decoded = jsonDecode(res.body);
      final models = <String>[];
      if (decoded is Map<String, Object?>) {
        final data = decoded['data'] as List<Object?>?;
        if (data != null) {
          for (final item in data) {
            if (item is Map<String, Object?>) {
              final id = (item['id'] as String? ?? '').trim();
              if (id.isNotEmpty) models.add(id);
            }
          }
        }
      }
      return (reachable: true, models: models, error: null);
    } catch (e) {
      return (
        reachable: false,
        models: const <String>[],
        error: summarizeRuntimeError(e, const Duration(seconds: 2)),
      );
    }
  }

  /// Cancels any currently running scenario immediately so the user can
  /// edit the prompt or resend without waiting for a stalled network request.
  void cancelRun({bool notify = true}) {
    if (!_running) return;
    _runGeneration += 1;
    _running = false;
    _activeAgentId = null;
    if (_localChatTurns.isNotEmpty && _localChatTurns.last.isStreaming) {
      _localChatTurns[_localChatTurns.length - 1] = _localChatTurns.last
          .copyWith(isStreaming: false);
    }
    if (notify) {
      _traces.add(
        AdkTraceEntry(
          author: 'runtime',
          kind: 'Canceled',
          summary: '사용자가 실행을 중지했습니다.',
          timestamp: DateTime.now(),
        ),
      );
      notifyListeners();
    }
  }

  /// Runs any free-form prompt on the currently selected scenario.
  Future<void> runPrompt(String prompt, {bool restartIfRunning = false}) =>
      runScenario(
        _activeScenario,
        customPrompt: prompt,
        restartIfRunning: restartIfRunning,
      );

  /// Executes [scenario], pulsing matching 3D Dash characters in the scene.
  Future<void> runScenario(
    DemoScenarioId scenario, {
    String? customPrompt,
    bool restartIfRunning = false,
  }) async {
    if (_running) {
      if (!restartIfRunning) return;
      cancelRun(notify: false);
    }
    final spec = DemoScenarios.of(scenario);
    final prompt = (customPrompt ?? spec.defaultPrompt).trim();
    if (prompt.isEmpty) return;

    final int runId = ++_runGeneration;
    _activeScenario = scenario;
    _activeAgentId = null;
    _running = true;
    _lastRunUsedFallback = false;
    _lastFallbackReason = null;
    _activeUserPrompt = prompt;
    _streamedAnswer = '';
    _finalAnswerAuthor = null;
    _traces
      ..clear()
      ..add(
        AdkTraceEntry(
          author: 'user',
          kind: 'UserContent',
          summary: prompt,
          timestamp: DateTime.now(),
        ),
      );
    if (scenario == DemoScenarioId.localLlm) {
      if (_localChatTurns.isNotEmpty &&
          _localChatTurns.last.isStreaming &&
          _localChatTurns.last.answer.isEmpty) {
        _localChatTurns[_localChatTurns.length - 1] = LocalChatTurn(
          userPrompt: prompt,
          isStreaming: true,
        );
      } else {
        _localChatTurns.add(LocalChatTurn(userPrompt: prompt, isStreaming: true));
      }
    }
    notifyListeners();

    final buffers = <String, StringBuffer>{};
    try {
      final bool tryLocalLive =
          isLiveLocal ||
          (scenario == DemoScenarioId.localLlm &&
              _allowLocalScenarioAutoConnect &&
              _localBaseUrl.isNotEmpty);

      bool liveHandled = false;
      if (tryLocalLive) {
        liveHandled = await _tryLocalOpenAiLiveResponse(
          scenario,
          prompt,
          buffers,
        );
      } else if (isLiveGemini) {
        liveHandled = await _tryGeminiLiveResponse(scenario, prompt, buffers);
      }

      if (!liveHandled &&
          _runGeneration == runId &&
          (_autoFallback || (!tryLocalLive && !isLiveGemini))) {
        await _runOfflineScenario(scenario, prompt, buffers);
      }
    } catch (error) {
      if (_runGeneration == runId) {
        _appendTrace('runtime', 'Error', error.toString());
      }
    } finally {
      if (_runGeneration == runId) {
        if (scenario == DemoScenarioId.localLlm && _localChatTurns.isNotEmpty) {
          _localChatTurns[_localChatTurns.length - 1] = _localChatTurns.last
              .copyWith(
                answer: _streamedAnswer,
                usedFallback: _lastRunUsedFallback,
                isStreaming: false,
              );
        }
        _activeAgentId = null;
        _running = false;
        notifyListeners();
      }
    }
  }

  Future<void> _runOfflineScenario(
    DemoScenarioId scenario,
    String prompt,
    Map<String, StringBuffer> buffers,
  ) async {
    switch (scenario) {
      case DemoScenarioId.streamSingle:
        await _runStreamSingle(prompt, buffers);
      case DemoScenarioId.localLlm:
        await _runLocalLlm(prompt, buffers);
      case DemoScenarioId.sequential:
        await _runSequential(buffers);
      case DemoScenarioId.parallel:
        await _runParallel(buffers);
      case DemoScenarioId.loop:
        await _runLoop(buffers);
      case DemoScenarioId.workflowDag:
        await _runWorkflowDag(prompt, buffers);
      case DemoScenarioId.toolsFoundry:
        await _runToolsFoundry(prompt, buffers);
      case DemoScenarioId.mcpA2a:
        await _runMcpA2a(buffers);
    }
  }

  Future<void> _runStreamSingle(
    String prompt,
    Map<String, StringBuffer> buffers,
  ) async {
    final plan = buildOfflineStreamSinglePlan(prompt);
    _pulse('stream_dash');
    _appendTrace('stream_dash', 'Thought', plan.thoughtText);
    await Future<void>.delayed(const Duration(milliseconds: 110));

    if (plan.toolToCall == null) {
      await _streamFinalText(
        'stream_dash',
        plan.directMarkdownResponse ?? '### `$prompt` 안내\n응답을 준비했습니다.',
        buffers,
      );
      return;
    }

    _appendTrace(
      'stream_dash',
      'FunctionCall',
      '${plan.toolToCall}(${jsonEncode(plan.toolArgs)})',
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));

    final Map<String, Object?> toolRes = switch (plan.toolToCall) {
      'get_counter_state' => <String, Object?>{
        'count': _inAppCounter,
        'source': 'flutter_widget_memory',
      },
      'get_incheon_weather' => await fetchIncheonWeather(
        city: '인천 송도',
        allowNetwork: _allowLocalScenarioAutoConnect,
      ),
      _ => searchDevfestTimetable(
        query: (plan.toolArgs['query'] ?? plan.toolArgs['session'] ?? prompt)
            .toString(),
      ),
    };

    _appendTrace(
      'stream_dash',
      'FunctionResponse',
      '${plan.toolToCall} -> ${jsonEncode(toolRes)}',
    );
    await _streamFinalText(
      'stream_dash',
      formatToolResultMarkdown(plan.toolToCall!, toolRes),
      buffers,
    );
  }

  Future<void> _runLocalLlm(
    String prompt,
    Map<String, StringBuffer> buffers,
  ) async {
    final plan = buildOfflineLocalLlmPlan(prompt, localModel: _localModel);
    _pulse('gemma_dash');
    _appendTrace('gemma_dash', 'Thought', plan.thoughtText);
    await Future<void>.delayed(const Duration(milliseconds: 100));

    if (plan.toolToCall == null) {
      await _streamFinalText(
        'gemma_dash',
        plan.directMarkdownResponse ?? '### `$prompt` 안내\n응답을 준비했습니다.',
        buffers,
      );
      return;
    }

    if (plan.toolToCall == 'get_devfest_session_info') {
      final queryText = (plan.toolArgs['query'] ?? prompt).toString();
      _appendTrace(
        'gemma_dash',
        'FunctionCall',
        'get_devfest_session_info(${jsonEncode(<String, Object?>{'query': queryText})})',
      );
      final res = searchDevfestTimetable(query: queryText);
      _appendTrace(
        'gemma_dash',
        'FunctionResponse',
        'get_devfest_session_info -> ${jsonEncode(res)}',
      );
      await _streamFinalText(
        'gemma_dash',
        formatToolResultMarkdown('get_devfest_session_info', res),
        buffers,
      );
      return;
    }

    _appendTrace(
      'gemma_dash',
      'FunctionCall',
      'web_search(${jsonEncode(<String, Object?>{'query': prompt})})',
    );
    final res = await executeWebSearch(
      prompt,
      allowNetwork: _allowLocalScenarioAutoConnect,
      timeout: _liveTimeout,
      tavilyApiKey: const String.fromEnvironment('TAVILY_API_KEY'),
    );
    _appendTrace(
      'gemma_dash',
      'FunctionResponse',
      'web_search → ${jsonEncode(res)}',
    );
    if (_localChatTurns.isNotEmpty) {
      _localChatTurns[_localChatTurns.length - 1] = _localChatTurns.last
          .copyWith(webSearchData: Map<String, Object?>.from(res));
    }
    await _streamFinalText(
      'gemma_dash',
      formatWebSearchMarkdown(res),
      buffers,
    );
  }

  Future<void> _runSequential(Map<String, StringBuffer> buffers) async {
    final steps = <(String, String, String)>[
      (
        'scout_dash',
        '1단계 조사 중: adk_dart 핵심 키워드 수집',
        '### 1단계 조사 결과 (`scout_dash`)\n- 핵심 키워드: `Stream<Event>`, `Workflow 2.0 DAG`, `MCP`, `A2A`',
      ),
      (
        'writer_dash',
        '2단계 작성 중: 수집된 키워드로 요약문 구성',
        '### 2단계 초안 (`writer_dash`)\nPython 백엔드 없이 Flutter 앱 안에서 `adk_dart`가 직접 실행됩니다.',
      ),
      (
        'reviewer_dash',
        '3단계 검수 중: 기술 용어 및 톤 확인',
        '''### DevFest 2026 인천 · `adk_dart` 핵심 요약
1. **단일 Dart 런타임**: 별도 에이전트 서버 없이 Flutter 앱 내 직접 실행
2. **멀티 에이전트**: `SequentialAgent` · `ParallelAgent` · `Workflow DAG` 협업
3. **표준 연동**: `adk_mcp` · `A2A`로 외부 도구 및 타 언어 에이전트 연결''',
      ),
    ];
    for (final (agent, thought, output) in steps) {
      _pulse(agent);
      _appendTrace(agent, 'Thought', thought);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await _streamFinalText(agent, output, buffers);
    }
  }

  Future<void> _runParallel(Map<String, StringBuffer> buffers) async {
    Future<void> branch(
      String agent,
      String thought,
      String output,
      int delayMs,
    ) async {
      _pulse(agent);
      _appendTrace(agent, 'Thought', thought);
      await Future<void>.delayed(Duration(milliseconds: delayMs));
      await _streamFinalText(agent, output, buffers);
    }

    await Future.wait(<Future<void>>[
      branch(
        'web_dash',
        '웹/커뮤니티 동향 병렬 탐색 중...',
        '#### `web_dash` · 웹 생태계\n- Flutter Web/WASM 및 MCP 생태계 동향 수집 완료',
        120,
      ),
      branch(
        'repo_dash',
        'adk_dart 패키지 구조 병렬 분석 중...',
        '#### `repo_dash` · 패키지 구성\n- `adk` · `adk_dart` · `flutter_adk` · `adk_mcp` · `adk_litertlm` 5종 확인',
        160,
      ),
      branch(
        'docs_dash',
        '플랫폼 지원 매트릭스 병렬 정리 중...',
        '#### `docs_dash` · 플랫폼 호환성\n- **Streamable HTTP**: 전 플랫폼 지원 · **Stdio**: VM/Desktop 전용',
        190,
      ),
    ]);
  }

  Future<void> _runLoop(Map<String, StringBuffer> buffers) async {
    for (var i = 1; i <= 2; i++) {
      _pulse('drafter_dash');
      _appendTrace('drafter_dash', 'Thought', '$i회차: 오프닝 멘트 생성·다듬기 중...');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await _streamFinalText(
        'drafter_dash',
        '#### 오프닝 초안 ($i회차)\n> "매번 Python 백엔드부터 띄우셨나요? 오늘은 Flutter 앱 안에서 ADK를 직접 실행합니다."',
        buffers,
      );

      _pulse('critic_dash');
      _appendTrace('critic_dash', 'Thought', '$i회차: 청중 관점에서 전달력·간결성 평가 중...');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await _streamFinalText(
        'critic_dash',
        i == 1
            ? '#### 1차 피드백 (`critic_dash`)\n- 핵심 장점을 한 문장으로 더 압축해 주세요.'
            : '''### 오프닝 멘트 검수 완료 (`critic_dash`)
> **"매번 Python 백엔드부터 띄우셨나요? 이제 Flutter 앱 안에서 ADK를 직접 실행하세요."**

- 전달력과 간결성 기준을 충족해 최종 확정되었습니다.''',
        buffers,
      );
    }
  }

  Future<void> _runWorkflowDag(
    String input,
    Map<String, StringBuffer> buffers,
  ) async {
    final secFuture = () async {
      _pulse('security_dash');
      _appendTrace('security_dash', 'Thought', '의존성 보안·API 키 노출 점검 시작 ($input)');
      await Future<void>.delayed(const Duration(milliseconds: 180));
      _pulse('security_dash');
      _appendTrace('security_dash', 'FinalText', '보안 점검 통과 (위험 0건)');
      return '보안 통과(0건)';
    }();

    final perfFuture = () async {
      _pulse('perf_dash');
      _appendTrace('perf_dash', 'Thought', 'WASM·60fps 프레임 타임 측정 중...');
      await Future<void>.delayed(const Duration(milliseconds: 220));
      _pulse('perf_dash');
      _appendTrace('perf_dash', 'FinalText', '평균 4.2ms · 메모리 안정');
      return '성능 통과(4.2ms)';
    }();

    final results = await Future.wait<String>(<Future<String>>[secFuture, perfFuture]);
    final merged = <String, Object?>{
      'security_dash': results[0],
      'perf_dash': results[1],
    };

    _pulse('join_dash');
    _appendTrace('join_dash', 'FunctionResponse', '병렬 결과 취합 -> ${jsonEncode(merged)}');
    await Future<void>.delayed(const Duration(milliseconds: 160));

    _pulse('approval_dash');
    final summary =
        '### ADK 2.0 Workflow DAG 실행 완료\n'
        '- **security_dash**: ${merged['security_dash']}\n'
        '- **perf_dash**: ${merged['perf_dash']}\n'
        '- **approval_dash**: HITL 게이트 승인 완료, 프로덕션 배포 준비 완료';
    buffers.putIfAbsent('approval_dash', StringBuffer.new)
      ..clear()
      ..write(summary);
    _finalAnswerAuthor = 'approval_dash';
    _streamedAnswer = summary;
    _appendTrace('approval_dash', 'FinalText', 'HITL 승인 및 배포 게이트 통과');
  }

  Future<void> _runToolsFoundry(
    String prompt,
    Map<String, StringBuffer> buffers,
  ) async {
    final useWeather = prompt.contains('날씨');
    final toolName = useWeather ? 'get_incheon_weather' : 'query_openapi_catalog';

    _pulse('tool_dash');
    _appendTrace('tool_dash', 'Thought', 'tool_dash: FunctionTool과 OpenAPI 스키마를 확인합니다.');
    await Future<void>.delayed(const Duration(milliseconds: 110));

    _appendTrace(
      'tool_dash',
      'FunctionCall',
      '$toolName(${jsonEncode(<String, Object?>{'city': '인천 송도'})})',
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));

    final Map<String, Object?> res = useWeather
        ? await fetchIncheonWeather(
            city: '인천 송도',
            allowNetwork: _allowLocalScenarioAutoConnect,
          )
        : const <String, Object?>{
            'endpoints': 'GET /agents, POST /runs',
            'refStatus': '외부 \$ref 순환 참조 검증 완료',
          };
    _appendTrace('tool_dash', 'FunctionResponse', '$toolName -> ${jsonEncode(res)}');
    await _streamFinalText(
      'tool_dash',
      formatToolResultMarkdown(toolName, res),
      buffers,
    );
  }

  Future<void> _runMcpA2a(Map<String, StringBuffer> buffers) async {
    _pulse('coordinator_dash');
    _appendTrace('coordinator_dash', 'Thought', 'coordinator_dash: 원격 MCP 서버에서 도구 목록을 가져옵니다.');
    await Future<void>.delayed(const Duration(milliseconds: 110));

    _pulse('mcp_dash');
    _appendTrace(
      'coordinator_dash',
      'FunctionCall',
      'call_remote_mcp(${jsonEncode(<String, Object?>{'server': 'devfest_mcp'})})',
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));

    _pulse('mcp_dash');
    const mcpRes = <String, Object?>{
      'transport': 'StreamableHTTP (2025-11-25)',
      'tools': 'search_docs, list_sessions',
    };
    _appendTrace(
      'coordinator_dash',
      'FunctionResponse',
      'call_remote_mcp -> ${jsonEncode(mcpRes)}',
    );
    await _streamFinalText(
      'coordinator_dash',
      formatToolResultMarkdown('call_remote_mcp', mcpRes),
      buffers,
    );

    _pulse('python_dash');
    _appendTrace('python_dash', 'Thought', 'A2A AgentCard 수신 -> 데이터 분석 태스크 처리 중');
    await Future<void>.delayed(const Duration(milliseconds: 110));
    await _streamFinalText(
      'python_dash',
      '#### `python_dash` (Python A2A)\n- 세션 3 관심도 상위 키워드 데이터 분석 완료',
      buffers,
    );

    _pulse('go_dash');
    _appendTrace('go_dash', 'Thought', 'A2A JSON-RPC 태스크 수신 -> 서버 상태 검증 중');
    await Future<void>.delayed(const Duration(milliseconds: 110));
    await _streamFinalText(
      'go_dash',
      '#### `go_dash` (Go A2A)\n- 백엔드 헬스체크 **OK** · 분산 트레이스 병합 완료',
      buffers,
    );
  }

  String _buildLiveWebPrompt(DemoScenarioId scenario, String prompt) {
    final spec = DemoScenarios.of(scenario);
    return '역할: GDG DevFest 2026 인천 발표의 ${spec.title} 에이전트.\n'
        '현재 인앱 Flutter 카운터 상태: $_inAppCounter회.\n'
        '한국어 개발자 톤으로 간결한 Markdown으로 답변해줘.\n\n'
        '사용자 질문: $prompt';
  }

  Future<bool> _tryGeminiLiveResponse(
    DemoScenarioId scenario,
    String prompt,
    Map<String, StringBuffer> buffers,
  ) async {
    try {
      final spec = DemoScenarios.of(scenario);
      final leadAgent =
          spec.dashIds.isNotEmpty ? spec.dashIds.first : 'stream_dash';
      _pulse(leadAgent);
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$_apiKey',
      );
      final res = await http
          .post(
            uri,
            headers: const <String, String>{'Content-Type': 'application/json'},
            body: jsonEncode(<String, Object?>{
              'contents': <Object?>[
                <String, Object?>{
                  'role': 'user',
                  'parts': <Object?>[
                    <String, Object?>{
                      'text': _buildLiveWebPrompt(scenario, prompt),
                    },
                  ],
                },
              ],
            }),
          )
          .timeout(_liveTimeout);

      if (res.statusCode < 200 || res.statusCode >= 300) {
        final reason = 'Gemini HTTP ${res.statusCode}';
        if (_autoFallback) {
          _lastRunUsedFallback = true;
          _lastFallbackReason = reason;
          _appendTrace(
            'runtime',
            'Fallback',
            '실시간 Gemini 지연/오류($reason) → 오프라인 시연 결과로 자동 전환',
          );
        } else {
          _appendTrace('gemini', 'Error', '$reason: ${res.body}');
        }
        return false;
      }

      final decoded = jsonDecode(res.body) as Map<String, Object?>;
      final candidates = decoded['candidates'] as List<Object?>?;
      final first = (candidates != null && candidates.isNotEmpty)
          ? candidates.first as Map<String, Object?>
          : null;
      final content = first?['content'] as Map<String, Object?>?;
      final parts = content?['parts'] as List<Object?>?;
      final text = (parts != null && parts.isNotEmpty)
          ? (parts.first as Map<String, Object?>)['text'] as String?
          : null;

      if (text != null && text.trim().isNotEmpty) {
        await _streamFinalText(leadAgent, text.trim(), buffers);
        return true;
      }
      return false;
    } catch (error) {
      final reason = summarizeRuntimeError(error, _liveTimeout);
      if (_autoFallback) {
        _lastRunUsedFallback = true;
        _lastFallbackReason = reason;
        _appendTrace(
          'runtime',
          'Fallback',
          '실시간 Gemini 지연/오류($reason) → 오프라인 시연 결과로 자동 전환',
        );
      } else {
        _appendTrace('gemini', 'Error', reason);
      }
      return false;
    }
  }

  Future<bool> _tryLocalOpenAiLiveResponse(
    DemoScenarioId scenario,
    String prompt,
    Map<String, StringBuffer> buffers,
  ) async {
    try {
      final spec = DemoScenarios.of(scenario);
      final leadAgent =
          spec.dashIds.isNotEmpty ? spec.dashIds.first : 'gemma_dash';
      _pulse(leadAgent);
      final base = _localBaseUrl.endsWith('/')
          ? _localBaseUrl.substring(0, _localBaseUrl.length - 1)
          : _localBaseUrl;
      final localTimeout = _liveTimeout < const Duration(seconds: 30)
          ? const Duration(seconds: 30)
          : _liveTimeout;
      final uri = Uri.parse('$base/chat/completions');
      final messages = <Object?>[
        <String, String>{
          'role': 'system',
          'content':
              '한국어 개발자 톤으로 간결한 마크다운으로 답변하세요. 이전 대화 맥락을 기억하고 이어서 답변하세요. 현재 인앱 카운터는 $_inAppCounter회입니다.',
        },
        if (scenario == DemoScenarioId.localLlm)
          for (var i = 0; i < _localChatTurns.length - 1; i++) ...[
            <String, String>{
              'role': 'user',
              'content': _localChatTurns[i].userPrompt,
            },
            if (_localChatTurns[i].answer.trim().isNotEmpty)
              <String, String>{
                'role': 'assistant',
                'content': _localChatTurns[i].answer,
              },
          ],
        <String, String>{'role': 'user', 'content': prompt},
      ];
      final res = await http
          .post(
            uri,
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $_localApiKey',
            },
            body: jsonEncode(<String, Object?>{
              'model': _localModel,
              'messages': messages,
            }),
          )
          .timeout(localTimeout);

      if (res.statusCode < 200 || res.statusCode >= 300) {
        final reason = 'Local LLM HTTP ${res.statusCode}';
        if (_autoFallback) {
          _lastRunUsedFallback = true;
          _lastFallbackReason = reason;
          _appendTrace(
            'runtime',
            'Fallback',
            '로컬 LLM 지연/오류($reason) → 오프라인 시연 결과로 자동 전환',
          );
        } else {
          _appendTrace('local_llm', 'Error', '$reason: ${res.body}');
        }
        return false;
      }

      final decoded = jsonDecode(res.body) as Map<String, Object?>;
      final choices = decoded['choices'] as List<Object?>?;
      final first = (choices != null && choices.isNotEmpty)
          ? choices.first as Map<String, Object?>
          : null;
      final message = first?['message'] as Map<String, Object?>?;
      final text = message?['content'] as String?;

      if (text != null && text.trim().isNotEmpty) {
        await _streamFinalText(leadAgent, text.trim(), buffers);
        return true;
      }
      return false;
    } catch (error) {
      final reason = summarizeRuntimeError(error, _liveTimeout);
      if (_autoFallback) {
        _lastRunUsedFallback = true;
        _lastFallbackReason = reason;
        _appendTrace(
          'runtime',
          'Fallback',
          '로컬 LLM 지연/오류($reason) → 오프라인 시연 결과로 자동 전환',
        );
      } else {
        _appendTrace('local_llm', 'Error', reason);
      }
      return false;
    }
  }

  Future<void> _streamFinalText(
    String author,
    String text,
    Map<String, StringBuffer> buffers,
  ) async {
    _pulse(author);
    final buf = buffers.putIfAbsent(author, StringBuffer.new);
    buf.clear();
    const chunkSize = 18;
    for (var i = 0; i < text.length; i += chunkSize) {
      final end = (i + chunkSize < text.length) ? i + chunkSize : text.length;
      buf.write(text.substring(i, end));
      _finalAnswerAuthor = author;
      _streamedAnswer = formatFinalAnswerMarkdown(_activeScenario, buffers);
      if (_activeScenario == DemoScenarioId.localLlm &&
          _localChatTurns.isNotEmpty) {
        _localChatTurns[_localChatTurns.length - 1] = _localChatTurns.last
            .copyWith(
              answer: _streamedAnswer,
              usedFallback: _lastRunUsedFallback,
            );
      }
      notifyListeners();
      if (end < text.length) {
        await Future<void>.delayed(const Duration(milliseconds: 22));
      }
    }
    _appendTrace(author, 'FinalText', text);
  }

  void _pulse(String agentId) {
    _activeAgentId = agentId;
    onAgentPulse?.call(agentId);
  }

  void _appendTrace(String author, String kind, String summary) {
    _traces.add(
      AdkTraceEntry(
        author: author,
        kind: kind,
        summary: summary,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }
}
