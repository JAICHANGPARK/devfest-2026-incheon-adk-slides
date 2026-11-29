# GDG DevFest 2026 인천 발표 스크립트 (전 46페이지)

- **발표 제목**: Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기
- **연사**: 박제창 (GDE Dart & Flutter / GDG Golang Korea · Flutter Seoul 운영진)
- **세션 정보**: 2026년 GDG DevFest 인천 · 트랙 AI Agent · Data (세션 3 · 15:10-15:50, 40분 · 104-106호)
- **목표 호흡**: 본 발표 + 라이브 데모 **33분** / 현장 Q&A **7분**

---

## 전체 타임테이블 (40분)

| 섹션 | 페이지 | 주제 | 소요 시간 | 누적 시간 |
| :--- | :---: | :--- | :---: | :---: |
| **00 시작하며** | `1–9` | 타이틀 · 연사자 소개 · Agent/SDK/ADK 배경 · 오늘 목차 · 3D 시티 진입 | 5분 30초 | `05:30` |
| **00 ADK 핵심 구조** | `10–13` | 3D 회의실 모니터 딥다이브 (Agent · Tool · Session · Runner) | 3분 30초 | `09:00` |
| **01 왜 Dart인가** | `14–16` | Before & After (실시간 카운터 앱 + Dash) · 5개 패키지 구성 | 3분 30초 | `12:30` |
| **02 기본 동작 원리** | `17–24` | 5단계 실행 루프 + 가장 기본적인 코드 + 첫 라이브 데모 (`R`) | 5분 30초 | `18:00` |
| **03 멀티 에이전트 · DAG** | `25–36` | Sequential · Parallel · Loop (**언제 쓰나요?**) · Workflow 2.0 DAG | 6분 30초 | `24:30` |
| **04 Tool · OpenAPI** | `37–39` | FunctionTool · OpenApiToolset(`$ref`) · SkillToolset | 2분 30초 | `27:00` |
| **05 MCP · A2A 연동** | `40–43` | `adk_mcp` (HTTP/Stdio) · `RemoteA2aAgent` (Python/Go 협업) | 3분 00초 | `30:00` |
| **06 Flutter · 피날레** | `44` | `flutter_adk` 멀티플랫폼 · WASM · `adk_litertlm` · 저녁 드론쇼/폭죽 | 1분 30초 | `31:30` |
| **07 마무리 · Q&A** | `45–46` | 패키지/CLI 정리 · 현장 Q&A · 노트북 클로징 | 8분 30초 | `40:00` |

---

## 발표자 단축키 치트시트

| 키 | 동작 | 사용 타이밍 |
| :---: | :--- | :--- |
| `→` / `Space` | 다음 페이지(비트) 이동 | 슬라이드 진행 기본 키 |
| `←` | 이전 페이지(비트) 이동 | 앞 장표 다시 짚을 때 |
| `R` | 현재 코드 시나리오 즉시 실행 (우측 라이브 패널 열기) | 페이지 24·27·30·33·36·39·40·43 |
| `L` | 우측 `flutter_adk 라이브 러너` 패널 열기/닫기 | 자유 질문 입력 테스트 |
| `O` | ADK City 전체 미니맵 오버뷰 토글 | 전체 그림을 잠깐 보여줄 때 |
| `B` | 화면 블랭크(검정) 토글 | Q&A 중 시선 집중이 필요할 때 |
| `H` | 단축키 도움말 팝업 | 조작 확인 |

---

## 페이지별 상세 발표 스크립트 (1/46 ~ 46/46)

---

### 섹션 00 · 시작하며 (`1/46 ~ 9/46`, 약 5분 30초)

#### [1/46] 타이틀: Dart와 Flutter로 끝내는 AI 에이전트 개발 (20초)
- **화면/동작**: 노트북 화면 2D 인트로 첫 화면. 청중이 자리에 착석하는 동안 대기.
- **멘트**:
  > 안녕하세요. 오늘 GDG DevFest 인천에서 **"Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기"**를 발표할 박제창입니다. 반갑습니다.
  > 지금까지 AI 에이전트 하면 Python 서버부터 띄우는 그림을 먼저 떠올리셨을 텐데요. 오늘은 Dart와 Flutter만으로 에이전트를 처음부터 끝까지 만들고 실행하는 방법을 실제 동작하는 발표 앱 위에서 보여드리겠습니다.

#### [2/46] 연사자 소개 (25초)
- **화면/동작**: 사진·약력·LinkedIn QR 순차 등장.
- **멘트**:
  > 제 소개를 짧게 드리겠습니다. 저는 Dart와 Flutter 분야 Google Developer Expert(GDE)로 활동하고 있고, GDG Golang Korea와 Flutter Seoul 운영진으로 커뮤니티 활동을 하고 있습니다. 네트워킹이나 세션 관련 질문이 있으시면 오른쪽 LinkedIn QR로 편하게 연결해 주세요.

