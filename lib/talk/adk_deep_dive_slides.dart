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
        '자동 JSON Schema 추출',
        'Dart 함수나 OpenAPI YAML(\$ref 포함)을 넘기면 모델이 이해하는 파라미터 스키마를 자동 생성합니다.',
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
    blockName: '03 Session · State',
    title: 'Session · State · 대화 컨텍스트와 상태 관리',
    subtitle: '매 턴마다 대화 내역을 직접 문자열로 이어 붙일 필요 없이, SessionService가 상태를 관리합니다.',
    points: [
      (
        'Events 타임라인 (대화 히스토리)',
        '사용자 입력, 모델 추론(Thought), FunctionCall/Response가 시간순 Event 리스트로 자동 누적됩니다.',
      ),
      (
        '4가지 State 범위(Scope) 지원',
        '현재 세션(기본), user:(사용자 영속), app:(앱 전역), temp:(현재 턴 한정) 키 prefix로 상태를 분리합니다.',
      ),
      (
        'outputKey 자동 바인딩',
        '에이전트에 outputKey를 지정하면 출력이 state에 저장되어 다음 에이전트 instruction에서 바로 참조됩니다.',
      ),
    ],
    codeTitle: 'adk_session_state.dart',
    code: '''final session = await sessionService.createSession(
  appName: 'devfest_app',
  userId: 'jaichang',
  state: {'user:locale': 'ko-KR'},
); // outputKey 결과도 동일 state 맵에 자동 병합''',
  );

  static const _DeepDiveSpec _runnerSpec = _DeepDiveSpec(
    index: 3,
    blockName: '04 Runner · Event',
    title: 'Runner · Event · Code-First 실행 엔진',
    subtitle: 'InvocationContext를 만들어 멀티 턴 루프를 돌리고, 모든 상태 변화를 Stream<Event>로 발행합니다.',
    points: [
      (
        '실행 루프 자동 관리',
        'InMemoryRunner가 세션을 불러온 뒤 LLM 응답 -> Tool 실행 -> 다시 호출하는 흐름을 끝날 때까지 자동으로 돌립니다.',
      ),
      (
        'EventActions 기반 제어 신호',
        '각 Event는 stateDelta(상태 변경)뿐 아니라 escalate(루프 종료), transferToAgent 같은 제어 신호를 담습니다.',
      ),
      (
        'Dart async* UI 실시간 스트리밍',
        'Runner.runAsync()가 반환하는 Stream<Event>를 구독하면 Flutter 채팅 UI에 진행 과정을 즉시 렌더링합니다.',
      ),
    ],
    codeTitle: 'adk_runner_stream.dart',
    code: '''final runner = InMemoryRunner(agent: planner);
await for (final event in runner.runAsync(
  userId: 'jaichang',
  sessionId: session.id,
  newMessage: Content.userText('세션 요약해줘'),
)) {
  renderStreamEvent(event); // Thought -> Tool -> FinalText
}''',
  );

  static const List<_DeepDiveSpec> _specs = <_DeepDiveSpec>[
    _agentSpec,
    _toolSpec,
    _sessionSpec,
    _runnerSpec,
  ];

  @override
  Widget build(BuildContext context) {
    final safeIdx = page.clamp(0, _specs.length - 1);
    final spec = _specs[safeIdx];

    return Container(
      color: const Color(0xFFFFFFFF),
      padding: const EdgeInsets.fromLTRB(56, 34, 56, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'ADK ARCHITECTURE · 0${safeIdx + 1} / 04',
                style: DeckText.mono(
                  13.0,
                  color: DeckPalette.inkMuted,
                  weight: FontWeight.w600,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    for (var i = 0; i < _specs.length; i++) ...[
                      if (i > 0)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 5),
                          child: Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: DeckPalette.inkMuted,
                          ),
                        ),
                      _HeaderStepChip(
                        label: _specs[i].blockName,
                        active: i == safeIdx,
                        onTap: () => onSelectStep(i),
                      ),
                    ],
                    const SizedBox(width: 14),
                    InkWell(
                      onTap: onBackTo3d,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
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
                            12.0,
                            color: DeckPalette.inkDim,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            spec.title,
            style: DeckText.display(
              40,
              color: DeckPalette.ink,
              weight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            spec.subtitle,
            style: DeckText.body(
              21.0,
              color: DeckPalette.inkDim,
              weight: FontWeight.w500,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 20),
          Container(height: 1.0, color: DeckPalette.line),
          const SizedBox(height: 24),

          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 47,
                  child: _DiagramFrame(
                    child: switch (safeIdx) {
                      0 => const _AgentArchitectureDiagram(),
                      1 => const _ToolArchitectureDiagram(),
                      2 => const _SessionStateDiagram(),
                      _ => const _RunnerEventDiagram(),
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
                            margin: const EdgeInsets.symmetric(vertical: 14),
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
                        fontSize: 16.0,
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
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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
            12.0,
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
              14.0,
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
                  19.0,
                  color: DeckPalette.ink,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                body,
                style: DeckText.body(
                  16.5,
                  color: const Color(0xFF374151),
                  height: 1.42,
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
              15.5,
              color: filled ? Colors.white : DeckPalette.ink,
              weight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: DeckText.body(
              13.5,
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
                title: 'OpenApiToolset',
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
                subtitle: '도메인 스킬 & 타 에이전트 Tool화',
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
          title: 'Session (id, appName, userId)',
          subtitle: '단일 사용자 대화 스레드의 모든 컨텍스트를 보관하는 컨테이너',
          filled: true,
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
                      title: 'events: List<Event>',
                      subtitle: '시간순 대화 · 생각 · Tool 호출 기록',
                    ),
                    SizedBox(height: 8),
                    _DiagramBox(
                      title: '#1 User -> #2 Thought',
                      subtitle: '사용자 질문 및 모델 판단 이력',
                    ),
                    SizedBox(height: 8),
                    _DiagramBox(
                      title: '#3 Call -> #4 Response',
                      subtitle: '호출된 Tool 입력/출력 보존',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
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
                      title: 'state: Map<String, Object?>',
                      subtitle: '접두사(Prefix)로 나누는 4가지 상태 범위',
                    ),
                    SizedBox(height: 8),
                    _DiagramBox(
                      title: 'key / outputKey',
                      subtitle: '현재 세션 저장 & 다음 에이전트에 전달',
                    ),
                    SizedBox(height: 8),
                    _DiagramBox(
                      title: 'user: / app: / temp:',
                      subtitle: '사용자·앱 전체 저장 또는 이번 턴 임시 상태',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const _DiagramBox(
          title: 'SessionService (InMemory / Database / Cloud)',
          subtitle: '개발·테스트에서는 InMemory, 운영에서는 DB · 원격 저장소로 코드 수정 없이 교체',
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
        _DiagramBox(
          title: 'Runner.runAsync(userId, sessionId, newMessage)',
          subtitle: 'InvocationContext 초기화 및 RootAgent 실행 시작',
          filled: true,
        ),
        Center(
          child: Icon(Icons.arrow_downward_rounded, size: 20, color: DeckPalette.inkMuted),
        ),
        _DiagramBox(
          title: '1. Event(author: agent, content: Thought / FunctionCall)',
          subtitle: 'LLM 중간 생각(Thought)과 Tool 호출 요청을 스트림으로 바로 전달',
        ),
        Center(
          child: Icon(Icons.arrow_downward_rounded, size: 20, color: DeckPalette.inkMuted),
        ),
        _DiagramBox(
          title: '2. Event(actions: EventActions(stateDelta, escalate))',
          subtitle: 'Tool 실행 결과 기록 · stateDelta 상태 반영 · 루프/위임 제어',
        ),
        Center(
          child: Icon(Icons.arrow_downward_rounded, size: 20, color: DeckPalette.inkMuted),
        ),
        _DiagramBox(
          title: '3. Stream<Event> -> Flutter UI (AdkChatView)',
          subtitle: 'FinalText 도착 시 응답 완료 및 Session 저장 확정',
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
  });

  final String title;
  final String code;
  final double fontSize;
  final List<int> highlightLines;
  final String? beatNote;
  final VoidCallback? onRun;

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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
                    style: DeckText.mono(
                      12.5,
                      color: const Color(0xFFCBD5E1),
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
                              12.0,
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
            padding: const EdgeInsets.symmetric(vertical: 10),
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
                  ),
              ],
            ),
          ),
          if (beatNote != null)
            Container(
              padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
              decoration: const BoxDecoration(
                color: Color(0xFF1A2438),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(11)),
                border: Border(top: BorderSide(color: Color(0xFF2B364B))),
              ),
              child: Text(
                beatNote!,
                style: DeckText.body(
                  15.5,
                  color: const Color(0xFF93C5FD),
                  weight: FontWeight.w500,
                  height: 1.35,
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
  });

  final int lineNumber;
  final String line;
  final double fontSize;
  final bool highlighted;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final baseStyle = DeckText.mono(
      fontSize,
      color: const Color(0xFFF1F5F9),
      weight: FontWeight.w400,
      letterSpacing: 0.0,
      height: 1.48,
    );

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: dimmed ? 0.38 : 1.0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 1),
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
  r'''//.*$|'[^']*'|"[^"]*"|\b(?:final|await|for|in|async|return|const|var)\b|\b(?:Agent|SequentialAgent|ParallelAgent|LoopAgent|Workflow|InMemoryRunner|FunctionTool|OpenApiToolset|McpToolset|RemoteA2aAgent|StreamableHTTPConnectionParams|Gemini|Content|Edge|JoinNode|Event|Stream|EventActions|Session|InvocationContext)\b''',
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
