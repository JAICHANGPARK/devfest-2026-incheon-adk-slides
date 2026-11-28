import 'package:vector_math/vector_math.dart' as vm;

import '../demo/demo_scenarios.dart';
import '../theme/deck_theme.dart';
import '../world/desk_scene.dart';
import '../world/districts.dart';
import '../world/shot.dart';
import 'intro_slides.dart';
import 'talk_models.dart';

/// Panoramic aerial framing of the entire ADK Agents City.
final Shot overviewCityShot = Shot.at(0, 38, 52, 0, 2, 0, fov: 46, drift: 0.35);

/// World-space 3D pins for the aerial overview map.
final List<TalkPin> _cityOverviewPins = <TalkPin>[
  TalkPin(
    vm.Vector3(-24, 8.2, 14),
    '01 왜 Dart인가',
    order: 1,
    sub: '앱 내 직접 실행',
    color: DeckPalette.cyan,
  ),
  TalkPin(
    vm.Vector3(-16, 6.0, -18),
    '02 동작 원리',
    order: 2,
    sub: 'Runner · Stream<Event>',
    color: DeckPalette.amber,
  ),
  TalkPin(
    vm.Vector3(12, 7.2, -24),
    '03 멀티 에이전트',
    order: 3,
    sub: 'Seq · Par · Loop · DAG',
    color: DeckPalette.indigo,
  ),
  TalkPin(
    vm.Vector3(28, 6.2, -4),
    '04 Tool & OpenAPI',
    order: 4,
    sub: 'FunctionTool · 스키마 연동',
    color: DeckPalette.amber,
  ),
  TalkPin(
    vm.Vector3(22, 7.0, 22),
    '05 MCP · A2A',
    order: 5,
    sub: '원격 툴 · 에이전트 연동',
    color: DeckPalette.magenta,
  ),
  TalkPin(
    vm.Vector3(0, 7.6, 0),
    '06 Flutter 통합',
    order: 6,
    sub: 'flutter_adk · WASM',
    color: DeckPalette.emerald,
  ),
  TalkPin(
    vm.Vector3(-18, 6.5, 28),
    '07 아키텍처 선택',
    order: 7,
    sub: '인앱 vs 서버 분리',
    color: DeckPalette.coral,
  ),
  TalkPin(
    vm.Vector3(-1.8, 12.4, 25.0),
    'ADK 루프탑 카페',
    sub: '발표 노트북 테라스',
    color: DeckPalette.amber,
  ),
];