#### [3/46] AI Agent란? 일반 LLM과 무엇이 다를까요? (40초)
- **화면/동작**: 왼쪽 `일반 LLM (단발성 응답)` vs 오른쪽 `AI Agent (목표 달성 루프)` 비교 카드.
- **멘트**:
  > 먼저 개념부터 짚고 넘어가겠습니다. 우리가 흔히 쓰는 일반 LLM은 질문을 넣으면 텍스트를 한 번 생성하고 끝나는 단발성 구조입니다. 학습 시점 이후의 최신 사내 데이터도 모르고, 외부 API를 직접 실행하지도 못합니다.
  > 반면 AI 에이전트는 다릅니다. 목표를 주면 LLM이 스스로 판단해서 필요한 Tool(함수나 API)을 호출하고, 그 결과를 받아 관찰한 뒤, 목표가 끝날 때까지 루프를 돕니다. 한 줄로 요약하면 LLM은 똑똑한 조언자고, Agent는 도구를 들고 직접 일하는 실행자입니다.

#### [4/46] 나만의 에이전트, 왜 Agent SDK가 필요할까요? (40초)
- **화면/동작**: 상단 3개 도메인 카드 -> 중간 브릿지 -> 하단 SDK 3종 비교.
- **멘트**:
  > 실무에서는 도메인 특화 CS 에이전트, 코딩 에이전트, 리서치 워크플로우 에이전트 등 다양한 형태를 만들게 됩니다. 그런데 어떤 에이전트를 만들든 생각 -> 도구 실행 -> 세션 상태 -> 스트리밍 -> 에러 처리 루프는 매번 공통으로 들어갑니다.
  > 그래서 바닥부터 직접 짜지 않고 검증된 Agent SDK를 쓰게 되는데, OpenAI Agents SDK, Claude Agent SDK, 그리고 오늘 다룰 Google의 ADK가 대표적입니다.

#### [5/46] 그런데 왜 ADK가 필요할까요? (45초)
- **화면/동작**: 왼쪽 `직접 LLM API를 호출할 때` vs 오른쪽 `ADK를 사용하면 (Code-First)`.
- **멘트**:
  > 처음에는 다들 REST API나 모델 SDK만 직접 호출해서 시작합니다. 그런데 프로덕션 단계에 들어가면 네 가지 벽에 부딪힙니다. Function Call 파싱과 무한 루프 방지를 매번 짜야 하고, 대화 기록과 상태가 흩어지고, 프롬프트가 수백 줄로 비대해져서 테스트가 불가능해집니다.
  > ADK는 검증된 Runner 실행 엔진, 스코프별 Session/State, 멀티 에이전트 분리 설계, 그리고 OpenAPI·MCP·A2A·`adk eval` 평가까지 코드 중심으로 한 번에 해결해 줍니다.

#### [6/46] ADK (Agent Development Kit)란? (35초)
- **화면/동작**: 4개 박스(`Agent -> Tool -> Session·State -> Runner·Event`) 순차 등장.
- **멘트**:
  > 정리하면 ADK는 Code-First 오픈소스 AI 에이전트 프레임워크입니다. 거대한 프롬프트 덩어리 하나에 모든 규칙을 우겨 넣는 대신, `Agent`, `Tool`, `Session·State`, `Runner·Event`라는 네 가지 명확한 코드 블록으로 조립해서 테스트하고 평가하고 배포할 수 있게 해줍니다.

#### [7/46] 왜 adk_dart를 직접 만들었나요? (40초)
- **화면/동작**: Python, JS/TS, Java, Kotlin, Go 공식 로고(공식 지원) vs Dart/Flutter 로고(미지원 물결선).
- **멘트**:
  > 그런데 문제가 하나 있었습니다. ADK 공식 사이트에 가보면 Python, JS/TS, Java, Kotlin, Go SDK는 공식 지원하는데, 제가 주로 쓰는 Dart와 Flutter용 패키지만 없었습니다.
  > "그러면 내가 ADK 스펙과 아키텍처를 그대로 따르는 Dart 버전을 직접 만들자" 해서 시작한 프로젝트가 바로 `adk_dart`입니다.

#### [8/46] 오늘 살펴볼 내용 (20초)
- **화면/동작**: 3개 요약 카드 (`01 핵심 아키텍처`, `02 멀티 에이전트`, `03 도구 연동 & Flutter`).
- **멘트**:
  > 오늘 순서는 크게 세 파트입니다. 먼저 ADK 핵심 아키텍처와 5개 패키지 구성을 보고, 두 번째로 순차·병렬·루프와 ADK 2.0 워크플로우 같은 멀티 에이전트 협업 패턴, 마지막으로 Tool·MCP·A2A 연동과 Flutter 멀티플랫폼 전략까지 라이브 데모로 살펴보겠습니다.

#### [9/46] 3D 노트북 줌아웃 & 송도 ADK 시티 전경 공개 (20초)
- **화면/동작**: 카메라가 노트북 화면에서 빠져나와 루프탑 카페와 도시 전경이 펼쳐짐 (`3.2초` 비행). 비행이 끝날 때까지 잠깐 여백 유지.
- **멘트**:
  > (카메라 이동을 보며) 사실 지금 보고 계신 이 발표 자료 자체가 Flutter 3D와 실제 `adk_dart` 런타임 위에서 돌아가고 있습니다. 이제 도시 안의 ADK 회의실로 들어가서 아키텍처 블록 하나하나를 자세히 살펴보겠습니다.

---

### 섹션 00 · ADK 핵심 구조 딥다이브 (`10/46 ~ 13/46`, 약 3분 30초)

