import 'package:material_ui/material_ui.dart';

import '../theme/deck_theme.dart';

/// Full-screen 2D keynote deep-dive slides for Section `00` (`ADK란 무엇인가요?`),
/// explaining each of the 4 core ADK architecture blocks (`Agent`, `Tool`,
/// `Session · State`, `Runner · Event`) with restrained Swiss-editorial layout,
/// clean vector architecture diagrams, and concise `adk_dart` code snippets.
class AdkDeepDiveSlide extends StatelessWidget {
  const AdkDeepDiveSlide({
    super.key,
    required this.page,
    required this.onSelectStep,
    required this.onBackTo3d,
  });

  static const int adk2IntroPage = 5;
  static const int dagWhyPage = 6;

  final int page;
  final void Function(int blockIndex) onSelectStep;
  final VoidCallback onBackTo3d;

  static const _DeepDiveSpec _agentSpec = _DeepDiveSpec(
    index: 0,
    blockName: '01 Agent',
    title: 'Agent · LLM 판단과 실행 흐름의 기본 단위',
    subtitle: '하나의 거대한 프롬프트에 모든 로직을 넣지 않고, 역할별 에이전트 트리로 설계합니다.',
    points: [
      (
        'LlmAgent (LLM 기반 에이전트)',
        'model · instruction · tools만 선언하면 LLM 응답과 Tool 호출 반복을 알아서 처리합니다.',
      ),
      (
        'Workflow Agent (정해진 순서대로 실행)',
        'Sequential · Parallel · Loop · Workflow DAG가 정해진 코드 규칙대로 실행 순서를 보장합니다.',
      ),
      (
        '위임 & AgentTool 재사용',
        'subAgents 간 컨텍스트를 위임(transferToAgent)하거나, 하위 에이전트를 Tool처럼 감싸 호출할 수 있습니다.',
      ),
    ],
    codeTitle: 'adk_agent_tree.dart',
    code: '''final planner = SequentialAgent(
  name: 'release_planner',
  subAgents: [
    Agent(name: 'researcher', model: Gemini(...), tools: [docsTool]),
    Agent(name: 'reviewer', model: Gemini(...)),
  ],
);''',
  );

  static const _DeepDiveSpec _toolSpec = _DeepDiveSpec(
    index: 1,
    blockName: '02 Tool',
    title: 'Tool · 외부 함수 · API · MCP 연결 인터페이스',
    subtitle: 'LLM이 외부 코드를 직접 실행하지 않고, 검증된 JSON Schema 규격으로만 호출을 요청합니다.',
    points: [
      (
        '안전한 3단계 Tool Calling',
        'LLM은 FunctionCall(이름·인자) JSON만 생성하고, 실제 Dart 함수/API 실행은 Runner가 담당합니다.',
      ),
      (
        '자동 리플렉션 추론 · OpenAPI 파싱',
        'VM에서는 FunctionTool(func: ...)만으로 파라미터 스키마를 자동 추론하고, Flutter·Web에서는 FunctionDeclaration 또는 OpenAPI YAML(\$ref 포함)로 선언합니다.',
      ),
      (
        '확장형 Toolset 에코시스템',
        '로컬 FunctionTool부터 McpToolset(Streamable HTTP / Stdio), SkillToolset까지 동일한 인터페이스로 붙습니다.',
      ),
    ],
    codeTitle: 'adk_tool_binding.dart',
    code: '''final weatherTool = FunctionTool(
  name: 'get_weather',
  description: '인천 송도 현재 기온을 조회합니다.',
  func: fetchSongdoWeather,
);
final agent = Agent(name: 'helper', tools: [weatherTool, mcpToolset]);''',
  );

  static const _DeepDiveSpec _sessionSpec = _DeepDiveSpec(
    index: 2,
    blockName: '03 Session · Memory',
    title: 'Session · State · Memory · 기억의 3단계 구조',
    subtitle: '모든 상태와 기억은 (appName, userId, sessionId) 3단계 계층으로 격리되며, Session·State·Memory로 역할을 나눕니다.',
    points: [
      (
        '3단계 격리 계층: (appName, userId, sessionId)',
        'appName은 서비스 앱, userId는 로그인 사용자(기억·권한·아티팩트 격리 단위), sessionId는 현재 채팅방 스레드입니다.',
      ),
      (
        'Session(대화 기록) & State(4개 스코프 공용 메모장)',
        'Session은 events에 대화·Tool을 쌓고, State는 기본(세션)·user:(유저 전 세션)·app:(전역)·temp:(현재 턴)로 수명을 나눕니다.',
      ),
      (
        'Memory = userId 기준 장기 기억 검색',
        '끝난 세션을 addSessionToMemory()에 저장해, 새 채팅방(s2)에서도 같은 userId의 과거 맥락만 searchMemory()로 검색합니다.',
      ),
    ],
    codeTitle: 'adk_session_memory.dart',
    code: '''final session = await sessionService.createSession(
  appName: 'devfest_app', userId: 'u1',
  state: {'user:locale': 'ko-KR'},
); // 1) 현재 채팅방(Session) + 공용 메모장(State)
await memoryService.addSessionToMemory(session);
final mem = await memoryService.searchMemory(
  appName: 'devfest_app', userId: 'u1', query: '선호 트랙',
); // 2) 끝난 세션을 장기 기억(Memory)에 저장 및 검색''',
  );

