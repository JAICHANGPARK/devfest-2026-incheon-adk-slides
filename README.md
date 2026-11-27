# ADK Dart 3D Slides — DevFest 2026 인천

> **GDG DevFest 2026 인천 · 세션 3 (15:10–15:50 · 104–106호)**  
> **발표자**: 박제창 (GDE Dart-Flutter · GDG Golang Korea · Flutter Seoul)  
> **주제**: Python · TypeScript 백엔드 없는 `adk_dart` 실전 활용기 (`Stream<Event>`, 멀티 에이전트/DAG, `adk_mcp`, A2A, `flutter_adk`)  
> **웹 슬라이드 (GitHub Pages)**: <https://jaichangpark.github.io/devfest-2026-incheon-adk-slides/>

[`Rahiche/text-rendering-3d-slides`](https://github.com/Rahiche/text-rendering-3d-slides) 스타일을 모티브로, **`flutter_scene` 3D 도시(ADK 런타임 시티)** 와 **실제 `flutter_adk` 앱 내 런타임**을 결합한 Flutter macOS/Web 인터랙티브 발표 앱입니다.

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

*(기본 모델은 `gemini-4-hydrogen`이며, `L` 실시간 패널 설정에서 `gemini-4-hydrogen` · `gemini-4-argon` · `gemini-4-neon` · `gemini-4-carbon` 선택 또는 직접 입력을 지원합니다. API 키가 없어도 macOS/VM에서는 실제 `flutter_adk`의 `InMemoryRunner`, `SequentialAgent`, `ParallelAgent`, `LoopAgent`, `Workflow`, `FunctionTool`, `McpToolset`이 내장 오프라인 러너로 바로 동작합니다.)*

### 2. Web 빌드 및 GitHub Pages 배포 (`gh-pages`)

브라우저 환경에서는 `dart:ffi`/`dart:io` 의존성을 분리한 웹 전용 런타임으로 컴파일되어, `flutter_scene` WebGL2 3D 렌더링과 동일한 Dash 에이전트 트레이스·Gemini REST 연동을 지원합니다.

```bash
flutter build web --release --base-href /devfest-2026-incheon-adk-slides/
```

`gh-pages` 브랜치로 한 번에 빌드·배포하려면:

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

## 세션 3D 도시 구성 (Sections `00`–`07`)

0. **2D 오프닝 → 3D 노트북 줌아웃 (`00` 도입부)**: 평범한 흰색 2D 슬라이드 5장으로 시작해, 마지막 슬라이드에서 카메라가 옥상 책상 위 3D 노트북 화면으로부터 로그 곡선으로 줌아웃되며 **ADK 런타임 시티** 전체가 드러납니다.
1. **`00` adk_dart 소개**: 전체 구조 + 생태계 패키지 5종(`adk`, `adk_dart`, `flutter_adk`, `adk_mcp`, `adk_litertlm`)
2. **`01` 왜 Dart인가?**: 기존 이중 스택 vs `adk_dart` 앱 내 직접 실행
3. **`02` 코어 런타임 · Stream**: `Stream<Event>` 파이프라인 애니메이션 + 실시간 `InMemoryRunner` 트레이스
4. **`03` 멀티 에이전트 · DAG**: `SequentialAgent`, `ParallelAgent`, `LoopAgent`, ADK 2.0 `Workflow` DAG (`JoinNode`, HITL)
5. **`04` Tool · OpenAPI · Skill**: `FunctionTool`, `OpenAPI` (`$ref` 자동 참조), `SkillToolset`
6. **`05` MCP · A2A 연동**: `adk_mcp` (`Streamable HTTP` vs `Stdio`) & `A2A` (Python/Go 에이전트 협업)
7. **`06` Flutter 멀티플랫폼**: `flutter_adk` Web/WASM + 슬라이드 내 실시간 데모
8. **`07` 도입 기준 · Q&A**: `앱 내 실행 (flutter_adk)` ⇄ `전용 서버 (adk api_server)` 시소(`FactScale`) + Q&A