#### [10/46] 01 Agent · LLM 판단과 실행 흐름의 기본 단위 (55초)
- **화면/동작**: 카메라가 회의실 유리창으로 줌인해 모니터에 `01 Agent` 슬라이드 표시.
- **멘트**:
  > 첫 번째 핵심 블록은 `Agent`입니다. ADK에서는 모든 에이전트가 `BaseAgent`라는 공통 인터페이스를 구현합니다.
  > 그 아래 두 갈래가 있는데, 하나는 LLM이 문맥을 보고 판단해 도구를 부르는 `LlmAgent`, 다른 하나는 코드로 정해진 흐름을 강제하는 `SequentialAgent`, `ParallelAgent`, `LoopAgent`, 그리고 ADK 2.0의 `Workflow`입니다. 여기에 `subAgents`나 `AgentTool`을 연결해 트리 구조로 조합하게 됩니다.

#### [11/46] 02 Tool · 외부 함수 · API · MCP 연결 인터페이스 (55초)
- **화면/동작**: 모니터 전환 `02 Tool`.
- **멘트**:
  > 두 번째는 `Tool`입니다. 여기서 가장 중요한 원칙은 **LLM이 함수를 직접 실행하지 않는다**는 점입니다.
  > 우리가 `FunctionTool`, OpenAPI 스펙을 바로 읽는 `OpenApiToolset`, 원격 MCP 서버를 붙이는 `McpToolset`, 그리고 `SkillToolset`을 등록해 두면, ADK가 파라미터 JSON Schema를 모델에게 전달합니다. 모델이 "이 인자로 함수 호출해 줘" 하고 `FunctionCall`을 보내면 실제 실행은 앱이나 서버 코드가 안전하게 처리하고 결과만 돌려줍니다.

#### [12/46] 03 Session · State · 대화 컨텍스트와 상태 관리 (50초)
- **화면/동작**: 모니터 전환 `03 Session · State`.
- **멘트**:
  > 세 번째는 `Session`과 `State`입니다. API를 직접 호출할 때는 매 턴 대화 배열을 수동으로 이어 붙이기 바쁜데, ADK에서는 `SessionService`가 대화 이벤트 목록과 `state` 맵을 함께 관리합니다.
  > 특히 접두사로 스코프가 나뉘는 게 굉장히 실용적입니다. 접두사 없는 키는 현재 세션 전용, `user:`는 같은 사용자의 여러 세션을 넘나드는 값, `app:`은 앱 전체 공용 설정, `temp:`는 한 턴 안에서만 잠깐 쓰고 버리는 임시 데이터로 분리됩니다.

#### [13/46] 04 Runner · Event · Code-First 실행 엔진 (50초)
- **화면/동작**: 모니터 전환 `04 Runner · Event`.
- **멘트**:
  > 마지막 네 번째는 실행 엔진인 `Runner`와 `Event`입니다. 개발자가 `runner.runAsync()`를 호출하면 `Runner`가 `InvocationContext`를 만들어 에이전트 루프를 돌리고, 매 단계의 생각, Tool 호출, Tool 응답, 상태 변경(`stateDelta`), 최종 텍스트를 Dart의 `Stream<Event>`로 흘려보냅니다.
  > Flutter 위젯 입장에서는 이 스트림만 구독하고 있으면 UI가 실시간으로 자연스럽게 업데이트됩니다.

---

### 섹션 01 · 왜 Dart인가 (`14/46 ~ 16/46`, 약 3분 30초)

#### [14/46] Flutter 앱에 AI 에이전트 붙이기: Before & After (1분 15초)
- **화면/동작**: 카메라가 회의실 밖으로 부드럽게 빠져나와 `why_adk_dart` 3D 게이트 앞으로 이동. 오른쪽 3D 화면에서 Dash가 실제로 Flutter 카운터 앱 `+` 버튼을 점프해서 누르는 모션 확인.
- **멘트**:
  > (회의실 밖으로 빠져나온 뒤) 이제 왜 굳이 Dart로 에이전트를 돌리는지 Before & After로 보겠습니다.
  > 왼쪽 Before 구성을 보면 Flutter UI 뒤에 Python이나 Node.js로 에이전트 서버를 따로 띄워야 했습니다. 그 사이마다 HTTP 요청/응답 DTO를 양쪽 언어로 맞추고, 스트리밍 프록시까지 관리해야 했죠.
  > 반면 오른쪽 After를 보시면, 저기 Dash가 Flutter 카운터 앱 화면을 직접 뛰면서 버튼을 누르고 있는데요. `adk_dart`를 쓰면 Flutter 앱 내부 Dart 런타임 위에서 `Agent`와 `Runner`가 직접 동작하기 때문에, 프로토타입부터 인앱 에이전트 기능까지 단일 Dart 코드베이스로 바로 시작할 수 있습니다.

#### [15/46] ADK Dart 패키지 구성 · 의존성 구조 (55초)
- **화면/동작**: 5개 패키지 파빌리온 광장으로 이동 (`Beat 1`).
- **멘트**:
  > `adk_dart` 생태계는 실행 환경에 맞춰 5개 패키지로 깔끔하게 나뉘어 있습니다.
  > 가운데 `adk_dart`가 핵심 런타임 엔진이고, 그 아래 MCP 통신 프로토콜을 담당하는 `adk_mcp`가 있습니다. 그리고 `adk_dart` 위에서 CLI 도구인 `adk`, Flutter 멀티플랫폼 UI 위젯 키트인 `flutter_adk`, 온디바이스 엣지 모델 연동을 위한 `adk_litertlm`이 올라가는 구조입니다.