  static const _DeepDiveSpec _scopeSpec = _DeepDiveSpec(
    index: 3,
    blockName: '04 Scope · ID',
    title: '왜 3개를 넣을까? (appName, userId, sessionId)',
    subtitle: '쉽게 말해 "어떤 앱(appName)에서 · 누가(userId) · 어느 채팅방(sessionId)에 있는지" 나누는 주소입니다.',
    points: [
      (
        'appName · 한 서버에 챗봇을 여러 개 띄울 때',
        '고객센터 봇과 행사 안내 봇의 대화가 섞이지 않게 나누고, 앱 전체 공지(app:notice)만 함께 씁니다.',
      ),
      (
        'userId · 새 채팅방을 열어도 "나"를 기억하게 할 때',
        '어제 방에서 말한 관심 분야(MemoryService)·언어 설정(user:lang)·내 파일을 새 방에서도 나에게만 이어 주고 남과 격리합니다.',
      ),
      (
        'sessionId · 주제별로 채팅방을 나눠 쓸 때',
        '"맛집 추천 방"과 "코드 리뷰 방"의 대화·초안을 분리하고, 일회성 계산값(temp:)은 답변이 끝나면 자동 삭제합니다.',
      ),
    ],
    codeTitle: 'adk_scope_hierarchy.dart',
    code: '''// 저장 경로: /apps/devfest_app/users/u_jaichang/sessions/room_2
await runner.runAsync(
  userId: auth.currentUser?.uid ?? 'local_user', // 비로그인 앱은 고정값
  sessionId: 'room_2',                           // 지금 열려 있는 채팅방
  newMessage: Content.userText('내 관심 분야 세션 추천해줘'),
); // 상태 수명: 기본(이 방만) · user:(내 모든 방) · app:(앱 전체) · temp:(이번 답변만)''',
  );

  static const _DeepDiveSpec _runnerSpec = _DeepDiveSpec(
    index: 4,
    blockName: '05 Runner · Event',
    title: 'Runner · Event · 설계도(Agent)를 돌리는 실행 엔진',
    subtitle: 'Agent가 설계도라면, Runner는 Session·Memory·Artifact·Plugins를 조립해 실행하는 엔진입니다.',
    points: [
      (
        'Yield -> Commit -> Resume 양방향 루프',
        'Agent가 Event를 yield해 멈추면 Runner가 Session·stateDelta를 커밋한 뒤 재개합니다.',
      ),
      (
        'InMemoryRunner vs 운영 Runner',
        '개발은 InMemoryRunner, 운영은 DB·Memory·Artifact·Plugins 주입 Runner로 교체합니다.',
      ),
      (
        'RunConfig 가드레일 · Stream<Event>',
        'StreamingMode.sse와 maxLlmCalls(무한 루프 차단)를 제어하며 UI로 스트리밍합니다.',
      ),
    ],
    codeTitle: 'adk_runner_engine.dart',
    code: '''final runner = Runner( // 개발: InMemoryRunner
  appName: 'devfest', agent: planner,
  sessionService: db, memoryService: mem,
  artifactService: art, plugins: [LogPlugin()],
);
await for (final ev in runner.runAsync(
  userId: 'u1', sessionId: s.id, newMessage: msg,
  runConfig: RunConfig(maxLlmCalls: 25),
)) { renderEvent(ev); }''',
  );

