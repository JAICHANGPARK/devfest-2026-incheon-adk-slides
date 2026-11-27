import 'package:vector_math/vector_math.dart' as vm;

import '../demo/demo_scenarios.dart';
import '../theme/deck_theme.dart';
import '../world/desk_scene.dart';
import '../world/districts.dart';
import '../world/shot.dart';
import 'intro_slides.dart';
import 'talk_models.dart';

/// Panoramic aerial framing of the entire ADK Runtime City.
final Shot overviewCityShot = Shot.at(0, 38, 52, 0, 2, 0, fov: 46, drift: 0.35);

/// World-space 3D pins for the aerial overview map.
final List<TalkPin> _cityOverviewPins = <TalkPin>[
  TalkPin(
    vm.Vector3(-24, 8.2, 14),
    '01 시작점',
    order: 1,
    sub: '앱 내 직접 실행',
    color: DeckPalette.cyan,
  ),
  TalkPin(
    vm.Vector3(-16, 6.0, -18),
    '02 이벤트 스트림',
    order: 2,
    sub: 'Stream<Event>',
    color: DeckPalette.amber,
  ),
  TalkPin(
    vm.Vector3(12, 7.2, -24),
    '03 오케스트레이션',
    order: 3,
    sub: 'Seq · Par · Loop · DAG',
    color: DeckPalette.indigo,
  ),
  TalkPin(
    vm.Vector3(28, 6.2, -4),
    '04 툴 & 스킬',
    order: 4,
    sub: 'Function · OpenAPI',
    color: DeckPalette.amber,
  ),
  TalkPin(
    vm.Vector3(22, 7.0, 22),
    '05 외부 연동',
    order: 5,
    sub: 'adk_mcp · A2A',
    color: DeckPalette.magenta,
  ),
  TalkPin(
    vm.Vector3(0, 7.6, 0),
    '06 Flutter 광장',
    order: 6,
    sub: 'flutter_adk · WASM',
    color: DeckPalette.emerald,
  ),
  TalkPin(
    vm.Vector3(-18, 6.5, 28),
    '07 선택 기준',
    order: 7,
    sub: '인앱 ⇄ 서버',
    color: DeckPalette.coral,
  ),
];

