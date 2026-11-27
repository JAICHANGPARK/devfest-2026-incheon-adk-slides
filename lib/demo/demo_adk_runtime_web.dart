import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'demo_adk_runtime_types.dart';
import 'demo_scenarios.dart';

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
    this._autoFallback = true,
    this._liveTimeout = kDefaultLiveTimeout,
    bool readProcessEnv = true, // Unused on web.
    this.onAgentPulse,
  }) : _apiKey = initialApiKey.trim(),
       _model = initialModel.trim().isEmpty
           ? kDefaultGeminiModel
           : initialModel.trim(),
       _mcpUrl = initialMcpUrl.trim();

  final void Function(String agentId)? onAgentPulse;

  String _apiKey;
  String _model;
  String _mcpUrl;
  bool _autoFallback;
  Duration _liveTimeout;
  bool _lastRunUsedFallback = false;
  String? _lastFallbackReason;
  DemoScenarioId _activeScenario = DemoScenarioId.streamSingle;
  String? _activeAgentId;
  bool _running = false;
  String _streamedAnswer = '';
  String _activeUserPrompt = '';
  final List<AdkTraceEntry> _traces = <AdkTraceEntry>[];

  String get apiKey => _apiKey;
  String get model => _model;
  String get mcpUrl => _mcpUrl;
  bool get autoFallback => _autoFallback;
  Duration get liveTimeout => _liveTimeout;
  bool get lastRunUsedFallback => _lastRunUsedFallback;
  String? get lastFallbackReason => _lastFallbackReason;
  bool get isLiveGemini => _apiKey.isNotEmpty;
  DemoScenarioId get activeScenario => _activeScenario;
  String? get activeAgentId => _activeAgentId;
  bool get isRunning => _running;
  String get streamedAnswer => _streamedAnswer;
  String get activeUserPrompt => _activeUserPrompt;
  List<AdkTraceEntry> get traces => List<AdkTraceEntry>.unmodifiable(_traces);

  /// Updates Gemini API key, model ID, MCP endpoint, and fallback settings.
  void configure({
    required String apiKey,
    required String mcpUrl,
    String? model,
    bool? autoFallback,
    int? timeoutSeconds,
  }) {
    _apiKey = apiKey.trim();
    _mcpUrl = mcpUrl.trim();
    if (model != null && model.trim().isNotEmpty) {
      _model = model.trim();
    }
    if (autoFallback != null) {
      _autoFallback = autoFallback;
    }
    if (timeoutSeconds != null && timeoutSeconds > 0) {
      _liveTimeout = Duration(seconds: timeoutSeconds);
    }
    notifyListeners();
  }

  /// Runs any free-form prompt on the currently selected scenario.
  Future<void> runPrompt(String prompt) =>
      runScenario(_activeScenario, customPrompt: prompt);

  /// Executes [scenario], pulsing matching 3D Dash characters in the scene.
  Future<void> runScenario(
    DemoScenarioId scenario, {
    String? customPrompt,
  }) async {
    if (_running) return;
    final spec = DemoScenarios.of(scenario);
    final prompt = (customPrompt ?? spec.defaultPrompt).trim();
    if (prompt.isEmpty) return;

    _activeScenario = scenario;
    _activeAgentId = null;
    _running = true;
    _lastRunUsedFallback = false;
    _lastFallbackReason = null;
    _activeUserPrompt = prompt;
    _streamedAnswer = '';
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
    notifyListeners();

    final buffers = <String, StringBuffer>{};
    try {
      switch (scenario) {
        case DemoScenarioId.streamSingle:
          await _runStreamSingle(prompt, buffers);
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

      if (isLiveGemini) {
        await _appendGeminiLiveResponse(prompt, buffers);
      }
    } catch (error) {
      _appendTrace('runtime', 'Error', error.toString());
    } finally {
      _activeAgentId = null;
      _running = false;
      notifyListeners();
    }
  }

  Future<void> _runStreamSingle(
    String prompt,
    Map<String, StringBuffer> buffers,
  ) async {
    _pulse('stream_dash');
    _appendTrace('stream_dash', 'Thought', 'stream_dash: 세션 3 정보를 FunctionTool로 조회합니다.');
    await Future<void>.delayed(const Duration(milliseconds: 110));

    _appendTrace(
      'stream_dash',
      'FunctionCall',
      'get_devfest_session_info(${jsonEncode(<String, Object?>{'session': '세션 3'})})',
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));

    const toolRes = <String, Object?>{
      'event': 'GDG DevFest 2026 Incheon (세션 3)',
      'slot': '15:10–15:50 · 104–106호 · AI Agent · Data',
      'speaker': '박제창 (GDE Dart-Flutter / GDG Golang Korea)',
    };
    _appendTrace(
      'stream_dash',
      'FunctionResponse',
      'get_devfest_session_info → ${jsonEncode(toolRes)}',
    );
    await _streamFinalText(
      'stream_dash',
      '[get_devfest_session_info] ${toolRes['event']} · ${toolRes['slot']} · ${toolRes['speaker']}',
      buffers,
    );
  }

  Future<void> _runSequential(Map<String, StringBuffer> buffers) async {
    final steps = <(String, String, String)>[
      (
        'scout_dash',
        '1단계 조사 중: adk_dart 핵심 키워드 수집',
        '1단계(scout_dash): 핵심 키워드(Stream<Event>, DAG, MCP, A2A) 수집 완료.',
      ),
      (
        'writer_dash',
        '2단계 작성 중: 수집된 키워드로 요약문 구성',
        '2단계(writer_dash): Python 백엔드 없이 Flutter에서 바로 도는 ADK 런타임 초안 작성 완료.',
      ),
      (
        'reviewer_dash',
        '3단계 검수 중: 기술 용어 및 톤 확인',
        '3단계(reviewer_dash): 검수 완료! DevFest 2026 인천 발표 요약문 발행 준비 끝.',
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
        '[web_dash] Flutter Web/WASM 및 MCP 생태계 동향 수집 완료.',
        120,
      ),
      branch(
        'repo_dash',
        'adk_dart 패키지 구조 병렬 분석 중...',
        '[repo_dash] adk · adk_dart · flutter_adk · adk_mcp · adk_litertlm 5종 확인.',
        160,
      ),
      branch(
        'docs_dash',
        '플랫폼 지원 매트릭스 병렬 정리 중...',
        '[docs_dash] Streamable HTTP는 전 플랫폼, Stdio는 VM/Desktop 전용 확인.',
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
        '[drafter_dash #$i] "매번 Python 백엔드부터 띄우셨나요? 오늘은 Flutter 앱 안에서 ADK를 직접 실행합니다."',
        buffers,
      );

      _pulse('critic_dash');
      _appendTrace('critic_dash', 'Thought', '$i회차: 청중 관점에서 전달력·간결성 평가 중...');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await _streamFinalText(
        'critic_dash',
        i == 1
            ? '[critic_dash #1] 좋은 시작입니다. 핵심 장점을 한 번 더 압축해 주세요.'
            : '[critic_dash #2] 피드백 반영 완료 — 핵심 메시지가 1문장으로 명확해졌습니다.',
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
    _appendTrace('join_dash', 'FunctionResponse', '병렬 결과 취합 → ${jsonEncode(merged)}');
    await Future<void>.delayed(const Duration(milliseconds: 160));

    _pulse('approval_dash');
    final summary =
        '[ADK 2.0 Workflow DAG 완료]\n'
        '• security_dash: ${merged['security_dash']}\n'
        '• perf_dash: ${merged['perf_dash']}\n'
        '• approval_dash: HITL 게이트 승인 완료 — 배포 준비 끝!';
    buffers.putIfAbsent('approval_dash', StringBuffer.new)
      ..clear()
      ..write(summary);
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

    if (useWeather) {
      const res = <String, Object?>{'location': '인천 송도', 'tempC': 14, 'sky': '맑음'};
      _appendTrace('tool_dash', 'FunctionResponse', '$toolName → ${jsonEncode(res)}');
      await _streamFinalText(
        'tool_dash',
        '[$toolName] 인천 송도 현재 기온 14°C (맑음) — DevFest 발표하기 좋은 날씨입니다!',
        buffers,
      );
    } else {
      const res = <String, Object?>{
        'endpoints': 'GET /agents, POST /runs',
        'refStatus': '외부 \$ref 순환 참조 검증 완료',
      };
      _appendTrace('tool_dash', 'FunctionResponse', '$toolName → ${jsonEncode(res)}');
      await _streamFinalText(
        'tool_dash',
        '[$toolName] OpenAPI 스펙 파싱 완료: ${res['endpoints']} (${res['refStatus']})',
        buffers,
      );
    }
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
      'call_remote_mcp → ${jsonEncode(mcpRes)}',
    );
    await _streamFinalText(
      'coordinator_dash',
      '[call_remote_mcp] 원격 MCP(${mcpRes['transport']}) 응답 수신: ${mcpRes['tools']}',
      buffers,
    );

    _pulse('python_dash');
    _appendTrace('python_dash', 'Thought', 'A2A AgentCard 수신 → 데이터 분석 태스크 처리 중');
    await Future<void>.delayed(const Duration(milliseconds: 110));
    await _streamFinalText(
      'python_dash',
      '[python_dash · A2A] 데이터 분석 완료: 세션 3 관심도 상위 키워드 집계.',
      buffers,
    );

    _pulse('go_dash');
    _appendTrace('go_dash', 'Thought', 'A2A JSON-RPC 태스크 수신 → 서버 상태 검증 중');
    await Future<void>.delayed(const Duration(milliseconds: 110));
    await _streamFinalText(
      'go_dash',
      '[go_dash · A2A] 백엔드 헬스체크 OK · 분산 트레이스 병합 완료.',
      buffers,
    );
  }

  Future<void> _appendGeminiLiveResponse(
    String prompt,
    Map<String, StringBuffer> buffers,
  ) async {
    try {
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
                    <String, Object?>{'text': '한국어 개발자 톤으로 간결하게 답변해줘: $prompt'},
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
            '실시간 Gemini 지연/오류($reason) → 오프라인 시연 결과로 자동 유지',
          );
        } else {
          _appendTrace('gemini', 'Error', '$reason: ${res.body}');
        }
        return;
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
        _pulse('coordinator_dash');
        await _streamFinalText('gemini_live', text.trim(), buffers);
      }
    } catch (error) {
      final reason = summarizeRuntimeError(error, _liveTimeout);
      if (_autoFallback) {
        _lastRunUsedFallback = true;
        _lastFallbackReason = reason;
        _appendTrace(
          'runtime',
          'Fallback',
          '실시간 Gemini 지연/오류($reason) → 오프라인 시연 결과로 자동 유지',
        );
      } else {
        _appendTrace('gemini', 'Error', reason);
      }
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
      _streamedAnswer = buffers.entries
          .map((e) => '[${e.key}] ${e.value}')
          .join('\n\n');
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