#### [16/46] 패키지별 선택 기준 & 설치 명령 (40초)
- **화면/동작**: 5개 패키지 파빌리온 클로즈업 (`Beat 2`), 코드 블록 라인 2-6 강조.
- **멘트**:
  > 그래서 상황에 맞게 딱 한 줄만 추가하시면 됩니다. 터미널에서 `adk create`, `adk web`, `adk eval` 같은 CLI를 돌리거나 서버 백엔드를 짠다면 `adk` 또는 `adk_dart`, Flutter 모바일·데스크톱·웹 앱을 만든다면 `flutter_adk`, MCP만 따로 연동하고 싶을 때는 `adk_mcp`만 단독으로 가져다 쓸 수 있습니다.

---

### 섹션 02 · 기본 동작 원리 & 첫 번째 코드 (`17/46 ~ 24/46`, 약 5분 30초)

#### [17/46] ADK는 어떻게 동작할까요? · 1단계 User 입력 (45초)
- **화면/동작**: Event Highway 1번 게이트. 카드 내 `1. User -> Content` 파란 데이터 흐름 배너와 코드 확인.
- **멘트**:
  > 이제 실제로 `"세션 3 알려줘"`라고 물었을 때 ADK 내부에서 다섯 단계가 어떻게 흐르는지 따라가 보겠습니다.
  > 1단계는 User 입력입니다. 텍스트나 이미지 같은 입력을 `Content.userText('세션 3 알려줘')` 모델로 감싸서 `runner.runAsync()`를 호출합니다. 중요한 점은 이 시점에는 아직 LLM을 부르지 않고 실행 엔진인 Runner에게 스트림 시작 요청만 넘긴다는 것입니다.

#### [18/46] ADK 실행 루프 · 2단계 Runner 세션 복원 (40초)
- **화면/동작**: Beat 2 이동 (`2. Runner · 세션 복원`).
- **멘트**:
  > 2단계는 Runner가 일을 시작하는 구간입니다. `BaseSessionService.getSession()`으로 이전 대화 이벤트와 `user:lang` 같은 상태를 복원한 뒤, 방금 들어온 사용자 메시지를 세션에 기록하고 `InvocationContext`를 만들어 에이전트를 실행합니다.

#### [19/46] ADK 실행 루프 · 3단계 Agent LLM 추론 (45초)
- **화면/동작**: Beat 3 이동 (`3. Agent · LLM 추론`).
- **멘트**:
  > 3단계에서는 `LlmAgent`가 `beforeModelCallback` 가드레일을 통과시킨 뒤, 시스템 지시문·대화 이력·등록된 Tool 스키마를 `LlmRequest`로 묶어 모델(`BaseLlm.generateContent`)을 호출합니다.
  > 이때 모델이 세션 3 정보를 모른다고 지어내는 대신 `"get_session_info를 id 3으로 호출해 줘"`라는 `FunctionCall`을 반환합니다.

#### [20/46] ADK 실행 루프 · 4단계 Tool 직접 실행 & 재루프 (50초)
- **화면/동작**: Beat 4 이동 (`4. Tool · 실행 · 재루프`).
- **멘트**:
  > 4단계가 핵심입니다. `LlmAgent` 플로우가 `beforeToolCallback` 검증 후 실제 Dart 함수인 `tool.run(args, toolContext)`을 직접 실행합니다.
  > 그리고 `{"room": "104호", "time": "15:10"}` 같은 반환값을 `Part.fromFunctionResponse`로 기록한 다음, 그대로 끝내지 않고 **다시 3단계 LLM으로 루프**를 돌립니다. 모델은 방금 받은 실제 조회 데이터를 근거로 환각 없는 최종 답변을 작성합니다.

#### [21/46] ADK 실행 루프 · 5단계 Event 커밋 & UI 스트림 (40초)
- **화면/동작**: Beat 5 이동 (`5. Event · 커밋 · 스트림`).
- **멘트**:
  > 마지막 5단계는 스트리밍과 커밋입니다. 중간 추론(`Thought`), 도구 호출(`FunctionCall`), 도구 응답(`FunctionResponse`), 최종 답변(`FinalText`)이 차례대로 `Stream<Event>`를 타고 Flutter UI로 실시간 전달되고, 확정된 Event와 `stateDelta`는 세션 저장소에 안전하게 커밋됩니다.

#### [22/46] 가장 기본적인 에이전트 코드 · Agent 선언 (45초)
- **화면/동작**: `first_agent.dart` 코드 상단 1~6줄 강조 (모델, 도메인 맞춤 `instruction`, `FunctionTool`).
- **멘트**:
  > 방금 본 5단계가 실제 Dart 코드로 단 12줄이면 됩니다. 위쪽 1~6줄을 보면 `Agent` 이름과 사용할 모델, 그리고 우리 도메인 규칙에 맞춘 `instruction` 프롬프트를 적고, 호출할 Dart 함수 `getSessionInfo`를 `FunctionTool`로 넘겨주기만 하면 에이전트 정의가 끝납니다.

#### [23/46] 가장 기본적인 에이전트 코드 · Runner 구독 (35초)
- **화면/동작**: `first_agent.dart` 7~15줄 강조 (`InMemoryRunner`, `await for`).
- **멘트**:
  > 그 아래에서는 `InMemoryRunner(agent: agent)`를 만들고 `await for (final event in runner.runAsync(...))`로 스트림을 구독해 UI에 그리기만 하면 됩니다. 백엔드 코드 없이 Flutter 위젯 상태 관리와 똑같은 패턴으로 붙일 수 있습니다.

