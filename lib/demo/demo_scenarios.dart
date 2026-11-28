/// Identifiers for every runnable `adk_dart` + 3D Dash live scenario.
enum DemoScenarioId {
  streamSingle,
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

/// Registry of all 7 live runnable scenarios matched to 3D Dash districts.
abstract final class DemoScenarios {
  static const Map<DemoScenarioId, DemoScenarioSpec> all =
      <DemoScenarioId, DemoScenarioSpec>{
        DemoScenarioId.streamSingle: DemoScenarioSpec(
          id: DemoScenarioId.streamSingle,
          shortLabel: '기본 Runner',
          title: 'stream_dash · 첫 번째 ADK 에이전트',
          defaultPrompt: 'DevFest 2026 인천 세션 3 핵심 정보를 조회해서 정리해줘',
          dashIds: <String>['stream_dash'],
          codeTitle: 'first_agent.dart',
          runnableCode: '''final agent = Agent(
  name: 'stream_dash',
  model: Gemini(model: 'gemini-4-hydrogen'),
  tools: [FunctionTool(func: getSessionInfo)],
);
final runner = InMemoryRunner(agent: agent);

await for (final event in runner.runAsync(
  userId: 'u1',
  sessionId: session.id,
  newMessage: Content.userText('세션 3 요약해줘'),
)) {
  renderToUi(event); // 추론·툴 호출·응답 실시간 도착
}''',
        ),
        DemoScenarioId.sequential: DemoScenarioSpec(
          id: DemoScenarioId.sequential,
          shortLabel: 'Sequential',
          title: '3마리 Dash 릴레이 (SequentialAgent)',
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
); // 앞 에이전트의 Session State를 다음이 이어받음''',
        ),
        DemoScenarioId.parallel: DemoScenarioSpec(
          id: DemoScenarioId.parallel,
          shortLabel: 'Parallel',
          title: '3마리 Dash 동시 탐색 (ParallelAgent)',
          defaultPrompt: '웹·저장소·문서를 동시에 조사해서 adk_dart 강점을 모아줘',
          dashIds: <String>['web_dash', 'repo_dash', 'docs_dash'],
          codeTitle: 'parallel_agent.dart',
          runnableCode: '''final squad = ParallelAgent(
  name: 'dash_scouts',
  subAgents: [
    Agent(name: 'web_dash', instruction: '생태계 동향'),
    Agent(name: 'repo_dash', instruction: 'GitHub 예제'),
    Agent(name: 'docs_dash', instruction: '문서 정리'),
  ],
); // 3개 브랜치가 동시에 실행되고 Event를 합류''',
        ),
        DemoScenarioId.loop: DemoScenarioSpec(
          id: DemoScenarioId.loop,
          shortLabel: 'Loop',
          title: '2마리 Dash 품질 루프 (LoopAgent)',
          defaultPrompt: 'DevFest 발표 오프닝 멘트를 2회 반복 개선해줘',
          dashIds: <String>['drafter_dash', 'critic_dash'],
          codeTitle: 'loop_agent.dart',
          runnableCode: '''final reviewLoop = LoopAgent(
  name: 'dash_review_loop',
  maxIterations: 2, // 무한 반복 안전장치
  subAgents: [
    Agent(name: 'drafter_dash', instruction: '초안 수정'),
    Agent(name: 'critic_dash', instruction: '기준 평가'),
  ],
); // escalate == true 또는 maxIterations 도달 시 종료''',
        ),
        DemoScenarioId.workflowDag: DemoScenarioSpec(
          id: DemoScenarioId.workflowDag,
          shortLabel: 'Workflow DAG',
          title: '4마리 Dash 제어탑 (ADK 2.0 DAG)',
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
  edges: [Edge(fromNode: joinDash, toNode: approvalDash)],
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
          runnableCode: '''final toolDash = Agent(
  name: 'tool_dash',
  tools: [
    FunctionTool(name: 'get_weather', func: fetchWeather),
    OpenApiToolset(specYaml: catalogOpenApiYaml),
  ],
); // Dart 함수 시그니처가 JSON Schema로 자동 변환됨''',
        ),
        DemoScenarioId.mcpA2a: DemoScenarioSpec(
          id: DemoScenarioId.mcpA2a,
          shortLabel: 'MCP · A2A',
          title: '다국어 Dash 협업 (adk_mcp + A2A)',
          defaultPrompt: '원격 MCP와 Python·Go A2A 에이전트에게 협업을 요청해줘',
          dashIds: <String>[
            'coordinator_dash',
            'mcp_dash',
            'python_dash',
            'go_dash',
          ],
          codeTitle: 'mcp_and_a2a.dart',
          runnableCode: '''final coordinator = SequentialAgent(
  name: 'bridge_coordinator',
  subAgents: [
    Agent(name: 'coordinator_dash', tools: [mcpToolset]),
    RemoteA2aAgent(name: 'python_dash', agentCardUrl: pyUrl),
    RemoteA2aAgent(name: 'go_dash', agentCardUrl: goUrl),
  ],
);''',
        ),
      };

  static DemoScenarioSpec of(DemoScenarioId id) => all[id]!;
}
