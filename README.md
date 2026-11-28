# Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기

> **GDG DevFest 2026 인천 · 세션 3 (15:10–15:50 · 104–106호)**  
> **발표자**: 박제창 (Google Developer Expert Dart & Flutter · GDG Golang Korea · Flutter Seoul · `adk_dart` 제작/메인테이너)  
> **웹 슬라이드 (GitHub Pages)**: <https://jaichangpark.github.io/devfest-2026-incheon-adk-slides/>

Google의 오픈소스 **Agent Development Kit (ADK)** 아키텍처를 Dart 네이티브로 구현한 **`adk_dart`** 와 **`flutter_adk`** 를 소개하는 인터랙티브 3D 발표 앱입니다. Python · JS/TS · Java · Go 공식 SDK는 있지만 Dart/Flutter용 ADK 패키지가 없어 직접 만들게 된 배경부터, ADK의 기본 동작 원리(`Agent` · `Tool` · `Session` · `Runner` · `Stream<Event>`), 멀티 에이전트 오케스트레이션(`Sequential`, `Parallel`, `Loop`, `Workflow 2.0 DAG`), `adk_mcp`, `A2A`, Flutter 멀티플랫폼 확장까지 슬라이드 안에서 직접 코드를 실행하며 살펴봅니다.

---

## 실행 방법

### 1. macOS 데스크톱 앱 (발표용 권장 · 실제 `flutter_adk` 풀 런타임)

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

*(기본 모델은 `gemini-4-hydrogen`이며, `L` 실시간 패널 설정에서 `gemini-4-hydrogen` · `gemini-4-argon` · `gemini-4-neon` · `gemini-4-carbon` 선택 및 **자동 폴백(기본 8초 타임아웃 · 오류 시 오프라인 `InMemoryRunner` 자동 전환)** 설정을 지원합니다. API 키가 없어도 macOS/VM에서는 실제 `flutter_adk`가 오프라인 러너로 바로 동작합니다.)*

### 2. Web 빌드 및 GitHub Pages 배포 (`gh-pages`)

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
| `→` / `Space` / `PageDown` / `Enter` | 다음 슬라이드 / 단계 |
| `←` / `Backspace` / `PageUp` | 이전 슬라이드 / 뒤로 가기 |
| `0` – `7` | 해당 섹션(`00`~`07`)으로 바로 이동 |
| `Home` / `End` | 현재 섹션 처음 / 끝으로 |
| `O` | 전체 3D 지도 보기 |
| `L` | 우측 `flutter_adk` 실시간 데모 패널 열기/닫기 |
| `R` | 현재 슬라이드 예제 코드 바로 실행 (해당 Dash 반응) |
| `B` / `.` | 화면 끄기 / 켜기 (블랙아웃) |
| `H` | 단축키 도움말 |
| 마우스 드래그 / 더블클릭 | 현재 3D 화면 주변 둘러보기 / 원위치 |

---

## 세션 구성 (Sections `00`–`07`)

0. **2D 오프닝 → 3D 노트북 줌아웃 (`00` 도입부)**:
   - 발표 제목: *Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기*
   - 발표자 소개 (박제창 · GDE Dart-Flutter / GDG Golang Korea / Flutter Seoul)
   - Google ADK(`adk.dev`) 핵심 개념 소개 (`Agent`, `Tool`, `Session/State`, `Runner`, `Event`)
   - `adk_dart` 제작 동기: Python · JS/TS · Java · Go에는 공식 ADK가 있지만 Dart/Flutter용이 없어 직접 구현
   - 3D 노트북 줌아웃으로 **ADK 에이전트 시티** 진입
1. **`01` 왜 Dart인가**: 이중 스택 구조 제거 & Dart 단일 코드베이스로 UI와 에이전트 통합
2. **`02` 기본 동작 원리**: ADK 5단계 실행 루프 도식 + 큰 폰트·라인 하이라이트 기반 첫 번째 에이전트 코드 설명 및 실행
3. **`03` 멀티 에이전트 · DAG**: `SequentialAgent`, `ParallelAgent`, `LoopAgent`, ADK 2.0 `Workflow` DAG (`JoinNode`, HITL)
4. **`04` 툴 & OpenAPI**: LLM-Runner 간 함수 호출 원리 + `FunctionTool`, `OpenAPI $ref`, `SkillToolset`
5. **`05` MCP & A2A**: `adk_mcp` (`Streamable HTTP` vs `Stdio`) & `A2A` (`RemoteA2aAgent`로 Python/Go 에이전트 협업)
6. **`06` Flutter 확장 & 데모**: `flutter_adk` (`adk_core` + 위젯 40여 종) + 슬라이드 내 실시간 실행 데모
7. **`07` 도입 기준 · Q&A**: `앱 내 실행 (flutter_adk)` ⇄ `전용 서버 (adk api_server)` 트레이드오프 + Q&A