#### [24/46] 라이브 데모 1 · `stream_dash` 실시간 실행 (`R` / `L`) (1분 10초)
- **화면/동작**: Beat 3 진입 시 우측 `flutter_adk 라이브 러너` 패널이 열림 (`streamSingle`). `R` 키 또는 `▶ 실행` 클릭해 `Thought -> FunctionCall -> FunctionResponse -> Markdown 최종 응답`이 스트리밍되며 3D `stream_dash`가 반짝이는 장면 시연. 여유가 있으면 입력창에 `"너는 누구인가요?"`를 쳐서 질문 의도에 따라 툴 호출 없이 바로 답하는 것도 10초 보여주기.
- **멘트**:
  > 실제로 바로 실행해 보겠습니다. (실행 클릭 후 이벤트가 내려오는 동안)
  > 보시면 오른쪽 라이브 러너에서 사용자 입력을 받아 `stream_dash`가 생각(`Thought`)을 내고, `get_devfest_session_info` 툴을 호출하고, 실제 JSON 결과를 받아서 아래 **Markdown 최종 응답**으로 깔끔하게 정리해 줍니다. 동시에 3D 화면의 `stream_dash` 캐릭터도 이벤트 타이밍에 맞춰 반응하고 있습니다.

---

### 섹션 03 · 멀티 에이전트 & ADK 2.0 Workflow DAG (`25/46 ~ 36/46`, 약 6분 30초)

#### [25/46] 1) SequentialAgent · 1단계 조사 (`scout_dash`) (40초)
- **화면/동작**: `Sequential` 구역 1번 Dash (`scout_dash`), 카드 하단 `언제 쓰나요?` 노출.
- **멘트**:
  > 실무 프로젝트가 커지면 프롬프트 하나에 조사·작성·검수를 다 우겨 넣기 어렵습니다. 그래서 ADK에서는 역할별 에이전트로 쪼갭니다.
  > 첫 번째 패턴은 `SequentialAgent`입니다. 먼저 `scout_dash`가 자료와 핵심 키워드를 조사해 Session State에 남깁니다.

#### [26/46] SequentialAgent · 2단계 작성 (`writer_dash`) (35초)
- **화면/동작**: 2번 Dash (`writer_dash`) 포커스 이동.
- **멘트**:
  > 두 번째 `writer_dash`는 앞 단계의 출력과 `State` 값을 별도 직렬화 코드 없이 그대로 물려받아 초안을 작성합니다. `instruction` 템플릿에서 앞 단계 변수를 바로 가져다 쓸 수 있습니다.

#### [27/46] SequentialAgent · 3단계 검수 & 언제 쓰나요? (1분 00초)
- **화면/동작**: 3번 Dash (`reviewer_dash`) 이동. 하단 `언제 쓰나요?` 짚어주고, 필요 시 `R` 키로 Sequential 릴레이 간단 시연.
- **멘트**:
  > 마지막 `reviewer_dash`가 기술 오류를 검수하고 최종 Markdown 결과를 출력합니다.
  > **SequentialAgent는 언제 쓰면 좋을까요?** 자료 조사 -> 초안 작성 -> 검수, 혹은 주문 조회 -> 환불 승인 -> 안내 발송처럼 **앞 단계의 결과가 반드시 다음 단계 입력이 되어야 하는 순서 고정 작업**에 딱 맞습니다. (선택: `R`로 `scout -> writer -> reviewer` 릴레이 5초 실행)

#### [28/46] 2) ParallelAgent · 1단계 독립 브랜치 팬아웃 (35초)
- **화면/동작**: `Parallel` 구역 1번 게이트.
- **멘트**:
  > 두 번째 패턴은 `ParallelAgent`입니다. 작업 간에 서로 의존성이 없는데 순서대로 돌리면 응답 시간(Latency)만 길어집니다. `ParallelAgent`는 하위 에이전트마다 서로 충돌하지 않는 독립 실행 컨텍스트를 열어 한 번에 출발시킵니다.

#### [29/46] ParallelAgent · 2단계 3갈래 동시 탐색 (`web` / `repo` / `docs`) (35초)
- **화면/동작**: 나란히 선 3마리 Dash (`web_dash`, `repo_dash`, `docs_dash`) 포커스.
- **멘트**:
  > 보시는 것처럼 `web_dash`, `repo_dash`, `docs_dash`가 각자 외부 웹, GitHub 저장소, 문서를 동시에 조회합니다. 직렬로 3초 + 3초 + 3초 걸리던 작업이 가장 오래 걸리는 한 브랜치 시간만큼으로 단축됩니다.

#### [30/46] ParallelAgent · 3단계 스트림 병합 & 언제 쓰나요? (55초)
- **화면/동작**: 합류 게이트 이동. `언제 쓰나요?` 포인트 강조.
- **멘트**:
  > 세 브랜치에서 끝나는 대로 도착하는 이벤트는 하나의 `Stream<Event>`로 병합되고, 보통 바로 뒤에 `Sequential` 에이전트를 붙여 종합 리포트를 씁니다.
  > **ParallelAgent는 언제 쓰나요?** 웹·DB·사내 문서 동시 검색, 다국어 동시 번역, 여러 후보안을 한꺼번에 생성할 때처럼 **의존성 없는 조회·분석의 대기 시간을 확 줄이고 싶을 때** 사용하시면 좋습니다.

