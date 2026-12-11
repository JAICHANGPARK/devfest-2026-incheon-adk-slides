# Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기

> **GDG DevFest 2026 인천 · 세션 3 (15:10–15:50 · 102–103호)**  
> **발표자**: 박제창 (Google Developer Expert Dart & Flutter · GDG Golang Korea · Flutter Seoul · `adk_dart` 제작/메인테이너)  
> **웹 슬라이드 (GitHub Pages)**: <https://jaichangpark.github.io/devfest-2026-incheon-adk-slides/>

오픈소스 **Agent Development Kit (ADK)** 아키텍처를 Dart 네이티브로 구현한 **`adk_dart`** 와 **`flutter_adk`** 를 소개하는 인터랙티브 3D 발표 앱입니다. Python · JS/TS · Java · Kotlin · Go 공식 SDK는 있지만 Dart/Flutter용 ADK 패키지가 없어 직접 구현하게 된 배경부터, ADK의 실행 파이프라인(`Agent` · `Tool` · `Session` · `Runner` · `Stream<Event>`), 멀티 에이전트 조합(`Sequential`, `Parallel`, `Loop`, `Workflow 2.0 DAG`), `adk_mcp`, `A2A`, Flutter 통합까지 슬라이드 안에서 직접 코드를 실행하며 살펴봅니다.

---

## 실행 방법

### 1. 한 번에 설정 & 실행 (권장 · 발표 앱 + `adk web` 동시 기동)

`.env.local` 파일 한 곳에만 `GEMINI_API_KEY`를 넣어 두면 **발표 앱(`flutter_adk`)** 과 **74번 슬라이드 `adk web` 서버(`:8000`)** 가 모두 같은 키로 한 번에 실행됩니다.

```bash
cp .env.example .env.local
# .env.local 에서 GEMINI_API_KEY=AIza... 입력 (.gitignore 처리됨)

./scripts/start_presentation.sh
```

- 옵션: `./scripts/start_presentation.sh --debug` (디버그 실행), `--no-web` (`adk web` 제외), `--web-only` (`adk web`만 실행)
- 별도로 `adk web`만 띄울 때에도 `./scripts/run_adk_web_demo.sh`가 `.env.local`을 자동으로 읽습니다.

### 2. macOS 데스크톱 앱 단독 실행 (실제 `flutter_adk` 풀 런타임)

```bash
flutter pub get
flutter run -d macos --release
```

실제 Gemini 4 API를 연결해서 시연하려면(`GEMINI_API_KEY` / `GOOGLE_API_KEY` 셸 환경변수가 이미 설정되어 있으면 macOS 앱이 자동으로 인식합니다):

```bash
flutter run -d macos --release \
  --dart-define=GEMINI_API_KEY=YOUR_API_KEY \
  --dart-define=GEMINI_MODEL=gemini-4-hydrogen
```

*(기본 모델은 `gemini-4-hydrogen`이며, `L` 라이브 러너 설정에서 `gemini-4-hydrogen` · `gemini-4-argon` · `gemini-4-neon` · `gemini-4-carbon` 선택 및 **자동 폴백(기본 8초 타임아웃 · 오류 시 로컬 `InMemoryRunner` 자동 전환)** 설정을 지원합니다. API 키가 없어도 macOS/VM에서는 실제 `flutter_adk`가 로컬 폴백 러너로 바로 동작합니다.)*

### 3. Web 빌드 및 GitHub Pages 배포 (`gh-pages`)

브라우저 환경에서는 `dart:ffi`/`dart:io` 의존성을 분리한 웹 전용 런타임으로 컴파일되어, `flutter_scene` WebGL2 3D 렌더링과 동일한 Dash 에이전트 트레이스 · Gemini REST 연동을 지원합니다.

```bash
flutter build web --release --base-href /devfest-2026-incheon-adk-slides/
```

`gh-pages` 브랜치로 한 번에 빌드 · 배포하려면:

```bash
./scripts/deploy_gh_pages.sh
```

---

## 발표 컨트롤 단축키

