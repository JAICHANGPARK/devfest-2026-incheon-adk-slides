import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_adk/flutter_adk.dart';

import 'demo_adk_runtime_types.dart';
import 'demo_scenarios.dart';

/// Offline-safe streaming [BaseLlm] tailored to each Dash agent role so every
/// `adk_dart` runner pattern (`Agent`, `SequentialAgent`, `ParallelAgent`,
/// `LoopAgent`, `FunctionTool`) executes genuinely inside the slides.
class RoleShowcaseLlm extends BaseLlm {
  RoleShowcaseLlm({
    required this.roleId,
    this.toolToCall,
    this.toolArgs = const <String, Object?>{},
    this.thoughtText,
    this.responseText,
    this.chunkDelay = const Duration(milliseconds: 28),
  }) : super(model: 'adk-dash-$roleId');

  final String roleId;
  final String? toolToCall;
  final Map<String, Object?> toolArgs;
  final String? thoughtText;
  final String? responseText;
  final Duration chunkDelay;

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    final FunctionResponse? latestToolResult = _findLatestToolResponse(request);
    if (latestToolResult == null && toolToCall != null) {
      yield LlmResponse(
        content: Content(
          role: 'model',
          parts: [
            Part.text(
              thoughtText ?? '[$roleId] 요청을 분석하고 $toolToCall 툴을 호출합니다.',
              thought: true,
            ),
          ],
        ),
        partial: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 110));

      yield LlmResponse(
        content: Content(
          role: 'model',
          parts: [
            Part.fromFunctionCall(
              name: toolToCall!,
              args: toolArgs,
              id: 'call_${roleId}_${DateTime.now().millisecondsSinceEpoch}',
            ),
          ],
        ),
        partial: false,
      );
      return;
    }

    if (thoughtText != null && latestToolResult == null) {
      yield LlmResponse(
        content: Content(
          role: 'model',
          parts: [Part.text(thoughtText!, thought: true)],
        ),
        partial: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 90));
    }

    final text = latestToolResult != null
        ? _formatToolSummary(latestToolResult)
        : (responseText ?? '[$roleId] 작업을 완료했습니다.');

    final chunks = _splitChunks(text, 14);
    for (var i = 0; i < chunks.length; i++) {
      final isLast = i == chunks.length - 1;
      yield LlmResponse(
        content: Content.modelText(chunks[i]),
        partial: !isLast,
        turnComplete: isLast,
      );
      if (!isLast) {
        await Future<void>.delayed(chunkDelay);
      }
    }
  }

  static FunctionResponse? _findLatestToolResponse(LlmRequest request) {
    if (request.contents.isEmpty) return null;
    for (final p in request.contents.last.parts) {
      if (p.functionResponse != null) return p.functionResponse;
    }
    return null;
  }

  static String _formatToolSummary(FunctionResponse res) {
    final data = res.response;
    return switch (res.name) {
      'get_incheon_weather' =>
        '[${res.name}] ${data['location']} 현재 기온 ${data['tempC']}°C (${data['sky']}) — DevFest 발표하기 좋은 날씨입니다!',
      'query_openapi_catalog' =>
        '[${res.name}] OpenAPI 스펙 파싱 완료: ${data['endpoints']} (${data['refStatus']})',
      'call_remote_mcp' =>
        '[${res.name}] 원격 MCP(${data['transport']}) 응답 수신: ${data['tools']}',
      'recommend_architecture' =>
        '[${res.name}] 시작: ${data['recommended_start']} · 확장: ${data['extension_boundary']}',
      _ =>
        '[${res.name}] ${data['event']} · ${data['slot']} · ${data['speaker']}',
    };
  }

  static List<String> _splitChunks(String text, int size) {
    final out = <String>[];
    for (var i = 0; i < text.length; i += size) {
      final end = (i + size < text.length) ? i + size : text.length;
      out.add(text.substring(i, end));
    }
    return out.isEmpty ? <String>[text] : out;
  }
}

/// Resilient [BaseLlm] wrapper that streams from [primary] up to [timeout]
/// and transparently falls back to [fallback] on slow network or API errors.
class FallbackLlm extends BaseLlm {
  FallbackLlm({
    required this.primary,
    required this.fallback,
    required this.timeout,
    this.onFallback,
  }) : super(model: primary.model);

  final BaseLlm primary;
  final BaseLlm fallback;
  final Duration timeout;
  final void Function(String reason)? onFallback;

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    try {
      await for (final LlmResponse chunk in primary
          .generateContent(request, stream: stream)
          .timeout(timeout)) {
        yield chunk;
      }
      return;
    } catch (error) {
      onFallback?.call(summarizeRuntimeError(error, timeout));
    }
    yield* fallback.generateContent(request, stream: stream);
  }
}