#### [31/46] 3) LoopAgent · 1단계 초안 작성 및 수정 (`drafter_dash`) (35초)
- **화면/동작**: `Loop` 링 아레나 `drafter_dash` 포커스.
- **멘트**:
  > 세 번째는 `LoopAgent`입니다. 코딩이나 요약처럼 한 번에 완벽한 답이 나오기 어려운 작업은 자기 검토 루프가 필요합니다. 먼저 `drafter_dash`가 1차 초안을 만듭니다.

#### [32/46] LoopAgent · 2단계 기준 평가 (`critic_dash`) (35초)
- **화면/동작**: 반대편 `critic_dash` 포커스.
- **멘트**:
  > 그러면 `critic_dash`가 품질 기준이나 정책에 맞는지 심사합니다. 부족한 점이 있으면 구체적인 피드백을 남겨서 다시 `drafter_dash`에게 넘깁니다.

#### [33/46] LoopAgent · 3단계 종료 조건 & 언제 쓰나요? (55초)
- **화면/동작**: 두 Dash 전체 조망 (`escalate / maxIterations`). `언제 쓰나요?` 강조.
- **멘트**:
  > 통과 기준을 넘으면 `EventActions(escalate: true)` 플래그를 발행해 그 즉시 루프를 탈출하고, 혹시 계속 통과 못 하더라도 `maxIterations` 상한선으로 무한 루프와 토큰 과금을 방어합니다.
  > **LoopAgent는 언제 쓰나요?** 코드 생성 -> 테스트 실패 시 수정 반복, 글 초안 작성 -> 품질·보안 정책 검수 반복처럼 **기준을 통과할 때까지 점진적으로 품질을 끌어올려야 할 때** 활용하시면 됩니다.

#### [34/46] 4) ADK 2.0 Workflow DAG · 1단계 병렬 감사 노드 (50초)
- **화면/동작**: `Workflow 2.0 DAG` 구역.
- **멘트**:
  > 여기서 한 단계 더 나아간 것이 ADK 2.0에 새로 도입된 `Workflow` 그래프 런타임입니다. 기존 1.x는 Sequential·Parallel·Loop 트리를 조합했지만, **ADK 2.0은 정해진 순서·분기·재시도·승인 흐름은 코드 그래프(`Edge`)로 강제하고 추론만 LLM에 맡기는 구조**입니다.
  > 보시는 예시는 `security_dash`와 `perf_dash` 두 감사 노드가 선행 조건 없이 병렬로 시작하는 첫 단계입니다.

#### [35/46] Workflow DAG · 2단계 `JoinNode` 합류 게이트 (40초)
- **화면/동작**: 가운데 합류 허브 `join_dash` 포커스.
- **멘트**:
  > 두 노드의 화살표가 모이는 곳이 바로 `JoinNode`입니다. 보안과 성능 점검 결과가 모두 도착할 때까지 다음 단계를 보류했다가, 두 리포트를 하나의 컨텍스트로 깔끔하게 병합해 다음 노드로 넘깁니다.

#### [36/46] Workflow DAG · 3단계 HITL 승인 & 라이브 데모 (`R`) (1분 10초)
- **화면/동작**: 마지막 `approval_dash` 이동. `R` 눌러 Workflow DAG 라이브 실행 보여주기.
- **멘트**:
  > 마지막 `approval_dash`는 사람 승인(Human-in-the-Loop) 게이트입니다. 프로덕션 배포 같은 위험한 작업 앞에서 실행을 잠시 멈추고(Pause) 승인을 기다렸다가, 승인이 들어오면 처음부터 다시 돌리지 않고 `ReplayManager`로 중단 지점부터 바로 재개(`runWorkflow`)합니다. (`R`로 병렬 점검 -> Join -> HITL 승인 결과 10초 확인)

---

### 섹션 04 · Tool · OpenAPI (`37/46 ~ 39/46`, 약 2분 30초)

#### [37/46] 에이전트에 Tool 연동하기 · 1단계 등록 (`FunctionTool · OpenAPI · Skill`) (50초)
- **화면/동작**: Tools Foundry 구역, 왼쪽 코드 1~5줄 강조, 오른쪽 3D 스테이션(FunctionTool, OpenApiToolset, SkillToolset) + 전광판.
- **멘트**:
  > 이제 툴 연동을 코드로 보겠습니다. `Agent`의 `tools` 리스트에는 세 가지를 똑같이 넣을 수 있습니다. 일반 Dart 함수를 감싼 `FunctionTool`, OpenAPI YAML을 바로 도메인 툴로 바꾸는 `OpenApiToolset`, 그리고 사내 매뉴얼이나 스킬 폴더를 불러오는 `SkillToolset`입니다.
  > 특히 `OpenApiToolset`은 로컬/외부 `$ref` 스키마 참조와 순환 참조 방지까지 `adk_dart`가 자동으로 파싱해 줍니다.

