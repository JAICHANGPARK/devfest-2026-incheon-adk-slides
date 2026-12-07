import 'package:vector_math/vector_math.dart' as vm;

import '../demo/demo_scenarios.dart';
import '../theme/deck_theme.dart';
import '../world/conference_room.dart';
import '../world/data_center_room.dart';
import '../world/desk_scene.dart';
import '../world/districts.dart';
import '../world/shot.dart';
import '../world/space_station_scene.dart';
import 'adk_deep_dive_slides.dart';
import 'intro_slides.dart';
import 'talk_models.dart';

/// Panoramic aerial framing of the entire ADK Agents City.
final Shot overviewCityShot = Shot.at(12.0, 80.0, 124.0, 10.0, 2.0, 12.0, fov: 48.0, drift: 0.35);

/// World-space 3D pins for the aerial overview map.
final List<TalkPin> _cityOverviewPins = <TalkPin>[
  TalkPin(
    vm.Vector3(-32.5, 8.2, 1.0),
    '01 왜 Dart인가',
    order: 1,
    sub: '앱 내 직접 실행',
    color: DeckPalette.cyan,
  ),
  TalkPin(
    vm.Vector3(-32.5, 6.2, -29.5),
    '02 동작 원리',
    order: 2,
    sub: 'Runner · Stream<Event>',
    color: DeckPalette.amber,
  ),
  TalkPin(
    vm.Vector3(32.5, 7.2, -29.5),
    '03 멀티 에이전트',
    order: 3,
    sub: 'Seq · Par · Loop · DAG',
    color: DeckPalette.indigo,
  ),
  TalkPin(
    vm.Vector3(35.0, 6.2, -2.5),
    '04 Tool & OpenAPI',
    order: 4,
    sub: 'FunctionTool · 스키마 연동',
    color: DeckPalette.amber,
  ),
  TalkPin(
    vm.Vector3(32.5, 7.2, 29.5),
    '05 MCP · A2A · 평가',
    order: 5,
    sub: '원격 툴 · A2A · adk eval',
    color: DeckPalette.magenta,
  ),
  TalkPin(
    vm.Vector3(61.0, 7.6, 29.5),
    '05 adk eval 평가 구역',
    order: 5,
    sub: '18개 지표 · 반복 검증',
    color: DeckPalette.emerald,
  ),
  TalkPin(
    vm.Vector3(61.5, 14.5, 57.5),
    '06 adk web',
    order: 6,
    sub: '우주선 발사 스테이션 · LZ-1',
    color: DeckPalette.coral,
  ),
  TalkPin(
    vm.Vector3(0, 7.6, 0),
    '06 Flutter 통합',
    order: 6,
    sub: 'flutter_adk · WASM',
    color: DeckPalette.emerald,
  ),
  TalkPin(
    vm.Vector3(-32.5, 6.5, 29.5),
    '07 마무리 · Q&A',
    order: 7,
    sub: 'adk_dart · Q&A',
    color: DeckPalette.coral,
  ),
  TalkPin(
    vm.Vector3(-1.8, 12.4, 27.5),
    '00 ADK 루프탑 카페',
    order: 0,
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
        id: 'what_is_adk',
        label: 'ADK 핵심 구조',
        card: const TalkCard(
          'ADK 핵심 아키텍처 상세',
          'ADK를 구성하는 Agent · Tool · Session · Scope · Runner 5개 핵심 주제를 하나씩 살펴봅니다.',
          [],
          eyebrow: 'ADK 아키텍처 상세',
        ),
        beats: [
          for (var page = 0; page < 5; page++)
            TalkBeat(
              shot: ConferenceRoomScene.monitorLockShot,
              fly: page == 0 ? 3.6 : 0.4,
              showCard: false,
              district: DistrictId.conferenceHall,
              overlayMode: SlideOverlayMode.deepDive2d,
              deepDivePage: page,
              useConferenceZoomFlight: page == 0,
            ),
        ],
      ),
    ],
  ),

  // ── 01: 왜 ADK Dart를 직접 만들었는가? ───────────────────────────────────
  TalkSection(
    number: '01',
    title: '왜 Dart인가',
    subtitle: '단일 Dart 스택 도입 배경과 5개 ADK 패키지 생태계 구성',
    badges: const ['adk', 'adk_dart', 'flutter_adk', 'adk_mcp', 'adk_litertlm'],
    stops: [
      TalkStop(
        id: 'why_adk_dart',
        label: 'Before · After',
        card: const TalkCard(
          'Flutter 앱에 AI 에이전트 붙이기: Before & After',
          '기존에는 Flutter 앱 뒤에 Python/Node 에이전트 서버를 따로 띄워야 했지만, adk_dart를 쓰면 Dart 코드 하나로 앱 안에서 바로 시작할 수 있습니다.',
          [
            FactRow('기존 방식 (Before)', 'Flutter 앱과 별도 Python/Node 서버 이중 구성, API 변환 작업 반복', accent: true, accentColor: DeckPalette.coral),
            FactRow('adk_dart (After)', 'Dart 네이티브 구현으로 Flutter 앱 내 Agent · Runner 직접 실행', accent: true, accentColor: DeckPalette.cyan),
            FactRow('도입 효과', '별도 서버 운영과 API 연동 부담 없이 단일 Dart 코드베이스로 즉시 시작'),
          ],
          eyebrow: 'ADK DART 개발 배경',
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(-32.5, 7.6, 17.5),
              subject: vm.Vector3(-32.5, 3.3, 0.4),
              fov: 44,
              rightBias: 0.44,
            ),
            fly: 1.4,
            chapter: true,
            district: DistrictId.entryGate,
            pins: [
              TalkPin(
                vm.Vector3(-29.2, 5.4, -1.2),
                'Before: 앱 + 별도 서버',
                sub: 'HTTP 통신 왕복',
                color: DeckPalette.coral,
              ),
              TalkPin(
                vm.Vector3(-35.8, 6.7, -0.8),
                'After: 인앱 adk_dart',
                sub: 'Flutter 단일 런타임',
                color: DeckPalette.cyan,
              ),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'adk_packages',
        label: '패키지 구성',
        card: const TalkCard(
          'ADK Dart 패키지 구성',
          '실행 환경에 맞춰 5개 패키지로 모듈화되어 있습니다.',
          [
            FactRow('adk', 'CLI(create, run, web, eval, deploy) 및 agent.dart 직접 실행 지원', accent: true, accentColor: DeckPalette.amber),
            FactRow('adk_dart', '핵심 런타임 SDK (Agent, Runner, Workflow, HttpA2aClient, adk_core)', accent: true, accentColor: DeckPalette.cyan),
            FactRow('flutter_adk', 'material_ui 기반 멀티플랫폼(WASM 지원), 위젯 43개 · 컨트롤러 7개', accent: true, accentColor: DeckPalette.emerald),
            FactRow('adk_mcp', '독립 MCP 클라이언트 (Streamable HTTP 전 플랫폼 · Stdio VM 지원)', accent: true, accentColor: DeckPalette.magenta),
            FactRow('adk_litertlm', '순수 Dart(litertlm_dart) 온디바이스 LiteRT-LM · Gemma 4 추론', accent: true, accentColor: DeckPalette.indigo),
          ],
          eyebrow: 'ADK DART ECOSYSTEM · 5개 패키지',
          codeTitle: 'packages_ecosystem.sh',
          codeSnippet: '''# 의존성: adk · flutter_adk · adk_litertlm -> adk_dart -> adk_mcp
dart pub global activate adk   # CLI (create / run / web / api_server / eval / deploy)
dart pub add adk_dart          # Dart 서버 · VM 코어 SDK 직접 사용
flutter pub add flutter_adk    # Flutter 앱 (Mobile · Desktop · WASM)
dart pub add adk_mcp           # MCP 프로토콜만 독립 연동 시
dart pub add adk_litertlm      # 온디바이스 LiteRT-LM 추론 추가 시''',
          codeHighlights: {
            0: [1],
            1: [2, 3, 4, 5, 6],
          },
          beatNotes: {
            0: 'adk · flutter_adk · adk_litertlm은 모두 adk_dart 코어 위에서 동작하며, adk_dart가 adk_mcp를 내장합니다',
            1: 'CLI·서버는 adk, 코어 직접 제어는 adk_dart, Flutter 앱은 flutter_adk 하나로 바로 시작합니다',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(0.0, 12.0, 20.5),
              subject: vm.Vector3(0.0, 3.2, -4.5),
              fov: 44,
              rightBias: 0.44,
            ),
            fly: 1.5,
            cardDisplay: TalkCardDisplay.conceptOnly,
            district: DistrictId.flutterPlaza,
            pins: [
              TalkPin(vm.Vector3(-5.51, 5.1, -4.56), 'adk', order: 1, sub: 'CLI · VM 진입점', color: DeckPalette.amber),
              TalkPin(vm.Vector3(-3.04, 6.1, -6.47), 'adk_dart', order: 2, sub: '코어 런타임 SDK', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(0.00, 5.7, -7.15), 'flutter_adk', order: 3, sub: 'UI Kit · WASM', color: DeckPalette.emerald),
              TalkPin(vm.Vector3(3.04, 4.9, -6.47), 'adk_mcp', order: 4, sub: 'MCP 트랜스포트', color: DeckPalette.magenta),
              TalkPin(vm.Vector3(5.51, 4.5, -4.56), 'adk_litertlm', order: 5, sub: '온디바이스 LLM', color: DeckPalette.indigo),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(3.8, 9.8, 16.5),
              subject: vm.Vector3(0.0, 3.0, -3.5),
              fov: 43,
              rightBias: 0.44,
            ),
            fly: 1.1,
            cardDisplay: TalkCardDisplay.codeOnly,
            district: DistrictId.flutterPlaza,
            pins: [
              TalkPin(vm.Vector3(-5.51, 5.1, -4.56), 'adk (CLI)', color: DeckPalette.amber),
              TalkPin(vm.Vector3(-3.04, 6.1, -6.47), 'adk_dart (Core)', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(0.00, 5.7, -7.15), 'flutter_adk (Flutter)', color: DeckPalette.emerald),
              TalkPin(vm.Vector3(3.04, 4.9, -6.47), 'adk_mcp', color: DeckPalette.magenta),
              TalkPin(vm.Vector3(5.51, 4.5, -4.56), 'adk_litertlm', color: DeckPalette.indigo),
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
    subtitle: 'Runner · Agent · Tool · Session · Stream<Event> 5단계 실행 루프',
    badges: const ['Agent', 'InMemoryRunner', 'Stream<Event>'],
    stops: [
      TalkStop(
        id: 'how_adk_works',
        label: '실행 루프',
        card: const TalkCard(
          'ADK는 어떻게 동작할까요?',
          '각 단계를 넘기거나 클릭하면 Runner · Agent · Tool의 이벤트 흐름을 볼 수 있습니다.',
          [
            FactFlow(
              [
                FlowStep(
                  '1. User',
                  '입력 전달',
                  DeckPalette.ink,
                  headline: '1단계 · 입력을 Content / Part로 변환해 실행 요청',
                  dataFlow: '예시: "세션 3 알려줘" -> Content.userText(...) 패키징',
                  details: [
                    '텍스트·이미지·오디오 입력을 Content / Part 객체로 변환',
                    'userId · sessionId · newMessage로 runner.runAsync() 구독',
                    '아직 LLM을 호출하지 않고 실행 진입점 Runner에 요청 전달',
                  ],
                  apiSignature: '''final stream = runner.runAsync(
  userId: 'u1', sessionId: session.id,
  newMessage: Content.userText('세션 3 알려줘'),
);''',
                ),
                FlowStep(
                  '2. Runner',
                  '세션 복원',
                  DeckPalette.cyan,
                  headline: '2단계 · 세션 복원 및 InvocationContext 생성',
                  dataFlow: '로드: session.events + session.state["user:lang"] 복원',
                  details: [
                    'getSession()으로 세션 복원 후 appendEvent()로 기록',
                    'Session·Memory·Artifact·RunConfig를 Context로 통합',
                    'Event yield마다 먼저 커밋 후 재개 (Yield -> Commit -> Resume)',
                  ],
                  apiSignature: '''final s = await sessionService.getSession(
  appName: appName, userId: 'u1', sessionId: id,
); // -> InvocationContext로 agent.runAsync(ctx)''',
                ),
                FlowStep(
                  '3. Agent',
                  'LLM 추론',
                  DeckPalette.indigo,
                  headline: '3단계 · LlmRequest 조립 및 모델 추론 호출',
                  dataFlow: '판단: FunctionCall("get_session_info", {"id": 3}) 반환',
                  details: [
                    'beforeModelCallback 후 instruction·events·tools 조립',
                    'BaseLlm.generateContent(req, stream: true)로 응답 수신',
                    '외부 조회 필요 시 직접 답하지 않고 FunctionCall 반환',
                  ],
                  apiSignature: '''final req = LlmRequest(contents: history, toolsDict: tools);
await for (final r in model.generateContent(req, stream: true)) {}''',
                ),
                FlowStep(
                  '4. Tool',
                  '도구 실행 / 재호출',
                  DeckPalette.emerald,
                  headline: '4단계 · Tool 실행 후 Step 3(LLM)으로 다시 호출',
                  dataFlow: '결과: {"room": "102-103호", "time": "15:10"} -> Step 3 재진입',
                  details: [
                    'beforeToolCallback 검증 후 FunctionTool.run() 직접 호출',
                    'Part.fromFunctionResponse() 기록 후 afterToolCallback 실행',
                    'FunctionCall이 남아 있으면 Step 3으로 돌아가 최종 답변',
                  ],
                  apiSignature: '''final res = await tool.run(args: call.args, toolContext: ctx);
// Part.fromFunctionResponse(name, res) -> Step 3 재추론''',
                ),
                FlowStep(
                  '5. Event',
                  '저장 / 스트리밍',
                  DeckPalette.amber,
                  headline: '5단계 · Event·stateDelta 커밋 및 UI 스트리밍',
                  dataFlow: 'UI 순서: Thought -> FunctionCall -> FunctionResponse -> Text',
                  details: [
                    '확정 Event마다 appendEvent()로 이력·stateDelta 커밋',
                    '사고·도구 호출·최종 답변을 Stream<Event>로 UI에 전달',
                    'Flutter 위젯은 await for 구독으로 타이핑·도구 배지 렌더',
                  ],
                  apiSignature: '''await for (final event in runner.runAsync(...)) {
  // event.author, event.content, event.actions.stateDelta 반영
}''',
                ),
              ],
              highlightActiveBeat: true,
            ),
            FactRow('핵심 루프', 'FunctionCall 동안 3. Agent <-> 4. Tool 반복 후 최종 텍스트에서 종료', accent: true, accentColor: DeckPalette.indigo),
            FactRow('콜백 · 상태', 'beforeModel/Tool 가드레일, BaseSessionService Event·상태 커밋', accent: true, accentColor: DeckPalette.cyan),
          ],
          eyebrow: 'ADK 실행 파이프라인 · 5단계 상세 해설',
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(-34.5, 11.2, -11.5),
              subject: vm.Vector3(-37.0, 3.6, -29.5),
              fov: 42,
              rightBias: 0.46,
            ),
            chapter: true,
            district: DistrictId.eventHighway,
            pins: [
              TalkPin(vm.Vector3(-40.7, 6.2, -29.5), '1. User -> Content', order: 1, color: DeckPalette.ink),
              TalkPin(vm.Vector3(-32.5, 4.8, -29.5), 'Stream<Event> 파이프라인', color: DeckPalette.amber),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(-33.0, 11.2, -11.0),
              subject: vm.Vector3(-35.5, 3.6, -29.5),
              fov: 42,
              rightBias: 0.46,
            ),
            fly: 1.0,
            district: DistrictId.eventHighway,
            pins: [
              TalkPin(vm.Vector3(-40.7, 6.2, -29.5), '2. Runner · Session', order: 2, color: DeckPalette.cyan),
              TalkPin(vm.Vector3(-32.5, 4.8, -29.5), 'InvocationContext', color: DeckPalette.amber),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(-31.5, 11.0, -10.5),
              subject: vm.Vector3(-33.5, 3.6, -29.5),
              fov: 42,
              rightBias: 0.46,
            ),
            fly: 1.0,
            district: DistrictId.eventHighway,
            pins: [
              TalkPin(vm.Vector3(-40.7, 6.2, -29.5), '3. Agent (LLM 판단)', order: 3, color: DeckPalette.indigo),
              TalkPin(vm.Vector3(-32.5, 4.8, -29.5), 'LlmRequest + Tools', color: DeckPalette.amber),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(-29.5, 10.8, -10.5),
              subject: vm.Vector3(-31.5, 3.6, -29.5),
              fov: 42,
              rightBias: 0.46,
            ),
            fly: 1.0,
            district: DistrictId.eventHighway,
            pins: [
              TalkPin(vm.Vector3(-36.5, 5.2, -29.5), '4. FunctionTool 실행', order: 4, color: DeckPalette.emerald),
              TalkPin(vm.Vector3(-29.0, 5.0, -29.5), 'FunctionResponse 전달', color: DeckPalette.cyan),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(-27.5, 10.5, -10.5),
              subject: vm.Vector3(-29.0, 3.8, -29.5),
              fov: 42,
              rightBias: 0.46,
            ),
            fly: 1.1,
            district: DistrictId.eventHighway,
            pins: [
              TalkPin(vm.Vector3(-32.5, 4.8, -29.5), 'Stream<Event>', color: DeckPalette.amber),
              TalkPin(vm.Vector3(-24.0, 6.8, -29.5), '5. Flutter UI 스트리밍', order: 5, color: DeckPalette.emerald),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'first_agent_code',
        label: '기본 코드',
        card: TalkCard(
          '가장 기본적인 에이전트 코드',
          '에이전트 선언부터 도메인 프롬프트(instruction) 지정, 스트리밍 실행까지 몇 줄로 완성됩니다.',
          const [],
          eyebrow: '예제 코드 · 단계별 분석',
          codeTitle: DemoScenarios.of(DemoScenarioId.streamSingle).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.streamSingle).runnableCode,
          runnableScenario: DemoScenarioId.streamSingle,
          codeHighlights: const <int, List<int>>{
            0: <int>[1, 2, 3, 4, 5, 6],
            1: <int>[7, 9, 10, 11, 12, 13, 14, 15],
          },
          beatNotes: const <int, String>{
            0: '1단계: Agent에 모델, 도메인 맞춤 프롬프트(instruction), 호출할 Dart 함수(FunctionTool) 등록',
            1: '2단계: Runner.runAsync()가 반환하는 Stream<Event>를 구독해 UI 실시간 렌더링',
            2: '우측 라이브 패널에서 stream_dash의 FunctionTool 호출 과정을 실시간으로 확인해 보세요.',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(-34.0, 10.2, -12.5),
              subject: vm.Vector3(-36.0, 3.8, -29.5),
              fov: 40,
              rightBias: 0.48,
            ),
            fly: 1.2,
            district: DistrictId.eventHighway,
            pins: [
              TalkPin(vm.Vector3(-40.7, 6.2, -29.5), 'Agent + Tool 선언', color: DeckPalette.cyan),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(-30.0, 10.0, -12.0),
              subject: vm.Vector3(-32.0, 3.6, -29.5),
              fov: 40,
              rightBias: 0.48,
            ),
            fly: 1.1,
            district: DistrictId.eventHighway,
            pins: [
              TalkPin(vm.Vector3(-32.5, 4.8, -29.5), 'await for (final event in ...)', color: DeckPalette.amber),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(-26.5, 9.8, -12.0),
              subject: vm.Vector3(-31.5, 3.6, -29.5),
              fov: 40,
              rightBias: 0.12,
            ),
            fly: 1.3,
            district: DistrictId.eventHighway,
            showLivePanel: true,
            livePresetPrompt: 'DevFest 2026 인천 세션 3 핵심 정보를 조회해서 정리해줘',
          ),
        ],
      ),
      TalkStop(
        id: 'local_llm_gemma',
        label: '로컬 LLM (데이터 센터 · Gemma 4)',
        card: TalkCard(
          '온프레미스 데이터 센터: LM Studio + Gemma 4 + 웹 검색',
          '사내 데이터 센터 서버실로 들어가 로컬 Gemma 4를 연결합니다. LiteLlm의 baseUrl만 바꾸면 동일한 Runner 루프에서 실시간 web_search FunctionTool까지 실행됩니다.',
          const [
            FactRow('모델 교체', 'Gemini(...) → LiteLlm(model: "google/gemma-4-e2b-it") 한 줄 변경'),
            FactRow('웹 검색 툴', 'FunctionTool(name: "web_search")로 pub.dev · DuckDuckGo 실시간 검색 연동'),
          ],
          eyebrow: '모델 독립 실행 · 온프레미스 데이터 센터',
          codeTitle: DemoScenarios.of(DemoScenarioId.localLlm).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.localLlm).runnableCode,
          runnableScenario: DemoScenarioId.localLlm,
          codeHighlights: const <int, List<int>>{
            0: <int>[1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
            1: <int>[11, 12, 13, 14, 15, 17, 18, 19, 20, 21, 22, 23, 24],
          },
          beatNotes: const <int, String>{
            0: '1단계: 데이터 센터 내부 워크스테이션 노트북이 열리며 LM Studio(:1234)와 web_search 툴 구성을 확인합니다.',
            1: '2단계: 노트북 화면 전체로 줌인해 Gemma 4 + 실시간 웹 검색 앱을 직접 시연합니다.',
          },
        ),
        beats: [
          TalkBeat(
            shot: DataCenterRoomScene.roomOverviewShot,
            fly: 2.3,
            district: DistrictId.dataCenter,
            useDataCenterEntryFlight: true,
            cardOverride: const TalkCard(
              '온프레미스 데이터 센터: LM Studio + Gemma 4 (1/2)',
              '서버실로 들어가 로컬 Gemma 4와 웹 검색 도구를 선언합니다.',
              [
                FactRow('모델 교체', 'Gemini(...) → LiteLlm(model: "google/gemma-4-e2b-it") 한 줄 변경'),
                FactRow('웹 검색 툴', 'FunctionTool("web_search")로 pub.dev·DuckDuckGo 실시간 검색'),
              ],
              eyebrow: '모델 독립 실행 · 온프레미스 데이터 센터',
              codeTitle: 'lm_studio_gemma4.dart (1/2 · 모델 & 툴)',
              codeSnippet: '''final localModel = LiteLlm(
  model: 'google/gemma-4-e2b-it',
  baseUrl: 'http://localhost:1234/v1', // LM Studio (Ollama: :11434/v1)
  apiKey: 'lm-studio',
);
final webSearchTool = FunctionTool(
  name: 'web_search',
  description: '실시간 웹 · pub.dev 검색 결과를 반환합니다.',
  func: ({required String query}) => executeWebSearch(query),
);''',
              runnableScenario: DemoScenarioId.localLlm,
              beatNotes: <int, String>{
                0: '1단계: LiteLlm으로 로컬 Gemma 4 엔드포인트를 지정하고 web_search FunctionTool을 정의합니다.',
              },
            ),
            pins: [
              TalkPin(
                DataCenterRoomScene.screenMid + vm.Vector3(0, 0.72, 0),
                'On-Premise Gemma 4 · LM Studio (:1234)',
                color: DeckPalette.emerald,
              ),
            ],
          ),
          TalkBeat(
            shot: DataCenterRoomScene.roomOverviewShot,
            fly: 0.6,
            district: DistrictId.dataCenter,
            cardOverride: const TalkCard(
              '온프레미스 데이터 센터: Agent & Runner 실행 (2/2)',
              '정의한 로컬 모델과 web_search 툴을 Agent에 꽂아 동일한 InMemoryRunner 루프로 실행합니다.',
              [],
              eyebrow: '모델 독립 실행 · 실제 코드 (2/2)',
              codeTitle: 'lm_studio_gemma4.dart (2/2 · Agent & Runner)',
              codeSnippet: '''final agent = Agent(
  name: 'gemma_dash',
  model: localModel,
  instruction: '일반 질문은 직접 답하고, 최신·로컬 정보만 web_search를 호출해 한국어로 요약하세요.',
  tools: [webSearchTool],
);
final runner = InMemoryRunner(agent: agent, autoCreateSession: true);
await for (final event in runner.runAsync(
  userId: 'u1',
  sessionId: 'local_session',
  newMessage: Content.userText('인천 송도 근처 맛있는 젤라또 집 찾아줘'),
)) { renderEvent(event); }''',
              runnableScenario: DemoScenarioId.localLlm,
              beatNotes: <int, String>{
                1: '2단계: R 키로 우측 러너에서 바로 실행하거나, 다음 장표에서 3D 노트북 화면으로 줌인합니다.',
              },
            ),
            pins: [
              TalkPin(
                DataCenterRoomScene.screenMid + vm.Vector3(0, 0.72, 0),
                'On-Premise Gemma 4 · LM Studio (:1234)',
                color: DeckPalette.emerald,
              ),
            ],
          ),
          TalkBeat(
            shot: DataCenterRoomScene.laptopLockShot,
            fly: 1.8,
            showCard: false,
            district: DistrictId.dataCenter,
            overlayMode: SlideOverlayMode.localLlmStudio2d,
            useDataCenterZoomFlight: true,
            livePresetPrompt: '인천 송도 근처 맛있는 젤라또 집 찾아줘',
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
          '조사 -> 작성 -> 검수 에이전트가 동일한 Session State를 공유하며 단계별로 작업을 이어받습니다.',
          const [
            FactFlow(
              [
                FlowStep(
                  'scout_dash',
                  '키워드 수집',
                  DeckPalette.cyan,
                  headline: '1단계 · 도메인 자료와 핵심 키워드 수집',
                  details: [
                    '첫 번째 subAgent가 Tool을 호출해 원천 데이터를 조사하고 결과를 Session에 기록',
                    'outputKey를 지정하면 응답 텍스트가 state에 자동 저장됨',
                  ],
                ),
                FlowStep(
                  'writer_dash',
                  '초안 작성',
                  DeckPalette.indigo,
                  headline: '2단계 · 이전 에이전트 출력을 컨텍스트로 초안 생성',
                  details: [
                    '별도 데이터 직렬화 없이 동일 Session 히스토리와 state 값을 그대로 참조',
                    'instruction 템플릿에서 앞 단계 state 변수를 바로 주입 가능',
                  ],
                ),
                FlowStep(
                  'reviewer_dash',
                  '최종 검수',
                  DeckPalette.emerald,
                  headline: '3단계 · 품질·정합성 검토 후 최종 응답 출력',
                  details: [
                    '초안의 오류나 누락 사항을 확인한 뒤 최종 답변 출력',
                    '각 에이전트 경계가 Event.author로 분리되어 디버깅이 명확함',
                  ],
                ),
              ],
              highlightActiveBeat: true,
            ),
            FactRow(
              '언제 쓰나요?',
              '앞 단계 결과가 다음 단계 입력이 되는 순서 고정 작업 (예: 자료 조사 -> 초안 작성 -> 검수, 주문 조회 -> 환불 승인 -> 안내 발송)',
              accent: true,
              accentColor: DeckPalette.cyan,
            ),
          ],
          eyebrow: '멀티 에이전트 패턴 1 · 단계별 실행',
          codeTitle: DemoScenarios.of(DemoScenarioId.sequential).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.sequential).runnableCode,
          runnableScenario: DemoScenarioId.sequential,
          codeHighlights: const <int, List<int>>{
            0: <int>[1, 4],
            1: <int>[1, 5],
            2: <int>[1, 6, 8],
          },
          beatNotes: const <int, String>{
            0: 'Step 1: scout_dash가 조사 결과를 Session State에 저장',
            1: 'Step 2: writer_dash가 scout_dash의 결과와 State를 그대로 받아 초안 작성',
            2: 'Step 3: reviewer_dash가 최종 검수 후 Stream<Event> 완료',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(27.3, 8.2, -20.5),
              subject: vm.Vector3(25.5, 2.2, -34.1),
              fov: 40,
              rightBias: 0.46,
            ),
            chapter: true,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 0,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(24.5, 3.8, -34.1), '1. scout_dash', order: 1, color: DeckPalette.cyan),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(27.3, 8.2, -20.5),
              subject: vm.Vector3(25.5, 2.2, -34.1),
              fov: 40,
              rightBias: 0.46,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 0,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(24.5, 3.8, -34.1), '1. scout_dash', order: 1, color: DeckPalette.cyan),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(27.3, 8.2, -20.5),
              subject: vm.Vector3(27.3, 2.3, -34.1),
              fov: 40,
              rightBias: 0.46,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 1,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(27.3, 4.1, -34.1), '2. writer_dash', order: 2, color: DeckPalette.indigo),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(27.3, 8.2, -20.5),
              subject: vm.Vector3(27.3, 2.3, -34.1),
              fov: 40,
              rightBias: 0.46,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 1,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(27.3, 4.1, -34.1), '2. writer_dash', order: 2, color: DeckPalette.indigo),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(27.3, 8.2, -20.5),
              subject: vm.Vector3(29.0, 2.4, -34.1),
              fov: 40,
              rightBias: 0.46,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 2,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(24.5, 3.8, -34.1), 'scout_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(27.3, 4.1, -34.1), 'writer_dash', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(30.1, 4.4, -34.1), '3. reviewer_dash', order: 3, color: DeckPalette.emerald),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(27.3, 8.2, -20.5),
              subject: vm.Vector3(29.0, 2.4, -34.1),
              fov: 40,
              rightBias: 0.46,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 2,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(24.5, 3.8, -34.1), 'scout_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(27.3, 4.1, -34.1), 'writer_dash', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(30.1, 4.4, -34.1), '3. reviewer_dash', order: 3, color: DeckPalette.emerald),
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
            FactFlow(
              [
                FlowStep(
                  '동시 시작',
                  '요청 동시 분기',
                  DeckPalette.ink,
                  headline: '1단계 · 격리된 branch 컨텍스트로 동시 시작',
                  details: [
                    'ParallelAgent가 하위 에이전트마다 독립 실행 경로를 생성',
                    '서로 상태(State)가 덮어쓰이지 않도록 분리해 동시에 실행',
                  ],
                ),
                FlowStep(
                  '3갈래 탐색',
                  'web / repo / docs',
                  DeckPalette.emerald,
                  headline: '2단계 · 서로 다른 소스(웹·저장소·문서)를 병렬 조회',
                  details: [
                    '가장 오래 걸리는 작업 시간만큼만 대기 (직렬 합산 대비 Latency 단축)',
                    '각 에이전트가 독립적으로 Tool 호출 및 중간 Event 생성',
                  ],
                ),
                FlowStep(
                  'Event 병합',
                  '스트림 취합',
                  DeckPalette.cyan,
                  headline: '3단계 · 완료된 이벤트를 단일 Stream<Event>로 합류',
                  details: [
                    '도착 순서대로 이벤트를 실시간 스트리밍하면서 모든 브랜치 완료 시 종료',
                    '다음 Sequential 에이전트에서 3갈래 결과를 모아 종합 리포트 생성 가능',
                  ],
                ),
              ],
              highlightActiveBeat: true,
            ),
            FactRow(
              '언제 쓰나요?',
              '서로 의존성 없는 조회·분석을 동시에 돌려 대기 시간을 줄일 때 (예: 웹·DB·문서 동시 검색, 다국어 동시 번역, 후보안 병렬 생성)',
              accent: true,
              accentColor: DeckPalette.emerald,
            ),
          ],
          eyebrow: '멀티 에이전트 패턴 2 · 단계별 실행',
          codeTitle: DemoScenarios.of(DemoScenarioId.parallel).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.parallel).runnableCode,
          runnableScenario: DemoScenarioId.parallel,
          codeHighlights: const <int, List<int>>{
            0: <int>[1, 2, 3],
            1: <int>[4, 5, 6],
            2: <int>[9, 10, 11],
          },
          beatNotes: const <int, String>{
            0: 'Step 1: ParallelAgent가 3개 subAgent에 독립 실행 브랜치 할당',
            1: 'Step 2: web_dash · repo_dash · docs_dash가 동시에 외부 소스 탐색',
            2: 'Step 3: 완료된 Event를 하나의 Stream<Event>로 병합해 반환',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(36.5, 9.0, -20.0),
              subject: vm.Vector3(35.5, 2.2, -34.1),
              fov: 40,
              rightBias: 0.46,
            ),
            fly: 1.2,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 0,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(35.0, 3.6, -34.1), '1. 동시 실행 시작', order: 1, color: DeckPalette.ink),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(36.5, 9.0, -20.0),
              subject: vm.Vector3(35.5, 2.2, -34.1),
              fov: 40,
              rightBias: 0.46,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 0,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(35.0, 3.6, -34.1), '1. 동시 실행 시작', order: 1, color: DeckPalette.ink),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(36.5, 9.0, -20.0),
              subject: vm.Vector3(37.3, 2.3, -34.1),
              fov: 40,
              rightBias: 0.46,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 1,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(37.3, 3.8, -36.0), 'web_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(37.3, 3.8, -34.1), 'repo_dash', color: DeckPalette.emerald),
              TalkPin(vm.Vector3(37.3, 3.8, -32.2), 'docs_dash', color: DeckPalette.amber),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(36.5, 9.0, -20.0),
              subject: vm.Vector3(37.3, 2.3, -34.1),
              fov: 40,
              rightBias: 0.46,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 1,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(37.3, 3.8, -36.0), 'web_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(37.3, 3.8, -34.1), 'repo_dash', color: DeckPalette.emerald),
              TalkPin(vm.Vector3(37.3, 3.8, -32.2), 'docs_dash', color: DeckPalette.amber),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(36.5, 9.0, -20.0),
              subject: vm.Vector3(38.8, 2.2, -34.1),
              fov: 40,
              rightBias: 0.46,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 2,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(39.7, 3.8, -34.1), '3. Event 스트림 병합', order: 3, color: DeckPalette.cyan),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(36.5, 9.0, -20.0),
              subject: vm.Vector3(38.8, 2.2, -34.1),
              fov: 40,
              rightBias: 0.46,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 2,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(39.7, 3.8, -34.1), '3. Event 스트림 병합', order: 3, color: DeckPalette.cyan),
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
            FactFlow(
              [
                FlowStep(
                  'drafter_dash',
                  '초안 생성 · 수정',
                  DeckPalette.cyan,
                  headline: '1단계 · 초안 작성 및 피드백 반영 재생성',
                  details: [
                    '1회차에는 초기 답변을 생성하고, 2회차부터는 Critic의 피드백을 반영해 수정',
                    '동일 Session 내에서 이전 시도 이력을 참조해 점진적으로 품질 개선',
                  ],
                ),
                FlowStep(
                  'critic_dash',
                  '품질 기준 평가',
                  DeckPalette.magenta,
                  headline: '2단계 · 코드/규칙 기반으로 답변 합격 여부 심사',
                  details: [
                    '기준 미달 시 구체적인 개선 포인트를 반환해 다음 반복으로 넘김',
                    '모든 조건을 통과하면 EventActions(escalate: true) 플래그 발행',
                  ],
                ),
                FlowStep(
                  '종료 조건',
                  'escalate / 한도',
                  DeckPalette.amber,
                  headline: '3단계 · 조기 종료(escalate) 또는 maxIterations 방어',
                  details: [
                    'escalate == true를 감지하는 즉시 불필요한 반복 없이 루프 탈출',
                    'maxIterations 상한선으로 LLM의 무한 루프 및 과도한 토큰 비용 방지',
                  ],
                ),
              ],
              highlightActiveBeat: true,
            ),
            FactRow(
              '언제 쓰나요?',
              '한 번에 완벽하기 어려운 결과를 기준 통과할 때까지 다듬을 때 (예: 코드 생성 -> 테스트 실패 시 수정, 초안 -> 품질·정책 검수 반복)',
              accent: true,
              accentColor: DeckPalette.magenta,
            ),
          ],
          eyebrow: '멀티 에이전트 패턴 3 · 단계별 실행',
          codeTitle: DemoScenarios.of(DemoScenarioId.loop).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.loop).runnableCode,
          runnableScenario: DemoScenarioId.loop,
          codeHighlights: const <int, List<int>>{
            0: <int>[1, 5],
            1: <int>[1, 6],
            2: <int>[3, 8],
          },
          beatNotes: const <int, String>{
            0: 'Step 1: drafter_dash가 초안 작성 후 Critic 피드백을 받아 반복 수정',
            1: 'Step 2: critic_dash가 기준 충족 여부를 평가하고 부족하면 재작성 요청',
            2: 'Step 3: escalate=true 또는 maxIterations 도달 시 루프 즉시 종료',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(27.3, 7.6, -15.0),
              subject: vm.Vector3(26.2, 1.6, -26.3),
              fov: 38,
              rightBias: 0.46,
            ),
            fly: 1.2,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 0,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(25.8, 2.8, -26.3), '1. drafter_dash', order: 1, color: DeckPalette.cyan),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(27.3, 7.6, -15.0),
              subject: vm.Vector3(26.2, 1.6, -26.3),
              fov: 38,
              rightBias: 0.46,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 0,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(25.8, 2.8, -26.3), '1. drafter_dash', order: 1, color: DeckPalette.cyan),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(27.3, 7.6, -15.0),
              subject: vm.Vector3(28.2, 1.6, -26.3),
              fov: 38,
              rightBias: 0.46,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 1,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(28.8, 2.8, -26.3), '2. critic_dash', order: 2, color: DeckPalette.magenta),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(27.3, 7.6, -15.0),
              subject: vm.Vector3(28.2, 1.6, -26.3),
              fov: 38,
              rightBias: 0.46,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 1,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(28.8, 2.8, -26.3), '2. critic_dash', order: 2, color: DeckPalette.magenta),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(27.3, 7.6, -15.0),
              subject: vm.Vector3(27.3, 1.7, -26.3),
              fov: 38,
              rightBias: 0.46,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 2,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(25.8, 2.8, -26.3), 'drafter_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(28.8, 2.8, -26.3), 'escalate / maxIterations', color: DeckPalette.amber),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(27.3, 7.6, -15.0),
              subject: vm.Vector3(27.3, 1.7, -26.3),
              fov: 38,
              rightBias: 0.46,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 2,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(25.8, 2.8, -26.3), 'drafter_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(28.8, 2.8, -26.3), 'escalate / maxIterations', color: DeckPalette.amber),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'adk_2_overview',
        label: 'ADK 1.x vs 2.0',
        card: const TalkCard(
          'ADK 2.0, 기존 ADK와 무엇이 달라졌나요?',
          '모든 흐름을 LLM 판단에만 맡기지 않고, 순서와 분기, 승인은 코드 그래프로 고정하고 추론만 LLM에 맡기는 Workflow 런타임이 추가되었습니다.',
          [
            FactFlow(
              [
                FlowStep(
                  '1. 1.x vs 2.0',
                  '설계 방식 변화',
                  DeckPalette.indigo,
                  headline: '1단계: 트리 조합(1.x)에서 그래프 워크플로우(2.0)로 전환',
                  dataFlow: '핵심 철학: 예측 가능한 제어 흐름은 코드(Graph), 유연한 판단만 LLM(AgentNode)',
                  details: [
                    'ADK 1.x: Sequential, Parallel, Loop 중심 -> 조건 분기와 중단 후 재개에 한계',
                    'ADK 2.0: Workflow DAG(Directed Acyclic Graph)로 실행 경로를 고정해 지연 시간과 토큰 비용 절감',
                    '단순 검증이나 API 호출은 LLM 없이 FunctionNode/ToolNode로 직접 실행',
                  ],
                ),
                FlowStep(
                  '2. 2.0 신규 기능',
                  '핵심 빌딩 블록',
                  DeckPalette.emerald,
                  headline: '2단계: 실서비스를 위한 ADK 2.0 주요 신기능',
                  dataFlow: 'adk-python 2.16.0 호환 기준 (adk_dart 2026.12.4) Workflow DAG, ManagedAgent, 자동 평가',
                  details: [
                    '역할 분리 노드와 조건 분기: FunctionNode, ToolNode, AgentNode, JoinNode + RouteMap',
                    '실패 재시도와 중단 지점 재개: RetryConfig, Timeout, ReplayManager로 멈춘 단계부터 재개',
                    '확장과 자동 평가: WorkflowTool 재사용, ManagedAgent(+RemoteMcpServer), adk eval 반복 평가',
                  ],
                ),
              ],
              highlightActiveBeat: true,
            ),
            FactRow(
              '1.x vs 2.0',
              '간단한 파이프라인은 Sequential/Parallel/Loop, 조건 분기·합류·승인 복원은 Workflow 2.0 DAG',
              accent: true,
              accentColor: DeckPalette.indigo,
            ),
          ],
          eyebrow: 'ADK 2.0 핵심 변화 · 1.x vs 2.0',
          codeTitle: 'adk_2_workflow_preview.dart',
          codeSnippet: '''// ADK 2.0: 순수 코드 노드(FunctionNode) + LLM 노드(AgentNode) + 조건 분기/복원
final validate = FunctionNode(name: 'validate', function: checkInput);
final review = AgentNode(name: 'review', agent: reviewerAgent);
final workflow = Workflow(
  name: 'release_v2',
  nodes: [validate, review, joinNode, approvalGate],
  edges: [Edge(fromNode: validate, toNode: review)],
); // RetryConfig · ReplayManager · WorkflowTool · ManagedAgent 지원''',
          codeHighlights: {
            0: [1, 2, 3],
            1: [4, 5, 6, 7, 8],
          },
          beatNotes: {
            0: 'ADK 2.0은 정해진 흐름은 코드(FunctionNode)로, 판단이 필요한 곳만 LLM(AgentNode)으로 분리합니다',
            1: '조건 분기(RouteMap), 중단 재개(ReplayManager), WorkflowTool, ManagedAgent, 자동 평가가 추가되었습니다',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(33.0, 10.5, -13.0),
              subject: vm.Vector3(35.0, 2.5, -26.3),
              fov: 42,
              rightBias: 0.45,
            ),
            fly: 0.9,
            showCard: false,
            district: DistrictId.orchestration,
            overlayMode: SlideOverlayMode.deepDive2d,
            deepDivePage: AdkDeepDiveSlide.dagWhyPage,
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(33.0, 10.5, -13.0),
              subject: vm.Vector3(35.0, 2.5, -26.3),
              fov: 42,
              rightBias: 0.45,
            ),
            fly: 1.2,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 0,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(34.9, 3.6, -26.3), '1.x 트리 -> 2.0 DAG 그래프', order: 1, color: DeckPalette.indigo),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(33.0, 10.5, -13.0),
              subject: vm.Vector3(35.0, 2.5, -26.3),
              fov: 42,
              rightBias: 0.45,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 0,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(34.9, 3.6, -26.3), '1.x 트리 -> 2.0 DAG 그래프', order: 1, color: DeckPalette.indigo),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(36.0, 10.0, -13.2),
              subject: vm.Vector3(37.5, 2.8, -26.3),
              fov: 41,
              rightBias: 0.45,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 1,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(38.1, 4.5, -26.3), 'FunctionNode · RouteMap · ReplayManager', order: 2, color: DeckPalette.emerald),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(36.0, 10.0, -13.2),
              subject: vm.Vector3(37.5, 2.8, -26.3),
              fov: 41,
              rightBias: 0.45,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 1,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(38.1, 4.5, -26.3), 'FunctionNode · RouteMap · ReplayManager', order: 2, color: DeckPalette.emerald),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'workflow_dag',
        label: 'Workflow 2.0 DAG',
        card: TalkCard(
          '4) ADK 2.0 그래프 워크플로우: Workflow (DAG)',
          'ADK 2.0에서 도입된 Workflow DAG(Directed Acyclic Graph)로, 분기·합류(JoinNode)·사람 승인(HITL)이 섞인 작업 흐름을 선언합니다.',
          const [
            FactFlow(
              [
                FlowStep(
                  'security & perf',
                  '병렬 검사 노드',
                  DeckPalette.indigo,
                  headline: '1단계 · 선행 조건이 없는 점검 노드 동시 실행',
                  details: [
                    'securityDash(보안 키 노출)와 perfDash(프레임 타임) 노드가 병렬로 점검 수행',
                    '각 노드는 선언된 연결(Edge) 순서에 따라 자동으로 스케줄링',
                  ],
                ),
                FlowStep(
                  'join_dash',
                  'JoinNode 합류',
                  DeckPalette.emerald,
                  headline: '2단계: 선행 작업이 모두 끝날 때까지 기다리는 결과 합류 지점',
                  details: [
                    'JoinNode는 들어오는 Edge들의 결과가 모두 도착할 때까지 다음 단계를 보류',
                    '두 점검 리포트를 단일 승인 컨텍스트로 병합해 HITL 단계에 전달',
                  ],
                ),
                FlowStep(
                  'approval_dash',
                  'HITL 승인 게이트',
                  DeckPalette.magenta,
                  headline: '3단계 · 사람 승인(Human-in-the-Loop) 후 최종 배포 확정',
                  details: [
                    '프로덕션 배포 등 고위험 작업 전 실행을 일시 중지(Pause)하고 승인 대기',
                    '승인 이벤트가 들어오면 workflow.runWorkflow()가 중단 지점부터 재개',
                  ],
                ),
              ],
              highlightActiveBeat: true,
            ),
          ],
          eyebrow: 'ADK 2.0 그래프 실행 · 단계별 흐름',
          codeTitle: DemoScenarios.of(DemoScenarioId.workflowDag).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.workflowDag).runnableCode,
          runnableScenario: DemoScenarioId.workflowDag,
          codeHighlights: const <int, List<int>>{
            0: <int>[3, 5, 6],
            1: <int>[5, 6, 7],
            2: <int>[7, 10],
          },
          beatNotes: const <int, String>{
            0: 'Step 1: securityDash와 perfDash가 병렬 DAG 노드로 동시 실행',
            1: 'Step 2: joinDash가 두 점검 결과가 모두 모일 때까지 합류 대기',
            2: 'Step 3: Edge(joinDash -> approvalDash)에 따라 HITL 승인 게이트 실행',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(38.0, 9.6, -13.5),
              subject: vm.Vector3(35.5, 2.2, -26.3),
              fov: 41,
              rightBias: 0.46,
            ),
            fly: 1.2,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 0,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(34.9, 3.4, -27.9), 'security_dash', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(34.9, 3.4, -24.7), 'perf_dash', color: DeckPalette.amber),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(38.0, 9.6, -13.5),
              subject: vm.Vector3(35.5, 2.2, -26.3),
              fov: 41,
              rightBias: 0.46,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 0,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(34.9, 3.4, -27.9), 'security_dash', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(34.9, 3.4, -24.7), 'perf_dash', color: DeckPalette.amber),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(38.0, 9.6, -13.5),
              subject: vm.Vector3(38.0, 2.8, -26.3),
              fov: 41,
              rightBias: 0.46,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 1,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(38.1, 4.5, -26.3), '2. join_dash (JoinNode)', order: 2, color: DeckPalette.emerald),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(38.0, 9.6, -13.5),
              subject: vm.Vector3(38.0, 2.8, -26.3),
              fov: 41,
              rightBias: 0.46,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 1,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(38.1, 4.5, -26.3), '2. join_dash (JoinNode)', order: 2, color: DeckPalette.emerald),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(38.0, 9.6, -13.5),
              subject: vm.Vector3(39.8, 3.4, -26.3),
              fov: 41,
              rightBias: 0.46,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 2,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(38.1, 4.5, -26.3), 'join_dash', color: DeckPalette.emerald),
              TalkPin(vm.Vector3(41.0, 5.8, -26.3), '3. approval_dash (HITL)', order: 3, color: DeckPalette.magenta),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(38.0, 9.6, -13.5),
              subject: vm.Vector3(39.8, 3.4, -26.3),
              fov: 41,
              rightBias: 0.46,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 2,
            district: DistrictId.orchestration,
            pins: [
              TalkPin(vm.Vector3(38.1, 4.5, -26.3), 'join_dash', color: DeckPalette.emerald),
              TalkPin(vm.Vector3(41.0, 5.8, -26.3), '3. approval_dash (HITL)', order: 3, color: DeckPalette.magenta),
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
          'LLM이 직접 함수를 실행하지 않습니다. LLM이 호출 요청(FunctionCall)을 보내면 Runner가 실제 함수·API를 실행한 뒤 결과를 돌려줍니다.',
          const [
            FactFlow(
              [
                FlowStep(
                  '1. Tool 등록',
                  'FunctionTool · OpenAPI',
                  DeckPalette.amber,
                  headline: '1단계 · Agent에 로컬 함수 · OpenAPI · Skill 등록',
                  details: [
                    'FunctionTool, OpenAPIToolset, SkillToolset 스키마를 Agent에 선언',
                    'VM에서는 조건부 리플렉션으로 함수 시그니처를 자동 추론하고, Flutter·Web에서는 FunctionDeclaration·OpenAPI로 JSON Schema를 전달',
                  ],
                ),
                FlowStep(
                  '2. Runner 실행',
                  'FunctionCall 처리',
                  DeckPalette.cyan,
                  headline: '2단계 · Runner가 실제 Dart 함수 · OpenAPI 엔드포인트 호출',
                  details: [
                    '모델이 FunctionCall을 요청하면 InMemoryRunner가 등록된 Dart 함수나 REST API를 실행',
                    'OpenAPI YAML의 \$ref 참조 해석과 SkillToolset 스킬·리소스 로드까지 자동 처리',
                  ],
                ),
                FlowStep(
                  '3. 결과 반영',
                  '최종 답변 생성',
                  DeckPalette.emerald,
                  headline: '3단계 · Tool 실행 결과(FunctionResponse)를 세션에 반영',
                  details: [
                    '실제 조회된 함수 결과와 HTTP 응답을 FunctionResponse 이벤트로 세션에 기록',
                    '모델이 실제 반환값을 근거로 최신 데이터 기반 최종 답변을 생성',
                  ],
                ),
              ],
              highlightActiveBeat: true,
            ),
          ],
          eyebrow: 'Tool 실행 파이프라인 · 단계별 설명',
          codeTitle: DemoScenarios.of(DemoScenarioId.toolsFoundry).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.toolsFoundry).runnableCode,
          runnableScenario: DemoScenarioId.toolsFoundry,
          codeHighlights: const <int, List<int>>{
            0: <int>[1, 2, 3, 5],
            1: <int>[7, 8],
            2: <int>[8, 9, 10],
          },
          beatNotes: const <int, String>{
            0: 'Step 1: weatherTool(FunctionTool), apiTools(OpenAPI), SkillToolset을 Agent에 등록',
            1: 'Step 2: 모델의 FunctionCall 요청을 받아 Runner가 실제 Dart 함수·API 실행',
            2: 'Step 3: FunctionResponse 실행 결과를 세션과 UI 이벤트로 반영',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(35.0, 10.6, 17.5),
              subject: vm.Vector3(35.0, 2.5, -2.0),
              fov: 44,
              rightBias: 0.43,
            ),
            chapter: true,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 0,
            district: DistrictId.toolsFoundry,
            pins: [
              TalkPin(
                vm.Vector3(38.8, 3.4, -1.5),
                '1. tool_dash (Agent)',
                order: 1,
                color: DeckPalette.amber,
              ),
              TalkPin(
                vm.Vector3(31.4, 3.4, -5.3),
                'FunctionTool · OpenAPI · Skill',
                color: DeckPalette.cyan,
              ),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(35.0, 10.6, 17.5),
              subject: vm.Vector3(35.0, 2.5, -2.0),
              fov: 44,
              rightBias: 0.43,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 0,
            district: DistrictId.toolsFoundry,
            pins: [
              TalkPin(
                vm.Vector3(38.8, 3.4, -1.5),
                '1. tool_dash (Agent)',
                order: 1,
                color: DeckPalette.amber,
              ),
              TalkPin(
                vm.Vector3(31.4, 3.4, -5.3),
                'FunctionTool · OpenAPI · Skill',
                color: DeckPalette.cyan,
              ),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(34.5, 10.2, 16.5),
              subject: vm.Vector3(34.2, 2.6, -2.6),
              fov: 44,
              rightBias: 0.43,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 1,
            district: DistrictId.toolsFoundry,
            pins: [
              TalkPin(
                vm.Vector3(35.2, 5.4, -4.6),
                '2. Runner (FunctionCall)',
                order: 2,
                color: DeckPalette.cyan,
              ),
              TalkPin(
                vm.Vector3(31.0, 3.3, -2.5),
                'OpenAPI · Dart 함수',
                color: DeckPalette.amber,
              ),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(34.5, 10.2, 16.5),
              subject: vm.Vector3(34.2, 2.6, -2.6),
              fov: 44,
              rightBias: 0.43,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 1,
            district: DistrictId.toolsFoundry,
            pins: [
              TalkPin(
                vm.Vector3(35.2, 5.4, -4.6),
                '2. Runner (FunctionCall)',
                order: 2,
                color: DeckPalette.cyan,
              ),
              TalkPin(
                vm.Vector3(31.0, 3.3, -2.5),
                'OpenAPI · Dart 함수',
                color: DeckPalette.amber,
              ),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(35.6, 10.4, 17.0),
              subject: vm.Vector3(35.5, 2.5, -2.0),
              fov: 44,
              rightBias: 0.43,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 2,
            district: DistrictId.toolsFoundry,
            pins: [
              TalkPin(
                vm.Vector3(38.8, 3.5, -1.5),
                '3. FunctionResponse 반영',
                order: 3,
                color: DeckPalette.emerald,
              ),
              TalkPin(
                vm.Vector3(35.2, 5.4, -4.6),
                '최종 답변 생성',
                color: DeckPalette.cyan,
              ),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(35.6, 10.4, 17.0),
              subject: vm.Vector3(35.5, 2.5, -2.0),
              fov: 44,
              rightBias: 0.43,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 2,
            district: DistrictId.toolsFoundry,
            pins: [
              TalkPin(
                vm.Vector3(38.8, 3.5, -1.5),
                '3. FunctionResponse 반영',
                order: 3,
                color: DeckPalette.emerald,
              ),
              TalkPin(
                vm.Vector3(35.2, 5.4, -4.6),
                '최종 답변 생성',
                color: DeckPalette.cyan,
              ),
            ],
          ),
        ],
      ),
    ],
  ),

  // ── 05: MCP · A2A · 평가 ────────────────────────────────────────────────
  TalkSection(
    number: '05',
    title: 'MCP · A2A · 평가',
    subtitle: 'MCP·A2A 표준 프로토콜 연동과 adk eval 정량 평가 · CI 자동화',
    badges: const ['adk_mcp', 'A2A', 'adk eval'],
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
            shot: Shot.rightFramed(
              eye: vm.Vector3(34.0, 10.2, 43.5),
              subject: vm.Vector3(33.5, 2.6, 26.0),
              fov: 42,
              rightBias: 0.44,
            ),
            chapter: true,
            district: DistrictId.protocolBridges,
            pins: [
              TalkPin(vm.Vector3(29.0, 3.5, 26.0), 'coordinator_dash', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(38.0, 6.8, 25.3), 'mcp_dash (MCP 서버)', color: DeckPalette.magenta),
              TalkPin(vm.Vector3(28.5, 5.2, 34.7), 'python_dash (A2A)', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(36.3, 5.2, 34.3), 'go_dash (A2A)', color: DeckPalette.emerald),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'a2a_bridge',
        label: 'A2A 연동',
        card: TalkCard(
          '타 언어 에이전트 연동 (A2A)',
          'Python이나 Go로 운영 중인 기존 에이전트를 버리지 않고 RemoteA2aAgent로 감싸 로컬 subAgent처럼 함께 호출합니다.',
          const [
            FactFlow(
              [
                FlowStep(
                  'Dart 앱',
                  'coordinator_dash',
                  DeckPalette.cyan,
                  headline: '1단계 · Dart 코디네이터가 원격 위임 결정',
                  details: [
                    'RemoteA2aAgent를 일반 subAgent 목록에 넣어 로컬/원격 구분 없이 설계',
                    '작업을 위임할 때 현재 대화 컨텍스트를 A2A 메시지로 변환 전송',
                  ],
                ),
                FlowStep(
                  'Agent Card',
                  'JSON-RPC · SSE',
                  DeckPalette.magenta,
                  headline: '2단계 · /.well-known/agent.json 조회 및 표준 통신',
                  details: [
                    '원격 에이전트의 능력·스킬 명세(AgentCard)를 자동 탐색해 라우팅에 활용',
                    '내장 순수 Dart HttpA2aClient(VM·Web 분기)가 JSON-RPC 2.0(message/send)과 SSE(message/stream)로 진행 상태를 실시간 수신',
                  ],
                ),
                FlowStep(
                  'Python · Go',
                  '원격 A2A 에이전트',
                  DeckPalette.emerald,
                  headline: '3단계 · 다른 언어 백엔드 결과를 ADK Event로 통합',
                  details: [
                    '기존 Python(ML/데이터) · Go(고성능 백엔드) 에이전트 자산을 그대로 재사용',
                    '원격 응답을 ADK Event로 래핑해 Dart Session 및 UI에 자연스럽게 표시',
                  ],
                ),
              ],
              highlightActiveBeat: true,
            ),
          ],
          eyebrow: '에이전트 간 표준 프로토콜 · A2A',
          codeTitle: DemoScenarios.of(DemoScenarioId.mcpA2a).codeTitle,
          codeSnippet: DemoScenarios.of(DemoScenarioId.mcpA2a).runnableCode,
          runnableScenario: DemoScenarioId.mcpA2a,
          codeHighlights: const <int, List<int>>{
            0: <int>[6, 7, 8],
            1: <int>[1, 2, 3, 4],
            2: <int>[5, 10, 11, 12],
          },
          beatNotes: const <int, String>{
            0: 'Step 1: Dart 앱의 coordinator_dash가 RemoteA2aAgent(pyAgent · goAgent)로 위임',
            1: 'Step 2: RemoteA2aAgent가 /.well-known/agent.json(AgentCard)을 조회해 연결',
            2: 'Step 3: Python · Go 백엔드 응답을 로컬 Stream<Event>로 통합해 UI 렌더링',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(32.5, 10.2, 47.0),
              subject: vm.Vector3(30.5, 2.4, 28.5),
              fov: 42,
              rightBias: 0.45,
            ),
            fly: 1.1,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 0,
            district: DistrictId.protocolBridges,
            pins: [
              TalkPin(vm.Vector3(29.0, 3.5, 26.0), '1. coordinator_dash', order: 1, color: DeckPalette.cyan),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(32.5, 10.2, 47.0),
              subject: vm.Vector3(30.5, 2.4, 28.5),
              fov: 42,
              rightBias: 0.45,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 0,
            district: DistrictId.protocolBridges,
            pins: [
              TalkPin(vm.Vector3(29.0, 3.5, 26.0), '1. coordinator_dash', order: 1, color: DeckPalette.cyan),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(32.5, 10.2, 47.0),
              subject: vm.Vector3(32.0, 2.5, 31.5),
              fov: 42,
              rightBias: 0.45,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 1,
            district: DistrictId.protocolBridges,
            pins: [
              TalkPin(vm.Vector3(28.5, 5.2, 34.7), '2. AgentCard / SSE', order: 2, color: DeckPalette.magenta),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(32.5, 10.2, 47.0),
              subject: vm.Vector3(32.0, 2.5, 31.5),
              fov: 42,
              rightBias: 0.45,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 1,
            district: DistrictId.protocolBridges,
            pins: [
              TalkPin(vm.Vector3(28.5, 5.2, 34.7), '2. AgentCard / SSE', order: 2, color: DeckPalette.magenta),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(32.5, 10.2, 47.0),
              subject: vm.Vector3(32.5, 2.6, 33.5),
              fov: 42,
              rightBias: 0.45,
            ),
            fly: 1.0,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 2,
            district: DistrictId.protocolBridges,
            pins: [
              TalkPin(vm.Vector3(28.5, 5.2, 34.7), 'python_dash (A2A)', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(36.3, 5.2, 34.3), 'go_dash (A2A)', color: DeckPalette.emerald),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(32.5, 10.2, 47.0),
              subject: vm.Vector3(32.5, 2.6, 33.5),
              fov: 42,
              rightBias: 0.45,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 2,
            district: DistrictId.protocolBridges,
            pins: [
              TalkPin(vm.Vector3(28.5, 5.2, 34.7), 'python_dash (A2A)', color: DeckPalette.indigo),
              TalkPin(vm.Vector3(36.3, 5.2, 34.3), 'go_dash (A2A)', color: DeckPalette.emerald),
            ],
          ),
        ],
      ),
      TalkStop(
        id: 'adk_eval',
        label: '에이전트 평가',
        card: const TalkCard(
          'ADK로 에이전트 자동 평가하기: adk eval',
          '프롬프트나 모델, 도구를 바꿀 때마다 감으로 확인하지 않고, 내장 평가 지표와 반복 테스트로 품질 저하를 자동으로 점검합니다.',
          [
            FactFlow(
              [
                FlowStep(
                  '1. 평가 항목과 활용',
                  '18개 지표 / 실무 사례',
                  DeckPalette.cyan,
                  headline: 'ADK 기본 평가 지표 18개(+직접 정의)와 실무 활용 사례',
                  dataFlow:
                      '① 도구 호출 순서와 인자  ② 답변 정확도와 환각  ③ 멀티턴 대화  ④ 토큰과 응답 속도',
                  details: [
                    '프롬프트 수정 점검: 프롬프트를 고쳐도 기존 핵심 질문과 도구 호출이 그대로 동작하는지 확인',
                    '모델 교체 비교: Pro에서 Flash나 로컬 Gemma 4로 바꿀 때 정확도와 토큰 비용을 수치로 비교',
                    '도구 추가 점검: Tool이나 MCP가 늘어나도 알맞은 도구와 인자를 고르는지 확인',
                  ],
                ),
                FlowStep(
                  '2. 반복 평가와 CI 연동',
                  '집계 6가지 / 실행 방법',
                  DeckPalette.emerald,
                  headline: '같은 테스트를 여러 번 실행해 결과를 집계하고 CI로 자동 검증',
                  dataFlow:
                      '점수 집계(평균, 최저) / 통과율(pass_rate) / 추가 옵션(pass@k, pass^k)',
                  details: [
                    '기본 집계: 평균 점수(mean_over_invocations, mean_of_runs), 최저 점수(min_over_runs), 통과율(pass_rate)',
                    '추가 옵션: 1회 성공률 80%일 때 5회 중 1회 성공(pass@5)은 약 100%, 5회 연속 성공(pass^5)은 33%(0.8^5)',
                    '실행 방법: adk web(Evals 탭), 터미널 adk eval 명령어, dart test(AgentEvaluator) CI 연동',
                  ],
                ),
              ],
              highlightActiveBeat: true,
            ),
            FactRow(
              '핵심 요약',
              '개발(run), 디버깅(web), 자동 평가(eval)를 한 번에 지원해 배포 전 품질 검증을 자동화합니다.',
              accent: true,
              accentColor: DeckPalette.emerald,
            ),
          ],
          eyebrow: '품질 검증 · ADK EVAL (2026.12.4)',
          codeTitle: 'agent_eval_test.dart',
          codeSnippet: '''// 1) Dart CI 테스트(dart test)로 프롬프트·모델 변경 시 품질 저하 자동 차단
final summaries = await AgentEvaluator.evaluate(
  rootAgent: devfestAgent,
  evalDatasetFilePathOrDir: 'test/evals/devfest.evalset.json',
  numRuns: 5, // 기본 평균(mean), 최저(min), 통과율(pass_rate) + 옵션(pass@k, pass^k)
);
// 2) CLI 실행: adk eval my_agent test/evals/devfest.evalset.json
// 3) 웹 UI 실행: adk web -> Evals 탭에서 클릭 한 번으로 비교 및 채점''',
          codeHighlights: <int, List<int>>{
            0: <int>[1, 2, 3, 4],
            1: <int>[4, 6, 7],
          },
          beatNotes: <int, String>{
            0: '1단계: ADK 기본 평가 지표 18개(도구 순서, 정확도, 멀티턴, 속도)와 실무 활용 3가지',
            1: '2단계: 반복 실행 집계 6가지(평균, 최저, 통과율, pass@k/pass^k)와 3가지 실행 방법',
          },
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(56.5, 9.4, 45.0),
              subject: vm.Vector3(61.0, 2.9, 28.5),
              fov: 42,
              rightBias: 0.44,
            ),
            fly: 1.6,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 0,
            district: DistrictId.evalLab,
            pins: [
              TalkPin(vm.Vector3(58.2, 4.4, 30.5), '1. 평가 지표 (18개)', order: 1, sub: '도구 순서, 정확도, 환각, 토큰', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(61.0, 6.7, 25.1), 'adk eval 채점판', color: DeckPalette.emerald),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(56.5, 9.4, 45.0),
              subject: vm.Vector3(61.0, 2.9, 28.5),
              fov: 42,
              rightBias: 0.44,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 0,
            district: DistrictId.evalLab,
            pins: [
              TalkPin(vm.Vector3(58.2, 4.4, 30.5), '1. 평가 지표 (18개)', order: 1, sub: '도구 순서, 정확도, 환각, 토큰', color: DeckPalette.cyan),
              TalkPin(vm.Vector3(61.0, 6.7, 25.1), 'adk eval 채점판', color: DeckPalette.emerald),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(62.5, 8.8, 43.2),
              subject: vm.Vector3(62.4, 2.5, 29.8),
              fov: 40,
              rightBias: 0.45,
            ),
            fly: 1.1,
            cardDisplay: TalkCardDisplay.conceptOnly,
            stepIndex: 1,
            district: DistrictId.evalLab,
            pins: [
              TalkPin(vm.Vector3(63.3, 3.6, 30.9), '2. 5회 반복 평가', order: 2, sub: '평균, 통과율, pass@k / pass^k', color: DeckPalette.emerald),
              TalkPin(vm.Vector3(60.7, 3.2, 31.7), 'eval_dash (CI 검증)', color: DeckPalette.amber),
            ],
          ),
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(62.5, 8.8, 43.2),
              subject: vm.Vector3(62.4, 2.5, 29.8),
              fov: 40,
              rightBias: 0.45,
            ),
            fly: 0.45,
            cardDisplay: TalkCardDisplay.codeOnly,
            stepIndex: 1,
            district: DistrictId.evalLab,
            pins: [
              TalkPin(vm.Vector3(63.3, 3.6, 30.9), '2. 5회 반복 평가', order: 2, sub: '평균, 통과율, pass@k / pass^k', color: DeckPalette.emerald),
              TalkPin(vm.Vector3(60.7, 3.2, 31.7), 'eval_dash (CI 검증)', color: DeckPalette.amber),
            ],
          ),
        ],
      ),
    ],
  ),

  // ── 06: 우주선 adk web 라이브 시연 & Flutter 멀티플랫폼 피날레 ─────────────
  TalkSection(
    number: '06',
    title: 'adk web · Flutter',
    subtitle: '우주선 관제실 adk web 라이브 시연 & Flutter 멀티플랫폼 통합',
    badges: const ['adk web', 'flutter_adk', 'WASM'],
    stops: [
      TalkStop(
        id: 'adk_web_station',
        label: 'adk web (우주선)',
        card: const TalkCard(
          '우주선 관제실: adk web 공식 Dev UI 실행하기',
          '우주선 관제실에서 adk CLI 내장 개발 웹 서버(adk web)를 확인합니다. YAML·agent.dart 모두 지원합니다.',
          [
            FactRow('1) 설치 & 생성', 'dart pub global activate adk -> adk create my_agent', accent: true, accentColor: DeckPalette.cyan),
            FactRow('2) 실행 & 접속', 'adk web --port 8000 .  ->  http://127.0.0.1:8000/dev-ui', accent: true, accentColor: DeckPalette.emerald),
            FactRow('3) Dart 직접 실행', 'agent.dart(rootAgent/app) 자동 인식, Events·Trace·Eval UI'),
          ],
          eyebrow: 'ADK WEB 개발 UI (2026.12.4)',
          codeTitle: 'adk_web_quickstart.sh',
          codeSnippet: '''# 1) CLI 전역 설치 및 에이전트 생성 (Gemini 4)
dart pub global activate adk
adk create my_agent && cd my_agent && dart pub get
# 2) 공식 adk-web 프론트엔드 + /run_sse + /debug/trace/* 서버 실행
adk web --port 8000 .
# -> 다음 장에서 우주선 메인 모니터로 줌인해 실제 adk web을 실행합니다.''',
          codeHighlights: <int, List<int>>{
            0: <int>[1, 2, 3, 5, 6],
            1: <int>[5, 6, 7],
          },
          beatNotes: <int, String>{
            0: '1단계: 송도 발사 스테이션에서 이륙해 1단·2단 발사체 분리 후 외계 행성 기지에 착륙하고 관제실로 이동합니다.',
            1: '2단계: 함교 메인 모니터로 줌인해 실제 adk web(/dev-ui) 또는 내장 adk_dart 콘솔을 시연합니다.',
          },
        ),
        beats: [
          TalkBeat(
            shot: SpaceStationScene.bridgeOverviewShot,
            fly: 8.6,
            chapter: true,
            district: DistrictId.spaceStation,
            useSpaceEntryFlight: true,
            pins: [
              TalkPin(
                SpaceStationScene.screenMid + vm.Vector3(0, 1.15, 0),
                'adk web --port 8000 /dev-ui',
                color: DeckPalette.cyan,
              ),
              TalkPin(
                SpaceStationScene.origin + vm.Vector3(-2.15, 1.65, -1.35),
                'captain_dash',
                color: DeckPalette.emerald,
              ),
            ],
          ),
          TalkBeat(
            shot: SpaceStationScene.monitorLockShot,
            fly: 1.8,
            showCard: false,
            district: DistrictId.spaceStation,
            overlayMode: SlideOverlayMode.adkWebStudio2d,
            useSpaceZoomFlight: true,
            livePresetPrompt: 'DevFest 2026 인천 세션 3 핵심 정보를 조회해서 정리해줘',
          ),
        ],
      ),
      TalkStop(
        id: 'flutter_adk_ui',
        label: 'flutter_adk UI',
        card: const TalkCard(
          '단일 코드베이스로 모바일 · 데스크톱 · 웹 대응',
          'flutter_adk(material_ui)는 웹 호환 코어(adk_core)와 채팅·워크플로우 그래프 등 43종의 UI 위젯 · 7개 컨트롤러를 제공합니다.',
          [
            FactRow('UI 위젯', 'AdkChatView · AdkDevStudioView · AdkWorkflowGraphView 내장 제공'),
            FactRow('Web · WASM', 'adk_core(dart:io 조건부 분리) + flutter build web --wasm 100% 지원', accent: true, accentColor: DeckPalette.emerald),
            FactRow('온디바이스 AI', '순수 Dart adk_litertlm(litertlm_dart) 연동으로 오프라인 Gemma 4 추론 확장', accent: true, accentColor: DeckPalette.indigo),
          ],
          eyebrow: 'FLUTTER 연동 · EVENING ZOOM-OUT',
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(-10.0, 18.0, 50.0),
              subject: vm.Vector3(-18.0, 21.0, -34.0),
              fov: 48.0,
              rightBias: 0.36,
              drift: 0.25,
            ),
            fly: 2.2,
            district: DistrictId.overview,
            pins: [
              TalkPin(vm.Vector3(0, 6.2, 0), 'adk_core + flutter_adk', color: DeckPalette.cyan),
            ],
          ),
        ],
      ),
    ],
  ),

  // ── 07: 마무리 · Q&A ─────────────────────────────────────────────────────
  TalkSection(
    number: '07',
    title: '마무리 · Q&A',
    subtitle: 'Dart와 Flutter로 끝내는 AI 에이전트 개발',
    badges: const ['adk_dart', 'flutter_adk', 'Q&A'],
    stops: [
      TalkStop(
        id: 'thanks',
        label: '요약 · Q&A',
        card: const TalkCard(
          '지금 바로 시작하기 · Q&A',
          '단일 Dart·Flutter 코드베이스로 AI 에이전트부터 워크플로우·평가·UI까지 바로 시작해 보세요.',
          [
            FactRow('패키지 설치', 'dart pub add adk_dart   /   flutter pub add flutter_adk', accent: true, accentColor: DeckPalette.cyan),
            FactRow('CLI 빠른 시작', 'adk create my_agent -> cd my_agent -> adk run . / adk web . (agent.dart 자동 인식)'),
            FactRow('오픈소스', 'github.com/adk-labs/adk_dart   |   adk.dev', accent: true, accentColor: DeckPalette.emerald),
            FactRow('발표자', '박제창 · GDE Dart & Flutter / GDG Golang Korea / Flutter Seoul'),
          ],
          eyebrow: 'QUICK START · Q&A',
        ),
        beats: [
          TalkBeat(
            shot: Shot.rightFramed(
              eye: vm.Vector3(-18.0, 18.5, 54.0),
              subject: vm.Vector3(-22.0, 21.5, -36.0),
              fov: 48.0,
              rightBias: 0.34,
              drift: 0.25,
            ),
            fly: 2.2,
            chapter: true,
            district: DistrictId.overview,
            pins: _cityOverviewPins,
          ),
        ],
      ),
      TalkStop(
        id: 'closing',
        label: '마무리',
        card: const TalkCard(
          '발표를 마칩니다',
          'Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기',
          [],
          eyebrow: 'GDG DEVFEST 2026 인천',
        ),
        beats: [
          TalkBeat(
            shot: DeskScene.closingLaptopShot,
            fly: 2.4,
            showCard: false,
            district: DistrictId.overview,
            overlayMode: SlideOverlayMode.deskClosing,
          ),
        ],
      ),
    ],
  ),
];