| 단축키 | 동작 |
| :--- | :--- |
| `→` / `Space` / `PageDown` / `Enter` | 다음 슬라이드 / 스텝 |
| `←` / `Backspace` / `PageUp` | 이전 슬라이드 / 스텝 |
| `0` – `7` | 섹션 `00`~`07` 바로 이동 |
| `Home` / `End` | 현재 섹션 처음 / 끝 |
| `O` | 전체 3D 맵 토글 |
| `L` | 우측 `flutter_adk` 라이브 데모 패널 토글 |
| `N` | 발표자 뷰 별도 창 토글 (macOS 멀티윈도우 · 타이머/리셋/실시간 미리보기, `Shift+N`: 인앱 오버레이) |
| `R` | 현재 슬라이드 코드 실행 (해당 Dash 반응) |
| `B` / `.` | 화면 가리기 / 복귀 (블랙아웃) |
| `H` | 단축키 도움말 |
| 마우스 드래그 / 더블클릭 | 3D 씬 자유 회전 / 원위치 |

---

## 세션 구성 (Sections `00`–`07`)

0. **2D 인트로 → 3D 노트북 줌아웃 (`00` 시작하며)**:
   - 발표 제목: *Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기*
   - 발표자 소개 (박제창 · GDE Dart & Flutter / GDG Golang Korea / Flutter Seoul)
   - AI Agent 기초 개념 (일반 LLM과의 차이)
   - 왜 Agent SDK가 필요한가? (도메인·코딩 에이전트 / OpenAI · Anthropic · ADK)
   - 왜 ADK가 필요한가? (직접 LLM API 구현 vs ADK Code-First)
   - ADK(`adk.dev`) 아키텍처 개요 (`Agent`, `Tool`, `Session/State`, `Runner`, `Event`)
   - `adk_dart` 개발 배경: Python · JS/TS · Java · Kotlin · Go 공식 SDK는 있지만 Dart/Flutter용 패키지가 없어 직접 구현
   - 3D 노트북 줌아웃으로 **ADK City** 진입 & 회의실 딥다이브 (`Agent`, `Tool`, `Session/State/Memory`, `Scope·ID`, `Runner`, `ADK 2.0`, `Why DAG?`)
1. **`01` 왜 Dart인가**: 이중 스택 제거 & Dart 단일 코드베이스로 UI · 에이전트 통합
2. **`02` 기본 동작 원리**: ADK 실행 파이프라인 도식 + 라인 하이라이트 기반 첫 번째 에이전트 코드 분석 및 실행 + 로컬 Gemma 4
3. **`03` 멀티 에이전트 · DAG**: `SequentialAgent`, `ParallelAgent`, `LoopAgent`, `1.x vs 2.0 선택 기준`, ADK 2.0 `Workflow` DAG (`JoinNode`, HITL)
4. **`04` Tool · OpenAPI**: LLM-Runner 간 Tool Calling 파이프라인 + `FunctionTool`(VM 조건부 리플렉션 스키마 추론), `OpenAPI $ref`, `SkillToolset`
5. **`05` MCP · A2A · 평가**: `adk_mcp` (`Streamable HTTP` vs `Stdio`), `A2A` (순수 Dart `HttpA2aClient` · `RemoteA2aAgent`로 다른 언어(Python/Go) 에이전트 연동), **`adk eval` (18종 내장 메트릭 · `pass@k` / `pass^k` · `AgentEvaluator` CI 자동화)**
6. **`06` `adk web` (우주선) & Flutter 통합**: 송도 상공 우주선 관제실 모니터에서 `adk web` (`/dev-ui` · `WKWebView` / 내장 `adk_dart` 콘솔) 시연 + `flutter_adk` (`material_ui` · Web/WASM `adk_core` · 위젯 43종 · 컨트롤러 7개 · 순수 Dart `adk_litertlm`) (`adk_dart 2026.12.11` / `adk-python 2.16.1` 기준)
7. **`07` 마무리 · Q&A**: 패키지·CLI 빠른 시작 정리 + 현장 Q&A (밤하늘 Dash 불꽃놀이 · 144대 LED 드론쇼 · 루프탑 노트북 덮기 피날레)

> 발표 진행 흐름(`00`~`07`)에 따라 3D 도시의 시간대가 **아침 -> 낮 -> 노을 -> 밤하늘(Dash 불꽃놀이 + 144대 `ADK`·`Dash`·`GDG`·`DEVFEST` LED 드론쇼)**로 자연스럽게 전환되며, 마지막 `마무리` 비트에서 루프탑 카페 노트북으로 돌아가 덮개를 닫으며 발표를 마칩니다.
