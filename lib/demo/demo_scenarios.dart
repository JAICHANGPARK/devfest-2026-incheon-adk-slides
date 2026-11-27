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

/// Metadata and runnable Dart code shown in slides & the live ADK stage.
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
          shortLabel: '단일 Stream',
          title: 'stream_dash · Stream<Event> 실행',
          defaultPrompt: 'DevFest 2026 인천 세션 3 핵심 정보를 조회해서 정리해줘',
          dashIds: <String>['stream_dash'],
          codeTitle: 'core_runner.dart',
          runnableCode: '''final streamDash = Agent(
  name: 'stream_dash',
  model: Gemini(model: 'gemini-4-hydrogen'),
  tools: [FunctionTool(name: 'get_devfest_session_info', func: ...)],
);
final runner = InMemoryRunner(agent: streamDash);

await for (final event in runner.runAsync(
  userId: 'u1',
  sessionId: session.id,
  newMessage: Content.userText('세션 3 요약해줘'),
)) {
  renderToFlutter(event); // Event 패킷이 화면으로 스트리밍
}''',
        ),
        DemoScenarioId.sequential: DemoScenarioSpec(
          id: DemoScenarioId.sequential,
          shortLabel: 'Sequential',
          title: '3마리 Dash 릴레이 (SequentialAgent)',
          defaultPrompt: 'adk_dart 발표 요약 포스트를 조사·작성·검수해줘',
          dashIds: <String>['scout_dash', 'writer_dash', 'reviewer_dash'],
          codeTitle: 'sequential_dash_relay.dart',
          runnableCode: '''final pipeline = SequentialAgent(
  name: 'dash_relay',
  subAgents: [
    Agent(name: 'scout_dash',  instruction: '핵심 기술 키워드 조사'),
    Agent(name: 'writer_dash', instruction: '한국어 발표 초안 작성'),
    Agent(name: 'reviewer_dash', instruction: '톤·정확도 최종 검수'),
  ],
);''',
        ),
        DemoScenarioId.parallel: DemoScenarioSpec(
          id: DemoScenarioId.parallel,
          shortLabel: 'Parallel',
          title: '3마리 Dash 동시 탐색 (ParallelAgent)',
          defaultPrompt: '웹·저장소·문서를 동시에 조사해서 adk_dart 강점을 모아줘',
          dashIds: <String>['web_dash', 'repo_dash', 'docs_dash'],
          codeTitle: 'parallel_dash_squad.dart',
          runnableCode: '''final squad = ParallelAgent(
  name: 'dash_scouts',
  subAgents: [
    Agent(name: 'web_dash',  instruction: '생태계·트렌드 조사'),
    Agent(name: 'repo_dash', instruction: 'GitHub 예제·패키지 확인'),
    Agent(name: 'docs_dash', instruction: '아키텍처·플랫폼 제약 정리'),
  ],
); // 3마리 Dash가 동시에 출발해 결과를 모읍니다''',
        ),
        DemoScenarioId.loop: DemoScenarioSpec(
          id: DemoScenarioId.loop,
          shortLabel: 'Loop',
          title: '2마리 Dash 품질 루프 (LoopAgent)',
          defaultPrompt: 'DevFest 발표 오프닝 멘트를 2회 반복 개선해줘',
          dashIds: <String>['drafter_dash', 'critic_dash'],
          codeTitle: 'loop_dash_arena.dart',
          runnableCode: '''final loop = LoopAgent(
  name: 'dash_review_loop',
  maxIterations: 2,
  subAgents: [
    Agent(name: 'drafter_dash', instruction: '초안 생성 및 개선'),
    Agent(name: 'critic_dash',  instruction: '품질 평가 후 통과/재요청'),
  ],
);''',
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
final result = await workflow.runWorkflow(input: 'v2026.11.27');''',
        ),
        DemoScenarioId.toolsFoundry: DemoScenarioSpec(
          id: DemoScenarioId.toolsFoundry,
          shortLabel: '툴 & OpenAPI',
          title: 'tool_dash · FunctionTool & OpenAPI',
          defaultPrompt: '인천 송도 날씨와 OpenAPI 카탈로그를 툴로 조회해줘',
          dashIds: <String>['tool_dash'],
          codeTitle: 'function_and_openapi.dart',
          runnableCode: '''final toolDash = Agent(
  name: 'tool_dash',
  tools: [
    FunctionTool(name: 'get_incheon_weather', func: ...),
    FunctionTool(name: 'query_openapi_catalog', func: ...),
  ],
);''',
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
    RemoteA2aAgent(name: 'python_dash', agentCardUrl: '...'),
    RemoteA2aAgent(name: 'go_dash', agentCardUrl: '...'),
  ],
);''',
        ),
      };

  static DemoScenarioSpec of(DemoScenarioId id) => all[id]!;
}