  static const _DeepDiveSpec _adk2Spec = _DeepDiveSpec(
    index: 5,
    blockName: '06 ADK 2.0',
    title: 'ADK 2.0 · 결정적 Workflow 런타임과 핵심 신기능',
    subtitle:
        'ADK 1.x의 Agent 트리 기반 설계를 넘어, 코드 그래프(Workflow DAG) · 역할 분리 노드 · 중단 복원 · 정량 평가를 통합한 차세대 아키텍처입니다.',
    points: [
      (
        '핵심 철학: 제어 흐름은 코드, 추론만 LLM',
        '모든 단계를 LLM에 맡기지 않고 정해진 순서·분기·승인은 Workflow 그래프로 고정하고, 유연한 판단이 필요한 구간만 AgentNode에 맡깁니다.',
      ),
      (
        '4종 역할 분리 노드 + 조건 분기 (RouteMap · JoinNode)',
        '입력 검증·전처리·API 호출은 LLM 없는 FunctionNode/ToolNode로 처리해 비용과 지연 시간을 줄이고, JoinNode로 병렬 결과를 합류합니다.',
      ),
      (
        '장애 복원 · 도구화 · 정량 평가 (ReplayManager · WorkflowTool)',
        'HITL 승인 대기나 에러로 멈춰도 완료된 노드는 유지한 채 중단 지점부터 재개하며, 완성된 그래프를 WorkflowTool로 재사용합니다.',
      ),
    ],
    codeTitle: 'adk_2_workflow.dart',
    code: '''final validate = FunctionNode(name: 'validate', function: checkInput);
final review = AgentNode(name: 'review', agent: reviewerAgent);
final workflow = Workflow(
  name: 'release_v2',
  nodes: [validate, review, joinNode, approvalGate],
  edges: [Edge(fromNode: validate, toNode: review)],
); // RouteMap · RetryConfig · ReplayManager · WorkflowTool 지원''',
  );

  static const _DeepDiveSpec _dagWhySpec = _DeepDiveSpec(
    index: 6,
    blockName: '07 Why DAG?',
    title: 'ADK 2.0, 왜 DAG(Directed Acyclic Graph)를 도입했을까?',
    subtitle:
        'ADK 1.x 트리 구조와 LLM 라우팅의 한계를 해결하고, 예측 가능한 실행 흐름 · 비용 절감 · 중단 복원을 동시에 얻기 위해서입니다.',
    points: [],
    codeTitle: '',
    code: '',
  );

  static const List<_DeepDiveSpec> _specs = <_DeepDiveSpec>[
    _agentSpec,
    _toolSpec,
    _sessionSpec,
    _scopeSpec,
    _runnerSpec,
    _adk2Spec,
    _dagWhySpec,
  ];

