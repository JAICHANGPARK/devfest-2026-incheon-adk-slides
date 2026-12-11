/// Identifiers for every runnable `adk_dart` + 3D Dash live scenario.
enum DemoScenarioId {
  streamSingle,
  localLlm,
  sequential,
  parallel,
  loop,
  workflowDag,
  toolsFoundry,
  mcpA2a,
}

/// Metadata and concise, back-of-room readable Dart code shown in slides.
class DemoScenarioSpec {
  const DemoScenarioSpec({
    required this.id,
    required this.shortLabel,
    required this.title,
    required this.defaultPrompt,
    required this.dashIds,
    required this.codeTitle,
    required this.runnableCode,
  });

  final DemoScenarioId id;
  final String shortLabel;
  final String title;
  final String defaultPrompt;
  final List<String> dashIds;
  final String codeTitle;
  final String runnableCode;
}

/// Registry of all 8 live runnable scenarios matched to 3D Dash districts.
abstract final class DemoScenarios {
  static const Map<DemoScenarioId, DemoScenarioSpec> all =
      <DemoScenarioId, DemoScenarioSpec>{
        DemoScenarioId.streamSingle: DemoScenarioSpec(
          id: DemoScenarioId.streamSingle,
          shortLabel: '기본 Runner',
          title: 'stream_dash · 단일 에이전트 스트리밍',
          defaultPrompt: 'DevFest 2026 인천 세션 3 핵심 정보를 조회해서 정리해줘',
          dashIds: <String>['stream_dash'],
          codeTitle: 'first_agent.dart',
          runnableCode: '''final agent = Agent(
  name: 'stream_dash',
  model: Gemini(model: 'gemini-4-hydrogen'),
  instruction: '당신은 DevFest 행사 안내 도우미입니다. 조회 결과를 한국어로 요약하세요.',
  tools: [FunctionTool(name: 'get_session_info', func: getSessionInfo)],
);
final runner = InMemoryRunner(agent: agent, autoCreateSession: true);

await for (final event in runner.runAsync(
  userId: 'u1',
  sessionId: 's1',
  newMessage: Content.userText('세션 3 요약해줘'),
)) {
  renderToUi(event); // Thought · Tool Call · 응답 이벤트 스트리밍
}''',
        ),
        DemoScenarioId.localLlm: DemoScenarioSpec(
          id: DemoScenarioId.localLlm,
          shortLabel: '로컬 Gemma 4',
          title: 'gemma_dash · 데이터 센터 로컬 Gemma 4 + 웹 검색',
          defaultPrompt: '인천 송도 근처 맛있는 젤라또 집 찾아줘',
          dashIds: <String>['gemma_dash'],
          codeTitle: 'lm_studio_gemma4.dart',
          runnableCode: '''final localModel = LiteLlm(
  model: 'google/gemma-4-e2b-it',
  baseUrl: 'http://localhost:1234/v1', // LM Studio (Ollama: :11434/v1)
  apiKey: 'lm-studio',
);
final webSearchTool = FunctionTool(
  name: 'web_search',
  description: '실시간 웹 · pub.dev 검색 결과를 반환합니다.',
  func: ({required String query}) => executeWebSearch(query),
);
final agent = Agent(
  name: 'gemma_dash',
  model: localModel,
  instruction: '일반 질문은 바로 답하고, 최신 검색이 필요할 때만 web_search 툴을 호출하세요.',
  tools: [webSearchTool],
);
final runner = InMemoryRunner(agent: agent, autoCreateSession: true);
await for (final event in runner.runAsync(
  userId: 'u1',
  sessionId: 's1',
  newMessage: Content.userText('adk_dart 최신 버전 검색해줘'),
)) {
  renderToUi(event); // 로컬 Gemma 4 + 실시간 웹 검색 스트리밍
}''',
        ),
        DemoScenarioId.sequential: DemoScenarioSpec(
          id: DemoScenarioId.sequential,
          shortLabel: 'Sequential',
          title: 'SequentialAgent · 순차 파이프라인',
          defaultPrompt: 'adk_dart 발표 요약 포스트를 조사·작성·검수해줘',
          dashIds: <String>['scout_dash', 'writer_dash', 'reviewer_dash'],
          codeTitle: 'sequential_agent.dart',
          runnableCode: '''final pipeline = SequentialAgent(
  name: 'dash_relay',
  subAgents: [
    Agent(name: 'scout_dash', instruction: '키워드 조사'),
    Agent(name: 'writer_dash', instruction: '초안 작성'),
    Agent(name: 'reviewer_dash', instruction: '최종 검수'),
  ],
); // 앞 단계의 Session State를 다음 subAgent가 컨텍스트로 승계''',
        ),
        DemoScenarioId.parallel: DemoScenarioSpec(
          id: DemoScenarioId.parallel,
          shortLabel: 'Parallel',
          title: 'ParallelAgent · 병렬 팬아웃',
          defaultPrompt: '웹·저장소·문서를 동시에 조사해서 adk_dart 강점을 모아줘',
          dashIds: <String>['web_dash', 'repo_dash', 'docs_dash'],
          codeTitle: 'parallel_agent.dart',
          runnableCode: '''final squad = ParallelAgent(
  name: 'dash_scouts',
  subAgents: [
    Agent(name: 'web_dash', instruction: '생태계 동향', tools: [googleSearch]),
    Agent(name: 'repo_dash', instruction: 'GitHub 예제'),
    Agent(name: 'docs_dash', instruction: '문서 정리'),
  ],
);
await for (final e in InMemoryRunner(agent: squad, autoCreateSession: true).runAsync(...)) {
  mergedEvents.add(e); // 3개 분기 Event를 하나의 스트림으로 병합
}''',
        ),
        DemoScenarioId.loop: DemoScenarioSpec(
          id: DemoScenarioId.loop,
          shortLabel: 'Loop',
          title: 'LoopAgent · 반복 검증 루프',
          defaultPrompt: 'DevFest 발표 오프닝 멘트를 2회 반복 개선해줘',
          dashIds: <String>['drafter_dash', 'critic_dash'],
          codeTitle: 'loop_agent.dart',
          runnableCode: '''final reviewLoop = LoopAgent(
  name: 'dash_review_loop',
  maxIterations: 2, // 무한 루프 방지
  subAgents: [
    Agent(name: 'drafter_dash', instruction: '초안 수정'),
    Agent(name: 'critic_dash', instruction: '기준 평가'),
  ],
); // escalate == true 또는 maxIterations 도달 시 루프 종료''',
        ),
        DemoScenarioId.workflowDag: DemoScenarioSpec(
          id: DemoScenarioId.workflowDag,
          shortLabel: 'Workflow DAG',
          title: 'Workflow 2.0 DAG · 분기/합류/HITL',
          defaultPrompt: '배포 전 보안·성능 점검 DAG 워크플로우를 실행해줘',
          dashIds: <String>[
            'security_dash',
            'perf_dash',
            'join_dash',
            'approval_dash',
          ],
          codeTitle: 'workflow_dag.dart',
          runnableCode: '''final workflow = Workflow(
  name: 'release_audit_dag',
  nodes: [securityDash, perfDash, joinDash, approvalDash],
  edges: [
    Edge(fromNode: securityDash, toNode: joinDash),
    Edge(fromNode: perfDash, toNode: joinDash),
    Edge(fromNode: joinDash, toNode: approvalDash), // HITL 승인 게이트
  ],
);
final result = await workflow.runWorkflow(input: 'v1.0');''',
        ),
        DemoScenarioId.toolsFoundry: DemoScenarioSpec(
          id: DemoScenarioId.toolsFoundry,
          shortLabel: 'Tool · OpenAPI',
          title: 'tool_dash · FunctionTool & OpenAPI',
          defaultPrompt: '인천 송도 날씨와 OpenAPI 카탈로그를 툴로 조회해줘',
          dashIds: <String>['tool_dash'],
          codeTitle: 'function_and_openapi.dart',
          runnableCode: '''final weatherTool = FunctionTool(name: 'get_weather', func: fetchWeather);
final apiTools = OpenAPIToolset(specStr: yaml, specStrType: 'yaml');
final toolDash = Agent(
  name: 'tool_dash',
  tools: [weatherTool, apiTools, SkillToolset(skills: [devfestSkill])],
);
// 모델이 FunctionCall을 요청하면 Runner가 실제 함수·API를 실행
await for (final event in InMemoryRunner(agent: toolDash, autoCreateSession: true).runAsync(...)) {
  if (event.getFunctionResponses().isNotEmpty) logToolResult(event);
}''',
        ),
        DemoScenarioId.mcpA2a: DemoScenarioSpec(
          id: DemoScenarioId.mcpA2a,
          shortLabel: 'MCP · A2A',
          title: '외부 도구 · 타 언어 에이전트 연동 (adk_mcp · A2A)',
          defaultPrompt: '원격 MCP와 Python·Go A2A 에이전트에게 협업을 요청해줘',
          dashIds: <String>[
            'coordinator_dash',
            'mcp_dash',
            'python_dash',
            'go_dash',
          ],
          codeTitle: 'mcp_and_a2a.dart',
          runnableCode: '''final pyAgent = RemoteA2aAgent(
  name: 'python_dash',
  agentCard: 'https://py-agent.example/.well-known/agent-card.json',
);
final goAgent = RemoteA2aAgent(name: 'go_dash', agentCard: goUrl);
final coordinator = SequentialAgent(
  name: 'bridge_coordinator',
  subAgents: [coordinatorDash, pyAgent, goAgent],
);
await for (final event in InMemoryRunner(agent: coordinator, autoCreateSession: true).runAsync(...)) {
  renderToUi(event); // 순수 Dart HttpA2aClient로 Python · Go 원격 결과를 ADK Event로 통합 수신
}''',
        ),
      };

  static DemoScenarioSpec of(DemoScenarioId id) => all[id]!;
}