/// Real `adk_dart` / `flutter_adk` multi-scenario runtime embedded inside the
/// 3D presentation, pulsing matching 3D Dash agents on every [Event].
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
    bool readProcessEnv = true,
    this._liveLlmBuilder,
    this.onAgentPulse,
  }) : _apiKey = _resolveInitialApiKey(initialApiKey, readProcessEnv),
       _model = _resolveInitialModel(initialModel, readProcessEnv),
       _mcpUrl = initialMcpUrl.trim();

  static String _resolveInitialApiKey(
    String compileTimeKey,
    bool readProcessEnv,
  ) {
    final trimmed = compileTimeKey.trim();
    if (trimmed.isNotEmpty || !readProcessEnv) return trimmed;
    final envKey =
        Platform.environment['GEMINI_API_KEY'] ??
        Platform.environment['GOOGLE_API_KEY'] ??
        '';
    return envKey.trim();
  }

  static String _resolveInitialModel(
    String compileTimeModel,
    bool readProcessEnv,
  ) {
    final hasCompileTimeOverride =
        const String.fromEnvironment('GEMINI_MODEL').isNotEmpty;
    if (!hasCompileTimeOverride && readProcessEnv) {
      final envModel = (Platform.environment['GEMINI_MODEL'] ?? '').trim();
      if (envModel.isNotEmpty) return envModel;
    }
    final trimmed = compileTimeModel.trim();
    return trimmed.isEmpty ? kDefaultGeminiModel : trimmed;
  }

  final BaseLlm Function(String model, String apiKey)? _liveLlmBuilder;
  final void Function(String agentId)? onAgentPulse;

  String _apiKey;
  String _model;
  String _mcpUrl;
  bool _autoFallback;
  Duration _liveTimeout;
  bool _lastRunUsedFallback = false;
  bool _fallbackTraceLogged = false;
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

  /// Executes [scenario] using real `adk_dart` agents or ADK 2.0 [Workflow],
  /// pulsing each matching 3D Dash in the scene as events stream in.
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
    _fallbackTraceLogged = false;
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

    try {
      if (scenario == DemoScenarioId.workflowDag) {
        await _runWorkflowDagScenario(prompt);
      } else {
        await _runAgentScenario(scenario, prompt);
      }
    } catch (error) {
      if ((isLiveGemini || _mcpUrl.isNotEmpty) &&
          _autoFallback &&
          scenario != DemoScenarioId.workflowDag) {
        _recordFallback(summarizeRuntimeError(error, _liveTimeout));
        try {
          await _runAgentScenario(scenario, prompt, forceOffline: true);
        } catch (fallbackError) {
          _appendTrace('runtime', 'Error', fallbackError.toString());
        }
      } else {
        _appendTrace('runtime', 'Error', error.toString());
      }
    } finally {
      _activeAgentId = null;
      _running = false;
      notifyListeners();
    }
  }

  Future<void> _runAgentScenario(
    DemoScenarioId scenario,
    String prompt, {
    bool forceOffline = false,
  }) async {
    final BaseAgent rootAgent = _buildAgentForScenario(
      scenario,
      prompt,
      forceOffline: forceOffline,
    );
    final InMemoryRunner runner = InMemoryRunner(
      agent: rootAgent,
      appName: 'devfest_2026_incheon_slides',
    );
    final Session session = await runner.sessionService.createSession(
      appName: runner.appName,
      userId: 'devfest_audience',
      sessionId: 's_${scenario.name}_${DateTime.now().millisecondsSinceEpoch}',
    );

    final Map<String, StringBuffer> agentBuffers = <String, StringBuffer>{};
    await for (final Event event in runner.runAsync(
      userId: 'devfest_audience',
      sessionId: session.id,
      newMessage: Content.userText(prompt),
      runConfig: RunConfig(streamingMode: StreamingMode.sse),
    )) {
      _pulseAgent(event.author);
      _recordEvent(event, agentBuffers);
      notifyListeners();
    }
  }

  Future<void> _runWorkflowDagScenario(String input) async {
    final FunctionNode securityCheck = node(
      (WorkflowContext _, Object? payload) async {
        _pulseAgent('security_dash');
        _appendTrace('security_dash', 'Thought', '의존성 보안·API 키 노출 점검 시작 ($payload)');
        await Future<void>.delayed(const Duration(milliseconds: 220));
        _pulseAgent('security_dash');
        _appendTrace('security_dash', 'FinalText', '보안 점검 통과 (위험 0건)');
        return '보안 통과(0건)';
      },
      name: 'security_dash',
    );

    final FunctionNode perfCheck = node(
      (WorkflowContext _, Object? payload) async {
        _pulseAgent('perf_dash');
        _appendTrace('perf_dash', 'Thought', 'WASM·60fps 프레임 타임 측정 중...');
        await Future<void>.delayed(const Duration(milliseconds: 260));
        _pulseAgent('perf_dash');
        _appendTrace('perf_dash', 'FinalText', '평균 4.2ms · 메모리 안정');
        return '성능 통과(4.2ms)';
      },
      name: 'perf_dash',
    );

    final JoinNode joinNode = JoinNode(
      name: 'join_dash',
      dependsOn: const <String>['security_dash', 'perf_dash'],
    );

    final FunctionNode approvalGate = node(
      (WorkflowContext _, Object? payload) async {
        _pulseAgent('join_dash');
        final merged = payload as Map<String, Object?>;
        _appendTrace(
          'join_dash',
          'FunctionResponse',
          '병렬 결과 취합 → ${jsonEncode(merged)}',
        );
        await Future<void>.delayed(const Duration(milliseconds: 180));

        _pulseAgent('approval_dash');
        final summary =
            '[ADK 2.0 Workflow DAG 완료]\n'
            '• security_dash: ${merged['security_dash']}\n'
            '• perf_dash: ${merged['perf_dash']}\n'
            '• approval_dash: HITL 게이트 승인 완료 — 배포 준비 끝!';
        _streamedAnswer = summary;
        _appendTrace('approval_dash', 'FinalText', 'HITL 승인 및 배포 게이트 통과');
        return summary;
      },
      name: 'approval_dash',
    );

    final Workflow workflow = Workflow(
      name: 'release_audit_dag',
      nodes: <BaseNode>[
        securityCheck,
        perfCheck,
        joinNode,
        approvalGate,
      ],
      edges: <Edge>[
        Edge(fromNode: joinNode, toNode: approvalGate),
      ],
    );

    await workflow.runWorkflow(input: input);
  }

  BaseAgent _buildAgentForScenario(
    DemoScenarioId scenario,
    String prompt, {
    bool forceOffline = false,
  }) {
    BaseLlm modelFor(
      String roleId, {
      String? toolToCall,
      Map<String, Object?> toolArgs = const <String, Object?>{},
      String? thoughtText,
      String? responseText,
    }) {
      final offline = RoleShowcaseLlm(
        roleId: roleId,
        toolToCall: toolToCall,
        toolArgs: toolArgs,
        thoughtText: thoughtText,
        responseText: responseText,
      );
      if (isLiveGemini && !forceOffline) {
        final primary =
            _liveLlmBuilder?.call(_model, _apiKey) ??
            Gemini(
              model: _model,
              environment: <String, String>{
                'GEMINI_API_KEY': _apiKey,
                'GOOGLE_API_KEY': _apiKey,
              },
            );
        if (_autoFallback) {
          return FallbackLlm(
            primary: primary,
            fallback: offline,
            timeout: _liveTimeout,
            onFallback: _recordFallback,
          );
        }
        return primary;
      }
      return offline;
    }

    final FunctionTool sessionInfoTool = FunctionTool(
      name: 'get_devfest_session_info',
      description: 'DevFest 2026 인천 세션 3 발표 정보를 조회합니다.',
      func: ({String session = '세션 3'}) => <String, Object?>{
        'event': 'GDG DevFest 2026 Incheon ($session)',
        'slot': '15:10–15:50 · 104–106호 · AI Agent · Data',
        'speaker': '박제창 (GDE Dart-Flutter / GDG Golang Korea)',
      },
    );

    final FunctionTool weatherTool = FunctionTool(
      name: 'get_incheon_weather',
      description: '인천 송도 현재 날씨를 조회합니다.',
      func: ({String city = '인천 송도'}) => <String, Object?>{
        'location': city,
        'tempC': 14,
        'sky': '맑음',
      },
    );

    final FunctionTool openApiTool = FunctionTool(
      name: 'query_openapi_catalog',
      description: '외부 \$ref가 포함된 OpenAPI 스펙 엔드포인트를 조회합니다.',
      func: ({String service = 'adk_catalog'}) => <String, Object?>{
        'endpoints': 'GET /agents, POST /runs',
        'refStatus': '외부 \$ref 순환 참조 검증 완료',
      },
    );

    final FunctionTool mcpTool = FunctionTool(
      name: 'call_remote_mcp',
      description: '원격 Streamable HTTP MCP 서버의 도구를 호출합니다.',
      func: ({String server = 'devfest_mcp'}) => <String, Object?>{
        'transport': 'StreamableHTTP (2025-11-25)',
        'tools': 'search_docs, list_sessions',
      },
    );

    final List<Object> optionalLiveMcp = (!forceOffline && _mcpUrl.isNotEmpty)
        ? <Object>[
            McpToolset(
              connectionParams: StreamableHTTPConnectionParams(url: _mcpUrl),
            ),
          ]
        : const <Object>[];

    return switch (scenario) {
      DemoScenarioId.streamSingle => Agent(
        name: 'stream_dash',
        model: modelFor(
          'stream_dash',
          toolToCall: 'get_devfest_session_info',
          toolArgs: const <String, Object?>{'session': '세션 3'},
          thoughtText: 'stream_dash: 세션 3 정보를 FunctionTool로 조회합니다.',
        ),
        instruction: 'Use tools and answer concisely in Korean.',
        tools: <Object>[sessionInfoTool, ...optionalLiveMcp],
      ),
      DemoScenarioId.sequential => SequentialAgent(
        name: 'relay_pipeline',
        subAgents: <BaseAgent>[
          Agent(
            name: 'scout_dash',
            model: modelFor(
              'scout_dash',
              thoughtText: '1단계 조사 중: adk_dart 핵심 키워드 수집',
              responseText: '1단계(scout_dash): 핵심 키워드(Stream<Event>, DAG, MCP, A2A) 수집 완료.',
            ),
            instruction: 'Gather 3 key technical facts in Korean.',
          ),
          Agent(
            name: 'writer_dash',
            model: modelFor(
              'writer_dash',
              thoughtText: '2단계 작성 중: 수집된 키워드로 요약문 구성',
              responseText: '2단계(writer_dash): Python 백엔드 없이 Flutter에서 바로 도는 ADK 런타임 초안 작성 완료.',
            ),
            instruction: 'Draft a concise Korean summary from previous output.',
          ),
          Agent(
            name: 'reviewer_dash',
            model: modelFor(
              'reviewer_dash',
              thoughtText: '3단계 검수 중: 기술 용어 및 톤 확인',
              responseText: '3단계(reviewer_dash): 검수 완료! DevFest 2026 인천 발표 요약문 발행 준비 끝.',
            ),
            instruction: 'Review and finalize the Korean draft.',
          ),
        ],
      ),
      DemoScenarioId.parallel => ParallelAgent(
        name: 'scout_squad',
        subAgents: <BaseAgent>[
          Agent(
            name: 'web_dash',
            model: modelFor(
              'web_dash',
              thoughtText: '웹/커뮤니티 동향 병렬 탐색 중...',
              responseText: '[web_dash] Flutter Web/WASM 및 MCP 생태계 동향 수집 완료.',
            ),
            instruction: 'Summarize web/ecosystem perspective in Korean.',
          ),
          Agent(
            name: 'repo_dash',
            model: modelFor(
              'repo_dash',
              thoughtText: 'adk_dart 패키지 구조 병렬 분석 중...',
              responseText: '[repo_dash] adk · adk_dart · flutter_adk · adk_mcp · adk_litertlm 5종 확인.',
            ),
            instruction: 'Summarize repository packages in Korean.',
          ),
          Agent(
            name: 'docs_dash',
            model: modelFor(
              'docs_dash',
              thoughtText: '플랫폼 지원 매트릭스 병렬 정리 중...',
              responseText: '[docs_dash] Streamable HTTP는 전 플랫폼, Stdio는 VM/Desktop 전용 확인.',
            ),
            instruction: 'Summarize platform support constraints in Korean.',
          ),
        ],
      ),
      DemoScenarioId.loop => LoopAgent(
        name: 'review_loop',
        maxIterations: 2,
        subAgents: <BaseAgent>[
          Agent(
            name: 'drafter_dash',
            model: modelFor(
              'drafter_dash',
              thoughtText: '오프닝 멘트 생성·다듬기 중...',
              responseText: '[drafter_dash] "매번 Python 백엔드부터 띄우셨나요? 오늘은 Flutter 앱 안에서 ADK를 직접 실행합니다."',
            ),
            instruction: 'Draft and refine a crisp Korean opening line.',
          ),
          Agent(
            name: 'critic_dash',
            model: modelFor(
              'critic_dash',
              thoughtText: '청중 관점에서 전달력·간결성 평가 중...',
              responseText: '[critic_dash] 피드백 반영 완료 — 핵심 메시지가 1문장으로 명확해졌습니다.',
            ),
            instruction: 'Critique and polish the opening line in Korean.',
          ),
        ],
      ),
      DemoScenarioId.toolsFoundry => Agent(
        name: 'tool_dash',
        model: modelFor(
          'tool_dash',
          toolToCall: prompt.contains('날씨') ? 'get_incheon_weather' : 'query_openapi_catalog',
          toolArgs: const <String, Object?>{'city': '인천 송도'},
          thoughtText: 'tool_dash: FunctionTool과 OpenAPI 스키마를 확인합니다.',
        ),
        instruction: 'Use weather and OpenAPI tools and reply in Korean.',
        tools: <Object>[weatherTool, openApiTool],
      ),
      DemoScenarioId.mcpA2a => SequentialAgent(
        name: 'bridge_coordinator',
        subAgents: <BaseAgent>[
          Agent(
            name: 'coordinator_dash',
            model: modelFor(
              'coordinator_dash',
              toolToCall: 'call_remote_mcp',
              toolArgs: const <String, Object?>{'server': 'devfest_mcp'},
              thoughtText: 'coordinator_dash: 원격 MCP 서버에서 도구 목록을 가져옵니다.',
            ),
            instruction: 'Call MCP tool and route to Python/Go A2A agents.',
            tools: <Object>[mcpTool, ...optionalLiveMcp],
          ),
          Agent(
            name: 'python_dash',
            model: modelFor(
              'python_dash',
              thoughtText: 'A2A AgentCard 수신 → 데이터 분석 태스크 처리 중',
              responseText: '[python_dash · A2A] 데이터 분석 완료: 세션 3 관심도 상위 키워드 집계.',
            ),
            instruction: 'Act as a remote Python A2A analytics agent.',
          ),
          Agent(
            name: 'go_dash',
            model: modelFor(
              'go_dash',
              thoughtText: 'A2A JSON-RPC 태스크 수신 → 서버 상태 검증 중',
              responseText: '[go_dash · A2A] 백엔드 헬스체크 OK · 분산 트레이스 병합 완료.',
            ),
            instruction: 'Act as a remote Go A2A infrastructure agent.',
          ),
        ],
      ),
      DemoScenarioId.workflowDag => throw StateError('Handled by _runWorkflowDagScenario'),
    };
  }

  void _recordFallback(String reason) {
    _lastRunUsedFallback = true;
    _lastFallbackReason = reason;
    if (!_fallbackTraceLogged) {
      _fallbackTraceLogged = true;
      _appendTrace(
        'runtime',
        'Fallback',
        '실시간 API 지연/오류($reason) → 오프라인 내장 러너로 자동 전환',
      );
    } else {
      notifyListeners();
    }
  }

  void _pulseAgent(String agentId) {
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

  void _recordEvent(Event event, Map<String, StringBuffer> agentBuffers) {
    final parts = event.content?.parts ?? const <Part>[];
    for (final part in parts) {
      if (part.functionCall != null) {
        final fc = part.functionCall!;
        if (fc.name == 'call_remote_mcp') {
          onAgentPulse?.call('mcp_dash');
        }
        _traces.add(
          AdkTraceEntry(
            author: event.author,
            kind: 'FunctionCall',
            summary: '${fc.name}(${jsonEncode(fc.args)})',
            timestamp: DateTime.now(),
          ),
        );
      } else if (part.functionResponse != null) {
        final fr = part.functionResponse!;
        if (fr.name == 'call_remote_mcp') {
          onAgentPulse?.call('mcp_dash');
        }
        _traces.add(
          AdkTraceEntry(
            author: event.author,
            kind: 'FunctionResponse',
            summary: '${fr.name} → ${jsonEncode(fr.response)}',
            timestamp: DateTime.now(),
          ),
        );
      } else if (part.text != null && part.text!.isNotEmpty) {
        if (part.thought) {
          _traces.add(
            AdkTraceEntry(
              author: event.author,
              kind: 'Thought',
              summary: part.text!,
              timestamp: DateTime.now(),
              isPartial: event.partial ?? false,
            ),
          );
        } else {
          final buf = agentBuffers.putIfAbsent(event.author, StringBuffer.new);
          if (event.partial == true) {
            buf.write(part.text);
          } else {
            if (buf.isEmpty || !buf.toString().endsWith(part.text!)) {
              buf.write(part.text);
            }
            _traces.add(
              AdkTraceEntry(
                author: event.author,
                kind: 'FinalText',
                summary: buf.toString(),
                timestamp: DateTime.now(),
              ),
            );
          }
          _streamedAnswer = agentBuffers.entries
              .map((e) => '[${e.key}] ${e.value}')
              .join('\n\n');
        }
      }
    }
  }
}