/// Builds all 8 sections (`00`–`07`) for the DevFest 2026 Incheon session.
List<TalkSection> buildTalkSections() => <TalkSection>[
  // ── 00: 인트로 · ADK란? · 발표자 소개 ─────────────────────────────────────
  TalkSection(
    number: '00',
    title: '시작하며',
    subtitle: 'Dart와 Flutter로 끝내는 AI 에이전트 개발',
    badges: const ['adk_dart', 'flutter_adk'],
    stops: [
      TalkStop(
        id: 'intro_2d',
        label: '인트로',
        card: const TalkCard(
          'Dart와 Flutter로 끝내는 AI 에이전트 개발',
          'ADK Dart 소개와 실전 활용기',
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
        label: '세션 개요',
        card: const TalkCard(
          'Dart와 Flutter로 끝내는\nAI 에이전트 개발',
          'ADK Dart 소개와 실전 활용기 · GDG DevFest 2026 인천',
          [
            FactSpeaker(
              name: '박제창',
              role: 'GDE Dart & Flutter · GDG Golang Korea · Flutter Seoul · adk_dart 메인테이너',
              avatarAsset: IntroSlides.speakerPhotoAsset,
            ),
            FactRow('아젠다', 'ADK 소개 → adk_dart 동작 원리 → 멀티 에이전트 · MCP · 라이브 데모'),
            FactRow('발표 환경', '이 발표 앱 자체가 Flutter 3D + flutter_adk 런타임으로 동작합니다', accent: true, accentColor: DeckPalette.cyan),
          ],
          eyebrow: 'GDG DEVFEST 2026 인천 · 세션 3',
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
        id: 'what_is_adk',
        label: 'ADK란?',
        card: const TalkCard(
          'ADK란 무엇인가요?',
          'Agent Development Kit(adk.dev)은 AI 에이전트를 설계·평가·배포하기 위한 오픈소스 프레임워크입니다.',
          [
            FactFlow([
              ('Agent', 'LLM 추론 · 제어', DeckPalette.cyan),
              ('Tool', 'Function · API · MCP', DeckPalette.emerald),
              ('Session · State', '컨텍스트 · 상태 관리', DeckPalette.indigo),
              ('Runner · Event', '실행 엔진 · 스트리밍', DeckPalette.amber),
            ]),
            FactRow('Code-First', '긴 프롬프트 대신 정적 타입 코드와 테스트 가능한 모듈로 에이전트 설계', accent: true, accentColor: DeckPalette.cyan),
            FactRow('패키지 구성', 'adk(CLI) · adk_dart(코어/DAG/A2A) · flutter_adk(UI/Web) · adk_mcp · adk_litertlm', beat: 1),
          ],
          eyebrow: 'ADK 아키텍처',
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(0, 12.5, 19.5, 0, 3.4, -2.0, fov: 42),
            fly: 1.7,
            district: DistrictId.flutterPlaza,
            pins: [
              TalkPin(vm.Vector3(-4.5, 6.2, -5.6), 'adk CLI', color: DeckPalette.amber),
              TalkPin(vm.Vector3(-2.3, 7.3, -6.9), 'adk_dart', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(0.0, 6.8, -7.2), 'flutter_adk', color: DeckPalette.emerald),
              TalkPin(vm.Vector3(2.3, 5.8, -6.9), 'adk_mcp', color: DeckPalette.magenta),
              TalkPin(vm.Vector3(4.5, 5.2, -5.6), 'adk_litertlm', color: DeckPalette.indigo),
            ],
          ),
          TalkBeat(
            shot: Shot.at(5.5, 10.5, 17.5, 0, 3.4, -2.5, fov: 40),
            fly: 1.2,
            district: DistrictId.flutterPlaza,
            pins: [
              TalkPin(vm.Vector3(-2.3, 7.3, -6.9), 'adk_dart', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(0.0, 6.8, -7.2), 'flutter_adk', color: DeckPalette.emerald),
            ],
          ),
        ],
      ),
    ],
  ),

  // ── 01: 왜 ADK Dart를 직접 만들었는가? ───────────────────────────────────
  TalkSection(
    number: '01',
    title: '왜 Dart인가',
    subtitle: 'Python · JS/TS 공식 SDK는 있었지만, Dart와 Flutter용 패키지가 없었습니다',
    badges: const ['제작 배경', '단일 스택'],
    stops: [
      TalkStop(
        id: 'why_adk_dart',
        label: '제작 배경',
        card: const TalkCard(
          'Python · JS/TS는 있는데\nDart만 없었습니다',
          '공식 ADK는 Python, TypeScript, Java, Go만 지원합니다. Flutter 앱에서 바로 쓸 Dart 네이티브 ADK가 필요해 직접 구현했습니다.',
          [
            FactRow('기존 구조의 한계', 'Flutter 앱 외에 Python/TS 서버 별도 구축 · API/타입 스키마 이중 관리', accent: true, accentColor: DeckPalette.coral),
            FactRow('adk_dart', 'ADK 스펙을 Dart 네이티브로 구현해 앱 내부에서 Agent · Runner 직접 실행', accent: true, accentColor: DeckPalette.cyan, beat: 1),
            FactRow('기대 효과', '정적 타입 · 컴파일 타임 검증 · Flutter/서버/CLI 단일 코드베이스 공유', beat: 1),
          ],
          eyebrow: 'ADK DART 개발 배경',
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(-29, 9.5, 29, -24.5, 3.2, 14, fov: 40),
            chapter: true,
            district: DistrictId.entryGate,
            pins: [
              TalkPin(vm.Vector3(-27.3, 6.8, 14), '기존: 이중 스택 (Flutter + Python/TS)', color: DeckPalette.coral),
              TalkPin(vm.Vector3(-20.8, 7.6, 14), 'adk_dart: Dart 단일 런타임', color: DeckPalette.cyan),
            ],
          ),
          TalkBeat(
            shot: Shot.at(-15.5, 7.0, 24.5, -20.8, 3.6, 14, fov: 36),
            fly: 1.3,
            district: DistrictId.entryGate,
            pins: [
              TalkPin(vm.Vector3(-20.8, 7.6, 14), 'Dart 단일 스택 · 프록시 레이어 제거', color: DeckPalette.cyan),
            ],
          ),
        ],
      ),
    ],
  ),

  // ── 02: 기본 동작 원리 · 첫 번째 에이전트 코드 ───────────────────────────
  TalkSection(
    number: '02',
    title: '기본 동작 원리',
    subtitle: 'Runner · Agent · Tool · Session · Stream<Event> 실행 파이프라인',
    badges: const ['Agent', 'InMemoryRunner', 'Stream<Event>'],
    stops: [
      TalkStop(
        id: 'how_adk_works',
        label: '실행 루프',
        card: const TalkCard(
          'ADK는 어떻게 동작할까요?',
          'Runner가 사용자 입력을 Session에 적재하고, Agent의 LLM 추론과 Tool 호출이 완료될 때까지 Event를 스트리밍합니다.',
          [
            FactFlow([
              ('1. User', '프롬프트 입력', DeckPalette.ink),
              ('2. Runner', '세션 · 루프 제어', DeckPalette.cyan),
              ('3. Agent', 'LLM 추론 요청', DeckPalette.indigo),
              ('4. Tool', '함수 실행 · 반환', DeckPalette.emerald),
              ('5. Event', 'UI 스트리밍', DeckPalette.amber),
            ]),
            FactRow('Session & State', '대화 히스토리(Events)와 턴 간 공유 상태(State)를 Runner가 자동 관리', accent: true, accentColor: DeckPalette.cyan),
            FactRow('async* 스트림', 'Thought → FunctionCall → FunctionResponse → FinalText 순으로 이벤트 스트리밍', accent: true, accentColor: DeckPalette.emerald, beat: 1),
          ],
          eyebrow: 'ADK 실행 아키텍처',
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(-25, 11.5, -4, -16, 3.4, -18, fov: 42),
            chapter: true,
            district: DistrictId.eventHighway,
            pins: [
              TalkPin(vm.Vector3(-24.2, 6.2, -18), 'stream_dash (Agent)', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(-16, 4.8, -18), 'Stream<Event> 파이프라인', color: DeckPalette.amber),
              TalkPin(vm.Vector3(-7.5, 6.8, -18), 'Flutter UI', color: DeckPalette.emerald),
            ],
          ),
          TalkBeat(
            shot: Shot.at(-21, 9.2, -5.0, -16, 3.4, -18, fov: 39),
            fly: 1.2,
            district: DistrictId.eventHighway,
            pins: [
              TalkPin(vm.Vector3(-24.2, 6.2, -18), '1~4. Agent · Tool 루프', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(-7.5, 6.8, -18), '5. UI 실시간 반영', color: DeckPalette.emerald),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'first_agent_code',
        label: '기본 코드',
        card: TalkCard(
          '가장 기본적인 에이전트 코드',
          '에이전트 선언부터 스트리밍 실행까지 단 12줄입니다. 강조된 라인 순서대로 동작 흐름을 살펴봅니다.',
          const [],
          eyebrow: '예제 코드 · 단계별 분석',
          codeTitle: DemoScenarios.of(DemoScenarioId.streamSingle).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.streamSingle).runnableCode,
          runnableScenario: DemoScenarioId.streamSingle,
          codeHighlights: const <int, List<int>>{
            0: <int>[1, 2, 3, 4, 5],
            1: <int>[6, 8, 9, 10, 11, 12, 13, 14],
          },
          beatNotes: const <int, String>{
            0: '1단계: Agent에 모델(Gemini 4)과 호출할 Dart 함수(FunctionTool) 등록',
            1: '2단계: Runner.runAsync()가 반환하는 Stream<Event>를 구독해 UI 실시간 렌더링',
            2: '우측 라이브 패널에서 stream_dash의 FunctionTool 호출 과정을 실시간으로 확인해 보세요.',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(-23, 8.8, -6.5, -18.5, 3.4, -18, fov: 38),
            fly: 1.2,
            district: DistrictId.eventHighway,
            pins: [
              TalkPin(vm.Vector3(-24.2, 6.2, -18), 'Agent + Tool 선언', color: DeckPalette.cyan),
            ],
          ),
          TalkBeat(
            shot: Shot.at(-14, 8.4, -5.5, -14.5, 3.4, -18, fov: 38),
            fly: 1.1,
            district: DistrictId.eventHighway,
            pins: [
              TalkPin(vm.Vector3(-16, 4.8, -18), 'await for (final event in ...)', color: DeckPalette.amber),
            ],
          ),
          TalkBeat(
            shot: Shot.at(-8, 8.2, -5.5, -16, 3.3, -18, fov: 38),
            fly: 1.3,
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
    subtitle: '거대한 단일 프롬프트 대신, 역할별 멀티 에이전트로 분리 설계',
    badges: const ['Sequential', 'Parallel', 'Loop', 'Workflow 2.0 DAG'],
    stops: [
      TalkStop(
        id: 'sequential_relay',
        label: 'Sequential',
        card: TalkCard(
          '1) 순차 파이프라인: SequentialAgent',
          '조사 → 작성 → 검수 에이전트가 동일한 Session State를 공유하며 단계별로 작업을 넘깁니다.',
          const [
            FactFlow([
              ('scout_dash', '키워드 수집', DeckPalette.cyan),
              ('writer_dash', '초안 작성', DeckPalette.indigo),
              ('reviewer_dash', '최종 검수', DeckPalette.emerald),
            ]),
          ],
          eyebrow: '멀티 에이전트 패턴 1',
          codeTitle: DemoScenarios.of(DemoScenarioId.sequential).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.sequential).runnableCode,
          runnableScenario: DemoScenarioId.sequential,
          codeHighlights: const <int, List<int>>{
            0: <int>[1, 4, 5, 6],
          },
          beatNotes: const <int, String>{
            0: '앞 단계 에이전트의 출력과 Session State를 다음 subAgent가 컨텍스트로 그대로 이어받음',
          },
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
          '2) 병렬 실행: ParallelAgent',
          '독립적인 리서치 작업을 여러 에이전트가 병렬로 실행해 전체 응답 지연(Latency)을 줄입니다.',
          const [
            FactFlow([
              ('팬아웃', '요청 동시 전달', DeckPalette.ink),
              ('web / repo / docs', '3개 분기 병렬 실행', DeckPalette.emerald),
              ('Event 병합', '스트림 결과 취합', DeckPalette.cyan),
            ]),
          ],
          eyebrow: '멀티 에이전트 패턴 2',
          codeTitle: DemoScenarios.of(DemoScenarioId.parallel).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.parallel).runnableCode,
          runnableScenario: DemoScenarioId.parallel,
          codeHighlights: const <int, List<int>>{
            0: <int>[1, 4, 5, 6],
          },
          beatNotes: const <int, String>{
            0: '각 subAgent가 독립 분기에서 병렬 실행되고 완료된 Event를 스트림으로 병합',
          },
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
          '3) 반복 검증 루프: LoopAgent',
          '생성(Drafter)과 검증(Critic)을 반복하며 품질 기준을 충족할 때까지 결과를 개선합니다.',
          const [
            FactFlow([
              ('drafter_dash', '초안 생성·수정', DeckPalette.cyan),
              ('critic_dash', '품질 기준 평가', DeckPalette.magenta),
              ('종료 조건', '통과 또는 maxIterations', DeckPalette.amber),
            ]),
          ],
          eyebrow: '멀티 에이전트 패턴 3',
          codeTitle: DemoScenarios.of(DemoScenarioId.loop).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.loop).runnableCode,
          runnableScenario: DemoScenarioId.loop,
          codeHighlights: const <int, List<int>>{
            0: <int>[1, 3, 5, 6],
          },
          beatNotes: const <int, String>{
            0: 'critic_dash가 escalate=true를 반환하거나 maxIterations에 도달하면 루프 종료',
          },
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
          '4) 그래프 오케스트레이션: Workflow 2.0 DAG',
          '단순 순차·병렬을 넘어 JoinNode 합류와 승인 게이트(HITL)까지 결정론적 DAG로 제어합니다.',
          const [
            FactFlow([
              ('security & perf', '병렬 노드 실행', DeckPalette.indigo),
              ('join_dash', 'JoinNode 합류', DeckPalette.emerald),
              ('approval_dash', 'HITL 승인 게이트', DeckPalette.magenta),
            ]),
          ],
          eyebrow: 'ADK 2.0 그래프 오케스트레이션',
          codeTitle: DemoScenarios.of(DemoScenarioId.workflowDag).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.workflowDag).runnableCode,
          runnableScenario: DemoScenarioId.workflowDag,
          codeHighlights: const <int, List<int>>{
            0: <int>[1, 3, 4, 7],
          },
          beatNotes: const <int, String>{
            0: 'securityDash와 perfDash 결과를 joinDash가 모두 취합한 뒤 approvalDash 실행',
          },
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
    title: 'Tool · OpenAPI',
    subtitle: 'Function Calling · OpenAPI 스펙 · SkillToolset 연동 원리',
    badges: const ['FunctionTool', 'OpenAPI', 'SkillToolset'],
    stops: [
      TalkStop(
        id: 'tools_foundry',
        label: 'FunctionTool & OpenAPI',
        card: TalkCard(
          '에이전트에 Tool 연동하기',
          'LLM이 직접 함수를 실행하지 않습니다. LLM이 호출 스펙(FunctionCall)을 반환하면 Runner가 실행 후 결과(FunctionResponse)를 다시 주입합니다.',
          const [
            FactFlow([
              ('1. LLM 판단', 'FunctionCall 반환', DeckPalette.amber),
              ('2. Runner 실행', 'Dart 함수 · REST 호출', DeckPalette.cyan),
              ('3. 결과 주입', 'FunctionResponse 전달', DeckPalette.emerald),
            ]),
          ],
          eyebrow: 'Tool 실행 파이프라인',
          codeTitle: DemoScenarios.of(DemoScenarioId.toolsFoundry).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.toolsFoundry).runnableCode,
          runnableScenario: DemoScenarioId.toolsFoundry,
          codeHighlights: const <int, List<int>>{
            0: <int>[4, 5],
          },
          beatNotes: const <int, String>{
            0: 'Dart 함수 시그니처나 OpenAPI YAML(\$ref 포함)만으로 Tool JSON Schema 자동 생성',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(16.5, 10.5, 10.5, 28, 2.8, -4, fov: 40),
            chapter: true,
            district: DistrictId.toolsFoundry,
            pins: [
              TalkPin(vm.Vector3(23.8, 3.2, -1.4), 'tool_dash', color: DeckPalette.amber),
              TalkPin(vm.Vector3(25.4, 5.6, -6.0), 'FunctionTool', color: DeckPalette.amber),
              TalkPin(vm.Vector3(30.8, 5.2, -5.6), 'OpenAPI', color: DeckPalette.cyan),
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
    subtitle: 'MCP로 외부 도구를, A2A로 타 언어 에이전트를 표준 프로토콜로 연동',
    badges: const ['adk_mcp', 'Streamable HTTP', 'A2A'],
    stops: [
      TalkStop(
        id: 'mcp_bridge',
        label: 'adk_mcp',
        card: TalkCard(
          'MCP 외부 도구 연동 (adk_mcp)',
          'MCP 서버 URL만 등록하면 원격 Tool을 로컬 FunctionTool과 동일하게 호출합니다. 모바일·웹은 Streamable HTTP, 데스크톱은 Stdio를 지원합니다.',
          const [
            FactRow('Streamable HTTP', '모바일 · 데스크톱 · Web(WASM) 전 플랫폼 지원', accent: true, accentColor: DeckPalette.cyan),
            FactRow('Stdio 파이프', '로컬 프로세스 직접 실행 (VM · 데스크톱 전용)', accent: true, accentColor: DeckPalette.amber),
          ],
          eyebrow: '표준 프로토콜 · MCP',
          codeTitle: 'adk_mcp_client.dart',
          codeSnippet: '''final mcp = McpToolset(
  connectionParams: StreamableHTTPConnectionParams(
    url: 'https://mcp.devfest.example/mcp',
  ),
); // 모바일 · 데스크톱 · Web 모두 동작''',
          runnableScenario: DemoScenarioId.mcpA2a,
          codeHighlights: const <int, List<int>>{
            0: <int>[1, 2, 3],
          },
          beatNotes: const <int, String>{
            0: 'McpToolset을 tools에 추가하면 세션 재연결, 툴 목록 동기화, 작업 취소까지 자동 처리',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(14, 10.5, 36, 23, 2.6, 20, fov: 40),
            chapter: true,
            district: DistrictId.protocolBridges,
            pins: [
              TalkPin(vm.Vector3(18.5, 3.5, 18.5), 'coordinator_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(27.5, 6.8, 17.5), 'mcp_dash (MCP 서버)', color: DeckPalette.magenta),
              TalkPin(vm.Vector3(18.0, 5.2, 28.0), 'python_dash (A2A)', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(25.8, 5.2, 27.2), 'go_dash (A2A)', color: DeckPalette.emerald),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'a2a_bridge',
        label: 'A2A 연동',
        card: TalkCard(
          '타 언어 에이전트 연동 (A2A)',
          'Python이나 Go로 운영 중인 기존 에이전트를 버리지 않고 RemoteA2aAgent로 래핑해 로컬 subAgent처럼 오케스트레이션합니다.',
          const [
            FactFlow([
              ('Dart 앱', 'coordinator_dash', DeckPalette.cyan),
              ('Agent Card', 'JSON-RPC · SSE', DeckPalette.magenta),
              ('Python · Go', '원격 A2A 에이전트', DeckPalette.emerald),
            ]),
          ],
          eyebrow: '에이전트 간 표준 프로토콜 · A2A',
          codeTitle: DemoScenarios.of(DemoScenarioId.mcpA2a).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.mcpA2a).runnableCode,
          runnableScenario: DemoScenarioId.mcpA2a,
          codeHighlights: const <int, List<int>>{
            0: <int>[5, 6],
          },
          beatNotes: const <int, String>{
            0: 'RemoteA2aAgent가 원격 에이전트의 AgentCard를 조회해 로컬 에이전트와 동일하게 호출',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.at(11, 8.2, 37.5, 22, 2.5, 25, fov: 38),
            fly: 1.3,
            district: DistrictId.protocolBridges,
            pins: [
              TalkPin(vm.Vector3(18.0, 5.2, 28.0), 'python_dash (A2A)', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(25.8, 5.2, 27.2), 'go_dash (A2A)', color: DeckPalette.emerald),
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
    subtitle: '단일 에이전트 코드베이스로 모바일 · 데스크톱 · Web(WASM) 대응',
    badges: const ['flutter_adk', 'WASM', '라이브 데모'],
    stops: [
      TalkStop(
        id: 'flutter_adk_ui',
        label: 'flutter_adk UI',
        card: const TalkCard(
          '단일 코드베이스로 모바일 · 데스크톱 · 웹 대응',
          'flutter_adk는 웹 호환 코어(adk_core)와 채팅·워크플로우 그래프 등 40여 종의 Flutter 위젯을 함께 제공합니다.',
          [
            FactRow('UI 위젯', 'AdkChatView · AdkDevStudioView · AdkWorkflowGraphView 내장 제공'),
            FactRow('Web · WASM', 'flutter build web --wasm 지원 (dart:io/FFI 의존성 분리)', accent: true, accentColor: DeckPalette.emerald),
            FactRow('온디바이스 AI', 'adk_litertlm 연동으로 오프라인 온디바이스 추론까지 확장', accent: true, accentColor: DeckPalette.indigo),
          ],
          eyebrow: 'FLUTTER 연동',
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
          '라이브 데모: 7가지 ADK 시나리오',
          '우측 패널에서 7가지 ADK 시나리오를 바로 실행해 볼 수 있습니다. 실제 Runner와 Workflow가 동작하며 3D 도시의 Dash가 반응합니다.',
          [
            FactRow('런타임', 'package:flutter_adk/flutter_adk.dart 실제 실행', accent: true, accentColor: DeckPalette.cyan),
            FactRow('시나리오 7종', '기본 Stream · Sequential · Parallel · Loop · DAG · Tool · MCP/A2A'),
            FactRow('안정성', '네트워크 지연 · 오류 시 로컬 폴백 러너로 자동 전환(Fallback)', accent: true, accentColor: DeckPalette.amber),
          ],
          eyebrow: '라이브 데모',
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
    subtitle: '인앱 실행으로 빠르게 검증하고, 트래픽·보안 요구에 따라 서버로 분리',
    badges: const ['인앱 vs 서버', 'adk eval', 'Q&A'],
    stops: [
      TalkStop(
        id: 'tradeoff',
        label: '아키텍처 선택',
        card: const TalkCard(
          '인앱 실행 vs 서버 분리',
          '에이전트 코드 구조는 유지한 채 실행 위치만 선택합니다. 초기 검증(MVP)은 인앱으로 빠르게, API 키 보호와 트래픽 제어가 필요해지면 서버로 분리합니다.',
          [
            FactScale('앱 내 실행 (flutter_adk)', '전용 서버 (adk api_server)', [
              ('온디바이스', -0.82, false),
              ('Flutter MVP', -0.58, true),
              ('하이브리드+MCP', 0.05, true),
              ('API 서버', 0.62, false),
              ('Cloud Run/A2A', 0.88, false),
            ]),
            FactRow('품질 검증', 'adk eval (pass@k / pass^k 반복 평가 · OpenTelemetry 트레이싱)'),
            FactRow('확장 전략', '클라이언트·서버 전환 시에도 에이전트·Tool·MCP/A2A 인터페이스 그대로 재사용', accent: true, accentColor: DeckPalette.cyan),
          ],
          eyebrow: '프로덕션 아키텍처 가이드',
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
        label: '감사합니다',
        card: const TalkCard(
          '감사합니다 · Q&A',
          'Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기',
          [
            FactRow('패키지 설치', 'dart pub add adk_dart   /   flutter pub add flutter_adk', accent: true, accentColor: DeckPalette.cyan),
            FactRow('CLI 빠른 시작', 'adk create my_agent  ->  adk run .  ->  adk web .'),
            FactRow('오픈소스', 'github.com/adk-labs/adk_dart   |   adk.dev', accent: true, accentColor: DeckPalette.emerald),
            FactRow('발표자', '박제창 · GDE Dart & Flutter / GDG Golang Korea / Flutter Seoul'),
          ],
          eyebrow: 'GDG DEVFEST 2026 인천',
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