/// Builds all 8 sections (`00`–`07`) for the DevFest 2026 Incheon session.
List<TalkSection> buildTalkSections() => <TalkSection>[
  // ── 00: 오프닝 & 패키지 구성 ─────────────────────────────────────────────
  TalkSection(
    number: '00',
    title: 'adk_dart 소개',
    subtitle: 'DevFest 2026 인천 · 세션 3 (15:10–15:50)',
    badges: const ['adk_dart', 'Stream<Event>', 'flutter_adk'],
    stops: [
      TalkStop(
        id: 'intro_2d',
        label: '2D 오프닝',
        card: const TalkCard(
          'adk_dart',
          'Python · TypeScript 백엔드 없이 Dart로 구현하는 AI Agent 런타임',
          [],
        ),
        beats: [
          for (var page = 0; page < IntroSlides.count; page++)
            TalkBeat(
              shot: DeskScene.screenLockShot,
              fly: 0.4,
              showCard: false,
              district: DistrictId.overview,
              overlayMode: SlideOverlayMode.intro2d,
              introPage: page,
            ),
          TalkBeat(
            shot: DeskScene.revealEndShot,
            fly: 3.2,
            showCard: false,
            district: DistrictId.overview,
            overlayMode: SlideOverlayMode.deskReveal,
            introPage: IntroSlides.count - 1,
            useDeskRevealFlight: true,
            pins: _cityOverviewPins,
          ),
        ],
      ),
      TalkStop(
        id: 'title',
        label: '전체 구조',
        card: const TalkCard(
          'Python · TS 백엔드 없는\nADK Dart 실전 활용기',
          'Google Agent Development Kit(ADK) 아키텍처를 Dart 네이티브로 구현한 오픈소스 adk_dart와 Flutter 멀티플랫폼 확장',
          [
            FactRow('발표자', '박제창 · GDE Dart-Flutter / GDG Golang Korea'),
            FactRow('세션', 'GDG DevFest 2026 인천 · 세션 3 (15:10–15:50)'),
            FactRow('실행 환경', '지금 보시는 발표 화면 자체가 Flutter 3D + adk_dart 앱입니다', accent: true, accentColor: DeckPalette.cyan),
          ],
          eyebrow: 'DEVFEST 2026 INCHEON · AI AGENT · DATA',
        ),
        beats: [
          TalkBeat(
            shot: DeskScene.revealEndShot,
            fly: 1.4,
            district: DistrictId.overview,
            pins: _cityOverviewPins,
          ),
        ],
      ),
      TalkStop(
        id: 'ecosystem',
        label: '패키지 5종',
        card: const TalkCard(
          'adk_dart 생태계 패키지 5종',
          '앱 내부 실행부터 백엔드 서버, MCP 연동, 온디바이스 추론까지 하나의 Dart 타입 체계로 이어집니다.',
          [
            FactRow('adk', '공식 CLI 도구 (create · run · web · eval · deploy)', accent: true, accentColor: DeckPalette.amber),
            FactRow('adk_dart', '코어 런타임 · Workflow 2.0 DAG · A2A · OpenAPI'),
            FactRow('flutter_adk', 'Web 지원 adk_core + 40여 종 UI 위젯 + WASM', accent: true, accentColor: DeckPalette.emerald),
            FactRow('adk_mcp', '독립형 MCP 클라이언트 (Streamable HTTP · Stdio)'),
            FactRow('adk_litertlm', '온디바이스 Gemini Nano / LiteRT 가속 연동'),
          ],
          eyebrow: '00 · 패키지 아키텍처',
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(0, 12.5, 19.5, 0, 3.4, -2.0, fov: 42),
            fly: 1.8,
            district: DistrictId.flutterPlaza,
            pins: [
              TalkPin(vm.Vector3(-4.5, 6.2, -5.6), 'adk CLI', color: DeckPalette.amber),
              TalkPin(vm.Vector3(-2.3, 7.3, -6.9), 'adk_dart', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(0.0, 6.8, -7.2), 'flutter_adk', color: DeckPalette.emerald),
              TalkPin(vm.Vector3(2.3, 5.8, -6.9), 'adk_mcp', color: DeckPalette.magenta),
              TalkPin(vm.Vector3(4.5, 5.2, -5.6), 'adk_litertlm', color: DeckPalette.indigo),
            ],
          ),
        ],
      ),
    ],
  ),

  // ── 01: 왜 Dart로 ADK를 만들었을까? ──────────────────────────────────────
  TalkSection(
    number: '01',
    title: '왜 Dart인가?',
    subtitle: '백엔드 의존을 줄이고 앱 안에서 바로 돌아가는 에이전트 런타임',
    badges: const ['단일 스택', 'adk-python 2.15.1 기능 호환'],
    stops: [
      TalkStop(
        id: 'before_now',
        label: 'Before → Now',
        card: const TalkCard(
          '매번 Python 서버부터 띄워야 할까요?',
          '초기 서비스 검증 단계에서 별도 에이전트 백엔드를 두면 배포 파이프라인, API 스키마 동기화, 응답 지연이 모두 늘어납니다.',
          [
            FactRow('기존 방식', 'Flutter UI → API 게이트웨이 → Python/TS 서버 → ADK (이중 스택)', accent: true, accentColor: DeckPalette.coral),
            FactRow('adk_dart', 'Dart · Flutter 앱 안에서 Agent · Runner · Session 직접 실행', accent: true, accentColor: DeckPalette.cyan, beat: 1),
            FactRow('호환성', 'adk-python 2.15.1 및 adk-web과 핵심 기능 호환 · 단일 코드베이스', beat: 1),
          ],
          eyebrow: '01 · 문제 정의',
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(-29, 9.5, 29, -24.5, 3.2, 14, fov: 40),
            chapter: true,
            district: DistrictId.entryGate,
            pins: [
              TalkPin(vm.Vector3(-27.3, 6.8, 14), '기존: UI + 별도 백엔드', color: DeckPalette.coral),
              TalkPin(vm.Vector3(-20.8, 7.6, 14), '현재: 앱 내 adk_dart 통합', color: DeckPalette.cyan),
            ],
          ),
          TalkBeat(
            shot: Shot.at(-15.5, 7.0, 24.5, -20.8, 3.6, 14, fov: 36),
            fly: 1.3,
            district: DistrictId.entryGate,
            pins: [
              TalkPin(vm.Vector3(-20.8, 7.6, 14), '단일 런타임 · 네트워크 홉 제거', color: DeckPalette.cyan),
            ],
          ),
        ],
      ),
    ],
  ),

  // ── 02: 코어 런타임 & Stream<Event> ──────────────────────────────────────
  TalkSection(
    number: '02',
    title: '코어 런타임 · Stream',
    subtitle: '정적 타입과 Dart async* 스트림 기반의 코드 중심 실행 구조',
    badges: const ['LlmAgent', 'InMemoryRunner', 'Stream<Event>'],
    stops: [
      TalkStop(
        id: 'stream_model',
        label: 'Stream<Event>',
        card: TalkCard(
          'stream_dash · Stream<Event> 런타임',
          '컨트롤 데스크의 stream_dash가 async* 스트림으로 Event 패킷을 방출하면, 고속도로를 건너 Flutter 모니터로 실시간 전달됩니다.',
          const [
            FactRow('1. Agent', 'Agent(name: "stream_dash") — 프롬프트 · 모델 · 툴 정의'),
            FactRow('2. Runner', 'InMemoryRunner — 세션 상태 관리와 툴 호출 루프 처리'),
            FactRow('3. Stream', 'runner.runAsync() → Thought · ToolCall · 텍스트 실시간 스트리밍', accent: true, accentColor: DeckPalette.cyan),
          ],
          eyebrow: '02 · 이벤트 파이프라인',
          codeTitle: DemoScenarios.of(DemoScenarioId.streamSingle).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.streamSingle).runnableCode,
          runnableScenario: DemoScenarioId.streamSingle,
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(-25, 11.5, -4, -16, 3.4, -18, fov: 42),
            chapter: true,
            district: DistrictId.eventHighway,
            pins: [
              TalkPin(vm.Vector3(-24.2, 6.2, -18), 'stream_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(-16, 4.8, -18), 'Event Highway', color: DeckPalette.amber),
              TalkPin(vm.Vector3(-7.5, 6.8, -18), 'Flutter UI 모니터', color: DeckPalette.emerald),
            ],
          ),
          TalkBeat(
            shot: Shot.at(-8, 8.2, -5.5, -16, 3.3, -18, fov: 38),
            fly: 1.4,
            district: DistrictId.eventHighway,
            showLivePanel: true,
            livePresetPrompt: 'DevFest 2026 인천 세션 3 핵심 정보를 조회해서 정리해줘',
          ),
        ],
      ),
    ],
  ),

  // ── 03: 멀티 에이전트 & ADK 2.0 Workflow DAG ─────────────────────────────
  TalkSection(
    number: '03',
    title: '멀티 에이전트 · DAG',
    subtitle: '프롬프트에 다 우겨넣지 말고 Dash 에이전트 팀으로 흐름을 나눕니다',
    badges: const ['Sequential', 'Parallel', 'Loop', 'Workflow 2.0 DAG'],
    stops: [
      TalkStop(
        id: 'sequential_relay',
        label: 'Sequential',
        card: TalkCard(
          '3마리 Dash 릴레이 (SequentialAgent)',
          '조사(scout_dash) → 작성(writer_dash) → 검수(reviewer_dash)가 바통을 넘기듯 순서대로 실행됩니다.',
          const [
            FactRow('1. scout_dash', '핵심 기술 키워드와 배경 자료 수집', accent: true, accentColor: DeckPalette.cyan),
            FactRow('2. writer_dash', '수집 결과를 받아 한국어 초안 작성', accent: true, accentColor: DeckPalette.indigo),
            FactRow('3. reviewer_dash', '기술 정확도·문장 톤 최종 검수', accent: true, accentColor: DeckPalette.emerald),
          ],
          eyebrow: '03 · 1) 순차 릴레이 스테이지',
          codeTitle: DemoScenarios.of(DemoScenarioId.sequential).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.sequential).runnableCode,
          runnableScenario: DemoScenarioId.sequential,
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(2.5, 7.6, -15.5, 6.8, 2.2, -28.6, fov: 38),
            chapter: true,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(4.0, 3.8, -28.6), '1. scout_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(6.8, 4.1, -28.6), '2. writer_dash', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(9.6, 4.4, -28.6), '3. reviewer_dash', color: DeckPalette.emerald),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'parallel_squad',
        label: 'Parallel',
        card: TalkCard(
          '3마리 Dash 동시 탐색 (ParallelAgent)',
          'web_dash · repo_dash · docs_dash가 세 갈래 발사대에서 동시에 출발해 결과를 하나로 모읍니다.',
          const [
            FactRow('web_dash', '생태계·웹/WASM 트렌드 병렬 탐색', accent: true, accentColor: DeckPalette.cyan),
            FactRow('repo_dash', 'adk_dart 패키지 구조·예제 동시 확인', accent: true, accentColor: DeckPalette.emerald),
            FactRow('docs_dash', '플랫폼별 지원 범위·제약 정리', accent: true, accentColor: DeckPalette.amber),
          ],
          eyebrow: '03 · 2) 병렬 런치패드',
          codeTitle: DemoScenarios.of(DemoScenarioId.parallel).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.parallel).runnableCode,
          runnableScenario: DemoScenarioId.parallel,
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(12.5, 8.0, -14.5, 16.8, 2.2, -28.6, fov: 38),
            fly: 1.4,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(16.8, 3.8, -30.5), 'web_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(16.8, 3.8, -28.6), 'repo_dash', color: DeckPalette.emerald),
              TalkPin(vm.Vector3(16.8, 3.8, -26.7), 'docs_dash', color: DeckPalette.amber),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'loop_arena',
        label: 'Loop',
        card: TalkCard(
          '2마리 Dash 품질 루프 (LoopAgent)',
          '기준을 통과할 때까지 drafter_dash(생성)와 critic_dash(평가)가 원형 아레나를 돌며 결과를 다듬습니다.',
          const [
            FactRow('drafter_dash', '사용자 요청에 맞는 초안 작성 및 수정', accent: true, accentColor: DeckPalette.cyan),
            FactRow('critic_dash', '품질 기준 평가 후 통과 시 루프 종료', accent: true, accentColor: DeckPalette.magenta),
            FactRow('안전장치', 'maxIterations 지정으로 무한 루프 방지'),
          ],
          eyebrow: '03 · 3) 반복 개선 아레나',
          codeTitle: DemoScenarios.of(DemoScenarioId.loop).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.loop).runnableCode,
          runnableScenario: DemoScenarioId.loop,
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(1.5, 6.8, -11.5, 6.8, 1.8, -20.8, fov: 36),
            fly: 1.4,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(5.3, 2.8, -20.8), 'drafter_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(8.3, 2.8, -20.8), 'critic_dash', color: DeckPalette.magenta),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'workflow_dag',
        label: 'Workflow 2.0 DAG',
        card: TalkCard(
          '4마리 Dash 제어탑 (ADK 2.0 DAG)',
          '보안·성능 점검 Dash가 병렬 실행된 뒤 join_dash가 결과를 병합하고, approval_dash가 최종 HITL 승인을 내립니다.',
          const [
            FactRow('병렬 노드', 'security_dash & perf_dash 동시 실행', accent: true, accentColor: DeckPalette.indigo),
            FactRow('JoinNode', 'join_dash — 두 노드 결과를 하나로 취합', accent: true, accentColor: DeckPalette.emerald),
            FactRow('HITL Gate', 'approval_dash — 최종 승인 게이트 통과', accent: true, accentColor: DeckPalette.magenta),
          ],
          eyebrow: '03 · 4) ADK 2.0 워크플로우 DAG',
          codeTitle: DemoScenarios.of(DemoScenarioId.workflowDag).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.workflowDag).runnableCode,
          runnableScenario: DemoScenarioId.workflowDag,
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(22.5, 8.8, -10.5, 17.5, 3.0, -20.8, fov: 36),
            fly: 1.4,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(14.4, 3.4, -22.4), 'security_dash', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(14.4, 3.4, -19.2), 'perf_dash', color: DeckPalette.amber),
              TalkPin(vm.Vector3(17.6, 4.5, -20.8), 'join_dash', color: DeckPalette.emerald),
              TalkPin(vm.Vector3(20.5, 5.8, -20.8), 'approval_dash (HITL)', color: DeckPalette.magenta),
            ],
          ),
        ],
      ),
    ],
  ),

  // ── 04: FunctionTool · OpenAPI · SkillToolset ────────────────────────────
  TalkSection(
    number: '04',
    title: 'Tool · OpenAPI · Skill',
    subtitle: '로컬 Dart 함수부터 사내 REST API, 재사용 가능한 Skill까지 연결합니다',
    badges: const ['FunctionTool', 'OpenAPI \$ref', 'SkillToolset'],
    stops: [
      TalkStop(
        id: 'tools_foundry',
        label: '툴 & 스킬',
        card: TalkCard(
          'tool_dash · 툴 연동과 Skill 재사용',
          '작업대 앞의 tool_dash가 Dart 함수, OpenAPI 스펙, 모듈형 Skill을 상황에 맞게 골라 호출합니다.',
          const [
            FactRow('FunctionTool', 'Dart 함수·Enum 타입을 그대로 스키마로 변환 · 컴파일 검증', accent: true, accentColor: DeckPalette.amber),
            FactRow('OpenAPI Toolset', '외부 \$ref(로컬·원격) 자동 참조 및 순환 참조 방지', accent: true, accentColor: DeckPalette.cyan),
            FactRow('SkillToolset', '인라인 · 로컬 폴더 · GCS에서 재사용 Skill 로딩'),
          ],
          eyebrow: '04 · 툴링 작업실',
          codeTitle: DemoScenarios.of(DemoScenarioId.toolsFoundry).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.toolsFoundry).runnableCode,
          runnableScenario: DemoScenarioId.toolsFoundry,
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(16.5, 10.5, 10.5, 28, 2.8, -4, fov: 40),
            chapter: true,
            district: DistrictId.toolsFoundry,
            pins: [
              TalkPin(vm.Vector3(23.8, 3.2, -1.4), 'tool_dash', color: DeckPalette.amber),
              TalkPin(vm.Vector3(25.4, 5.6, -6.0), 'FunctionTool', color: DeckPalette.amber),
              TalkPin(vm.Vector3(30.8, 5.2, -5.6), 'OpenAPI \$ref', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(28.0, 4.4, -0.8), 'SkillToolset', color: DeckPalette.emerald),
            ],
          ),
        ],
      ),
    ],
  ),

  // ── 05: MCP & A2A 프로토콜 연동 ──────────────────────────────────────────
  TalkSection(
    number: '05',
    title: 'MCP · A2A 연동',
    subtitle: '인천대교처럼 원격 MCP 서버와 Python·Go 에이전트 섬을 다리로 잇습니다',
    badges: const ['adk_mcp', 'Streamable HTTP', 'A2A AgentCard'],
    stops: [
      TalkStop(
        id: 'mcp_bridge',
        label: 'adk_mcp',
        card: TalkCard(
          'adk_mcp: 원격/로컬 MCP 통신 방식',
          '선착장의 coordinator_dash가 다리를 건너 등대 섬의 mcp_dash와 Streamable HTTP / Stdio로 통신합니다.',
          const [
            FactRow('Streamable HTTP', 'McpRemoteClient — 모바일 · 데스크톱 · Web(WASM) 전 플랫폼 지원', accent: true, accentColor: DeckPalette.cyan),
            FactRow('Stdio 파이프', 'McpStdioClient — 로컬 프로세스 실행 (VM · 데스크톱 전용)', accent: true, accentColor: DeckPalette.amber),
            FactRow('세션 복구', 'MCP 서버 재시작 시 세션 자동 재생성 및 작업 취소(Cancellation) 전파'),
          ],
          eyebrow: '05 · 외부 연동 (MCP 브리지)',
          codeTitle: DemoScenarios.of(DemoScenarioId.mcpA2a).codeTitle,
          codeSnippet: '''final mcp = McpToolset(
  connectionParams: StreamableHTTPConnectionParams(
    url: 'https://mcp.devfest.example/mcp',
  ),
); // 모바일 · 데스크톱 · Flutter Web(CORS 허용 시) 모두 동작''',
          runnableScenario: DemoScenarioId.mcpA2a,
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(14, 10.5, 36, 23, 2.6, 20, fov: 40),
            chapter: true,
            district: DistrictId.protocolBridges,
            pins: [
              TalkPin(vm.Vector3(18.5, 3.5, 18.5), 'coordinator_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(27.5, 6.8, 17.5), 'mcp_dash (MCP 등대)', color: DeckPalette.magenta),
              TalkPin(vm.Vector3(18.0, 5.2, 28.0), 'python_dash (A2A)', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(25.8, 5.2, 27.2), 'go_dash (A2A)', color: DeckPalette.emerald),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'a2a_bridge',
        label: 'A2A 프로토콜',
        card: TalkCard(
          'A2A: 언어 장벽 없는 Dash 협업',
          'coordinator_dash가 Python 섬의 python_dash, Go 섬의 go_dash와 Agent Card · JSON-RPC/SSE로 바로 협업합니다.',
          const [
            FactRow('Agent Card', 'adk generate_agent_card — 에이전트 스펙·기능을 정의하는 표준 메타데이터'),
            FactRow('RemoteA2aAgent', '원격 타 언어 에이전트를 로컬 subAgent처럼 호출', accent: true, accentColor: DeckPalette.emerald),
            FactRow('태스크 관리', '실시간 스트리밍 · 작업 취소 · 재구독 · SQLite 기반 푸시 큐 저장'),
          ],
          eyebrow: '05 · 에이전트 간 협업 (A2A 브리지)',
          codeTitle: DemoScenarios.of(DemoScenarioId.mcpA2a).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.mcpA2a).runnableCode,
          runnableScenario: DemoScenarioId.mcpA2a,
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(11, 8.2, 37.5, 22, 2.5, 25, fov: 38),
            fly: 1.3,
            district: DistrictId.protocolBridges,
            pins: [
              TalkPin(vm.Vector3(18.0, 5.2, 28.0), 'python_dash', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(25.8, 5.2, 27.2), 'go_dash', color: DeckPalette.emerald),
            ],
          ),
        ],
      ),
    ],
  ),

  // ── 06: Flutter 멀티플랫폼 & 라이브 데모 ─────────────────────────────────
  TalkSection(
    number: '06',
    title: 'Flutter 멀티플랫폼',
    subtitle: '같은 에이전트 코드를 모바일 · 데스크톱 · Web(WASM)에서 그대로 실행합니다',
    badges: const ['flutter_adk', 'WASM 지원', '라이브 데모'],
    stops: [
      TalkStop(
        id: 'flutter_adk_ui',
        label: 'flutter_adk UI',
        card: const TalkCard(
          'flutter_adk: 바로 쓰는 에이전트 UI 킷',
          'Web 환경에서도 안전한 코어(adk_core)와 40여 종 UI 위젯·7종 상태 컨트롤러로 빠르게 앱을 완성합니다.',
          [
            FactRow('바로 쓰는 위젯', 'AdkChatView · AdkDevStudioView · AdkWorkflowGraphView'),
            FactRow('Web & WASM', 'flutter build web --wasm 컴파일 지원', accent: true, accentColor: DeckPalette.emerald),
            FactRow('온디바이스 AI', 'adk_litertlm으로 오프라인 엣지 추론까지 확장', accent: true, accentColor: DeckPalette.indigo),
          ],
          eyebrow: '06 · Flutter 멀티플랫폼 확장',
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(-11, 10.5, 16.5, 0, 3.0, 0, fov: 40),
            chapter: true,
            district: DistrictId.flutterPlaza,
            pins: [
              TalkPin(vm.Vector3(0, 6.2, 0), 'adk_core + flutter_adk', color: DeckPalette.cyan),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'live_stage',
        label: '라이브 데모',
        card: const TalkCard(
          '라이브 데모: 슬라이드 안에서 직접 실행',
          '오른쪽 패널에서 7가지 ADK 시나리오를 직접 실행해 보세요. 실제 InMemoryRunner와 Workflow가 돌면서 해당 Dash가 반응합니다.',
          [
            FactRow('런타임', 'package:flutter_adk/flutter_adk.dart 직접 실행', accent: true, accentColor: DeckPalette.cyan),
            FactRow('시나리오 7종', '단일 Stream · Sequential · Parallel · Loop · DAG · 툴 · MCP/A2A'),
            FactRow('3D Dash 연동', 'Event가 발생할 때마다 실행 중인 Dash와 패킷이 반응합니다', accent: true, accentColor: DeckPalette.amber),
          ],
          eyebrow: '06 · 앱 내 실시간 실행 데모',
          runnableScenario: DemoScenarioId.streamSingle,
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(-12.5, 8.0, 11.5, 2.0, 2.8, -1.0, fov: 38),
            fly: 1.3,
            district: DistrictId.flutterPlaza,
            showLivePanel: true,
            livePresetPrompt: 'DevFest 2026 인천 세션 3 핵심 정보를 조회해서 정리해줘',
          ),
        ],
      ),
    ],
  ),

  // ── 07: 도입 기준 & Q&A ──────────────────────────────────────────────────
  TalkSection(
    number: '07',
    title: '도입 기준 · Q&A',
    subtitle: '앱 내 실행으로 빠르게 검증하고, 필요해질 때 서버로 분리합니다',
    badges: const ['인앱 vs 서버', 'adk eval pass@k', 'Q&A'],
    stops: [
      TalkStop(
        id: 'tradeoff',
        label: '아키텍처 선택',
        card: const TalkCard(
          '언제 앱 안에 두고, 언제 서버로 뺄까요?',
          '에이전트 코드는 그대로 두고 실행 위치만 선택합니다. 1) 앱 내 실행으로 빠르게 검증 → 2) 보안·권한 관리가 커지면 서버로 분리.',
          [
            FactScale('앱 내 실행 (flutter_adk)', '전용 서버 (adk api_server)', [
              ('온디바이스', -0.82, false),
              ('Flutter MVP', -0.58, true),
              ('하이브리드+MCP', 0.05, true),
              ('API 서버', 0.62, false),
              ('Cloud Run/A2A', 0.88, false),
            ]),
            FactRow('품질 검증', 'adk eval — pass@k / pass^k 반복 평가 · OpenTelemetry 트레이싱'),
            FactRow('확장 전략', '두 단계 모두 MCP · A2A를 외부 연동 인터페이스로 유지', accent: true, accentColor: DeckPalette.cyan),
          ],
          eyebrow: '07 · 실무 도입 기준',
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(-8.5, 9.0, 41.5, -18, 3.2, 28, fov: 40),
            chapter: true,
            district: DistrictId.tradeOffSeesaw,
            pins: [
              TalkPin(vm.Vector3(-22.2, 5.2, 28), '앱 내 실행 (flutter_adk)', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(-13.8, 5.4, 28), '서버 분리 (adk api_server)', color: DeckPalette.amber),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'thanks',
        label: 'Q&A',
        card: const TalkCard(
          '감사합니다 · Q&A',
          '오늘 바로 터미널에서 adk_dart를 실행해 보세요. 이번 3D 발표 앱 소스도 함께 공개합니다.',
          [
            FactRow('설치', 'dart pub add adk_dart   /   flutter pub add flutter_adk', accent: true, accentColor: DeckPalette.cyan),
            FactRow('빠른 시작', 'adk create my_agent  →  adk run .  →  adk web .'),
            FactRow('GitHub', 'github.com/adk-labs/adk_dart', accent: true, accentColor: DeckPalette.emerald),
            FactRow('발표자', '박제창 · GDE Dart-Flutter / GDG Golang Korea / Flutter Seoul'),
          ],
          eyebrow: 'DEVFEST 2026 INCHEON · 감사합니다',
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(-25, 22, 46, -4, 3, 4, fov: 45, drift: 0.35),
            fly: 2.2,
            district: DistrictId.overview,
            pins: _cityOverviewPins,
          ),
        ],
      ),
    ],
  ),
];
