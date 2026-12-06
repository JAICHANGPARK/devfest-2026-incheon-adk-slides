import 'demo_scenarios.dart';
import 'devfest_timetable_catalog.dart';
import 'web_search_tool.dart';

/// Offline routing decision for a user's prompt on [DemoScenarioId.streamSingle].
class OfflineStreamPlan {
  const OfflineStreamPlan({
    required this.thoughtText,
    this.toolToCall,
    this.toolArgs = const <String, Object?>{},
    this.directMarkdownResponse,
  });

  final String? toolToCall;
  final Map<String, Object?> toolArgs;
  final String thoughtText;
  final String? directMarkdownResponse;
}

/// Inspects [prompt] for [DemoScenarioId.localLlm] so simple identity or
/// general questions answer directly without calling `web_search`, while local,
/// fresh, or search queries invoke `web_search`.
OfflineStreamPlan buildOfflineLocalLlmPlan(
  String prompt, {
  required String localModel,
}) {
  final q = prompt.trim();
  final lower = q.toLowerCase();

  bool matchesAny(List<String> keywords) =>
      keywords.any((kw) => lower.contains(kw));

  final needsWebSearch = matchesAny(const <String>[
    '검색',
    '찾아',
    '맛집',
    '젤라또',
    '카페',
    '식당',
    '근처',
    '추천',
    '날씨',
    '최신',
    '릴리즈',
    '버전',
    '뉴스',
    'pub.dev',
    '조회',
    'search',
    'find',
    'latest',
    'release',
    'weather',
  ]);

  if (isDevfestTimetableQuery(q)) {
    return OfflineStreamPlan(
      toolToCall: 'get_devfest_session_info',
      toolArgs: <String, Object?>{'query': q},
      thoughtText:
          '[Gemma 4 · $localModel] GDG DevFest 2026 인천 타임테이블 조회가 필요해 get_devfest_session_info 도구를 호출합니다.',
    );
  }

  if (!needsWebSearch &&
      (matchesAny(const <String>[
            '이름',
            '누구',
            '소개',
            '안녕',
            '하이',
            '정체',
            '뭐하는',
            'who are',
            'hello',
            'hi',
          ]) ||
          q.length <= 60)) {
    return OfflineStreamPlan(
      thoughtText:
          '[Gemma 4 · $localModel] 외부 검색이 필요 없는 질문입니다. 도구 호출 없이 직접 답변합니다.',
      directMarkdownResponse: '''### 안녕하세요, 로컬 에이전트 `gemma_dash`입니다
저는 **LM Studio / Ollama (`$localModel`)** 위에서 실행 중인 ADK Dart 에이전트입니다.

- **직접 응답**: `"이름이 무엇인가요?"` 같은 일반 대화·자기소개·코드 설명에는 `web_search`를 호출하지 않고 바로 답변합니다.
- **실시간 웹 검색**: `"인천 송도 근처 맛있는 젤라또 집 찾아줘"`나 `"최신 Flutter 릴리즈 요약"`처럼 외부·최신 정보가 필요한 질문에만 `web_search` 도구를 자동 호출합니다.''',
    );
  }

  return OfflineStreamPlan(
    toolToCall: 'web_search',
    toolArgs: <String, Object?>{'query': q},
    thoughtText:
        '[Gemma 4 · $localModel] 최신·외부 정보가 필요해 web_search 도구를 호출합니다.',
  );
}