  @override
  Widget build(BuildContext context) {
    final safeIdx = page.clamp(0, _specs.length - 1);
    final spec = _specs[safeIdx];

    return Container(
      color: const Color(0xFFFFFFFF),
      padding: EdgeInsets.fromLTRB(56, safeIdx >= adk2IntroPage ? 26 : 34, 56, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'ADK ARCHITECTURE · 0${safeIdx + 1} / 0${_specs.length}',
                style: DeckText.mono(
                  12.5,
                  color: DeckPalette.inkMuted,
                  weight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                    for (var i = 0; i < _specs.length; i++) ...[
                      if (i > 0)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 1),
                          child: Icon(
                            Icons.chevron_right_rounded,
                            size: 14,
                            color: DeckPalette.inkMuted,
                          ),
                        ),
                      _HeaderStepChip(
                        label: _specs[i].blockName,
                        active: i == safeIdx,
                        onTap: () => onSelectStep(i),
                      ),
                    ],
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: onBackTo3d,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: DeckPalette.line),
                        ),
                        child: Text(
                          '3D 도시 보기',
                          style: DeckText.mono(
                            13.0,
                            color: DeckPalette.inkDim,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                ),
              ),
            ],
          ),
          SizedBox(height: safeIdx == dagWhyPage ? 12 : 14),
          Text(
            spec.title,
            style: DeckText.display(
              safeIdx == dagWhyPage ? 36 : 40,
              color: DeckPalette.ink,
              weight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          SizedBox(height: safeIdx == dagWhyPage ? 6 : 8),
          Text(
            spec.subtitle,
            style: DeckText.body(
              safeIdx == dagWhyPage ? 19.5 : 21.0,
              color: DeckPalette.inkDim,
              weight: FontWeight.w500,
              height: 1.32,
            ),
          ),
          SizedBox(height: safeIdx == dagWhyPage ? 14 : 16),
          Container(height: 1.0, color: DeckPalette.line),
          SizedBox(height: safeIdx == dagWhyPage ? 16 : 18),

          Expanded(
            child: safeIdx == dagWhyPage
                ? const _AdkDagWhyBody()
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 47,
                        child: _DiagramFrame(
                          child: switch (safeIdx) {
                            0 => const _AgentArchitectureDiagram(),
                            1 => const _ToolArchitectureDiagram(),
                            2 => const _SessionStateDiagram(),
                            3 => const _ScopeHierarchyDiagram(),
                            4 => const _RunnerEventDiagram(),
                            _ => const _Adk2OverviewDiagram(),
                          },
                        ),
                      ),
                      const SizedBox(width: 34),
                      Expanded(
                        flex: 53,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < spec.points.length; i++) ...[
                              if (i > 0)
                                Container(
                                  height: 1,
                                  margin: const EdgeInsets.symmetric(vertical: 4),
                                  color: const Color(0xFFE5E7EB),
                                ),
                              _DetailRow(
                                number: i + 1,
                                title: spec.points[i].$1,
                                body: spec.points[i].$2,
                              ),
                            ],
                            const Spacer(),
                            AdkCodeBlock(
                              title: spec.codeTitle,
                              code: spec.code,
                              fontSize: 16.5,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _DeepDiveSpec {
  const _DeepDiveSpec({
    required this.index,
    required this.blockName,
    required this.title,
    required this.subtitle,
    required this.points,
    required this.codeTitle,
    required this.code,
  });

  final int index;
  final String blockName;
  final String title;
  final String subtitle;
  final List<(String heading, String body)> points;
  final String codeTitle;
  final String code;
}

class _HeaderStepChip extends StatelessWidget {
  const _HeaderStepChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF111827) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? const Color(0xFF111827) : DeckPalette.line,
          ),
        ),
        child: Text(
          label,
          style: DeckText.mono(
            11.0,
            color: active ? Colors.white : DeckPalette.inkDim,
            weight: active ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.number,
    required this.title,
    required this.body,
  });

  final int number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3, right: 16),
          child: Text(
            '0$number',
            style: DeckText.mono(
              15.5,
              color: DeckPalette.inkMuted,
              weight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: DeckText.display(
                  20.0,
                  color: DeckPalette.ink,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                body,
                style: DeckText.body(
                  17.2,
                  color: const Color(0xFF374151),
                  height: 1.32,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DiagramFrame extends StatelessWidget {
  const _DiagramFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
      ),
      child: child,
    );
  }
}

class _DiagramBox extends StatelessWidget {
  const _DiagramBox({
    required this.title,
    required this.subtitle,
    this.filled = false,
  });

  final String title;
  final String subtitle;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: filled ? const Color(0xFF111827) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: filled ? const Color(0xFF111827) : const Color(0xFFCBD5E1),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: DeckText.mono(
              17.0,
              color: filled ? Colors.white : DeckPalette.ink,
              weight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: DeckText.body(
              15.0,
              color: filled ? const Color(0xFFE2E8F0) : DeckPalette.inkDim,
              weight: FontWeight.w500,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _AgentArchitectureDiagram extends StatelessWidget {
  const _AgentArchitectureDiagram();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _DiagramBox(
          title: 'BaseAgent (공통 추상 인터페이스)',
          subtitle: 'name · description · subAgents · runAsync(ctx)',
          filled: true,
        ),
        const Center(
          child: Icon(Icons.arrow_downward_rounded, size: 22, color: DeckPalette.inkMuted),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DiagramBox(
                      title: 'LlmAgent',
                      subtitle: 'LLM 기반 판단 · Tool 호출',
                    ),
                    SizedBox(height: 10),
                    _DiagramBox(
                      title: 'Model',
                      subtitle: 'Gemini 4 · LiteRT-LM',
                    ),
                    SizedBox(height: 8),
                    _DiagramBox(
                      title: 'Instruction + Tools',
                      subtitle: '역할 프롬프트 & 호출 규격',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DiagramBox(
                      title: 'Workflow Agents',
                      subtitle: '코드 기반 흐름 제어',
                    ),
                    SizedBox(height: 10),
                    _DiagramBox(
                      title: 'Sequential / Parallel',
                      subtitle: '순차 파이프라인 · 동시 팬아웃',
                    ),
                    SizedBox(height: 8),
                    _DiagramBox(
                      title: 'Loop / Workflow DAG',
                      subtitle: '반복 개선 · JoinNode · HITL',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const Center(
          child: Icon(Icons.swap_vert_rounded, size: 22, color: DeckPalette.inkMuted),
        ),
        const _DiagramBox(
          title: 'subAgents 위임 & AgentTool 래핑',
          subtitle: '에이전트 간 자유로운 중첩 조합으로 복잡한 멀티 에이전트 시스템 구성',
        ),
      ],
    );
  }
}

class _ToolArchitectureDiagram extends StatelessWidget {
  const _ToolArchitectureDiagram();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Expanded(
              child: _DiagramBox(
                title: 'FunctionTool',
                subtitle: 'Dart 함수 시그니처 -> JSON Schema 자동 변환',
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _DiagramBox(
                title: 'OpenAPIToolset',
                subtitle: 'OpenAPI YAML(\$ref) 파싱 · REST 자동 호출',
              ),
            ),
          ],
        ),
        const Row(
          children: [
            Expanded(
              child: _DiagramBox(
                title: 'McpToolset',
                subtitle: 'Streamable HTTP · Stdio 외부 MCP 서버 연결',
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _DiagramBox(
                title: 'SkillToolset / AgentTool',
                subtitle: '도메인 스킬 & 다른 에이전트를 Tool로 재사용',
              ),
            ),
          ],
        ),
        const Center(
          child: Icon(Icons.arrow_downward_rounded, size: 22, color: DeckPalette.inkMuted),
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DiagramBox(
                title: '1. LLM -> FunctionCall(name, args)',
                subtitle: '모델은 실행할 함수 이름과 JSON 인자만 제안',
              ),
              SizedBox(height: 8),
              _DiagramBox(
                title: '2. Runner -> Dart / API / MCP 실행',
                subtitle: '실제 권한·네트워크 호출은 앱/서버 코드가 안전하게 처리',
              ),
              SizedBox(height: 8),
              _DiagramBox(
                title: '3. FunctionResponse -> LLM 최종 요약',
                subtitle: '반환된 실시간 데이터를 근거로 환각 없는 응답 생성',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SessionStateDiagram extends StatelessWidget {
  const _SessionStateDiagram();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _DiagramBox(
          title: '(appName -> userId -> sessionId) 3단계 계층',
          subtitle: 'appName: 서비스 앱  ·  userId: 사용자 본인(격리/기억 단위)  ·  sessionId: 채팅방 1개',
          filled: true,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DiagramBox(
                      title: 'events: List<Event>',
                      subtitle: '질문 · 생각 · Tool 기록',
                    ),
                    SizedBox(height: 8),
                    _DiagramBox(
                      title: 'User -> Call -> Answer',
                      subtitle: '시간순 대화 컨텍스트 유지',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DiagramBox(
                      title: 'state: Map (공용 메모장)',
                      subtitle: 'key · outputKey 자동 저장',
                    ),
                    SizedBox(height: 8),
                    _DiagramBox(
                      title: 'user: / app: / temp:',
                      subtitle: '4가지 스코프로 수명 분리',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const _DiagramBox(
          title: 'MemoryService (userId 단위 장기 기억 검색)',
          subtitle: 'addSessionToMemory() -> 새 채팅방(s2)에서도 같은 userId의 과거 맥락만 검색',
        ),
        const _DiagramBox(
          title: '저장소 교체 & 단일 유저 앱',
          subtitle: "InMemory -> DB·Vertex AI 코드 수정 없이 교체 · 비로그인 앱은 userId: 'local_user' 고정",
        ),
      ],
    );
  }
}

class _ScopeHierarchyDiagram extends StatelessWidget {
  const _ScopeHierarchyDiagram();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DiagramBox(
          title: '1. appName = 어떤 서비스(앱)인가?',
          subtitle: "예: 'devfest_app' vs 'cs_bot'  ·  서비스별 분리, 공지(app:)만 공유",
        ),
        Center(
          child: Icon(Icons.arrow_downward_rounded, size: 16, color: DeckPalette.inkMuted),
        ),
        _DiagramBox(
          title: '2. userId = 누가 쓰고 있는가? (나 vs 남)',
          subtitle: "예: 'u_jaichang'  ·  내 설정(user:) · 과거 기억(MemoryService) · 내 파일 보호",
          filled: true,
        ),
        Center(
          child: Icon(Icons.arrow_downward_rounded, size: 16, color: DeckPalette.inkMuted),
        ),
        _DiagramBox(
          title: '3. sessionId = 지금 열려 있는 채팅방 1개',
          subtitle: "예: '어제_맛집방(s1)' vs '오늘_일정방(s2)'  ·  방별 대화와 임시값(temp:) 분리",
        ),
        _DiagramBox(
          title: '앱에 적용할 때는 이렇게 쓰세요',
          subtitle: "로그인 앱: Firebase UID 입력  ·  혼자 쓰는 비로그인 앱: 'local_user' 고정",
        ),
      ],
    );
  }
}

class _RunnerEventDiagram extends StatelessWidget {
  const _RunnerEventDiagram();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _DiagramBox(
                title: 'Agent (설계도)',
                subtitle: '지시문 · 모델 · 툴 선언',
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _DiagramBox(
                title: 'Services & Plugins',
                subtitle: 'Session · Memory · Artifact · RunConfig',
              ),
            ),
          ],
        ),
        Center(
          child: Icon(Icons.arrow_downward_rounded, size: 18, color: DeckPalette.inkMuted),
        ),
        _DiagramBox(
          title: 'Runner.runAsync(..., runConfig: RunConfig)',
          subtitle: 'InvocationContext 조립 · maxLlmCalls 가드레일',
          filled: true,
        ),
        Center(
          child: Icon(Icons.arrow_downward_rounded, size: 18, color: DeckPalette.inkMuted),
        ),
        _DiagramBox(
          title: 'Yield -> Commit -> Resume 양방향 루프',
          subtitle: 'Agent yield 대기 -> Session·stateDelta 커밋 -> 다음 턴/Tool 재개',
        ),
        Center(
          child: Icon(Icons.arrow_downward_rounded, size: 18, color: DeckPalette.inkMuted),
        ),
        Row(
          children: [
            Expanded(
              child: _DiagramBox(
                title: '개발 · InMemoryRunner',
                subtitle: '메모리 즉시 실행 · 프로토타입',
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _DiagramBox(
                title: '운영 · Runner',
                subtitle: 'DB · Memory · Artifact · Plugins',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Shared dark syntax-highlighted Dart code block with optional line focus,
/// per-step note footer, and live scenario execution trigger.
class AdkCodeBlock extends StatelessWidget {
  const AdkCodeBlock({
    super.key,
    required this.title,
    required this.code,
    required this.fontSize,
    this.highlightLines = const <int>[],
    this.beatNote,
    this.onRun,
    this.compact = false,
  });

  final String title;
  final String code;
  final double fontSize;
  final List<int> highlightLines;
  final String? beatNote;
  final VoidCallback? onRun;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final lines = code.split('\n');
    final hasFocus = highlightLines.isNotEmpty;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF141B29),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2B364B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 14,
              vertical: compact ? 5 : 8,
            ),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF2B364B))),
            ),
            child: Row(
              children: [
                const Icon(Icons.code, size: 15, color: Color(0xFF93C5FD)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: DeckText.code(
                      compact ? 14.5 : 15.5,
                      color: const Color(0xFFCBD5E1),
                      weight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                if (onRun != null)
                  InkWell(
                    onTap: onRun,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: DeckPalette.emerald,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.play_arrow, size: 15, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            '코드 실행 (R)',
                            style: DeckText.mono(
                              15.0,
                              color: Colors.white,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: compact ? 6 : 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var idx = 0; idx < lines.length; idx++)
                  _CodeLine(
                    lineNumber: idx + 1,
                    line: lines[idx],
                    fontSize: fontSize,
                    highlighted: highlightLines.contains(idx + 1),
                    dimmed: hasFocus && !highlightLines.contains(idx + 1),
                    compact: compact,
                  ),
              ],
            ),
          ),
          if (beatNote != null)
            Container(
              padding: compact
                  ? const EdgeInsets.fromLTRB(12, 6, 12, 6)
                  : const EdgeInsets.fromLTRB(14, 7, 14, 8),
              decoration: const BoxDecoration(
                color: Color(0xFF1A2438),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(11)),
                border: Border(top: BorderSide(color: Color(0xFF2B364B))),
              ),
              child: Text(
                beatNote!,
                style: DeckText.body(
                  compact ? 14.0 : 16.0,
                  color: const Color(0xFF93C5FD),
                  weight: FontWeight.w500,
                  height: compact ? 1.28 : 1.32,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CodeLine extends StatelessWidget {
  const _CodeLine({
    required this.lineNumber,
    required this.line,
    required this.fontSize,
    required this.highlighted,
    required this.dimmed,
    this.compact = false,
  });

  final int lineNumber;
  final String line;
  final double fontSize;
  final bool highlighted;
  final bool dimmed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final baseStyle = DeckText.code(
      fontSize,
      color: const Color(0xFFF1F5F9),
      weight: FontWeight.w400,
      letterSpacing: 0.0,
      height: compact ? 1.28 : 1.34,
    );

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: dimmed ? 0.38 : 1.0,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: compact ? 0.0 : 0.5,
        ),
        color: highlighted
            ? const Color(0xFF3B82F6).withValues(alpha: 0.16)
            : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              child: Text(
                '$lineNumber',
                textAlign: TextAlign.right,
                style: baseStyle.copyWith(
                  fontSize: fontSize * 0.72,
                  color: highlighted
                      ? const Color(0xFF93C5FD)
                      : const Color(0xFF475569),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(children: _tokenizeDartLine(line, baseStyle)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final RegExp _dartTokenPattern = RegExp(
  r'''//.*$|'[^']*'|"[^"]*"|\b(?:final|await|for|in|async|return|const|var)\b|\b(?:Agent|SequentialAgent|ParallelAgent|LoopAgent|Workflow|InMemoryRunner|FunctionTool|OpenAPIToolset|McpToolset|RemoteA2aAgent|StreamableHTTPConnectionParams|Gemini|Content|Edge|JoinNode|Event|Stream|EventActions|Session|InvocationContext)\b''',
);

List<InlineSpan> _tokenizeDartLine(String line, TextStyle base) {
  final spans = <InlineSpan>[];
  var cursor = 0;

  for (final m in _dartTokenPattern.allMatches(line)) {
    if (m.start > cursor) {
      spans.add(TextSpan(text: line.substring(cursor, m.start), style: base));
    }
    final token = m.group(0)!;
    final Color color;
    if (token.startsWith('//')) {
      color = const Color(0xFF64748B);
    } else if (token.startsWith("'") || token.startsWith('"')) {
      color = const Color(0xFF6EE7B7);
    } else if (const {
      'final',
      'await',
      'for',
      'in',
      'async',
      'return',
      'const',
      'var',
    }.contains(token)) {
      color = const Color(0xFFC084FC);
    } else {
      color = const Color(0xFF60A5FA);
    }
    spans.add(
      TextSpan(
        text: token,
        style: base.copyWith(color: color, fontWeight: FontWeight.w500),
      ),
    );
    cursor = m.end;
  }

  if (cursor < line.length) {
    spans.add(TextSpan(text: line.substring(cursor), style: base));
  }
  if (spans.isEmpty) {
    spans.add(TextSpan(text: ' ', style: base));
  }
  return spans;
}

class _Adk2OverviewDiagram extends StatelessWidget {
  const _Adk2OverviewDiagram();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _DiagramBox(
                title: 'ADK 1.x (트리 조합)',
                subtitle: 'Sequential · Parallel · Loop\nLLM 라우팅 중심',
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _DiagramBox(
                title: 'ADK 2.0 (Workflow DAG)',
                subtitle: '코드 그래프 제어 + LLM 추론\n역할 분리 노드',
                filled: true,
              ),
            ),
          ],
        ),
        Center(
          child: Icon(Icons.arrow_downward_rounded, size: 18, color: DeckPalette.inkMuted),
        ),
        Row(
          children: [
            Expanded(
              child: _DiagramBox(
                title: 'FunctionNode / ToolNode',
                subtitle: '검증·API 호출 (LLM 미사용)',
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _DiagramBox(
                title: 'AgentNode / JoinNode',
                subtitle: '추론 노드 · 병렬 결과 합류',
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: _DiagramBox(
                title: 'EdgesBuilder & RouteMap',
                subtitle: '선후 의존성 · 조건부 분기',
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _DiagramBox(
                title: 'RetryConfig & ReplayManager',
                subtitle: '재시도 · HITL 중단 지점 복원',
              ),
            ),
          ],
        ),
        _DiagramBox(
          title: '운영 확장 · adk-python 2.16.1 호환 (adk_dart 2026.12.11)',
          subtitle: 'WorkflowTool · ManagedAgent · adk eval(18개 지표 · 반복 집계)',
        ),
      ],
    );
  }
}

class _AdkDagWhyBody extends StatelessWidget {
  const _AdkDagWhyBody();

  @override
  Widget build(BuildContext context) {
    return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 47,
                  child: _DiagramFrame(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFCA5A5)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PROBLEM · ADK 1.x의 3가지 한계 (도입 배경)',
                                style: DeckText.mono(
                                  13.0,
                                  color: DeckPalette.coral,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const _DagBulletLine(
                                title: '1. 트리(Tree) 중첩의 표현력 한계',
                                body:
                                    '병렬 실행 후 합류(Fan-in) · 조건 분기 같은 다이아몬드형 실무 파이프라인 표현이 어려움',
                              ),
                              const SizedBox(height: 6),
                              const _DagBulletLine(
                                title: '2. LLM 라우팅의 비용 · 지연 · 비결정성',
                                body:
                                    '단순 검증이나 if/else 분기까지 LLM이 판단해 토큰 비용 증가 및 실행 경로 흔들림',
                              ),
                              const SizedBox(height: 6),
                              const _DagBulletLine(
                                title: '3. 중단 · 장애 시 부분 복구(Resume) 한계',
                                body:
                                    'HITL 승인 대기나 API 타임아웃 시 명시적 그래프 상태가 없어 처음부터 재실행',
                              ),
                            ],
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Center(
                            child: Icon(
                              Icons.arrow_downward_rounded,
                              size: 18,
                              color: DeckPalette.inkMuted,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'SOLUTION · 왜 하필 DAG(Directed Acyclic Graph)인가?',
                                  style: DeckText.mono(
                                    13.0,
                                    color: const Color(0xFF93C5FD),
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const _DagBulletLine(
                                  title: 'Directed (방향성)',
                                  body:
                                      'Edge · RouteMap으로 선후 의존성을 명시해 선행 노드 완료 후 다음 노드 실행을 코드 레벨에서 보장',
                                  dark: true,
                                ),
                                const SizedBox(height: 8),
                                const _DagBulletLine(
                                  title: 'Acyclic (비순환)',
                                  body:
                                      '위상 정렬(Topological scheduling) 가능 + 의도치 않은 무한 루프를 구조적으로 차단 (반복은 LoopAgent로 격리)',
                                  dark: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 30),
                Expanded(
                  flex: 53,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'ADK 2.0 Workflow DAG 도입 시 실무 이점 5가지',
                        style: DeckText.mono(
                          13.5,
                          color: DeckPalette.indigo,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const _DagBenefitRow(
                        number: 1,
                        title: '결정적 코드 + 유연한 LLM 분리 (비용 · 지연 절감)',
                        body:
                            '검증·전처리·API 호출은 FunctionNode/ToolNode로, 실제 추론만 AgentNode에 배치',
                      ),
                      const Divider(height: 10, color: Color(0xFFE5E7EB)),
                      const _DagBenefitRow(
                        number: 2,
                        title: '명확한 병렬 합류(JoinNode) & 조건 분기(RouteMap)',
                        body:
                            '들어오는 모든 Edge 완료를 대기해 결과를 병합하고 조건에 따라 다음 노드로 분기',
                      ),
                      const Divider(height: 10, color: Color(0xFFE5E7EB)),
                      const _DagBenefitRow(
                        number: 3,
                        title: '장애 복구 & HITL 중단·재개 (RetryConfig · ReplayManager)',
                        body:
                            '노드 단위 재시도·타임아웃과 승인 대기·장애 후 멈춘 노드부터 상태 복원 재개',
                      ),
                      const Divider(height: 10, color: Color(0xFFE5E7EB)),
                      const _DagBenefitRow(
                        number: 4,
                        title: '실행 전 정적 검증 & 시각화 (Schema · DOT)',
                        body:
                            'Input/OutputSchema 및 상태 필드 사전 검증, 그래프 직렬화·DOT 시각화 지원',
                      ),
                      const Divider(height: 10, color: Color(0xFFE5E7EB)),
                      const _DagBenefitRow(
                        number: 5,
                        title: '워크플로우 자체를 Tool로 재사용 (WorkflowTool / NodeTool)',
                        body:
                            '검증된 DAG 전체를 하나의 Tool로 감싸 다른 상위 LlmAgent에서 호출',
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF141B29),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '핵심 철학: 정해진 흐름은 DAG 코드 그래프로 고정하고, 추론만 LLM 노드에 맡겨 예측 가능성 · 비용 절감 · 중단 복원을 동시에 해결합니다.',
                          style: DeckText.body(
                            15.5,
                            color: const Color(0xFFE2E8F0),
                            weight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
  }
}

class _DagBulletLine extends StatelessWidget {
  const _DagBulletLine({
    required this.title,
    required this.body,
    this.dark = false,
  });

  final String title;
  final String body;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: DeckText.body(
            15.5,
            color: dark ? Colors.white : DeckPalette.ink,
            weight: FontWeight.w700,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          body,
          style: DeckText.body(
            14.0,
            color: dark ? const Color(0xFFCBD5E1) : DeckPalette.inkDim,
            weight: FontWeight.w400,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _DagBenefitRow extends StatelessWidget {
  const _DagBenefitRow({
    required this.number,
    required this.title,
    required this.body,
  });

  final int number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 30,
          child: Text(
            '0$number',
            style: DeckText.mono(
              14.5,
              color: DeckPalette.indigo,
              weight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: DeckText.body(
                  17.5,
                  color: DeckPalette.ink,
                  weight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                style: DeckText.body(
                  15.0,
                  color: DeckPalette.inkDim,
                  weight: FontWeight.w400,
                  height: 1.32,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
