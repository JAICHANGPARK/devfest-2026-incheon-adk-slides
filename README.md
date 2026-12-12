<div align="center">

# Dart와 Flutter로 끝내는 AI 에이전트 개발<br/>ADK Dart 소개와 실전 활용기

**GDG DevFest 2026 인천 · 세션 3 (15:10–15:50 · 102–103호)**

오픈소스 **Agent Development Kit (ADK)** 아키텍처를 Dart 네이티브로 구현한 **`adk_dart`** 와 **`flutter_adk`** 를 소개하는 인터랙티브 3D Flutter 발표 앱입니다.

[![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.14%2B-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![flutter_adk](https://img.shields.io/badge/flutter__adk-2026.12.11-0F766E)](https://github.com/adk-labs/adk_dart)
[![flutter_scene](https://img.shields.io/badge/flutter__scene-0.24.6-6D28D9)](https://pub.dev/packages/flutter_scene)
[![Live Slides](https://img.shields.io/badge/Live%20Slides-GitHub%20Pages-16A34A)](https://jaichangpark.github.io/devfest-2026-incheon-adk-slides/)
[![YouTube](https://img.shields.io/badge/YouTube-Talk%20Replay-FF0000?logo=youtube&logoColor=white)](https://youtu.be/75k5dS2EWgk?si=viVzrqR2O-QDpUHM)

[웹 슬라이드 (GitHub Pages)](https://jaichangpark.github.io/devfest-2026-incheon-adk-slides/) · [발표 영상 (YouTube)](https://youtu.be/75k5dS2EWgk?si=viVzrqR2O-QDpUHM) · [`adk_dart` GitHub](https://github.com/adk-labs/adk_dart) · [공식 ADK 문서](https://adk.dev)

</div>

---

## 주요 특징

- **인터랙티브 3D 송도 ADK 시티 (`flutter_scene`)**: 2D 인트로 커버에서 3D 루프탑 노트북으로 줌아웃해 송도 도심·회의실·온프레미스 데이터센터·우주선 관제실을 오가며, 밤하늘 144대 LED 드론쇼(`ADK` · `Dash` · `GDG` · `DEVFEST`)와 불꽃놀이, 루프탑 클로징까지 단일 Flutter 앱으로 구현했습니다.
- **슬라이드 내 실시간 `flutter_adk` 런타임**: `SequentialAgent`, `ParallelAgent`, `LoopAgent`, `ADK 2.0 Workflow (DAG)`, `Tool`, `MCP`, `A2A`, `adk eval`을 라인 하이라이트 코드와 함께 슬라이드 안에서 바로 실행합니다. `Gemini 4` · 로컬 `Gemma 4`는 물론 API 키가 없을 때도 내장 `InMemoryRunner`로 자동 폴백됩니다.
- **로컬 LLM (LM Studio · Ollama) & `adk web` 라이브 스튜디오**: 30번 슬라이드에서 로컬 Gemma 4 + `web_search` FunctionTool을, 74번 슬라이드에서 실제 `adk web` (`/dev-ui/`) 또는 오프라인 내장 콘솔을 시연합니다.
- **멀티플랫폼 (macOS · Web WASM · 모바일 브라우저)**: macOS 네이티브 풀 런타임과 멀티윈도우 발표자 뷰(`N`), GitHub Pages용 WASM 빌드(`ENABLE_PRESENTER_NOTES=false` 트리쉐이킹), 모바일 Safari/Chrome 터치 컨트롤 바 및 스와이프를 지원합니다.
- **번들 코드 폰트 & 66개 자동화 테스트**: 오프라인에서도 일관된 코드 렌더링을 위해 `JetBrains Mono`(SIL OFL)를 내장했고, 66개 단위·위젯 테스트로 레이아웃 오버플로우와 런타임 동작을 검증합니다.

---

## 빠른 시작

### 사전 요구사항

- **Flutter `3.50+` / Dart `3.14+`** ([pubspec.yaml](pubspec.yaml) `sdk: ^3.14.0`)
- 풀 기능(네이티브 `flutter_adk`, 멀티윈도우 발표자 뷰, `WKWebView` `adk web`)은 **macOS 데스크톱** 기준입니다.
- 설치 없이 바로 슬라이드를 보려면 브라우저(데스크톱·모바일)에서 [GitHub Pages 웹 슬라이드](https://jaichangpark.github.io/devfest-2026-incheon-adk-slides/)를 여세요.

### 1. 원클릭 실행 (macOS 발표 앱 + `adk web` 동시 기동)

`.env.local`에 `GEMINI_API_KEY`를 넣어 두면 **발표 앱(`flutter_adk`)**과 **74번 슬라이드 `adk web` 서버(`:8000`)**가 같은 설정으로 함께 기동됩니다. API 키가 없어도 오프라인 폴백 모드로 바로 동작합니다.

```bash
cp .env.example .env.local
# (선택) .env.local 에 GEMINI_API_KEY=AIza... 입력 (.gitignore 처리됨)

./scripts/start_presentation.sh
```

- 옵션: `--debug` (디버그 빌드), `--no-web` (`adk web` 제외), `--web-only` (`adk web`만 실행), `--keep-web` (앱 종료 후에도 `adk web` 유지)
- 별도로 `adk web`만 실행할 때는 `./scripts/run_adk_web_demo.sh`를 사용하세요.

### 2. macOS 데스크톱 단독 실행

```bash
flutter pub get
flutter run -d macos --release
```

Gemini 4 API를 직접 지정해 실행하려면:

```bash
flutter run -d macos --release \
  --dart-define=GEMINI_API_KEY=YOUR_API_KEY \
  --dart-define=GEMINI_MODEL=gemini-4-hydrogen
```

> 기본 모델은 `gemini-4-hydrogen`이며, `L` 라이브 러너 설정에서 `gemini-4-hydrogen` · `gemini-4-neon` · `gemini-4-carbon` 선택 및 **자동 폴백(기본 20초 타임아웃 · 오류 시 로컬 `InMemoryRunner` 전환)**을 지원합니다.

### 3. 브라우저(Chrome WASM) 로컬 실행

```bash
flutter run -d chrome --wasm
```

---

## AI 코딩 에이전트로 실행하기

Antigravity, Gemini CLI, Claude Code, Codex, Cursor 같은 AI 에이전트에게 아래 프롬프트를 그대로 붙여 넣으면 별도 설명 없이도 발표 앱을 바로 실행할 수 있습니다.

### 바로 복붙해서 쓰는 실행 프롬프트

```text
이 저장소의 DevFest 2026 인천 발표 앱을 실행해 줘.
1. .env.local 파일이 있고 GEMINI_API_KEY가 설정되어 있는지만 확인해 줘 (키 값은 절대 출력하지 말 것, 없으면 오프라인 폴백 모드로 진행).
2. ./scripts/start_presentation.sh 를 실행해서 74번 슬라이드 adk web 서버(http://127.0.0.1:8000/dev-ui/)와 macOS 3D 발표 앱(--release)을 함께 띄워 줘.
3. adk web 응답 여부를 확인한 뒤, 주요 단축키만 짧게 안내해 줘.
```

### 상황별 요청 프롬프트

| 상황 | 복사해서 붙여 넣을 프롬프트 | 내부 실행 동작 |
| :--- | :--- | :--- |
| **API 키 없이 빠르게 로컬 실행** | `"API 키 없이 이 발표 앱을 macOS에서 바로 실행해 줘."` | `./scripts/start_presentation.sh --no-web` (내장 `InMemoryRunner` 폴백) |
| **풀 실행 (발표 앱 + `adk web`)** | `".env.local 확인 후 ./scripts/start_presentation.sh 로 발표 앱과 adk web을 같이 띄워 줘."` | `.env.local` 로드 후 `:8000` `adk web` + macOS `--release` 동시 기동 |
| **로컬 Gemma 4 데모까지 점검** | `"발표 앱을 실행하고 LM Studio(1234) 또는 Ollama(11434)에 Gemma 4 서버가 떠 있는지도 확인해 줘."` | `./scripts/start_presentation.sh` + 로컬 엔드포인트(`localhost:1234/v1` · `localhost:11434/v1`) 확인 |
| **브라우저(Chrome)에서 실행** | `"이 발표 앱을 Chrome WASM 모드로 실행해 줘."` | `flutter run -d chrome --wasm` |
| **PDF 내보내기 / 웹 배포** | `"76장 PDF를 생성해 줘."` / `"gh-pages로 웹 배포해 줘."` | `./scripts/export_slides_pdf.sh` · `./scripts/deploy_gh_pages.sh` |

<details>
<summary><strong>AI 에이전트용 실행 규칙 (Agent Quick Reference)</strong></summary>

- **요구 환경**: Flutter `3.50+` / Dart `3.14+`. 풀 기능은 macOS 데스크톱 기준.
- **기본 실행 명령**: `./scripts/start_presentation.sh` (`.env.local` 자동 로드, `:8000` `adk web` + `flutter run -d macos --release`).
- **보안 규칙**: `.env.local`의 `GEMINI_API_KEY` 값은 터미널 출력·로그·커밋에 절대 노출하지 않고 설정 유무만 확인.
- **오프라인 폴백**: API 키가 없거나 20초 타임아웃/네트워크 오류가 발생하면 내장 `InMemoryRunner`로 자동 전환.
- **로컬 LLM 엔드포인트**: LM Studio `http://localhost:1234/v1` (예: `google/gemma-4-e2b`), Ollama `http://localhost:11434/v1` (`gemma4:e2b`, `gemma4:e4b`).
- **GitHub Pages 배포**: 수동 빌드 대신 `./scripts/deploy_gh_pages.sh` 사용 (`--wasm --release --dart-define=ENABLE_PRESENTER_NOTES=false` + `flutter_scene_generated/.gitignore` 자동 정리로 3D 셰이더 번들 누락 방지).
- **샌드박스 프록시 환경**: 셸에 `http_proxy`/`https_proxy`가 잡혀 있으면 `env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY NO_PROXY=127.0.0.1,localhost`를 붙여 `flutter`, `dart`, `curl` 실행 (`start_presentation.sh`와 `deploy_gh_pages.sh`에는 이미 적용됨).

</details>

---

## 라이브 데모 가이드

### 1. 로컬 Gemma 4 + `web_search` (30번 슬라이드)

- **지원 런타임**: LM Studio (`http://localhost:1234/v1`) 또는 Ollama (`http://localhost:11434/v1`)
- 슬라이드 상단 **`서버 확인`** 버튼을 누르면 로드된 모델(예: `google/gemma-4-e2b`)을 자동 인식합니다.
- 추천 테스트 질문:
  - `"이름이 무엇인가요?"` *(툴 미호출 대조용)*
  - `"인천 송도 근처 맛있는 젤라또 집 찾아줘"` *(`web_search` FunctionTool 호출)*
  - `"최신 Flutter 릴리즈와 adk_dart 패키지 정보를 웹 검색해서 3줄로 요약해줘"`

### 2. `adk web` Dev UI 스튜디오 (74번 슬라이드)

- `./scripts/start_presentation.sh` 또는 `./scripts/run_adk_web_demo.sh` 실행 시 `http://127.0.0.1:8000/dev-ui/`가 기동되며 `devfest_incheon_agent`(`get_devfest_session_info`, `get_incheon_weather` 툴 포함)가 연결됩니다.
- 추천 테스트 질문:
  - `"DevFest 2026 인천 세션 3 알려줘"` *(32개 행사 타임테이블 검색 툴)*
  - `"인천 송도 현재 날씨 알려줘"` *(실시간 Open-Meteo API 툴)*
  - `"DevFest 2026 인천에서 ADK 관련 세션과 90분 핸즈온 일정을 알려줘"`

---

## 조작법 & 단축키

| 단축키 | 동작 |
| :--- | :--- |
| `→` / `Space` / `PageDown` / `Enter` | 다음 슬라이드 / 스텝 |
| `←` / `Backspace` / `PageUp` | 이전 슬라이드 / 스텝 |
| `0` – `7` | 섹션 `00`–`07` 바로 이동 |
| `Home` / `End` | 현재 섹션 처음 / 끝 |
| `O` | 전체 3D 송도 맵 토글 |
| `L` | 우측 `flutter_adk` 라이브 데모 패널 토글 |
| `N` / `Shift+N` | 발표자 뷰 별도 창 토글 (macOS 멀티윈도우 · 타이머/리셋/실시간 미리보기) / 인앱 오버레이 |
| `R` | 현재 슬라이드 코드 실행 (해당 Dash 반응) |
| `B` / `.` | 화면 가리기 / 복귀 (블랙아웃) |
| `H` | 단축키 도움말 |
| 마우스 드래그 / 더블클릭 | 3D 씬 자유 회전 / 카메라 원위치 |

> **모바일 브라우저**: 화면 하단에 네이티브 해상도 컨트롤 바(`← 이전` · 섹션 선택 시트 · `다음 →`)가 표시되며, 2D 슬라이드에서는 좌우 스와이프도 지원합니다.

---

## 슬라이드 구성 (76 Slides · Sections `00`–`07`)

| 섹션 | 슬라이드 | 주요 내용 |
| :--- | :---: | :--- |
| **`00` 시작하며** | `1–9` | 타이틀, 발표자 소개, AI Agent vs LLM, Agent SDK와 ADK 필요성, `adk_dart` 개발 배경, 3D 루프탑 노트북 줌아웃 |
| **`00` ADK 핵심 구조** | `10–16` | `Agent`, `Tool`, `Session · State · Memory`, `Scope · ID`, `Runner · Event`, `ADK 2.0`, `Why DAG?` |
| **`01` 왜 Dart인가** | `17–19` | 이중 스택 제거(Before & After 3D 스마트폰), `adk_dart` · `flutter_adk` 패키지 의존성 및 선택 기준 |
| **`02` 기본 동작 원리** | `20–30` | Runner 실행 루프 5단계, 첫 번째 에이전트 코드 & 라이브 실행, 온프레미스 데이터센터 로컬 Gemma 4 + `web_search` |
| **`03` 멀티 에이전트 · DAG** | `31–55` | `SequentialAgent`, `ParallelAgent`, `LoopAgent`, `1.x vs 2.0 선택 기준`, ADK 2.0 `Workflow` DAG (`JoinNode` · HITL) |
| **`04` Tool · OpenAPI** | `56–61` | Tool Calling 파이프라인, `FunctionTool` (VM 조건부 리플렉션 스키마), `OpenAPI $ref`, `SkillToolset` |
| **`05` MCP · A2A · 평가** | `62–72` | `adk_mcp`, 순수 Dart `HttpA2aClient` · `RemoteA2aAgent`, `adk eval` (18종 메트릭 · `pass@k`/`pass^k` · CI 자동화) |
| **`06` `adk web` · Flutter** | `73–75` | 우주선 관제실 `adk web` (`/dev-ui/`) 시연, `flutter_adk` (`material_ui` · Web/WASM `adk_core` · 위젯 43종 · `adk_litertlm`) |
| **`07` 마무리 · Q&A** | `76` | Quick Start · Q&A 요약, LinkedIn & 발표 영상 YouTube QR, 밤하늘 144대 LED 드론쇼 및 루프탑 노트북 클로징 |

> 발표 진행(`00`–`07`)에 따라 3D 도시의 시간대가 **아침 → 낮 → 노을 → 밤하늘(144대 LED 드론쇼 + Dash 불꽃놀이)**로 자연스럽게 전환됩니다. (`adk_dart 2026.12.11` / `adk-python 2.16.1` 기준)

---

## 프로젝트 구조

```text
devfest-2026-incheon-adk-slides/
├── lib/
│   ├── main.dart                    # 앱 진입점, 단축키, 모바일 웹 컨트롤, 멀티윈도우 브릿지
│   ├── talk/                        # 76장 슬라이드 데이터, 2D 딥다이브, 발표자 뷰, 스크립트(speaker_notes.dart)
│   ├── world/                       # 3D 송도 시티, 4개 인테리어 씬, Dash 마스코트, 드론쇼·불꽃놀이·교통
│   ├── demo/                        # flutter_adk 라이브 런타임, LM Studio/Gemma 4, adk web 스튜디오, 32개 세션 카탈로그
│   └── theme/                       # 컬러 팔레트 및 타이포그래피 (JetBrains Mono 코드 폰트 포함)
├── assets/
│   ├── models/                      # 3D GLB 에셋 및 크레딧(CREDITS.md)
│   ├── images/                      # 커버, 언어 로고, LinkedIn·YouTube QR 코드
│   └── fonts/                       # 번들 JetBrains Mono 폰트 (SIL OFL 1.1)
├── scripts/
│   ├── start_presentation.sh        # .env.local 기반 adk web + macOS 앱 동시 실행
│   ├── run_adk_web_demo.sh          # DevFest 2026 타임테이블·송도 날씨 adk web 에이전트 생성/기동
│   ├── deploy_gh_pages.sh           # Web WASM 빌드(노트 비활성화) 및 gh-pages 배포
│   └── export_slides_pdf.sh         # 76페이지 16:9 Retina PNG/PDF 추출
├── tool/                            # 발표자 노트 JSON 내보내기, 3D 랙/에셋 생성 스크립트
├── docs/SPEAKER_SCRIPT.md           # 전 76페이지 발표 스크립트 전문
└── test/talk_controller_test.dart   # 66개 단위·위젯·레이아웃 검증 테스트
```

---

## 테스트 · 빌드 · 배포

```bash
# 정적 분석 및 테스트 (66개 단위·위젯 테스트)
dart analyze
flutter test --no-pub

# GitHub Pages Web WASM 빌드 & 배포 (발표자 노트 비활성화 + 3D 셰이더 번들 포함)
./scripts/deploy_gh_pages.sh

# 76페이지 16:9 Retina PDF 내보내기 (exports/ 생성, .gitignore 처리됨)
./scripts/export_slides_pdf.sh
```

---

## 크레딧 및 발표자

- **3D 에셋**: [assets/models/CREDITS.md](assets/models/CREDITS.md) (Kenney 3D Kits CC0 1.0, 프로젝트 전용 GPU 랙·한옥/겨울 소품 GLB, Flutter Dash)
- **코드 폰트**: JetBrains Mono (SIL Open Font License 1.1)
- **발표자**: **박제창 (Jaichang Park)** · Google Developer Expert (Dart & Flutter) · GDG Golang Korea · Flutter Seoul · [LinkedIn](https://www.linkedin.com/in/park-jaichang/)