#### [38/46] Tool 연동 · 2단계 Runner 실행 (`FunctionCall`) (50초)
- **화면/동작**: Beat 2, 공중에 뜬 호출 오브 애니메이션, 코드 7~8줄 강조.
- **멘트**:
  > 실행할 때는 LLM이 `"get_weather 호출해 줘"`라고 JSON 요청(`FunctionCall`)만 보내고, 실제 HTTP API 호출이나 함수 실행은 Runner가 처리합니다. 덕분에 API 키나 인증 토큰을 프롬프트에 노출할 필요가 없습니다.

#### [39/46] Tool 연동 · 3단계 결과 반영 & 최종 답변 생성 (50초)
- **화면/동작**: Beat 3, `FunctionResponse` 완료 핀 및 전광판 3단계 점등.
- **멘트**:
  > Runner가 받아온 실제 날씨·API 응답은 `FunctionResponse` 이벤트로 세션에 기록되고, 모델은 이 최신 데이터를 근거로 최종 답변을 만들어 줍니다. (`R`로 날씨/OpenAPI 툴 호출 시연 가능)

---

### 섹션 05 · MCP · A2A 연동 (`40/46 ~ 43/46`, 약 3분 00초)

#### [40/46] MCP 외부 도구 연동 (`adk_mcp`) (55초)
- **화면/동작**: Protocol Bridges 구역 `coordinator_dash <-> mcp_dash`.
- **멘트**:
  > 표준 프로토콜 두 가지를 보겠습니다. 먼저 MCP입니다. `adk_mcp` 패키지가 구현된 `McpToolset`에 서버 URL만 넣으면 원격 MCP 서버의 도구를 로컬 `FunctionTool`처럼 그대로 쓸 수 있습니다.
  > 모바일·데스크톱·Flutter Web(WASM) 전 플랫폼에서는 `StreamableHTTP`를 쓰고, 로컬 프로세스를 직접 띄우는 `Stdio`는 데스크톱·VM 환경에서 지원합니다.

#### [41/46] A2A (Agent-to-Agent) · 1단계 Dart 코디네이터 위임 (40초)
- **화면/동작**: A2A 브리지 (`1. coordinator_dash` 포커스).
- **멘트**:
  > 두 번째는 A2A입니다. 회사에 이미 Python으로 만든 ML 에이전트나 Go로 만든 백엔드 에이전트가 운영 중이라면, 이걸 Dart로 다 새로 짤 필요가 없습니다. `RemoteA2aAgent`로 감싸서 `subAgents` 목록에 넣으면 로컬 에이전트와 똑같이 위임할 수 있습니다.

#### [42/46] A2A · 2단계 `AgentCard` 조회 & JSON-RPC / SSE (40초)
- **화면/동작**: Beat 2 (`AgentCard / SSE`).
- **멘트**:
  > `RemoteA2aAgent`는 표준 경로인 `/.well-known/agent.json`에서 상대 에이전트의 능력 명세(`AgentCard`)를 자동으로 읽어 오고, JSON-RPC와 SSE 스트리밍으로 실시간 태스크 상태를 주고받습니다.

#### [43/46] A2A · 3단계 Python · Go 결과 통합 (`R` 데모) (45초)
- **화면/동작**: Beat 3 (`python_dash`, `go_dash`). 필요 시 `R` 키로 MCP + Python + Go A2A 협업 시연.
- **멘트**:
  > 그래서 Python의 데이터 분석 결과와 Go의 백엔드 상태 검증 결과가 Dart 앱의 하나의 `Stream<Event>` 타임라인으로 매끄럽게 합쳐집니다. 기존 자산은 유지하면서 클라이언트 경험만 Flutter로 빠르게 통합할 수 있습니다.

---

### 섹션 06 · Flutter 멀티플랫폼 & 저녁 피날레 (`44/46`, 약 1분 30초)

#### [44/46] 단일 코드베이스로 모바일 · 데스크톱 · 웹 대응 (1분 30초)
- **화면/동작**: 카메라가 도시 전체 저녁 하늘로 부드럽게 줌아웃. 하늘에 **144대 LED 드론쇼(`ADK` -> `Dash` -> `GDG`)**와 **공식 Dash 불꽃놀이**가 터지는 전경.
- **멘트**:
  > (드론쇼와 불꽃놀이가 펼쳐지는 저녁 화면을 보며) 이제 도시 전체로 줌아웃해 보겠습니다.
  > `flutter_adk`는 웹 브라우저에서도 바로 돌아가도록 `dart:io`와 FFI 의존성을 분리한 `adk_core` 위에서 동작합니다. 덕분에 오늘 보신 이 3D 발표 앱조차 macOS 데스크톱은 물론 `flutter build web --wasm`으로 웹에도 그대로 올라가고, 모바일 iOS/Android도 하나의 코드로 대응합니다.
  > 게다가 `AdkChatView`, `AdkDevStudioView`, `AdkWorkflowGraphView` 같은 40여 종의 머티리얼 3 UI 위젯이 내장되어 있고, 네트워크가 없는 온디바이스 환경에서는 `adk_litertlm` 패키지로 Gemini Nano 같은 로컬 추론까지 이어집니다.

---

### 섹션 07 · 마무리 · Q&A (`45/46 ~ 46/46`, 약 8분 30초)