/// Inspects [prompt] so the built-in offline runner answers the actual user
/// question instead of blindly returning the canned Session 3 response.
OfflineStreamPlan buildOfflineStreamSinglePlan(String prompt) {
  final q = prompt.trim();
  final lower = q.toLowerCase();

  bool matchesAny(List<String> keywords) =>
      keywords.any((kw) => lower.contains(kw));

  if (matchesAny(const <String>[
    '카운터',
    '몇 번',
    'count',
    '버튼',
  ])) {
    return const OfflineStreamPlan(
      toolToCall: 'get_counter_state',
      toolArgs: <String, Object?>{},
      thoughtText: '인앱 카운터 상태를 확인하기 위해 get_counter_state FunctionTool을 호출합니다.',
    );
  }

  if (matchesAny(const <String>[
        '누구',
        '소개',
        '안녕',
        '하이',
        '이름',
        '정체',
        '뭐하는',
        'who are',
        'hello',
        'hi',
      ]) &&
      !isDevfestTimetableQuery(q)) {
    return OfflineStreamPlan(
      thoughtText: '질문("$q")은 에이전트 소개 요청입니다. 도구 호출 없이 직접 답변합니다.',
      directMarkdownResponse: '''### 안녕하세요, `stream_dash` 에이전트입니다
저는 **GDG DevFest 2026 인천** 발표 앱 안에서 실행 중인 **ADK Dart (`adk_dart`)** 기본 에이전트입니다.

- **핵심 역할**: 사용자 질문을 받아 필요한 `FunctionTool`을 호출하고, `Stream<Event>`로 사고 과정과 결과를 실시간 전달합니다.
- **사용 가능한 도구**: `get_counter_state` (인앱 카운터 상태) · `get_devfest_session_info` (세션 일정 조회) · `get_incheon_weather` (송도 실시간 날씨 조회)
- **질문 예시**: `"인천 송도 날씨 어때?"`, `"세션 3 시간과 연사 알려줘"`, `"ADK 2.0이 뭐가 달라졌어?"`''',
    );
  }

  if (matchesAny(const <String>['날씨', '기온', '온도', 'weather']) ||
      (lower.contains('송도') && !isDevfestTimetableQuery(q))) {
    return const OfflineStreamPlan(
      toolToCall: 'get_incheon_weather',
      toolArgs: <String, Object?>{'city': '인천 송도'},
      thoughtText: '날씨 정보가 필요해 get_incheon_weather FunctionTool을 호출합니다.',
    );
  }

  if (isDevfestTimetableQuery(q) ||
      matchesAny(const <String>[
        '세션',
        'devfest',
        '발표',
        '일정',
        '시간',
        '장소',
        '연사',
        '박제창',
        '요약',
      ])) {
    return OfflineStreamPlan(
      toolToCall: 'get_devfest_session_info',
      toolArgs: <String, Object?>{'query': q},
      thoughtText:
          'DevFest 2026 인천 타임테이블 조회가 필요해 get_devfest_session_info FunctionTool을 호출합니다.',
    );
  }

  if (matchesAny(const <String>[
    'adk',
    'dart',
    'flutter',
    'mcp',
    'a2a',
    'workflow',
    '2.0',
    '에이전트',
    'agent',
    '패키지',
    '코드',
  ])) {
    return OfflineStreamPlan(
      thoughtText: '질문("$q")에 맞춰 ADK Dart 핵심 개념과 코드 예시를 Markdown으로 정리합니다.',
      directMarkdownResponse: '''### `$q` 에 대한 ADK Dart 안내
`adk_dart`는 별도의 Python/Node 백엔드 없이 **Dart / Flutter 앱 안에서 에이전트를 직접 실행**할 수 있는 Code-First 프레임워크입니다.

- **핵심 구성**: `Agent` (LLM 판단) · `FunctionTool` (Dart 함수 실행) · `SessionService` (대화/상태 관리) · `Runner` (`Stream<Event>` 실행 엔진)
- **ADK 2.0 확장**: `Workflow`, `FunctionNode`, `JoinNode`, `ReplayManager`로 그래프 제어와 중단 복원을 지원합니다.

```dart
final agent = Agent(
  name: 'assistant',
  model: Gemini(model: 'gemini-4-hydrogen'),
  instruction: '사용자 질문에 정확하고 간결하게 답하세요.',
);
```''',
    );
  }

  return OfflineStreamPlan(
    thoughtText: '질문("$q")을 확인했습니다. 오프라인 내장 러너로 컨텍스트에 맞춰 답변합니다.',
    directMarkdownResponse: '''### "$q" 에 대한 응답
현재 우측 상단 **설정(⚙️)**에 유효한 `GEMINI_API_KEY`가 없어 **내장 오프라인 러너(`RoleShowcaseLlm`)**가 동작 중입니다.

- **현재 시연 에이전트**: `stream_dash` (`InMemoryRunner` + `Stream<Event>` 파이프라인)
- **실제 자유 대화 테스트**: 우측 상단 ⚙️ 아이콘에서 `GEMINI_API_KEY`를 입력하면 모든 자유 질문에 실시간 Gemini 모델이 직접 응답합니다.
- **오프라인에서 바로 실행 가능한 질문**: `"세션 3 요약해줘"`, `"송도 날씨 알려줘"`, `"ADK 2.0 차이점이 뭐야?"`''',
  );
}

/// Formats tool outputs into clean, back-of-room readable Markdown.
String formatToolResultMarkdown(
  String toolName,
  Map<String, Object?> data,
) {
  return switch (toolName) {
    'get_counter_state' =>
      '현재 인앱 카운터는 **${data['count']}회** 눌렸습니다! `Flutter` 위젯 상태와 `adk_dart` 에이전트가 같은 Dart 메모리 안에서 `get_counter_state()` 도구로 즉시 상태를 공유합니다.',
    'get_incheon_weather' => '''### ${data['location']} 현재 날씨
- **기온**: `${data['tempC']}°C`
- **상태**: **${data['sky']}**
- **조회 출처**: `${data['source'] ?? 'open_meteo_live'}` (`get_incheon_weather` 도구 조회 결과)''',
    'query_openapi_catalog' => '''### OpenAPI 카탈로그 조회 완료
- **엔드포인트**: `${data['endpoints']}`
- **스키마 검증**: ${data['refStatus']}''',
    'call_remote_mcp' => '''### 원격 MCP 도구 연동 완료
- **전송 규격**: `${data['transport']}`
- **수신 도구 목록**: `${data['tools']}`''',
    'get_devfest_session_info' => formatDevfestTimetableMarkdown(data),
    'web_search' => formatWebSearchMarkdown(data),
    _ => '''### `$toolName` 실행 결과
- **데이터**: `${data.toString()}`''',
  };
}

/// Combines streamed per-agent buffers into clean Markdown without raw
/// `[agent_id]` bracketed log prefixes.
String formatFinalAnswerMarkdown(
  DemoScenarioId scenario,
  Map<String, StringBuffer> agentBuffers,
) {
  final nonEmpty = agentBuffers.entries
      .map((e) => (e.key, e.value.toString().trim()))
      .where((pair) => pair.$2.isNotEmpty)
      .toList();
  if (nonEmpty.isEmpty) return '';

  // Single-agent flows and sequential/loop chains expose the final stage's answer cleanly.
  if (scenario == DemoScenarioId.streamSingle ||
      scenario == DemoScenarioId.localLlm ||
      scenario == DemoScenarioId.toolsFoundry ||
      scenario == DemoScenarioId.sequential ||
      scenario == DemoScenarioId.loop ||
      nonEmpty.length == 1) {
    return nonEmpty.last.$2;
  }

  return nonEmpty.map((pair) => pair.$2).join('\n\n---\n\n');
}
