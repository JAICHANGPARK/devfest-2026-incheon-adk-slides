/// Typed speaker notes, action cues, pre-talk checklist, and Q&A bank
/// synchronized 1:1 with `docs/SPEAKER_SCRIPT.md` across all 63 slide beats.
library;

/// A single slide's presenter note entry.
class SpeakerNote {
  /// Creates a [SpeakerNote] for 1-based [page].
  const SpeakerNote({
    required this.page,
    required this.sectionLabel,
    required this.title,
    required this.durationLabel,
    required this.cue,
    required this.script,
    this.demoTip,
  });

  /// 1-based global slide page (`1..63`).
  final int page;

  /// Section label shown in the presenter header.
  final String sectionLabel;

  /// Slide headline.
  final String title;

  /// Recommended time budget (e.g. `40초`).
  final String durationLabel;

  /// Visual / stage action cue (`화면 / 동작`).
  final String cue;

  /// Full spoken presenter script (`발표 멘트`).
  final String script;

  /// Optional interactive demo reminder shown on live demo slides.
  final String? demoTip;

  /// Serializes this note to JSON for the dual-monitor browser presenter view.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'page': page,
    'sectionLabel': sectionLabel,
    'title': title,
    'durationLabel': durationLabel,
    'cue': cue,
    'script': script,
    if (demoTip != null) 'demoTip': demoTip,
  };
}

/// An expected Q&A pair for post-talk or mid-talk reference.
class QaItem {
  /// Creates a [QaItem] with [question] and [answer].
  const QaItem({required this.question, required this.answer});

  /// Expected audience question.
  final String question;

  /// Concise factual answer.
  final String answer;

  /// Serializes this Q&A item to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'question': question,
    'answer': answer,
  };
}

/// Returns the [SpeakerNote] for a 0-based global beat index (`0..53`),
/// clamped safely within range.
SpeakerNote speakerNoteForIndex(int globalBeatIndex) {
  final clamped = globalBeatIndex.clamp(0, kSpeakerNotes.length - 1);
  return kSpeakerNotes[clamped];
}

/// Pre-talk 1-minute stage checklist.
const List<String> kPreTalkChecklist = <String>[
  '네트워크 / API Key / 로컬 Gemma 4 / adk web: 라이브 Gemini 시연 시 L -> 설정(톱니)에서 GEMINI_API_KEY 확인. LM Studio(:1234)에 google/gemma-4-e4b-it 로드 후 27/77 스튜디오 "서버 확인" 점검, adk web(:8000) 시연 시 74/77 모니터에서 "연결 확인" 점검 (모두 미연결 시 로컬 InMemoryRunner 자동 폴백).',
  '초기 슬라이드 위치 · 입력 포커스 해제: 1 / 77 타이틀 확인 및 → / Space 동작 테스트. 채팅창·3D 폰·우주선 모니터 입력창 포커스 시 Esc 또는 빈 배경 클릭으로 포커스 해제 후 슬라이드 이동.',
  '발표자 노트 / 듀얼 모니터: N 키로 인앱 노트 토글, macOS 듀얼 모니터 서버(http://127.0.0.1:4848)를 노트북 브라우저에 띄워 두면 프로젝터 3D 화면이 깔끔하게 유지됨.',
  '해상도 / 폰트: 16:9 프로젝터(1920x1080 또는 전체화면) 권장. 좌측 카드와 우측 3D·라이브 패널이 겹치지 않고 뒷자리까지 선명하게 보임.',
];

/// Top 5 expected audience Q&A items.
const List<QaItem> kExpectedQa = <QaItem>[
  QaItem(
    question: 'Q1. Session, State, Memory, Runner를 한 번만 더 짧게 요약해 주실 수 있나요?',
    answer:
        'Agent는 설계도, Runner는 그 설계도를 실제로 돌리는 실행 엔진입니다. 실행되는 동안 대화방 이력은 Session.events에, 에이전트 간 공유 변수는 Session.state에 쌓이고, 끝난 세션을 memoryService.addSessionToMemory()로 저장해 다음 대화에서 searchMemory()로 회상합니다.',
  ),
  QaItem(
    question: 'Q2. adk_dart와 공식 Google ADK(Python) 간 호환성 수준은 어느 정도인가요?',
    answer:
        'adk_dart 2026.12.4 기준으로 공식 adk-python 2.16.0 스펙에 맞춰 포팅되어 있습니다. LlmAgent, Sequential/Parallel/LoopAgent, ADK 2.0 Workflow(DAG, JoinNode, RouteMap, ReplayManager), ManagedAgent, OpenAPIToolset(\$ref), FunctionTool VM 리플렉션 스키마 추론, McpToolset, 순수 Dart HttpA2aClient(JSON-RPC/SSE), GCS V4 Signer·RAG 업로드 등 순수 Dart 클라우드 클라이언트, adk eval(평가 지표 18개, 반복 집계 6가지), agent.dart 직접 실행(adk run/web), Web/WASM 호환 adk_core까지 동일 스펙으로 동작합니다.',
  ),
  QaItem(
    question: 'Q3. 모바일 앱 안에 API 키를 직접 넣으면 위험하지 않나요?',
    answer:
        '프로덕션 모바일 앱에서는 클라이언트에 키를 넣지 않고 프록시 백엔드/Firebase AI Logic을 통하거나, 서버에는 adk(Dart VM)를 띄우고 앱은 flutter_adk UI나 RemoteA2aAgent·MCP로 연결하며, 민감한 작업은 adk_litertlm 온디바이스로 분리하는 구성을 권장합니다.',
  ),
  QaItem(
    question: 'Q4. Gemini 외에 OpenAI, Claude, 로컬 Ollama 모델도 쓸 수 있나요?',
    answer:
        '네. adk_dart는 모델 중립 설계여서 Gemini, AnthropicLlm(Claude), LiteLlm(OpenAI · LM Studio · Ollama · Groq), adk_litertlm 중 Agent(model: ...) 한 줄만 바꾸면 됩니다.',
  ),
  QaItem(
    question: 'Q5. 언제 ParallelAgent를 쓰고, 언제 Workflow 2.0 DAG를 써야 하나요?',
    answer:
        '단순히 여러 작업을 동시에 돌려 합치는 수준이면 5줄짜리 ParallelAgent가 가장 간결합니다. 반대로 조건 분기(RouteMap), 특정 지점 합류(JoinNode), 실패 재시도(RetryConfig), 사람 승인 후 중단 지점부터 복원 재개(ReplayManager)가 필요하면 Workflow 2.0 DAG를 선택하시면 됩니다.',
  ),
];

