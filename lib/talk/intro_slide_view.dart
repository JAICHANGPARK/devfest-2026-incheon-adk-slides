import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../world/math_helpers.dart';
import 'intro_slides.dart';

/// Selectable 1600x900 2D keynote opening slides rendered with real Flutter
/// typography and wrapped in [SelectionArea] so presenters and reviewers can
/// drag-select and copy any slide text directly.
class IntroSlideView extends StatelessWidget {
  const IntroSlideView({
    super.key,
    required this.page,
    required this.time,
  });

  final int page;
  final double time;

  static const Color _bg = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF111827);
  static const Color _gray = Color(0xFF4B5563);
  static const Color _lightGray = Color(0xFFD1D5DB);
  static const Color _inkBlue = Color(0xFF0B63CE);
  static const Color _red = Color(0xFFD93025);
  static const Color _teal = Color(0xFF0F766E);

  static const List<String> _fallbacks = <String>[
    'SF Pro Display',
    'Apple SD Gothic Neo',
    'Pretendard',
    'Noto Sans KR',
  ];

  static TextStyle _style(
    double size,
    Color color, {
    FontWeight weight = FontWeight.w600,
    double height = 1.25,
    double letterSpacing = -0.3,
  }) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
    letterSpacing: letterSpacing,
    fontFamilyFallback: _fallbacks,
    decoration: TextDecoration.none,
  );

  @override
  Widget build(BuildContext context) {
    final safePage = page.clamp(0, IntroSlides.count - 1);
    return Container(
      width: 1600,
      height: 900,
      color: IntroSlides.canvasBg,
      child: SelectionArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (safePage > 0) ...[
              const Positioned.fill(
                child: CustomPaint(painter: _DevFestContentFramePainter()),
              ),
              Positioned(
                left: 1176,
                top: 738,
                width: 340,
                height: 114,
                child: Image.asset(
                  IntroSlides.devFestGdgBadgeAsset,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Google Developer Groups',
                      style: _style(20, IntroSlides.frameStroke, weight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ],
            switch (safePage) {
              0 => _buildTitleSlide(),
              1 => _buildSpeakerIntroSlide(),
              2 => _buildLlmVsAgentSlide(),
              3 => _buildWhyAgentSdkSlide(),
              4 => _buildWhyAdkSlide(),
              5 => _buildWhatIsAdkSlide(),
              6 => _buildWhyBuiltAdkDartSlide(),
              _ => _buildTwistInto3DSlide(),
            },
            if (safePage > 0)
              Positioned(
                left: 110,
                bottom: 72,
                child: Text(
                  '${safePage + 1}',
                  style: _style(
                    20,
                    const Color(0xFF9CA3AF),
                    weight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _header(String title) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: _style(46, _black, weight: FontWeight.w700)),
      const SizedBox(height: 14),
      Container(height: 2, color: _lightGray),
    ],
  );

  // Page 0: Official DevFest 2026 Presentation Template (Slide 7 Cover)
  Widget _buildTitleSlide() => Stack(
    fit: StackFit.expand,
    children: [
      Positioned.fill(
        child: Image.asset(
          IntroSlides.devFestCoverBgAsset,
          fit: BoxFit.fill,
          errorBuilder: (_, _, _) => const CustomPaint(
            painter: _DevFestContentFramePainter(),
          ),
        ),
      ),
      Positioned(
        left: 145,
        top: 156,
        width: 290,
        height: 57,
        child: Center(
          child: Text(
            'Incheon',
            style: _style(22, IntroSlides.frameStroke, weight: FontWeight.w600),
          ),
        ),
      ),
      Positioned(
        left: 1163,
        top: 84,
        width: 342,
        height: 172,
        child: Center(
          child: Text(
            '2026',
            style: TextStyle(
              fontSize: 82,
              color: IntroSlides.frameStroke,
              fontWeight: FontWeight.w400,
              letterSpacing: 4.0,
              decoration: TextDecoration.none,
              fontFamilyFallback: const <String>[
                'Roboto Mono',
                'SF Mono',
                'Menlo',
                'monospace',
              ],
            ),
          ),
        ),
      ),
      Positioned(
        left: 140,
        top: 326,
        width: 1300,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Dart와 Flutter로 끝내는\nAI 에이전트 개발',
              style: _style(
                66,
                IntroSlides.frameStroke,
                weight: FontWeight.w800,
                height: 1.18,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'ADK Dart 소개와 실전 활용기',
              style: _style(31, _inkBlue, weight: FontWeight.w700),
            ),
          ],
        ),
      ),
      Positioned(
        left: 142,
        top: 668,
        width: 820,
        child: Text(
          '박제창 (Jaichang Park)\nGDE Dart & Flutter · GDG Golang Korea',
          style: const TextStyle(
            fontSize: 22,
            color: IntroSlides.frameStroke,
            height: 1.48,
            fontWeight: FontWeight.w500,
            decoration: TextDecoration.none,
            fontFamilyFallback: <String>[
              'Roboto Mono',
              'SF Mono',
              'Menlo',
              'monospace',
            ],
          ),
        ),
      ),
    ],
  );

  // Page 1: Speaker Intro (Profile + GDE/Community + LinkedIn QR, clean minimal)
  Widget _buildSpeakerIntroSlide() {
    final photoA = smoothstep(0.05, 0.45, time);
    final line0A = smoothstep(0.15, 0.52, time);
    final line1A = smoothstep(0.37, 0.74, time);
    final qrA = smoothstep(0.60, 1.10, time);

    return Padding(
      padding: const EdgeInsets.fromLTRB(110, 72, 110, 82),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header('발표자 소개'),
          const SizedBox(height: 68),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Opacity(
                  opacity: photoA,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 320,
                        height: 320,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: const Color(0xFFE5E7EB),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _black.withValues(alpha: 0.12),
                              blurRadius: 18,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                          IntroSlides.speakerPhotoAsset,
                          fit: BoxFit.cover,
                          alignment: const Alignment(0, -0.5),
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        '박제창 · Jaichang Park',
                        textAlign: TextAlign.center,
                        style: _style(22, _gray, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 75),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 22),
                      Opacity(
                        opacity: line0A,
                        child: _speakerRow(
                          'GDE',
                          'Google Developer Expert · Dart & Flutter',
                        ),
                      ),
                      const SizedBox(height: 46),
                      Opacity(
                        opacity: line1A,
                        child: _speakerRow(
                          '커뮤니티',
                          'GDG Golang Korea · Flutter Seoul 운영진',
                        ),
                      ),
                      const SizedBox(height: 52),
                      Opacity(
                        opacity: qrA,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: _bg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _lightGray, width: 1.5),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.asset(
                                  IntroSlides.linkedInQrAsset,
                                  width: 162,
                                  height: 162,
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.none,
                                  errorBuilder: (_, _, _) => const SizedBox(
                                    width: 162,
                                    height: 162,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 28),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'LinkedIn',
                                      style: _style(
                                        26,
                                        _inkBlue,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'QR 코드로 연결하기',
                                      style: _style(
                                        22,
                                        _gray,
                                        weight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _speakerRow(String label, String value) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      SizedBox(
        width: 155,
        child: Text(label, style: _style(26, _inkBlue, weight: FontWeight.w700)),
      ),
      Expanded(
        child: Text(value, style: _style(34, _black, weight: FontWeight.w600)),
      ),
    ],
  );

  // Page 2: AI Agent vs Plain LLM
  Widget _buildLlmVsAgentSlide() {
    final subA = smoothstep(0.05, 0.42, time);
    final leftA = smoothstep(0.15, 0.55, time);
    final rightA = smoothstep(0.35, 0.78, time);
    final footA = smoothstep(1.15, 1.65, time);

    const llmPoints = <(String, String)>[
      ('단발성(Stateless)', '요청 한 번에 텍스트 한 번을 생성하고 즉시 종료'),
      ('닫힌 지식', '학습 시점 이후의 최신 정보 · 사내 DB · 외부 API 접근 불가'),
      ('실행 불가', '"이렇게 하세요"라고 조언할 뿐 실제 함수 · 작업 실행 불가'),
    ];
    const agentPoints = <(String, String)>[
      ('자율 루프(Think -> Act)', '목표를 달성할 때까지 추론 · 실행 · 관찰을 스스로 반복'),
      ('도구 사용(Tools & API)', '날씨 · DB · 결제 · MCP 등 외부 시스템을 직접 호출'),
      ('기억과 상태(Session · State)', '이전 대화 맥락과 중간 결과를 유지하며 멀티 스텝 수행'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(110, 78, 110, 178),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header('AI Agent란? 일반 LLM과 무엇이 다를까요?'),
          const SizedBox(height: 14),
          Opacity(
            opacity: subA,
            child: Text(
              '단순히 텍스트를 생성하는 모델(LLM)을 넘어, 스스로 판단하고 도구를 사용해 목표를 달성하는 소프트웨어',
              style: _style(25, _gray, weight: FontWeight.w500),
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Opacity(
                    opacity: leftA,
                    child: _outlineCard(
                      borderColor: _lightGray,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '일반 LLM (단발성 응답)',
                            style: _style(25, _gray, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 106,
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _flowChip('질문 입력', _gray),
                                  _arrowRight(_gray),
                                  _flowChip('LLM 추론', _gray),
                                  _arrowRight(_gray),
                                  _flowChip('텍스트 답변', _gray),
                                ],
                              ),
                            ),
                          ),
                          Container(height: 1, color: _lightGray),
                          const SizedBox(height: 14),
                          for (var i = 0; i < llmPoints.length; i++) ...[
                            if (i > 0) const SizedBox(height: 12),
                            _comparisonRow(
                              llmPoints[i].$1,
                              llmPoints[i].$2,
                              _black,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 44),
                Expanded(
                  child: Opacity(
                    opacity: rightA,
                    child: _outlineCard(
                      borderColor: _black,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'AI Agent (목표 달성 루프)',
                            style: _style(25, _inkBlue, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 110,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _flowChip('목표 입력', _black, height: 44),
                                    _arrowRight(_inkBlue),
                                    _flowChip('LLM 판단', _inkBlue, height: 44),
                                    _arrowRight(_inkBlue),
                                    _flowChip('작업 완료', _black, height: 44),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.arrow_downward_rounded, size: 16, color: _teal),
                                    SizedBox(width: 14),
                                    Icon(Icons.arrow_upward_rounded, size: 16, color: _inkBlue),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  width: 318,
                                  height: 38,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: _teal, width: 2.2),
                                  ),
                                  child: Text(
                                    'Tool 실행 · Memory / State',
                                    style: _style(17.5, _teal, weight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(height: 1, color: _lightGray),
                          const SizedBox(height: 14),
                          for (var i = 0; i < agentPoints.length; i++) ...[
                            if (i > 0) const SizedBox(height: 12),
                            _comparisonRow(
                              agentPoints[i].$1,
                              agentPoints[i].$2,
                              _inkBlue,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Opacity(
            opacity: footA,
            child: Text(
              '한 줄 요약: 일반 LLM은 "똑똑한 조언자", AI Agent는 "도구를 들고 직접 일하는 실행자"입니다.',
              textAlign: TextAlign.center,
              style: _style(27, _inkBlue, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  // Page 3: Why We Need an Agent SDK
  Widget _buildWhyAgentSdkSlide() {
    final subA = smoothstep(0.05, 0.40, time);
    final row1A = smoothstep(0.12, 0.52, time);
    final bridgeA = smoothstep(0.32, 0.72, time);
    final row2A = smoothstep(0.50, 0.95, time);
    final footA = smoothstep(1.15, 1.65, time);

    const domainCards = <(String, String)>[
      ('도메인 특화 에이전트', '금융 · 사내 CS · 의료 · 커머스 등\n특정 업무 규칙과 API를 이해하는 에이전트'),
      ('코딩 · 개발 에이전트', '코드 탐색 · 테스트 실행 · PR 리뷰 · 리팩토링을\n자율적으로 수행하는 에이전트'),
      ('리서치 · 워크플로우 에이전트', '웹/문서 검색 · 데이터 분석 · 다단계 보고서를\n조합해 실행하는 에이전트'),
    ];

    const sdkCards = <(String, String, String, bool)>[
      (
        'OpenAI Agents SDK',
        'Python · TypeScript',
        'Handoffs · Guardrails · Tracing 중심으로\n멀티 에이전트 흐름을 간결하게 구성',
        false,
      ),
      (
        'Anthropic · Claude Agent SDK',
        'Python · TypeScript',
        '코딩 · 파일/터미널 도구 실행 ·\n컨텍스트 관리 및 MCP 네이티브 연동',
        false,
      ),
      (
        'ADK (Agent Development Kit)',
        'Python · TS · Java · Kotlin · Go',
        'Code-First · Workflow DAG · OpenAPI · MCP ·\nA2A · 정량 평가(eval)까지 한 번에 제공',
        true,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(110, 78, 110, 178),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header('나만의 에이전트, 왜 Agent SDK가 필요할까요?'),
          const SizedBox(height: 12),
          Opacity(
            opacity: subA,
            child: Text(
              '도메인 특화 에이전트부터 코딩 에이전트까지, 모든 인프라를 매번 직접 구현하기는 어렵습니다.',
              style: _style(24, _gray, weight: FontWeight.w500),
            ),
          ),
          const SizedBox(height: 16),
          Opacity(
            opacity: row1A,
            child: SizedBox(
              height: 156,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < domainCards.length; i++) ...[
                    if (i > 0) const SizedBox(width: 24),
                    Expanded(
                      child: _outlineCard(
                        borderColor: _lightGray,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              domainCards[i].$1,
                              style: _style(22, _black, weight: FontWeight.w700),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              domainCards[i].$2,
                              style: _style(18, _gray, weight: FontWeight.w500, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Opacity(
            opacity: bridgeA,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
              ),
              child: Text(
                '어떤 에이전트를 만들든 루프 · Tool 실행 · 세션 상태 · 스트리밍 · 에러 처리는 공통 -> 이를 쉽게 구현해 줄 Agent SDK가 필요합니다',
                textAlign: TextAlign.center,
                style: _style(20, _black, weight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Opacity(
              opacity: row2A,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < sdkCards.length; i++) ...[
                    if (i > 0) const SizedBox(width: 24),
                    Expanded(
                      child: _outlineCard(
                        borderColor: sdkCards[i].$4 ? _black : _lightGray,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sdkCards[i].$1,
                              style: _style(
                                23,
                                sdkCards[i].$4 ? _inkBlue : _black,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              sdkCards[i].$2,
                              style: _style(
                                17,
                                sdkCards[i].$4 ? _inkBlue : _gray,
                                weight: sdkCards[i].$4 ? FontWeight.w700 : FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              sdkCards[i].$3,
                              style: _style(
                                19,
                                sdkCards[i].$4 ? _black : _gray,
                                weight: FontWeight.w500,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Opacity(
            opacity: footA,
            child: Text(
              '바닥부터 직접 구현하지 않고, 검증된 Agent SDK 위에서 내가 만들고 싶은 도메인 로직에 집중합니다.',
              textAlign: TextAlign.center,
              style: _style(26, _inkBlue, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  // Page 4: Why ADK is needed
  Widget _buildWhyAdkSlide() {
    final subA = smoothstep(0.05, 0.42, time);
    final leftA = smoothstep(0.15, 0.55, time);
    final rightA = smoothstep(0.35, 0.80, time);
    final footA = smoothstep(1.15, 1.65, time);

    const rawApiRows = <(String, String)>[
      ('01 반복적인 루프 · 예외 처리', 'Function Call 파싱, 재시도, 무한 루프 방지를 매번 수동 구현'),
      ('02 흩어진 대화 기록 · 상태 관리', '대화 히스토리와 사용자 상태를 문자열 조합으로 불안정하게 관리'),
      ('03 거대한 단일 프롬프트 한계', '기능이 늘수록 프롬프트가 비대해져 디버깅과 단위 테스트 불가'),
      ('04 모델 교체 · 외부 연동 부담', '모델 교체, OpenAPI · MCP 툴 연결, 타 언어 협업마다 재작업'),
    ];
    const adkRows = <(String, String)>[
      ('01 검증된 실행 엔진 (Runner)', 'yield -> pause -> commit -> resume 루프와 스트리밍 기본 제공'),
      ('02 체계적인 Session · State', '대화 이벤트와 스코프별 상태(user:, app:, temp:)를 자동 관리'),
      ('03 모듈형 멀티 에이전트 · 평가', 'Sequential · Parallel · Loop · DAG 분리 설계 및 adk eval 정량 평가'),
      ('04 모델 비종속 · 표준 프로토콜', '모델 교체 자유 + OpenAPI · MCP · A2A 표준으로 즉시 확장'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(110, 78, 110, 178),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header('그런데 왜 ADK가 필요할까요?'),
          const SizedBox(height: 14),
          Opacity(
            opacity: subA,
            child: Text(
              '직접 LLM API를 호출해 에이전트를 만들다 보면, 프로덕션 단계에서 반복되는 엔지니어링 벽에 부딪힙니다.',
              style: _style(25, _gray, weight: FontWeight.w500),
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Opacity(
                    opacity: leftA,
                    child: _numberedColumnCard(
                      title: '직접 LLM API로 구현할 때',
                      titleColor: _gray,
                      headingColor: _black,
                      borderColor: _lightGray,
                      rows: rawApiRows,
                    ),
                  ),
                ),
                const SizedBox(width: 44),
                Expanded(
                  child: Opacity(
                    opacity: rightA,
                    child: _numberedColumnCard(
                      title: 'ADK를 사용하면 (Code-First)',
                      titleColor: _inkBlue,
                      headingColor: _inkBlue,
                      borderColor: _black,
                      rows: adkRows,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Opacity(
            opacity: footA,
            child: Text(
              'ADK는 "프롬프트 실험"을 테스트 · 평가 · 배포 가능한 프로덕션 소프트웨어로 바꿔줍니다.',
              textAlign: TextAlign.center,
              style: _style(27, _inkBlue, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  // Page 5: What is ADK?
  Widget _buildWhatIsAdkSlide() {
    final subA = smoothstep(0.05, 0.45, time);
    final footA = smoothstep(1.3, 1.85, time);
    const boxes = <(String, String, Color)>[
      ('Agent', 'LLM 판단 · 흐름 제어', _inkBlue),
      ('Tool', 'Function · OpenAPI · MCP', _teal),
      ('Session · State', '대화 컨텍스트 · 상태 관리', _black),
      ('Runner · Event', '실행 엔진 · 이벤트 스트리밍', _inkBlue),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(110, 72, 110, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header('ADK (Agent Development Kit)란?'),
          const SizedBox(height: 36),
          Opacity(
            opacity: subA,
            child: Text(
              'Code-First 오픈소스 AI 에이전트 프레임워크 (adk.dev)',
              style: _style(30, _gray, weight: FontWeight.w500),
            ),
          ),
          const Spacer(),
          Row(
            children: [
              for (var i = 0; i < boxes.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 32,
                      color: _gray.withValues(
                        alpha: smoothstep(0.45 + i * 0.2, 0.8 + i * 0.2, time),
                      ),
                    ),
                  ),
                Expanded(
                  child: Opacity(
                    opacity: smoothstep(0.25 + i * 0.22, 0.65 + i * 0.22, time),
                    child: Container(
                      height: 175,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: boxes[i].$3, width: 3.0),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            boxes[i].$1,
                            textAlign: TextAlign.center,
                            style: _style(25, boxes[i].$3, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            boxes[i].$2,
                            textAlign: TextAlign.center,
                            style: _style(21, boxes[i].$3, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const Spacer(),
          Opacity(
            opacity: footA,
            child: Text(
              '긴 프롬프트 한 덩어리가 아니라, 테스트·평가·배포가 가능한 코드로 에이전트를 설계합니다.',
              textAlign: TextAlign.center,
              style: _style(32, _inkBlue, weight: FontWeight.w600),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  // Page 6: Why I Built ADK Dart
  Widget _buildWhyBuiltAdkDartSlide() {
    const langs = <(List<(String key, double w, double h)>, double gap, String title, bool supported)>[
      ([('python', 72, 72)], 0, 'Python', true),
      ([('javascript', 58, 58), ('typescript', 58, 58)], 12, 'JS / TS', true),
      ([('java', 74, 74)], 0, 'Java', true),
      ([('kotlin', 66, 66)], 0, 'Kotlin', true),
      ([('go', 88, 72)], 0, 'Go', true),
      ([('dart', 62, 62), ('flutter', 62, 62)], 14, 'Dart / Flutter', false),
    ];
    final captionA = smoothstep(1.35, 1.95, time);
    final waveP = smoothstep(0.95, 1.45, time);

    return Padding(
      padding: const EdgeInsets.fromLTRB(110, 72, 110, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header('왜 adk_dart를 직접 만들었나요?'),
          const Spacer(flex: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < langs.length; i++)
                Expanded(
                  flex: langs[i].$4 ? 10 : 13,
                  child: Opacity(
                    opacity: smoothstep(0.15 + i * 0.14, 0.45 + i * 0.14, time),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: 76,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var j = 0; j < langs[i].$1.length; j++) ...[
                                if (j > 0) SizedBox(width: langs[i].$2),
                                Image.asset(
                                  IntroSlides.languageLogoAssets[langs[i].$1[j].$1]!,
                                  width: langs[i].$1[j].$2,
                                  height: langs[i].$1[j].$3,
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                  errorBuilder: (_, _, _) => SizedBox(
                                    width: langs[i].$1[j].$2,
                                    height: langs[i].$1[j].$3,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          langs[i].$3,
                          textAlign: TextAlign.center,
                          style: _style(
                            36,
                            langs[i].$4 ? _black : _red,
                            weight: FontWeight.w700,
                          ),
                        ),
                        if (!langs[i].$4)
                          SizedBox(
                            height: 16,
                            width: 190,
                            child: CustomPaint(
                              painter: _WaveUnderlinePainter(progress: waveP),
                            ),
                          )
                        else
                          const SizedBox(height: 16),
                        const SizedBox(height: 18),
                        Text(
                          langs[i].$4 ? '공식 지원' : '미지원',
                          textAlign: TextAlign.center,
                          style: _style(
                            23,
                            langs[i].$4 ? _teal : _red,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Opacity(
            opacity: captionA,
            child: Text(
              'Python, JS/TS, Java, Kotlin, Go 공식 SDK는 있지만 Dart와 Flutter용 패키지가 없었습니다.\n그래서 ADK 스펙과 아키텍처를 그대로 따르는 adk_dart를 직접 구현했습니다.',
              textAlign: TextAlign.center,
              style: _style(32, _inkBlue, weight: FontWeight.w600, height: 1.45),
            ),
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }

  // Page 7: Session Agenda Preview
  Widget _buildTwistInto3DSlide() {
    const cityStages = <(String, String, Color)>[
      ('01 핵심 아키텍처', 'Agent · Tool · Session · Runner\n기본 구조와 5개 패키지 구성', _inkBlue),
      ('02 멀티 에이전트', 'Sequential · Parallel · Loop ·\nWorkflow 2.0 협업 패턴', _teal),
      ('03 연동 · 평가 · Flutter', 'FunctionTool · OpenAPI · MCP ·\nA2A · adk eval · Flutter 통합', _black),
    ];
    final cardsAlpha = smoothstep(0.15, 0.65, time);
    final punchAlpha = smoothstep(0.95, 1.50, time);

    return Padding(
      padding: const EdgeInsets.fromLTRB(110, 72, 110, 86),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header('오늘 살펴볼 내용'),
          const Spacer(flex: 2),
          Opacity(
            opacity: cardsAlpha,
            child: SizedBox(
              height: 220,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cityStages.length; i++) ...[
                    if (i > 0) const SizedBox(width: 28),
                    Expanded(
                      child: _outlineCard(
                        borderColor: i == 0 ? _black : _lightGray,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              cityStages[i].$1,
                              style: _style(
                                28,
                                cityStages[i].$3,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              cityStages[i].$2,
                              style: _style(
                                22,
                                _gray,
                                weight: FontWeight.w500,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Spacer(),
          Opacity(
            opacity: punchAlpha,
            child: Text(
              '핵심 아키텍처부터 실전 코드와 라이브 데모까지 순서대로 살펴보겠습니다.',
              textAlign: TextAlign.center,
              style: _style(32, _inkBlue, weight: FontWeight.w700, height: 1.45),
            ),
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }

  Widget _outlineCard({required Color borderColor, required Widget child}) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: SingleChildScrollView(child: child),
      );

  Widget _flowChip(String text, Color color, {double height = 50}) => Container(
    width: 158,
    height: height,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color, width: 2.2),
    ),
    alignment: Alignment.center,
    child: Text(text, style: _style(19, color, weight: FontWeight.w700)),
  );

  Widget _arrowRight(Color color) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Icon(Icons.arrow_forward_rounded, size: 22, color: color),
  );

  Widget _comparisonRow(String title, String body, Color titleColor) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(title, style: _style(20, titleColor, weight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text(
        body,
        style: _style(18, _gray, weight: FontWeight.w500, height: 1.3),
      ),
    ],
  );

  Widget _numberedColumnCard({
    required String title,
    required Color titleColor,
    required Color headingColor,
    required Color borderColor,
    required List<(String, String)> rows,
  }) => _outlineCard(
    borderColor: borderColor,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: _style(25, titleColor, weight: FontWeight.w700)),
        const SizedBox(height: 16),
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) ...[
            const SizedBox(height: 9),
            Container(height: 1, color: _lightGray.withValues(alpha: 0.7)),
            const SizedBox(height: 9),
          ],
          Text(
            rows[i].$1,
            style: _style(20, headingColor, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            rows[i].$2,
            style: _style(17.5, _gray, weight: FontWeight.w500, height: 1.28),
          ),
        ],
      ],
    ),
  );
}

class _WaveUnderlinePainter extends CustomPainter {
  const _WaveUnderlinePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * progress.clamp(0.0, 1.0);
    if (w <= 2) return;
    final path = Path()..moveTo(0, size.height * 0.5);
    for (double x = 0; x <= w; x += 10.0) {
      path.lineTo(x, size.height * 0.5 + math.sin(x * 0.45) * 4.0);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = IntroSlideView._red
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_WaveUnderlinePainter oldDelegate) =>
      (oldDelegate.progress - progress).abs() > 1e-4;
}

class _DevFestContentFramePainter extends CustomPainter {
  const _DevFestContentFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1600.0, size.height / 900.0);
    final framePath = IntroSlides.buildDevFestContentFramePath();
    canvas.drawPath(framePath, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawPath(
      framePath,
      Paint()
        ..color = IntroSlides.frameStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DevFestContentFramePainter oldDelegate) => false;
}