#### [45/46] 감사합니다 · Q&A (1분 00초 정리 + 7분 Q&A)
- **화면/동작**: 야경 도시 + 패키지 설치(`dart pub add adk_dart` / `flutter pub add flutter_adk`), CLI 3단계(`adk create -> adk run -> adk web`), GitHub 주소(`github.com/adk-labs/adk_dart`).
- **멘트**:
  > 정리하겠습니다. 이제 Dart와 Flutter 개발자도 별도 백엔드 서버 없이, 익숙한 Dart 언어로 도메인에 맞는 AI 에이전트와 워크플로우를 직접 만들 수 있습니다.
  > 관심 있으신 분은 `dart pub add adk_dart` 또는 `flutter pub add flutter_adk`로 바로 설치해 보시고, 터미널에서 `adk create`, `adk run`, `adk web` 명령으로 몇 분 만에 첫 에이전트를 띄워 보실 수 있습니다. GitHub `adk-labs/adk_dart` 저장소에서 모든 코드와 예제를 확인하실 수 있습니다.
  > 그럼 남은 시간 동안 현장에서 궁금한 점이나 실무 적용 관련 질문 받겠습니다!

#### [46/46] 발표를 마칩니다 (노트북 클로징) (15초)
- **화면/동작**: Q&A 종료 후 마지막 키(`→`)를 누르면 루프탑 카페 위 노트북 덮개가 닫히며 깔끔하게 종료.
- **멘트**:
  > 끝까지 경청해 주셔서 진심으로 감사합니다. 세션이 끝난 뒤에도 LinkedIn이나 부스 주변에서 편하게 질문 주세요. 감사합니다!

---

## 발표 전 1분 사전 체크리스트

1. **네트워크 / API Key**: 라이브 Gemini 응답을 직접 보여줄 경우 `L` -> 우측 상단 ⚙️ 아이콘에서 `GEMINI_API_KEY` 입력(또는 실행 시 `--dart-define=GEMINI_API_KEY=...`), 와이파이가 불안정하면 키 없이 실행해 **오프라인 내장 러너(`InMemoryRunner`)**가 지연 없이 0.5초 내 응답하도록 유지.
2. **초기 슬라이드 위치**: 앱 실행 직후 `1 / 46` 타이틀 화면이 뜨는지 확인하고, 단축키 `→` / `Space`가 포커스 충돌 없이 동작하는지 1회 테스트.
3. **해상도 / 폰트**: 16:9 프로젝터(1920×1080 또는 전체화면)로 맞춰 두면 좌측 카드와 우측 3D·라이브 패널이 겹치지 않고 뒷자리까지 선명하게 보입니다.

---

## 예상 Q&A Top 5

1. **Q. `adk_dart`와 공식 Google ADK(Python) 간 호환성 수준이 어느 정도인가요?**
   - **A.** 현재 `adk-python 2.15.1` 스펙을 기준으로 포팅되어 있습니다. `LlmAgent`, `Sequential/Parallel/LoopAgent`, ADK 2.0 `Workflow(DAG · JoinNode · RouteMap · ReplayManager)`, `OpenApiToolset($ref 포함)`, `McpToolset`, `A2A`, `Session/Memory/Artifact`, `Callbacks/Plugins`, `adk eval(pass@k, pass^k)`, `adk web`까지 동일 개념·직렬화 포맷으로 동작합니다.
2. **Q. 모바일 앱 안에 API 키를 직접 넣으면 위험하지 않나요?**
   - **A.** 프로덕션 모바일 앱에서는 클라이언트에 Gemini API 키를 하드코딩하지 않고, **프록시 백엔드/Firebase AI Logic을 통해 호출하거나**, 서버에는 `adk`(Dart VM)로 띄우고 앱은 `flutter_adk` UI나 `RemoteA2aAgent`·MCP로 연결하며, 보안이 민감한 요약/분류는 `adk_litertlm` 온디바이스 추론으로 분리하는 패턴을 권장합니다.
3. **Q. Gemini 외에 OpenAI, Claude, 로컬 Ollama 모델도 쓸 수 있나요?**
   - **A.** 네. `adk_dart`는 모델 중립 설계여서 `Gemini` 외에도 `AnthropicLlm`(Claude), `LiteLlm`(OpenAI · Ollama · Groq 등), 그리고 온디바이스 `adk_litertlm`으로 `Agent(model: ...)` 한 줄만 교체해 실행할 수 있습니다.
4. **Q. Flutter Web에서도 `Stdio` MCP 서버나 로컬 파일 도구를 쓸 수 있나요?**
   - **A.** 브라우저 보안 샌드박스 때문에 `Process` 실행(`Stdio` MCP)이나 로컬 파일(`dart:io`)은 VM/데스크톱 환경에서만 동작합니다. 대신 Flutter Web/WASM에서는 `StreamableHTTPConnectionParams` 기반 원격 MCP, `OpenApiToolset`, 인앱 `FunctionTool`, `InMemorySessionService`가 문제없이 동작합니다.
5. **Q. 언제 `ParallelAgent`를 쓰고, 언제 `Workflow 2.0 DAG`를 써야 하나요?**
   - **A.** 단순히 "A, B, C를 동시에 돌리고 합친다" 수준이면 5줄짜리 `ParallelAgent`가 가장 간결합니다. 반대로 조건에 따라 경로를 분기하거나(`RouteMap`), 앞선 여러 분기가 특정 지점(`JoinNode`)에서 만나고, 실패 재시도(`RetryConfig`)나 사람 승인 후 **중단 지점부터 복원 재개(`ReplayManager`)**가 필요할 때는 `Workflow 2.0 DAG`가 적합합니다.