/// Complete 63-page speaker script synchronized with `docs/SPEAKER_SCRIPT.md`.
const List<SpeakerNote> kSpeakerNotes = <SpeakerNote>[
  SpeakerNote(
    page: 1,
    sectionLabel: '00 시작하며',
    title: '타이틀: Dart와 Flutter로 끝내는 AI 에이전트 개발',
    durationLabel: '20초',
    cue: 'DevFest 2026 공식 발표 템플릿(7번 표지 레이아웃: Incheon · 2026 + GDG 프레임) 첫 화면. 청중 착석 대기.',
    script:
        '안녕하세요. 오늘 GDG DevFest 인천에서 "Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기"를 발표할 박제창입니다. 반갑습니다.\n\n지금까지 AI 에이전트 하면 Python 서버부터 띄우는 그림을 먼저 떠올리셨을 텐데요. 오늘은 Dart와 Flutter만으로 에이전트를 처음부터 끝까지 만들고 실행하는 방법을 실제 동작하는 발표 앱 위에서 보여드리겠습니다.',
  ),
  SpeakerNote(
    page: 2,
    sectionLabel: '00 시작하며',
    title: '연사자 소개',
    durationLabel: '20초',
    cue: '사진 · 약력 · LinkedIn QR 순차 등장.',
    script:
        '제 소개를 짧게 드리겠습니다. 저는 Dart와 Flutter 분야 Google Developer Expert(GDE)로 활동하고 있고, GDG Golang Korea와 Flutter Seoul 운영진으로 커뮤니티 활동을 하고 있습니다. 세션 관련 질문이나 네트워킹은 오른쪽 LinkedIn QR로 편하게 연결해 주세요.',
  ),
  SpeakerNote(
    page: 3,
    sectionLabel: '00 시작하며',
    title: 'AI Agent란? 일반 LLM과 무엇이 다를까요?',
    durationLabel: '40초',
    cue: '왼쪽 "일반 LLM (단발성 응답)" vs 오른쪽 "AI Agent (목표 달성 루프)" 비교 카드.',
    script:
        '먼저 개념부터 짚고 넘어가겠습니다. 우리가 흔히 쓰는 일반 LLM은 질문을 넣으면 텍스트를 한 번 생성하고 끝나는 단발성 구조입니다. 학습 시점 이후의 최신 사내 데이터도 모르고, 외부 API를 직접 실행하지도 못합니다.\n\n반면 AI 에이전트는 목표를 주면 LLM이 스스로 판단해서 필요한 Tool(함수나 API)을 호출하고, 그 결과를 받아 관찰한 뒤, 목표가 끝날 때까지 루프를 돕니다. 한 줄로 요약하면 LLM은 똑똑한 조언자고, Agent는 도구를 들고 직접 일하는 실행자입니다.',
  ),
  SpeakerNote(
    page: 4,
    sectionLabel: '00 시작하며',
    title: '나만의 에이전트, 왜 Agent SDK가 필요할까요?',
    durationLabel: '35초',
    cue: '상단 3개 도메인 카드 -> 중간 브릿지 -> 하단 SDK 3종 비교.',
    script:
        '실무에서는 도메인 특화 CS 에이전트, 코딩 에이전트, 리서치 워크플로우 에이전트 등 다양한 형태를 만들게 됩니다. 그런데 어떤 에이전트를 만들든 생각 -> 도구 실행 -> 세션 상태 -> 스트리밍 -> 에러 처리 루프는 매번 공통으로 들어갑니다.\n\n그래서 바닥부터 직접 짜지 않고 OpenAI Agents SDK, Claude Agent SDK, 그리고 오늘 다룰 Google의 ADK 같은 검증된 Agent SDK를 사용하게 됩니다.',
  ),
  SpeakerNote(
    page: 5,
    sectionLabel: '00 시작하며',
    title: '그런데 왜 ADK가 필요할까요?',
    durationLabel: '40초',
    cue: '왼쪽 "직접 LLM API를 호출할 때" vs 오른쪽 "ADK를 사용하면 (Code-First)".',
    script:
        '처음에는 REST API나 모델 SDK만 직접 호출해서 시작하지만, 프로덕션에 들어가면 네 가지 벽에 부딪힙니다. Function Call 파싱과 무한 루프 방지를 매번 구현해야 하고, 대화 기록과 상태가 흩어지고, 프롬프트가 수백 줄로 비대해져 테스트가 어려워집니다.\n\nADK는 검증된 Runner 실행 엔진, 스코프별 Session/State, 멀티 에이전트 분리 설계, 그리고 OpenAPI·MCP·A2A·adk eval 평가까지 코드 중심으로 한 번에 해결해 줍니다.',
  ),
  SpeakerNote(
    page: 6,
    sectionLabel: '00 시작하며',
    title: 'ADK (Agent Development Kit)란?',
    durationLabel: '30초',
    cue: '4개 박스(Agent -> Tool -> Session·State -> Runner·Event) 순차 등장.',
    script:
        '정리하면 ADK는 Code-First 오픈소스 AI 에이전트 프레임워크입니다. 거대한 프롬프트 한 덩어리에 모든 규칙을 넣는 대신, Agent, Tool, Session·State, Runner·Event라는 네 가지 코드 블록으로 조립해 테스트·평가·배포할 수 있습니다.',
  ),
  SpeakerNote(
    page: 7,
    sectionLabel: '00 시작하며',
    title: '왜 adk_dart를 직접 만들었나요?',
    durationLabel: '35초',
    cue: 'Python, JS/TS, Java, Kotlin, Go 공식 로고(공식 지원) vs Dart/Flutter 로고(미지원 물결선).',
    script:
        '그런데 ADK 공식 사이트에 가보면 Python, JS/TS, Java, Kotlin, Go SDK는 공식 지원하는데, Dart와 Flutter용 패키지만 빠져 있었습니다.\n\n그래서 ADK 스펙과 아키텍처를 그대로 따르는 Dart 버전을 직접 구현한 것이 바로 adk_dart입니다.',
  ),
  SpeakerNote(
    page: 8,
    sectionLabel: '00 시작하며',
    title: '오늘 살펴볼 내용',
    durationLabel: '20초',
    cue: '3개 요약 카드 (01 핵심 아키텍처, 02 멀티 에이전트, 03 연동 · 평가 · Flutter).',
    script:
        '오늘 순서는 크게 세 파트입니다. 먼저 핵심 아키텍처와 5개 패키지 구성, 두 번째로 순차·병렬·루프와 ADK 2.0 워크플로우, 마지막으로 Tool·MCP·A2A 연동, adk eval 정량 평가, 그리고 Flutter 멀티플랫폼 전략을 살펴보겠습니다.',
  ),
  SpeakerNote(
    page: 9,
    sectionLabel: '00 시작하며',
    title: '3D 노트북 줌아웃 & 송도 ADK 시티 전경 공개',
    durationLabel: '20초',
    cue: '카메라가 노트북 화면에서 빠져나와 루프탑 카페와 도시 전경이 펼쳐짐 (3.2초 비행).',
    script:
        '사실 지금 보고 계신 이 발표 앱 자체가 Flutter 3D와 실제 adk_dart 런타임 위에서 돌아가고 있습니다. 이제 도시 안의 ADK 회의실로 들어가서 핵심 블록 네 가지를 아주 쉽게 풀어서 살펴보겠습니다.',
  ),
  SpeakerNote(
    page: 10,
    sectionLabel: '00 ADK 핵심 구조',
    title: '01 Agent · LLM 판단과 실행 흐름의 기본 단위',
    durationLabel: '50초',
    cue: '회의실 모니터 01 Agent.',
    script:
        '첫 번째는 Agent입니다. ADK에서는 모든 에이전트가 BaseAgent라는 공통 인터페이스를 구현합니다.\n\n그 아래 두 갈래가 있는데, 모델이 문맥을 보고 판단해 도구를 부르는 LlmAgent, 그리고 정해진 순서대로 흐름을 제어하는 Sequential, Parallel, Loop, Workflow DAG가 있습니다. 즉 Agent는 "누가 어떤 지시문과 도구를 갖고 일할지"를 선언한 단위입니다.',
  ),
  SpeakerNote(
    page: 11,
    sectionLabel: '00 ADK 핵심 구조',
    title: '02 Tool · 외부 함수 · API · MCP 연결 인터페이스',
    durationLabel: '50초',
    cue: '모니터 전환 02 Tool.',
    script:
        '두 번째는 Tool입니다. 핵심 원칙은 LLM이 함수를 직접 실행하지 않는다는 점입니다.\n\nDart VM에서는 FunctionTool(func: ...)만으로 조건부 리플렉션이 파라미터 스키마를 자동 추론하고, Flutter·Web에서는 FunctionDeclaration 스키마를 명시하거나 OpenAPI YAML의 \$ref를 파싱하는 OpenAPIToolset, 또는 McpToolset을 등록해 JSON Schema만 모델에게 전달합니다. 모델이 "이 인자로 함수 불러줘" 하고 요청(FunctionCall)을 내면 실제 실행은 우리 Dart 코드가 처리해 안전하게 결과만 돌려줍니다.',
  ),
  SpeakerNote(
    page: 12,
    sectionLabel: '00 ADK 핵심 구조',
    title: '03 Session · State · Memory · 기억의 3단계 구조',
    durationLabel: '1분 15초',
    cue: '모니터 전환 03 Session · Memory. 왼쪽 3계층 다이어그램 + 오른쪽 예시 코드(adk_session_memory.dart) 짚어주기.',
    script:
        '여기서 처음 ADK를 접할 때 가장 많이 헷갈리시는 부분이 Session, State, Memory 차이입니다. 일상 비유로 3가지를 딱 구분해 드리겠습니다.\n\n첫째, Session은 "이번 채팅방 대화 기록"입니다. 오늘 사용자가 들어와서 나눈 질문·생각·Tool 호출 내역을 events 리스트로 순서대로 쌓아둡니다.\n\n둘째, State는 에이전트끼리 함께 쓰는 "공용 메모장"입니다. 장바구니 목록이나 outputKey 결과 같은 작업 변수를 담는데, 키 접두사로 수명을 나눕니다. 접두사가 없으면 이번 채팅방 전용, user:를 붙이면 같은 사용자의 모든 채팅방에서 유지, app:은 앱 전체 설정, temp:는 이번 턴만 쓰고 버립니다.\n\n셋째, Memory는 과거 채팅방까지 찾아보는 "장기 기억 서랍"입니다. 채팅이 끝나면 memoryService.addSessionToMemory(session)으로 넣어두고, 다음 날 새 채팅방에서 "이 사람 저번에 무슨 트랙 관심 있었지?" 할 때 searchMemory()로 꺼내 씁니다.',
  ),
  SpeakerNote(
    page: 13,
    sectionLabel: '00 ADK 핵심 구조',
    title: '04 Runner · Event · 설계도(Agent)를 돌리는 실행 엔진',
    durationLabel: '1분 05초',
    cue: '모니터 전환 04 Runner · Event. 다이어그램(Agent(설계도) + Services(저장소) -> Runner(실행 엔진) -> Stream<Event>) 짚어주기.',
    script:
        '그렇다면 Runner는 도대체 왜 따로 있고 어떻게 쓸까요?\n\n아주 간단합니다. Agent가 음식 레시피(설계도)라면, Runner는 그 레시피에 재료(Session·Memory·Artifact·Plugins)를 넣고 실제로 조리해 주는 실행 엔진(주방)입니다.\n\n왜 agent.run()으로 바로 실행하지 않고 Runner를 둘까요? 로직과 인프라를 분리하기 위해서입니다. 개발 중에는 InMemoryRunner(agent: planner, autoCreateSession: true)로 가볍게 테스트하다가, 운영 서버에 올릴 때는 Runner(agent: planner, sessionService: dbSession, memoryService: memory, artifactService: artifacts, plugins: [LoggingPlugin()])처럼 에이전트 코드는 한 줄도 안 고치고 저장소와 플러그인만 갈아끼울 수 있습니다.\n\n특히 중요한 건 Yield -> Commit -> Resume 양방향 루프입니다. Agent가 Event를 yield하고 잠시 멈추면 Runner가 먼저 Session·stateDelta·Artifact를 저장소에 확정 커밋한 뒤에야 Agent의 다음 줄을 재개하므로 상태 꼬임이 없습니다. 또한 RunConfig로 StreamingMode.sse와 maxLlmCalls 무한 루프 가드레일까지 한곳에서 제어합니다.',
  ),
  SpeakerNote(
    page: 14,
    sectionLabel: '01 왜 Dart인가',
    title: 'Flutter 앱에 AI 에이전트 붙이기: Before & After',
    durationLabel: '1분 10초',
    cue: '회의실 밖으로 나와 why_adk_dart 3D 게이트 앞 이동. 우측 3D 공간에 직접 배치된 3D 스마트폰 위젯(WidgetComponent · 카운터 앱 / ADK 챗봇) 시연.',
    script:
        '이제 회의실 밖으로 나와 왜 Dart에서 ADK를 쓰는지 Before & After로 보겠습니다.\n\n왼쪽 Before처럼 기존에는 Flutter UI 뒤에 Python이나 Node 서버를 따로 띄워야 했고, 그 사이 HTTP 직렬화와 스트리밍 프록시를 매번 맞춰야 했습니다. 우측 하단 "Before 폰 가까이 보기"로 당겨 보면 실제 REST 요청·응답 왕복 지연을 확인할 수 있습니다.\n\n반면 오른쪽 After를 보시면, 3D 공간 안에 실제 클릭 가능한 Flutter 스마트폰 위젯이 들어가 있습니다. "3D 폰 가까이 보기"로 당겨서 제가 직접 + 버튼을 누르면 3D 씬 안의 스마트폰과 Dash가 같이 반응하고, 하단 ADK 챗봇 탭에서 "현재 카운터 몇 번 눌렀어?"나 "세션 3 요약해줘"라고 물으면 별도 서버 없이 앱 내부 adk_dart가 바로 응답하며 3D 화면 안의 텍스트도 그대로 드래그해 복사할 수 있습니다.',
    demoTip: '우측 하단 [Before 폰 가까이 보기]로 REST 왕복 확인 -> [3D 폰 가까이 보기] 클릭 -> 카운터 + 버튼 2번 클릭 -> [ADK 챗봇] 탭 프리셋 클릭 -> 완료 후 Esc로 입력 포커스 해제!',
  ),
  SpeakerNote(
    page: 15,
    sectionLabel: '01 왜 Dart인가',
    title: 'ADK Dart 패키지 구성 · 의존성 구조',
    durationLabel: '45초',
    cue: '5개 패키지 파빌리온 광장 (Beat 1).',
    script:
        '생태계는 역할별로 5개 패키지로 모듈화되어 있습니다. 가운데 adk_dart 코어 엔진이 MCP 트랜스포트 패키지인 adk_mcp를 내장하고, 그 위에서 agent.dart 직접 실행 브리지와 Gemini 4 템플릿을 제공하는 CLI 도구 adk, material_ui·Web/WASM 호환 adk_core 기반 Flutter 키트 flutter_adk, 순수 Dart litertlm_dart 기반으로 Flutter 의존성을 제거한 온디바이스 패키지 adk_litertlm이 올라가는 구조입니다.',
  ),
  SpeakerNote(
    page: 16,
    sectionLabel: '01 왜 Dart인가',
    title: '패키지별 선택 기준 & 설치 명령',
    durationLabel: '35초',
    cue: '5개 패키지 클로즈업 (Beat 2).',
    script:
        '터미널 CLI(adk create, adk run, adk web, adk api_server, adk eval, adk deploy)나 서버 백엔드면 adk·adk_dart, Flutter 앱이면 flutter_adk, MCP 클라이언트(Streamable HTTP · VM Stdio)만 독립으로 쓰실 땐 adk_mcp만 선택해 바로 pub add 하시면 됩니다.',
  ),
  SpeakerNote(
    page: 17,
    sectionLabel: '02 기본 동작 원리',
    title: 'ADK 실행 루프 · 1단계 User 입력 ("세션 3 알려줘")',
    durationLabel: '40초',
    cue: 'Event Highway 1번 게이트. 파란 데이터 흐름 배너와 코드 확인.',
    script:
        '실제로 사용자가 "세션 3 알려줘"라고 입력했을 때 내부 5단계가 어떻게 도는지 보겠습니다.\n\n1단계는 User 입력을 Content.userText("세션 3 알려줘") 객체로 감싸 runner.runAsync() 스트림을 여는 단계입니다. 아직 LLM을 부르기 전이고 Runner에게 실행 요청을 전달한 상태입니다.',
  ),
  SpeakerNote(
    page: 18,
    sectionLabel: '02 기본 동작 원리',
    title: 'ADK 실행 루프 · 2단계 Runner 세션 복원',
    durationLabel: '35초',
    cue: 'Beat 2 (2. Runner · 세션 복원).',
    script:
        '2단계에서는 Runner가 sessionService.getSession()을 호출해 이전 대화 events와 user:lang 같은 스코프별 상태(state)를 복원합니다.\n\n이어서 새 사용자 메시지를 appendEvent()로 세션에 기록한 뒤, 에이전트 트리·Session·Memory·ArtifactService·Plugins·RunConfig(StreamingMode, maxLlmCalls)를 하나의 InvocationContext로 묶어 전달합니다. 이후 Agent가 Event를 yield할 때마다 Runner가 먼저 커밋한 뒤 재개(Yield -> Commit -> Resume)하므로 멀티턴과 툴 루프에서도 맥락과 상태가 안전하게 유지됩니다.',
  ),
  SpeakerNote(
    page: 19,
    sectionLabel: '02 기본 동작 원리',
    title: 'ADK 실행 루프 · 3단계 Agent LLM 추론',
    durationLabel: '40초',
    cue: 'Beat 3 (3. Agent · LLM 추론).',
    script:
        '3단계에서는 LlmAgent가 beforeModelCallback 가드레일을 거쳐 지시문·대화 이력·Tool 스키마를 LlmRequest로 조립해 모델을 호출합니다. 모델은 세션 3 정보를 지어내는 대신 FunctionCall("get_session_info", {"id": 3})을 반환합니다.',
  ),
  SpeakerNote(
    page: 20,
    sectionLabel: '02 기본 동작 원리',
    title: 'ADK 실행 루프 · 4단계 Tool 직접 실행 & 재루프',
    durationLabel: '45초',
    cue: 'Beat 4 (4. Tool · 실행 · 재루프).',
    script:
        '4단계에서 beforeToolCallback 검증 후 실제 Dart 함수 tool.run(args: call.args, toolContext: toolCtx)가 실행됩니다. 반환된 {"room": "104호", "time": "15:10"} 데이터를 Part.fromFunctionResponse로 기록한 뒤, 다시 3단계 LLM으로 루프를 돌아 최신 데이터 기반의 최종 답변을 생성합니다.',
  ),
  SpeakerNote(
    page: 21,
    sectionLabel: '02 기본 동작 원리',
    title: 'ADK 실행 루프 · 5단계 Event 커밋 & UI 스트림',
    durationLabel: '35초',
    cue: 'Beat 5 (5. Event · 커밋 · 스트림).',
    script:
        '마지막 5단계에서는 생각(Thought), 툴 호출(FunctionCall), 결과(FunctionResponse), 최종 텍스트(FinalText)가 실시간 Stream<Event>로 Flutter UI에 흘러가고, 확정된 actions.stateDelta는 세션 저장소에 커밋됩니다.',
  ),
  SpeakerNote(
    page: 22,
    sectionLabel: '02 기본 동작 원리',
    title: '가장 기본적인 에이전트 코드 · Agent 선언',
    durationLabel: '40초',
    cue: 'first_agent.dart 1~6줄 강조 (model, 도메인 맞춤 instruction, FunctionTool).',
    script:
        '이 전체 흐름을 코드로 보면 15줄 남짓입니다. 위쪽 1~6줄에서 Agent를 선언할 때는 딱 세 가지만 적으면 됩니다.\n\n첫째 model에 Gemini(...)를 넣고, 둘째 instruction에 도메인 규칙과 한국어 출력 지침을 적고, 셋째 tools에 Dart 함수 getSessionInfo를 FunctionTool로 감싸 등록하면 선언이 끝납니다.',
  ),
  SpeakerNote(
    page: 23,
    sectionLabel: '02 기본 동작 원리',
    title: '가장 기본적인 에이전트 코드 · Runner 구독',
    durationLabel: '30초',
    cue: 'first_agent.dart 7~15줄 강조 (InMemoryRunner(..., autoCreateSession: true), await for).',
    script:
        '그 아래에서 InMemoryRunner(agent: agent, autoCreateSession: true)를 만들고 await for (final event in runner.runAsync(...))로 스트림을 구독하기만 하면 됩니다. 최신 adk_dart에서는 autoCreateSession 기본값이 false이므로 간단 데모에서는 true를 명시합니다.',
  ),
  SpeakerNote(
    page: 24,
    sectionLabel: '02 기본 동작 원리',
    title: '라이브 데모 1 · stream_dash 실시간 실행 (R / L)',
    durationLabel: '1분 00초',
    cue: '우측 flutter_adk 라이브 러너 패널 열림. 실행 클릭해 Thought -> FunctionCall -> FunctionResponse -> Markdown 최종 응답 스트리밍 및 3D stream_dash 반응 확인.',
    script:
        '바로 실행해 보겠습니다. 오른쪽 라이브 러너에서 사용자 입력을 받아 추론하고, get_devfest_session_info 툴을 호출해 실제 JSON을 받은 뒤 아래 Markdown 최종 응답까지 실시간으로 그려집니다.\n\n입력창에 "너는 누구인가요?"처럼 다른 질문을 넣으면 불필요하게 세션 툴을 부르지 않고 질문 의도에 맞춰 응답을 Markdown으로 돌려줍니다.',
    demoTip: 'R 키로 실행 후 채팅창에 직접 질문 시 Esc 또는 빈 배경 클릭으로 포커스를 해제해야 다음 슬라이드로 넘어갑니다.',
  ),
  SpeakerNote(
    page: 25,
    sectionLabel: '02 기본 동작 원리',
    title: '로컬 LLM · 온프레미스 데이터 센터 진입 & 모델·툴 선언 (1/2)',
    durationLabel: '30초',
    cue: '카메라가 ADK City 서쪽 3D 데이터 센터 서버실 내부로 진입하며 중앙 워크스테이션 노트북이 물리적으로 열림 (lm_studio_gemma4.dart 1/2).',
    script:
        '이번에는 사내 온프레미스 데이터 센터 서버실 안으로 들어가 보겠습니다. 많이 묻는 질문이 "클라우드 API 키 없이 로컬 Gemma 4를 쓰면서 웹 검색 같은 도구도 붙일 수 있나요?"입니다.\n\n코드 변화는 단 1줄입니다. Gemini(...) 대신 LiteLlm(model: "google/gemma-4-e4b-it", baseUrl: "http://localhost:1234/v1")로 교체하고, ADK의 내장 GoogleSearchTool은 Gemini 전용이므로 Dart FunctionTool(name: "web_search")를 그대로 정의해 주면 됩니다.',
  ),
  SpeakerNote(
    page: 26,
    sectionLabel: '02 기본 동작 원리',
    title: '로컬 LLM · Agent & InMemoryRunner 연결 코드 (2/2)',
    durationLabel: '25초',
    cue: 'lm_studio_gemma4.dart 2/2 (Agent + InMemoryRunner + runner.runAsync). 필요 시 R 키 실행.',
    script:
        '이어서 방금 선언한 localModel과 webSearchTool을 Agent에 넣고 InMemoryRunner로 실행하는 부분은 클라우드 Gemini와 100% 동일합니다.\n\n즉, 모델만 LiteLlm으로 갈아끼우면 세션·툴 호출·스트리밍 파이프라인 코드를 한 줄도 바꿀 필요가 없습니다. 이제 다음 장표에서 열려 있는 3D 노트북 화면 안으로 들어가 보겠습니다.',
  ),
  SpeakerNote(
    page: 27,
    sectionLabel: '02 기본 동작 원리',
    title: '로컬 LLM · 전체화면 LM Studio + Gemma 4 + 웹 검색 라이브 데모',
    durationLabel: '55초',
    cue: '열려 있는 데이터 센터 노트북 화면 전체로 줌인되며 전체 화면 Local ADK Studio (LocalLlmStudioView) 전환. 서버 확인 후 상단 2개 프리셋 순서대로 비교 시연.',
    script:
        '방금 열린 데이터 센터 노트북 화면 전체로 들어가 실제 앱을 실행해 보겠습니다. 왼쪽에서 LM Studio(:1234)와 google/gemma-4-e4b-it를 선택하고 서버 확인을 누르면 현재 로드된 로컬 모델을 바로 인식합니다.\n\n먼저 "이름이 무엇인가요?" 프리셋을 누르면 불필요한 검색 툴 없이 모델이 바로 답하고, 이어서 "인천 송도 근처 맛있는 젤라또 집 찾아줘"를 누르면 로컬 Gemma 4가 스스로 web_search 툴(FunctionCall)을 호출해 최신 맛집 정보를 찾아 깔끔한 한국어 Markdown으로 요약해 줍니다. 다음 슬라이드로 넘기면 다시 데이터 센터 밖으로 부드럽게 빠져나옵니다.',
    demoTip: '[서버 확인] 클릭 -> 프리셋 1("이름이 무엇인가요?") -> 프리셋 2("인천 송도 근처 맛있는 젤라또 집 찾아줘") 순서로 시연!',
  ),
  SpeakerNote(
    page: 28,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: '1) SequentialAgent · 1단계 조사 (scout_dash)',
    durationLabel: '30초',
    cue: 'Sequential 구역 1번 Dash (scout_dash).',
    script:
        '기능이 많아지면 프롬프트 하나에 다 넣기 어렵습니다. 정확도와 테스트 가능성을 높이기 위해 역할별로 쪼개는 첫 번째 패턴은 SequentialAgent입니다.\n\n먼저 scout_dash가 Tool을 호출해 도메인 자료와 핵심 키워드를 조사하고, outputKey를 통해 결과를 Session State에 자동으로 기록합니다.',
  ),
  SpeakerNote(
    page: 29,
    sectionLabel: '03 멀티 에이전트',
    title: 'SequentialAgent · 1단계 scout_dash 코드',
    durationLabel: '15초',
    cue: 'SequentialAgent 코드 카드 열림. 1·4번 줄(SequentialAgent, scout_dash) 하이라이트.',
    script:
        '코드에서 보시는 것처럼 `SequentialAgent`의 `subAgents` 첫 번째 항목으로 `scout_dash`를 등록합니다. 여기서 실행한 Tool 결과는 같은 Session State에 자동으로 쌓입니다.',
  ),
  SpeakerNote(
    page: 30,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: 'SequentialAgent · 2단계 작성 (writer_dash)',
    durationLabel: '25초',
    cue: '2번 Dash (writer_dash) 이동.',
    script:
        '두 번째 writer_dash는 별도 JSON 파싱이나 HTTP 왕복 없이 동일한 Session 히스토리와 State를 그대로 이어받습니다.\n\ninstruction 템플릿에 앞 단계의 outputKey 변수를 바로 주입할 수 있어서, writer_dash는 오직 초안 작성에만 집중하면 됩니다.',
  ),
  SpeakerNote(
    page: 31,
    sectionLabel: '03 멀티 에이전트',
    title: 'SequentialAgent · 2단계 writer_dash 코드',
    durationLabel: '15초',
    cue: '코드 카드 1·5번 줄(writer_dash) 하이라이트.',
    script:
        '두 번째 `writer_dash`는 앞 단계의 Session 기록과 State를 별도 직렬화 없이 그대로 넘겨받아 초안을 작성합니다.',
  ),
  SpeakerNote(
    page: 32,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: 'SequentialAgent · 3단계 검수 & 언제 쓰나요?',
    durationLabel: '35초',
    cue: '3번 Dash (reviewer_dash) 이동. 카드 하단 "언제 쓰나요?" 확인.',
    script:
        '마지막 reviewer_dash가 기술적 오류나 누락 사항을 검수해 최종 응답을 발행합니다. 각 단계의 발화자가 Event.author(scout_dash -> writer_dash -> reviewer_dash)로 깔끔하게 분리되므로 어느 단계에서 문제가 생겼는지 바로 추적할 수 있습니다.\n\nSequentialAgent는 언제 쓰나요? 자료 조사 -> 초안 작성 -> 검수, 주문 조회 -> 환불 승인 -> 안내 발송처럼 앞 단계 결과가 다음 단계 입력이 되는 순서 고정 작업에 적합합니다.',
  ),
  SpeakerNote(
    page: 33,
    sectionLabel: '03 멀티 에이전트',
    title: 'SequentialAgent · 3단계 reviewer_dash 코드 & 실행',
    durationLabel: '25초',
    cue: '코드 카드 1·6·8번 줄(reviewer_dash, State 승계) 하이라이트. 필요 시 R로 라이브 데모 실행.',
    demoTip: 'R 키로 SequentialAgent를 실행하면 scout -> writer -> reviewer 순서로 3D Dash들이 릴레이하는 모습을 볼 수 있습니다.',
    script:
        '마지막 `reviewer_dash`가 검수를 마치고 최종 이벤트를 방출합니다. 단 8줄 선언만으로 순차 파이프라인이 완성됩니다.',
  ),
  SpeakerNote(
    page: 34,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: '2) ParallelAgent · 1단계 독립 브랜치 동시 실행',
    durationLabel: '25초',
    cue: 'Parallel 구역 1번 게이트.',
    script:
        '두 번째 패턴은 ParallelAgent입니다. 서로 의존성이 없는 리서치 작업을 순차로 돌리면 응답 대기 시간만 계속 늘어납니다.\n\nParallelAgent는 각 subAgent마다 격리된 InvocationContext 브랜치를 열어 동시에 출발시키므로, 병렬 실행 중에도 서로의 State가 덮어쓰이지 않습니다.',
  ),
  SpeakerNote(
    page: 35,
    sectionLabel: '03 멀티 에이전트',
    title: 'ParallelAgent · 1단계 팬아웃 선언 코드',
    durationLabel: '15초',
    cue: 'ParallelAgent 코드 카드 열림. 1~3번 줄(ParallelAgent 선언) 하이라이트.',
    script:
        '`ParallelAgent`로 여러 독립 에이전트를 `subAgents` 리스트에 묶어 동시에 팬아웃 실행할 수 있습니다.',
  ),
  SpeakerNote(
    page: 36,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: 'ParallelAgent · 2단계 3갈래 동시 탐색 (web / repo / docs)',
    durationLabel: '25초',
    cue: '나란히 선 web_dash, repo_dash, docs_dash 포커스.',
    script:
        'web_dash, repo_dash, docs_dash가 각자 웹, 저장소, 문서를 동시에 조회하며 독립적으로 Tool을 호출하고 중간 Event를 만듭니다.\n\n세 작업을 합산한 시간이 아니라 가장 오래 걸리는 브랜치 하나의 시간만큼만 기다리면 되므로 체감 속도가 크게 빨라집니다.',
  ),
  SpeakerNote(
    page: 37,
    sectionLabel: '03 멀티 에이전트',
    title: 'ParallelAgent · 2단계 3갈래 병렬 워커 코드',
    durationLabel: '15초',
    cue: '코드 카드 4~6번 줄(web_dash, repo_dash, docs_dash) 하이라이트.',
    script:
        '하이라이트된 `web_dash`, `repo_dash`, `docs_dash` 세 에이전트가 각각 독립 브랜치에서 동시에 문서를 탐색합니다.',
  ),
  SpeakerNote(
    page: 38,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: 'ParallelAgent · 3단계 스트림 병합 & 언제 쓰나요?',
    durationLabel: '35초',
    cue: '합류 게이트 이동. "언제 쓰나요?" 강조.',
    script:
        '각 브랜치에서 도착하는 이벤트는 순서대로 하나의 Stream<Event>로 병합되어 UI로 바로 스트리밍되고, 실무에서는 이 ParallelAgent를 SequentialAgent 안에 넣어 다음 에이전트가 3갈래 결과를 종합 리포트로 묶도록 구성합니다.\n\nParallelAgent는 언제 쓰나요? 웹·DB·문서 동시 검색, 다국어 동시 번역, 여러 후보안을 한꺼번에 생성해 비교하는 등 독립 작업의 응답 속도를 줄일 때 유용합니다.',
  ),
  SpeakerNote(
    page: 39,
    sectionLabel: '03 멀티 에이전트',
    title: 'ParallelAgent · 3단계 스트림 병합 코드 & 실행',
    durationLabel: '25초',
    cue: '코드 카드 9~11번 줄(Stream 병합) 하이라이트. 필요 시 R로 라이브 데모 실행.',
    demoTip: 'R 키로 ParallelAgent 3갈래 동시 실행을 시연할 수 있습니다.',
    script:
        '세 워커가 내보내는 `Stream<Event>`는 하나의 스트림으로 병합되어 `InMemoryRunner`가 실시간으로 수신합니다.',
  ),
  SpeakerNote(
    page: 40,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: '3) LoopAgent · 1단계 초안 생성 (drafter_dash)',
    durationLabel: '25초',
    cue: 'Loop 아레나 drafter_dash.',
    script:
        '세 번째는 LoopAgent입니다. 코딩이나 정책 검수가 필요한 글쓰기처럼 한 번에 완벽한 결과가 나오기 어려운 작업에 씁니다.\n\n1회차에는 drafter_dash가 초기 초안을 만들고, 2회차부터는 같은 Session 안에 쌓인 Critic 피드백을 참조해 결과를 점진적으로 다듬습니다.',
  ),
  SpeakerNote(
    page: 41,
    sectionLabel: '03 멀티 에이전트',
    title: 'LoopAgent · 1단계 drafter_dash 코드',
    durationLabel: '15초',
    cue: 'LoopAgent 코드 카드 열림. 1·5번 줄(LoopAgent, drafter_dash) 하이라이트.',
    script:
        '`LoopAgent` 안에 첫 번째로 `drafter_dash`를 넣어 초안을 생성하게 합니다.',
  ),
  SpeakerNote(
    page: 42,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: 'LoopAgent · 2단계 기준 평가 (critic_dash)',
    durationLabel: '25초',
    cue: '반대편 critic_dash.',
    script:
        '그러면 critic_dash가 코드·규칙 기준이나 테스트 통과 여부를 심사해, 부족한 경우 구체적인 개선 포인트를 반환해 다음 반복으로 넘깁니다.\n\n반대로 모든 조건을 통과하면 EventActions(escalate: true) 플래그를 발행해 루프 종료 신호를 보냅니다.',
  ),
  SpeakerNote(
    page: 43,
    sectionLabel: '03 멀티 에이전트',
    title: 'LoopAgent · 2단계 critic_dash 코드',
    durationLabel: '15초',
    cue: '코드 카드 1·6번 줄(critic_dash) 하이라이트.',
    script:
        '두 번째 `critic_dash`가 초안을 읽고 기준 통과 여부를 평가하며 피드백을 남깁니다.',
  ),
  SpeakerNote(
    page: 44,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: 'LoopAgent · 3단계 종료 조건 & 언제 쓰나요?',
    durationLabel: '35초',
    cue: '두 Dash 조망 (escalate / maxIterations), "언제 쓰나요?" 확인.',
    script:
        '기준을 통과하면 escalate: true로 즉시 종료하고, 계속 미달이면 maxIterations 상한선으로 무한 루프를 막습니다.\n\nLoopAgent는 언제 쓰나요? 코드 생성 -> 테스트 실패 시 수정 반복, 초안 작성 -> 품질·보안 정책 검수 반복처럼 일정 품질 기준을 통과할 때까지 반복 개선해야 할 때 사용합니다.',
  ),
  SpeakerNote(
    page: 45,
    sectionLabel: '03 멀티 에이전트',
    title: 'LoopAgent · 3단계 maxIterations 종료 코드 & 실행',
    durationLabel: '25초',
    cue: '코드 카드 3·8번 줄(maxIterations, escalate) 하이라이트. 필요 시 R로 라이브 데모 실행.',
    demoTip: 'R 키로 LoopAgent의 drafter <-> critic 왕복 반복과 종료 흐름을 시연할 수 있습니다.',
    script:
        '`maxIterations`로 최대 반복 횟수를 제한하거나, 기준을 통과하면 `escalate: true`를 반환해 루프를 즉시 종료합니다.',
  ),
  SpeakerNote(
    page: 46,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: 'ADK 2.0 (1/2) · ADK 1.x vs ADK 2.0 설계 방식 변화',
    durationLabel: '50초',
    cue: 'ADK 1.x vs 2.0 스톱 Beat 1 (1.x 트리 -> 2.0 DAG 그래프).',
    script:
        '여기서 한 단계 더 들어가 보겠습니다. 많이 궁금해하시는 "ADK 2.0은 기존 ADK 1.x와 무엇이 달라졌는가?"입니다.\n\nADK 1.x는 방금 보신 Sequential, Parallel, Loop를 트리 형태로 조합하고, 라우팅도 상당 부분 LLM 판단에 맡겼습니다. 단순한 흐름엔 좋지만, 복잡한 분기·합류나 장애·승인 후 복원에는 한계가 있고 단순 검사 단계에도 LLM 토큰을 쓰게 됩니다.\n\n그래서 ADK 2.0의 핵심 철학은 명확합니다. "예측 가능해야 하는 실행 흐름과 분기는 코드 그래프(Workflow)로 강제하고, 추론이 필요한 단계만 LLM(AgentNode)에 맡긴다"입니다.',
  ),
  SpeakerNote(
    page: 47,
    sectionLabel: '03 멀티 에이전트',
    title: 'ADK 2.0 · 1단계 FunctionNode & AgentNode 코드',
    durationLabel: '20초',
    cue: 'ADK 2.0 코드 카드 열림. 1~3번 줄(FunctionNode, AgentNode) 하이라이트.',
    script:
        '코드로 보면 2~3번 줄처럼 입력 검증은 순수 Dart 코드 노드인 `FunctionNode`로, 추론이 필요한 검토만 `AgentNode`로 선언합니다.',
  ),
  SpeakerNote(
    page: 48,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: 'ADK 2.0 (2/2) · 새로 추가된 핵심 기능 4가지',
    durationLabel: '50초',
    cue: 'Beat 2 (FunctionNode · RouteMap · ReplayManager).',
    script:
        'ADK 2.0에 새로 추가되어 adk_dart에도 반영된 핵심 기능 네 가지는 꼭 기억하시면 좋습니다.\n\n첫째, FunctionNode·ToolNode·AgentNode·JoinNode 분리로 불필요한 LLM 호출을 없애 비용과 지연을 확 줄입니다.\n\n둘째, EdgesBuilder와 RouteMap으로 결과 값에 따른 조건부 분기를 코드로 선언합니다.\n\n셋째, RetryConfig와 ReplayManager입니다. 사람 승인(HITL) 대기나 에러로 멈춰도 처음부터 다시 실행하지 않고, 중단된 노드 지점부터 상태를 복원해 재개합니다.\n\n넷째, 그래프를 통째로 도구화하는 WorkflowTool, 클라우드 관리형 런타임인 ManagedAgent, 그리고 18개 평가 지표와 반복 실행 집계를 지원하는 adk eval 평가까지 추가되었습니다.',
  ),
  SpeakerNote(
    page: 49,
    sectionLabel: '03 멀티 에이전트',
    title: 'ADK 2.0 · 2단계 Workflow 그래프 연결 코드',
    durationLabel: '20초',
    cue: '코드 카드 4~8번 줄(Workflow, Edge, ReplayManager) 하이라이트.',
    script:
        '그리고 `Workflow`에 노드들과 `Edge`를 연결하면 `RetryConfig`, `ReplayManager`, `WorkflowTool`, `ManagedAgent`까지 바로 동작합니다.',
  ),
  SpeakerNote(
    page: 50,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: '4) Workflow 2.0 DAG · 1단계 병렬 검사 노드',
    durationLabel: '30초',
    cue: 'Workflow 2.0 DAG 구역 (security_dash, perf_dash).',
    script:
        '바로 이어서 실제 Workflow 2.0 DAG 예제를 보겠습니다. 1단계에서는 선행 조건(들어오는 Edge)이 없는 security_dash(보안 키 노출 검사)와 perf_dash(프레임 타임 점검) 두 노드가 연결된 순서에 따라 병렬로 실행됩니다.\n\n누가 먼저 실행될지 결정하기 위해 LLM 코디네이터를 부르지 않고 코드 그래프가 곧바로 스케줄링하므로 빠르고 결정론적입니다.',
  ),
  SpeakerNote(
    page: 51,
    sectionLabel: '03 멀티 에이전트',
    title: 'Workflow DAG · 1단계 병렬 검사 노드 코드',
    durationLabel: '15초',
    cue: 'Workflow DAG 코드 카드 열림. 3·5·6번 줄(병렬 노드) 하이라이트.',
    script:
        '실제 DAG 코드에서는 상단의 독립 검사 노드들을 `Edge`로 엮어 병렬로 먼저 실행합니다.',
  ),
  SpeakerNote(
    page: 52,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: 'Workflow DAG · 2단계 JoinNode 결과 합류',
    durationLabel: '30초',
    cue: '가운데 합류 허브 join_dash 포커스.',
    script:
        '두 화살표가 만나는 곳이 JoinNode입니다. 단순히 스트림만 합치는 ParallelAgent와 달리, JoinNode는 들어오는 모든 Edge의 결과가 도착할 때까지 다음 단계를 막아주는 합류 지점 역할을 합니다.\n\n보안·성능 두 점검 리포트가 모두 모이면 이를 단일 승인 컨텍스트로 병합해 다음 HITL 단계로 안전하게 넘깁니다.',
  ),
  SpeakerNote(
    page: 53,
    sectionLabel: '03 멀티 에이전트',
    title: 'Workflow DAG · 2단계 JoinNode 합류 코드',
    durationLabel: '15초',
    cue: '코드 카드 5~7번 줄(JoinNode) 하이라이트.',
    script:
        '그다음 `JoinNode`가 앞선 병렬 노드의 결과가 모두 모일 때까지 기다렸다가 한 지점으로 합류시킵니다.',
  ),
  SpeakerNote(
    page: 54,
    sectionLabel: '03 멀티 에이전트 · DAG',
    title: 'Workflow DAG · 3단계 HITL 승인 게이트',
    durationLabel: '30초',
    cue: '마지막 approval_dash 이동.',
    script:
        '마지막 approval_dash는 사람 승인(Human-in-the-Loop) 게이트입니다. 프로덕션 배포 전 실행을 일시 중지(Pause)했다가 승인이 떨어지면 ReplayManager로 그 지점부터 재개해 배포를 마칩니다.',
  ),
  SpeakerNote(
    page: 55,
    sectionLabel: '03 멀티 에이전트',
    title: 'Workflow DAG · 3단계 승인 게이트 & 실행',
    durationLabel: '25초',
    cue: '코드 카드 7·10번 줄(approvalGate, 실행) 하이라이트. 시간 여유 시 R 실행.',
    demoTip: 'R 키로 Workflow DAG의 병렬 실행 -> JoinNode -> HITL 승인 복원 흐름을 시연할 수 있습니다.',
    script:
        '마지막으로 `approvalGate`가 사람 승인을 기다리며 중단 상태를 저장했다가, 승인 이벤트가 들어오면 중단 지점부터 재개합니다.',
  ),
  SpeakerNote(
    page: 56,
    sectionLabel: '04 Tool · OpenAPI',
    title: '에이전트에 Tool 연동하기 · 1단계 등록 (FunctionTool · OpenAPI · Skill)',
    durationLabel: '40초',
    cue: 'Tools Foundry 구역 Beat 1, 오른쪽 3D 스테이션 + 전광판.',
    script:
        '툴 연동을 살펴보겠습니다. Agent의 tools 배열에는 일반 Dart 함수를 감싼 FunctionTool(VM에서는 조건부 리플렉션으로 시그니처와 혼합 파라미터를 자동 추론), OpenAPI YAML을 바로 툴로 바꾸는 OpenAPIToolset, Skill 객체를 주입하는 SkillToolset(skills: [devfestSkill])을 동일하게 넣습니다. OpenAPIToolset은 외부 \$ref 스키마 참조와 순환 참조 방지까지 자동 처리합니다.',
  ),
  SpeakerNote(
    page: 57,
    sectionLabel: '04 Tool · OpenAPI',
    title: 'Tool 연동 · 1단계 Toolset 등록 코드',
    durationLabel: '20초',
    cue: 'Tool 연동 코드 카드 열림. 1~3·5번 줄(FunctionTool, OpenAPIToolset, SkillToolset) 하이라이트.',
    script:
        '코드를 보시면 `FunctionTool`, `OpenAPIToolset`, `SkillToolset`을 `Agent`의 `tools` 배열에 나란히 등록하는 것만으로 모든 연동 준비가 끝납니다.',
  ),
  SpeakerNote(
    page: 58,
    sectionLabel: '04 Tool · OpenAPI',
    title: 'Tool 연동 · 2단계 Runner 실행 (FunctionCall)',
    durationLabel: '40초',
    cue: 'Beat 2, 공중 호출 오브 애니메이션.',
    script:
        'LLM이 "get_weather 호출해 줘"라는 FunctionCall 요청을 보내면 실제 HTTP 호출과 함수 실행은 InMemoryRunner가 처리합니다.\n\nRunner가 beforeToolCallback 검증을 거쳐 등록된 Dart 함수나 OpenAPI REST 엔드포인트(\$ref 참조 해석 포함)를 대신 실행하므로, API 키나 DB 접속 정보를 프롬프트에 전혀 노출하지 않고 안전하게 연동할 수 있습니다.',
  ),
  SpeakerNote(
    page: 59,
    sectionLabel: '04 Tool · OpenAPI',
    title: 'Tool 연동 · 2단계 Runner 실행 코드',
    durationLabel: '15초',
    cue: '코드 카드 7~8번 줄(InMemoryRunner.runAsync) 하이라이트.',
    script:
        '`InMemoryRunner.runAsync()`가 모델의 `FunctionCall` 요청을 받아 실제 Dart 함수나 OpenAPI 엔드포인트를 안전하게 호출합니다.',
  ),
  SpeakerNote(
    page: 60,
    sectionLabel: '04 Tool · OpenAPI',
    title: 'Tool 연동 · 3단계 결과 반영 & 최종 답변 생성',
    durationLabel: '35초',
    cue: 'Beat 3, FunctionResponse 완료 핀 및 전광판 3단계 점등.',
    script:
        'Runner가 받아온 실제 함수 반환값과 HTTP 응답은 FunctionResponse 이벤트로 세션에 기록되고, 코드에서는 event.getFunctionResponses()로 꺼내 UI 툴 카드나 로그에 바로 활용할 수 있습니다.\n\n그리고 모델은 추측이 아니라 이 실제 반환 데이터를 근거로 최신 정보 기반의 최종 답변을 완성합니다.',
  ),
  SpeakerNote(
    page: 61,
    sectionLabel: '04 Tool · OpenAPI',
    title: 'Tool 연동 · 3단계 FunctionResponse 반영 코드 & 실행',
    durationLabel: '25초',
    cue: '코드 카드 8~10번 줄(getFunctionResponses) 하이라이트. R로 라이브 실행.',
    demoTip: 'R 키를 눌러 실제 FunctionTool과 OpenAPI 연동 호출 과정을 실시간으로 실행해 보세요.',
    script:
        '실행 결과는 `event.getFunctionResponses()`로 스트림에 기록되어 UI와 최종 답변에 즉시 반영됩니다.',
  ),
  SpeakerNote(
    page: 62,
    sectionLabel: '05 MCP · A2A · 평가',
    title: 'MCP 외부 도구 연동 (adk_mcp)',
    durationLabel: '55초',
    cue: 'Protocol Bridges 구역 coordinator_dash <-> mcp_dash.',
    script:
        '표준 프로토콜 두 가지를 보겠습니다. 먼저 MCP는 adk_mcp 기반의 McpToolset에 서버 URL만 넣으면 원격 도구를 로컬 툴처럼 씁니다. 모바일·데스크톱·Flutter Web 전 플랫폼은 StreamableHTTP, 로컬 CLI 프로세스를 띄우는 Stdio는 데스크톱·VM에서 지원합니다.',
  ),
  SpeakerNote(
    page: 63,
    sectionLabel: '05 MCP · A2A · 평가',
    title: 'A2A (Agent-to-Agent) · 1단계 Dart 코디네이터 위임',
    durationLabel: '35초',
    cue: 'A2A 브리지 (1. coordinator_dash).',
    script:
        '두 번째는 A2A(Agent-to-Agent)입니다. 실무에서는 이미 Python(ML·데이터)이나 Go(고성능 백엔드)로 운영 중인 사내 에이전트가 있는 경우가 많습니다.\n\n이를 Dart로 다시 짤 필요 없이 RemoteA2aAgent로 감싸 subAgents 목록에 그대로 넣으면, 로컬 Dart 에이전트와 똑같은 방식으로 작업을 위임하고 대화 컨텍스트를 넘길 수 있습니다.',
  ),
  SpeakerNote(
    page: 64,
    sectionLabel: '05 MCP · A2A · 평가',
    title: 'A2A · 1단계 Dart 코디네이터 위임 코드',
    durationLabel: '15초',
    cue: 'A2A 코드 카드 열림. 6~8번 줄(Coordinator Agent) 하이라이트.',
    script:
        '코디네이터 에이전트는 `subAgents`에 원격 A2A 에이전트를 로컬 에이전트와 똑같은 방식으로 등록해 작업을 위임합니다.',
  ),
  SpeakerNote(
    page: 65,
    sectionLabel: '05 MCP · A2A · 평가',
    title: 'A2A · 2단계 AgentCard 조회 & JSON-RPC / SSE',
    durationLabel: '35초',
    cue: 'Beat 2 (AgentCard / SSE).',
    script:
        'RemoteA2aAgent는 표준 경로 /.well-known/agent.json에서 상대 에이전트의 능력 명세(AgentCard)를 자동 탐색하고, 내장된 순수 Dart HttpA2aClient(VM·Web 분기 지원)가 JSON-RPC 2.0(message/send)과 SSE(message/stream)로 진행 상태를 실시간 수신합니다.',
  ),
  SpeakerNote(
    page: 66,
    sectionLabel: '05 MCP · A2A · 평가',
    title: 'A2A · 2단계 RemoteA2aAgent 카드 조회 코드',
    durationLabel: '15초',
    cue: '코드 카드 1~4번 줄(RemoteA2aAgent, agentCardUrl) 하이라이트.',
    script:
        '`RemoteA2aAgent`에 `agentCardUrl`만 지정하면 내부 `HttpA2aClient`가 AgentCard 조회와 JSON-RPC/SSE 통신을 자동 처리합니다.',
  ),
  SpeakerNote(
    page: 67,
    sectionLabel: '05 MCP · A2A · 평가',
    title: 'A2A · 3단계 Python · Go 결과 통합',
    durationLabel: '30초',
    cue: 'Beat 3 (python_dash, go_dash).',
    script:
        '이렇게 호출된 Python의 데이터 분석 결과와 Go의 백엔드 검증 결과가 표준 ADK Event로 래핑되어 Dart 앱의 단일 Stream<Event>로 매끄럽게 합쳐집니다.\n\n덕분에 기존 팀의 백엔드 자산을 버리지 않고도 Flutter 클라이언트에서 통합된 AI UX를 빠르게 제공할 수 있습니다.',
  ),
  SpeakerNote(
    page: 68,
    sectionLabel: '05 MCP · A2A · 평가',
    title: 'A2A · 3단계 다중 언어 결과 통합 코드 & 실행',
    durationLabel: '25초',
    cue: '코드 카드 5·10~12번 줄(Python/Go 결과 통합) 하이라이트. 시간 여유 시 R 실행.',
    demoTip: 'R 키를 눌러 Dart 코디네이터와 Python/Go 원격 에이전트 간 A2A 협업을 시연할 수 있습니다.',
    script:
        'Python과 Go 서버가 돌려준 응답은 코디네이터의 단일 `Stream<Event>`로 모여 사용자에게 하나의 답변으로 전달됩니다.',
  ),
  SpeakerNote(
    page: 69,
    sectionLabel: '05 MCP · A2A · 평가',
    title: 'ADK로 에이전트 자동 평가하기: 평가 항목과 활용',
    durationLabel: '45초',
    cue: 'ADK Eval Lab 전용 구역 Beat 1 (1. 평가 지표 18개, adk eval 채점판).',
    script:
        '그렇다면 ADK로 에이전트 평가도 직접 할 수 있을까요? 네, 개발(run)과 디버깅(web)뿐 아니라 자동 평가(eval) 기능까지 기본 내장되어 있습니다.\n\nADK 평가는 크게 네 가지 영역(기본 평가 지표 18개 + 직접 정의)을 채점합니다. 첫째 도구를 올바른 순서와 인자로 호출했는지, 둘째 답변이 정확하고 환각이나 유해성이 없는지, 셋째 멀티턴 대화를 사용자 시뮬레이터로 끝까지 완수했는지, 넷째 토큰과 응답 시간이 과하지 않은지입니다.\n\n실무에서는 특히 세 가지 상황에서 유용합니다. 프롬프트를 고쳤을 때 기존 질문이 깨지지 않았는지 점검할 때, Pro에서 Flash나 로컬 Gemma 4로 모델을 바꾸면서 정확도와 비용을 비교할 때, 그리고 새 MCP나 Tool을 붙인 뒤 알맞은 도구와 인자를 고르는지 확인할 때 바로 쓸 수 있습니다.',
  ),
  SpeakerNote(
    page: 70,
    sectionLabel: '05 MCP · A2A · 평가',
    title: 'adk eval · 1단계 Dart CI 테스트(dart test) 코드',
    durationLabel: '20초',
    cue: 'adk eval 코드 카드 열림. 1~4번 줄(AgentEvaluator.evaluate) 하이라이트.',
    script:
        '1~4번 줄처럼 일반 `dart test` 안에서 `AgentEvaluator.evaluate()`를 호출해 기준 점수 미만이면 CI 빌드를 자동으로 차단할 수 있습니다.',
  ),
  SpeakerNote(
    page: 71,
    sectionLabel: '05 MCP · A2A · 평가',
    title: '반복 실행 집계 6가지와 실행 방법',
    durationLabel: '45초',
    cue: 'ADK Eval Lab 전용 구역 Beat 2 (2. 5회 반복 평가).',
    script:
        'LLM은 같은 질문을 해도 답이 조금씩 달라지기 때문에, ADK는 여러 번 실행한 결과를 합산하는 6가지 기본 집계(+직접 정의)를 제공합니다. 기본값은 호출별 평균 점수(mean_over_invocations)이고, 실행별 평균(mean_of_runs), 최저 점수(min_over_runs), 단순 통과율(pass_rate)을 기본적으로 활용합니다.\n\n여기에 필요할 때 추가 옵션으로 pass@k와 pass^k를 켤 수 있습니다. 예를 들어 1회 성공률이 80%일 때 5번 중 1번만 성공해도 되는 탐색형 지표 pass@5는 약 100%지만, 5번 모두 연속 성공해야 하는 실서비스 일관성 지표 pass^5는 0.8^5 = 33%로 뚝 떨어집니다.',
    demoTip: '3D 채점판의 기본 평균(mean)·통과율(pass_rate)과 추가 옵션 pass@5(100%)·pass^5(33%) 카드를 함께 짚어주세요.',
  ),
  SpeakerNote(
    page: 72,
    sectionLabel: '05 MCP · A2A · 평가',
    title: 'adk eval · 2단계 CLI 반복 실행 코드',
    durationLabel: '20초',
    cue: '코드 카드 4·6~7번 줄(adk eval --num_runs) 하이라이트.',
    script:
        '6~7번 줄의 `adk eval --num_runs` CLI 명령으로 여러 번 반복 실행해 6가지 집계 결과를 한눈에 비교할 수 있습니다.',
  ),
  SpeakerNote(
    page: 73,
    sectionLabel: '06 adk web · Flutter',
    title: '우주선 관제실 · adk web CLI & Dev UI',
    durationLabel: '45초',
    cue: '송도 도시에서 대기권을 뚫고 지구 상공 우주선 함교로 이륙. Beat 1 (함교 전경 + adk web 실행법).',
    script:
        '평가까지 마쳤다면 이제 브라우저에서 바로 디버깅해 볼 차례입니다. 이번에는 지구를 벗어나 우주선 관제실로 올라가 보겠습니다.\n\nADK의 공식 개발 웹 서버인 adk web을 실행하는 방법은 아주 간단합니다. dart pub global activate adk로 CLI를 설치하고, adk create my_agent로 프로젝트를 만든 뒤 adk web --port 8000 . 만 입력하면 됩니다. 최신 2026.12.4에서는 YAML(root_agent.yaml)뿐만 아니라 순수 Dart 코드로 작성한 agent.dart도 바로 인식해 띄울 수 있습니다.',
  ),
  SpeakerNote(
    page: 74,
    sectionLabel: '06 adk web · Flutter',
    title: '우주선 메인 모니터 · adk web 라이브 시연',
    durationLabel: '55초',
    cue: '우주선 함교 메인 모니터로 줌인. 실제 adk web(:8000/dev-ui) 또는 내장 adk_dart 콘솔 시연.',
    script:
        '함교 메인 모니터 안으로 들어가 보겠습니다. 실제로 로컬에서 adk web을 띄워 두었다면 이 모니터 안에서 공식 adk-web 화면이 그대로 열리고, 오프라인일 때도 내장 adk_dart 콘솔로 동일한 Events · Trace · State와 스트리밍 응답을 바로 시연할 수 있습니다.\n\n왼쪽에서 에이전트 이벤트와 트레이스를 추적하면서 오른쪽 채팅창으로 프롬프트를 바로 검증할 수 있다는 것이 adk web의 큰 장점입니다.',
    demoTip: '터미널에 adk web --port 8000 . 이 떠 있으면 상단 [연결 확인] 시 WKWebView로 실제 /dev-ui가 열립니다.',
  ),
  SpeakerNote(
    page: 75,
    sectionLabel: '06 adk web · Flutter',
    title: '단일 코드베이스로 모바일 · 데스크톱 · 웹 대응',
    durationLabel: '1분 00초',
    cue: '우주선에서 송도 저녁 하늘로 복귀. 144대 LED 드론쇼(ADK -> Dash -> GDG -> DEVFEST) 및 공식 Dash 불꽃놀이 전개.',
    script:
        '이제 다시 송도 밤하늘로 내려와 전체 저녁 풍경을 보겠습니다. flutter_adk(material_ui)는 dart:io·FFI 의존성을 조건부로 분리해 dart compile wasm까지 통과하는 Web/WASM 호환 adk_core 위에서 돌아가므로, 오늘 보신 이 3D 발표 앱도 macOS·모바일은 물론 flutter build web --wasm으로 웹까지 단일 코드베이스로 대응합니다.\n\nAdkChatView, AdkDevStudioView, AdkWorkflowGraphView 등 43종의 UI 위젯과 7개 컨트롤러가 기본 포함되어 있고, 오프라인 환경에서는 순수 Dart litertlm_dart 기반의 adk_litertlm으로 온디바이스 Gemma 4 추론까지 연결할 수 있습니다.',
  ),
  SpeakerNote(
    page: 76,
    sectionLabel: '07 마무리 · Q&A',
    title: '지금 바로 시작하기 · Q&A',
    durationLabel: '1분 00초 + Q&A 5분',
    cue: '야경 도시 + dart pub add adk_dart / flutter pub add flutter_adk, adk create -> adk run -> adk web, github.com/adk-labs/adk_dart.',
    script:
        '정리하겠습니다. 이제 Dart와 Flutter 개발자도 익숙한 단일 언어와 코드베이스로 AI 에이전트부터 ADK 2.0 워크플로우, MCP·A2A 협업, adk eval 정량 평가, adk web 디버깅, 멀티플랫폼 UI까지 직접 구축할 수 있습니다.\n\n관심 있으신 분은 dart pub add adk_dart 또는 flutter pub add flutter_adk로 프로젝트에 추가하고, CLI는 dart pub global activate adk로 설치해 adk create my_agent -> cd my_agent -> adk run . / adk web . 으로 바로 실행해 보시기 바랍니다. 질문 있으시면 편하게 손 들어 주세요!',
    demoTip: 'Q&A 중 [Q&A · 체크] 탭에서 예상 Q&A Top 5를 바로 참고할 수 있습니다. 시선 집중이 필요하면 B 키로 블랙아웃.',
  ),
  SpeakerNote(
    page: 77,
    sectionLabel: '07 마무리 · Q&A',
    title: '감사합니다 (노트북 클로징)',
    durationLabel: '15초',
    cue: 'Q&A 종료 후 마지막 키(→)로 루프탑 카페 노트북 덮개가 닫히며 마무리.',
    script:
        '끝까지 함께해 주셔서 진심으로 감사합니다. 발표 후에도 LinkedIn이나 행사장 주변에서 편하게 이야기 나누면 좋겠습니다. 감사합니다!',
  ),
];
