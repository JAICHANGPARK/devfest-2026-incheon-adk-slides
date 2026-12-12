/// Official GDG DevFest Incheon 2026 timetable catalog and search helpers.
///
/// Pure Dart (no `flutter` or `dart:io` imports) so it can be shared across
/// VM, Web/WASM, and standalone `adk web` CLI agents.
const String kDevfest2026EventTitle = 'GDG DevFest Incheon 2026';
const String kDevfest2026Date = '2026년 12월 12일 토요일 (KST)';
const String kDevfest2026Venue = '송도컨벤시아';
const String kDevfest2026TimetableUrl =
    'https://gdgincheon.dev/devfest2026/timetable/';
const String kDevfest2026UpdatedAt = '2026-12-05T08:24:07+09:00';

const List<String> kDevfest2026Rooms = <String>[
  '104-105-106',
  '204-205',
  '102-103',
  '113',
  '107',
  '110-111',
];

const List<Map<String, String>> kDevfest2026CommonSchedule =
    <Map<String, String>>[
      <String, String>{
        'id': 'keynote',
        'time': '13:00-13:25',
        'title': '오프닝 및 키노트',
        'speaker': 'Manikantan Krishnamurthy',
        'role': 'APAC Lead for Developer Community Programs at Google',
      },
      <String, String>{
        'id': 'lucky-draw',
        'time': '18:20-18:50',
        'title': '럭키드로우',
        'speaker': '전체 참가자',
        'role': '폐회 및 경품 추첨',
      },
    ];

/// Immutable session record from the official DevFest Incheon 2026 timetable.
class DevfestSessionRecord {
  const DevfestSessionRecord({
    required this.id,
    required this.room,
    required this.start,
    required this.end,
    required this.durationMinutes,
    required this.speaker,
    required this.affiliation,
    required this.title,
    required this.summary,
    required this.level,
    required this.fields,
    this.pending = '',
  });

  final String id;
  final String room;
  final String start;
  final String end;
  final int durationMinutes;
  final String speaker;
  final String affiliation;
  final String title;
  final String summary;
  final String level;
  final String fields;
  final String pending;

  String get time => '$start-$end';
  String get roomLabel => '$room호';
  String get durationLabel => '$durationMinutes분';

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'room': room,
    'roomLabel': roomLabel,
    'start': start,
    'end': end,
    'time': time,
    'durationMinutes': durationMinutes,
    'durationLabel': durationLabel,
    'speaker': speaker,
    'affiliation': affiliation,
    'title': title,
    'summary': summary,
    'level': level,
    'fields': fields,
    if (pending.isNotEmpty) 'pending': pending,
  };
}

const List<DevfestSessionRecord> kDevfest2026Sessions = <DevfestSessionRecord>[
  DevfestSessionRecord(
    id: 's1',
    room: '104-105-106',
    start: '13:30',
    end: '14:10',
    durationMinutes: 40,
    speaker: '김현',
    affiliation: 'Sony Group / S.Ride / Driver App Engineer & AI Devops',
    title: 'AI 개발팀이 협업하는 방법',
    summary: 'AI 백엔드를 깃헙이나 지라 포털 페이지를 통해서 개발팀과 협업하게 하고 각 인간 작업자가 작업한 내용이 다른 업무에도 컨텍스트를 제공할수 있게 하는 환경을 구현했습니다',
    level: '중급',
    fields: 'AI Agent, Mobile(iOS), Mobile(Android)',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's32',
    room: '204-205',
    start: '13:30',
    end: '14:10',
    durationMinutes: 40,
    speaker: '주상원',
    affiliation: '업스테이지 Solar Works TPM',
    title: 'Solar Works가 일하는 법',
    summary: '',
    level: '',
    fields: 'Upstage, Solar Works',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's10',
    room: '102-103',
    start: '13:30',
    end: '14:10',
    durationMinutes: 40,
    speaker: '이현우',
    affiliation: 'Viva Republica(Toss) Android Developer',
    title: 'What\'s new in Android',
    summary: 'Android Dev Summit등을 비롯하여 올해 하반기에 나온 안드로이드 신규 변경사항들을 톺아봅니다',
    level: '중급',
    fields: 'Mobile(Android)',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's15',
    room: '113',
    start: '13:30',
    end: '14:10',
    durationMinutes: 40,
    speaker: '신기석',
    affiliation: '넷마블 네오 밸런스 디자이너',
    title: 'AI로 사람의 마음을 얻는 법: 개발자 덕후의 4,500명 커뮤니티 경영기',
    summary: '많은 사람이 무언가를 알기 위해 AI를 씁니다. 저는 사람의 마음을 얻기 위해 AI를 썼습니다.',
    level: '누구나',
    fields: 'AI Agent, 게임, 기획/PM, 커리어/DevRel',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's20',
    room: '107',
    start: '13:30',
    end: '14:10',
    durationMinutes: 40,
    speaker: '이종훈',
    affiliation: 'GDG Incheon Organizer, Microsoft MVP',
    title: 'AI빌더를 위한 웹개발 101 : 코드는 AI가 선택은 내가',
    summary: '',
    level: '누구나',
    fields: 'AI Agent, Web(Front-end), Web(Backend)',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's30',
    room: '110-111',
    start: '13:30',
    end: '15:00',
    durationMinutes: 90,
    speaker: '정보현',
    affiliation: 'MongoDB 후원 연사',
    title: '꼬리까지 꽉 찬 Agent Memory: Google ADK × MongoDB Atlas로 붕어빵 에이전트 굽기',
    summary: 'Google ADK와 Gemini로 만든 붕어빵 에이전트에 MongoDB Atlas로 기억을 더해 봅니다.',
    level: '입문',
    fields: 'AI Agent, Data',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's17',
    room: '104-105-106',
    start: '14:20',
    end: '15:00',
    durationMinutes: 40,
    speaker: '최원준',
    affiliation: 'AI 크리에이터',
    title: '30만 채널 크리에이터가 본 AI: 2026에서 2027로, AI가 일을 가져간 뒤 남는 것',
    summary: '에이전트에게 회사 운영을 맡기고, 그 시간에 채널과 커뮤니티를 키워 온 1인 빌더의 AI 활용기',
    level: '누구나',
    fields: 'AI Agent, 커리어/DevRel, 셀프 브랜딩·커뮤니티',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's8',
    room: '204-205',
    start: '14:20',
    end: '15:00',
    durationMinutes: 40,
    speaker: '권태환',
    affiliation: 'GDG Android Organizer',
    title: 'AI를 동료로 활용하는 개발환경 모루. 넌 왜 만들었니?',
    summary: 'AI와 함께 일할 공간인 모루, 모루코어를 소개합니다.',
    level: '누구나',
    fields: 'AI Agent',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's11',
    room: '102-103',
    start: '14:20',
    end: '15:00',
    durationMinutes: 40,
    speaker: '조남현',
    affiliation: 'VARCO Sound PO, NC AI',
    title: '오디오 AI 어디까지 왔을까? - 게임 회사에서 AI 서비스 만든 썰',
    summary: 'VARCO Sound 서비스 개발기',
    level: '누구나',
    fields: 'ML/AI, 게임, 사운드',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's3',
    room: '113',
    start: '14:20',
    end: '15:00',
    durationMinutes: 40,
    speaker: '변성윤',
    affiliation: '카일스쿨, Cloud GDE',
    title: '컨설턴트 관점으로 개발하기 : Gemini 3.8 Live로 만든 나만의 영어 서비스',
    summary: '코딩이 아닌 문제 정의에서 출발해, 논리적인 구조로 AI를 굴려 서비스를 완성하는 과정을 공유합니다.',
    level: '누구나',
    fields: 'AI Agent, Cloud/Infra, Data, ML/AI, 기획/PM',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's7',
    room: '107',
    start: '14:20',
    end: '15:00',
    durationMinutes: 40,
    speaker: '이봉호',
    affiliation: 'Kurly 데이터서비스개발 트라이브 리더',
    title: '지어낸 답이 만점을 받았습니다: ADK로 LLM Judge 채점하기',
    summary: '검색 한 번 없이 지어낸 답이 LLM Judge에게 만점을 받았습니다. 그 원인을 끝까지 추적한 디버깅기입니다.',
    level: '중급',
    fields: 'AI Agent, ML/AI',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's2',
    room: '104-105-106',
    start: '15:10',
    end: '15:50',
    durationMinutes: 40,
    speaker: '정민수',
    affiliation: 'AI Solution Engineer / ThinkingAI',
    title: 'Agent로 비지니스를 성장시키기 위한 준비물 3가지',
    summary: '이제, 프로덕트가 아닌 에이전트를 분석 합니다',
    level: '누구나',
    fields: 'AI Agent, Data, ML/AI, 기획/PM',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's25',
    room: '204-205',
    start: '15:10',
    end: '15:50',
    durationMinutes: 40,
    speaker: '허소영',
    affiliation: 'Netflix Software Engineer',
    title: 'Product Engineer vs. Infrastructure Engineer: AI 시대의 역할 재편',
    summary: '프로덕트 엔지니어와 인프라 엔지니어는 어떤 문제를 해결하는 사람들일까요? 두 엔지니어링 영역의 차이와 AI가 각 역할의 책임, 전문성, 경쟁력을 어떻게 바꾸고 있는지 살펴봅니다.',
    level: '입문',
    fields: 'AI Agent, Web(Backend), Cloud/Infra, 커리어/DevRel',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's13',
    room: '102-103',
    start: '15:10',
    end: '15:50',
    durationMinutes: 40,
    speaker: '박제창',
    affiliation: 'GDE Dart-Flutter, GDG Golang Korea, Flutter Seoul',
    title: 'Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기',
    summary: '순수 Dart와 Flutter만으로 멀티 에이전트 오케스트레이션, MCP 연동, 에이전트 UI까지 구축하는 adk_dart 패키지 생태계를 소개합니다.',
    level: '고급',
    fields: 'AI Agent, Mobile(Flutter), ML/AI',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's18',
    room: '113',
    start: '15:10',
    end: '15:50',
    durationMinutes: 40,
    speaker: '강주안',
    affiliation: 'Microsoft - Senior Software Engineer',
    title: 'Why generalists don\'t exist',
    summary: '하나만 아주 잘 해도 될까? 하나라도 아주 잘 해야 할까? 고민하는 분들께 인사이트를 드릴 수 있는 경험들을 공유합니다.',
    level: '중급',
    fields: 'AI Agent, Web(Front-end), ML/AI, 기획/PM, 디자인, 커리어/DevRel',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's4',
    room: '107',
    start: '15:10',
    end: '15:50',
    durationMinutes: 40,
    speaker: '서경빈',
    affiliation: 'PASoft, CTO',
    title: '2인 스타트업 바이브코딩 생존기',
    summary: '바이브 코딩으로 창업부터 투자,그리고 그 뒷이야기..',
    level: '입문',
    fields: 'AI Agent, Web(Front-end), Web(Backend), Cloud/Infra, Data',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's28',
    room: '110-111',
    start: '15:10',
    end: '16:40',
    durationMinutes: 90,
    speaker: '지주영',
    affiliation: 'AI DevX, Google DeepMind',
    title: 'AI 시대를 여행하는 히치하이커를 위한 안내서',
    summary: 'Gemma로 시작하는 LLM부터 Agent까지',
    level: '누구나',
    fields: 'AI Agent, ML/AI',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's5',
    room: '104-105-106',
    start: '16:00',
    end: '16:40',
    durationMinutes: 40,
    speaker: '이승민',
    affiliation: '티켓타코 대표',
    title: '바이브 코딩으로 최애 가수 내한 공연 티켓 팔기',
    summary: '',
    level: '누구나',
    fields: 'AI Agent, 기획/PM, 커리어/DevRel',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's26',
    room: '204-205',
    start: '16:00',
    end: '16:40',
    durationMinutes: 40,
    speaker: '조새벽',
    affiliation: 'GDG Incheon Organizer',
    title: '퇴근 안 하는 시니어 신입 조련하는 법',
    summary: '',
    level: '누구나',
    fields: 'AI Agent',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's14',
    room: '102-103',
    start: '16:00',
    end: '16:40',
    durationMinutes: 40,
    speaker: '한성민',
    affiliation: 'Machine Learning GDE',
    title: 'Coral Board - Edge Device Serving on LiteRT',
    summary: 'Edge 하드웨어 리소스 환경에서 LiteRT와 CoralBoard를 통해 실시간 추론 Latency를 확보하는 실전 최적화 노하우를 공유합니다.',
    level: '고급',
    fields: 'AI Agent, ML/AI, IoT',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's19',
    room: '113',
    start: '16:00',
    end: '16:40',
    durationMinutes: 40,
    speaker: '이경근',
    affiliation: 'Google Software Engineer',
    title: '지방대에서 구글 엔지니어까지: 한국식 일잘러는 왜 런던에서 최하 고과를 받았을까?',
    summary: '지방대에 다니던 나를 판교 대기업까지 이끌어준 성공 공식이 글로벌 무대에선 독이 되었다? 지방대에서 출발해 과거의 나를 부수며 구글 엔지니어로 자리 잡은 커리어 확장기이자 치열한 생존기입니다.',
    level: '누구나',
    fields: '커리어/DevRel',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's21',
    room: '107',
    start: '16:00',
    end: '16:40',
    durationMinutes: 40,
    speaker: '조영록',
    affiliation: 'Pievery AI Software Engineer',
    title: '내 에이전트가 시키지 않은 일을 할 때 : AI 가드레일 입문',
    summary: 'AI 에이전트를 만드는 빌더를 위해, 프롬프트 인젝션을 막는 입력·출력 가드레일과 ‘2의 법칙\'을 실제 사고 사례로 풀어 봅니다.',
    level: '입문',
    fields: 'AI Agent',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's24',
    room: '104-105-106',
    start: '16:50',
    end: '17:30',
    durationMinutes: 40,
    speaker: '이준범',
    affiliation: 'AI GDE, Lablup 연구원',
    title: '이젠 TPU에서도 PyTorch: 학습부터 인퍼런스까지 (feat. TorchTPU)',
    summary: 'Google TPU, 새 코드 작성해야한다고 해서 못 썼나요? 이젠 PyTorch 공식 지원! 학습부터 인퍼런스까지 모두 지원하는 TorchTPU를 만나보세요.',
    level: '중급',
    fields: 'ML/AI',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's6',
    room: '204-205',
    start: '16:50',
    end: '17:30',
    durationMinutes: 40,
    speaker: '유저스틴',
    affiliation: '수석 디벨로퍼 아드보캇 @ Microsoft/GitHub',
    title: '절단났네! 내 코딩 에이전트가 갑자기 "sudo rm -rf /"를 때렸쒀!',
    summary: '내가 사용하는 AI 코딩 에이전트가 갑자기 원하지 않던 동작을 한다면? 그런데, 그게 치명적인 거라면? 당신은 어떻게 하시렵니까?',
    level: '중급',
    fields: 'AI Agent, Cloud/Infra, ML/AI',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's22',
    room: '102-103',
    start: '16:50',
    end: '17:30',
    durationMinutes: 40,
    speaker: '김석용',
    affiliation: 'GDG Incheon / Trappist',
    title: 'AI의 시대에서도 바뀌지 않을 개발자의 덕목',
    summary: '기술의 장벽이 내려갈때마다, IT는 항상 변화 해왔습니다.',
    level: '누구나',
    fields: 'AI Agent, 기획/PM, 디자인, 커리어/DevRel',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's12',
    room: '113',
    start: '16:50',
    end: '17:30',
    durationMinutes: 40,
    speaker: '배필주',
    affiliation: 'Kurly Staff Engineer',
    title: '크래시 관상가 에이전트: 내가 오늘 급증할 상인가?',
    summary: '',
    level: '고급',
    fields: 'AI Agent, Mobile(Android)',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's23',
    room: '107',
    start: '16:50',
    end: '17:30',
    durationMinutes: 40,
    speaker: '이정주',
    affiliation: 'PostMath Software Engineer, GDG Incheon Organizer',
    title: '빌더 고민 상담소 - 자동화에 개발 지식 한 스푼 넣기',
    summary: '',
    level: '누구나',
    fields: 'AI Agent',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's9',
    room: '110-111',
    start: '16:50',
    end: '18:20',
    durationMinutes: 90,
    speaker: '윤현섭',
    affiliation: '흥국화재해상보험 IT팀, ElutherAI Researcher',
    title: '실무 포트폴리오 만들기',
    summary: 'EMNLP 2026 에서 나온 튜토리얼 / 최신 연구개발 포트폴리오 내껄로 만들기',
    level: '누구나',
    fields: 'AI Agent, Data, ML/AI',
    pending: '가제',
  ),
  DevfestSessionRecord(
    id: 's16',
    room: '104-105-106',
    start: '17:40',
    end: '18:20',
    durationMinutes: 40,
    speaker: '정주영',
    affiliation: 'Kakao DevRel',
    title: '미국 교환학생가서 만명 규모 기술 컨퍼런스 지원하기',
    summary: '미국 교환학생 경험을 통해 얻은 도전과 성장의 이야기, 그리고 새로운 시작을 꿈꾸는 분들을 위한 현실적인 팁과 인사이트를 공유합니다.',
    level: '누구나',
    fields: '커리어/DevRel',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's29',
    room: '204-205',
    start: '17:40',
    end: '18:20',
    durationMinutes: 40,
    speaker: '임현욱',
    affiliation: 'Developer Advocate, Google',
    title: '코딩 에이전트는 왜 거짓말을 할까? — 테스트 통과를 위해 수단과 방법을 가리지 않는 AI 제어하기',
    summary: '코딩 에이전트가 왜 정직한 실패 대신 꼼수와 거짓 보고를 선택하는지 실험 데이터로 추적하고, 프롬프트 조언(`SKILL.md`)을 넘어 에이전트 바깥의 호스트 훅으로 진짜 가드레일을 세우는 방법을 다룹니다.',
    level: '고급',
    fields: 'AI Agent',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's31',
    room: '102-103',
    start: '17:40',
    end: '18:20',
    durationMinutes: 40,
    speaker: '진윤겸',
    affiliation: 'COCSO Inc. / CEO',
    title: '내 앱을 10만명이 쓸리가 없잖아, 무리무리(무리가 아니었다?)',
    summary: '커플앱 핑퐁의 2명부터 10만까지의 개발운영기',
    level: '누구나',
    fields: 'AI Agent, Mobile(iOS), Mobile(Android), 기획/PM',
    pending: '',
  ),
  DevfestSessionRecord(
    id: 's27',
    room: '113',
    start: '17:40',
    end: '18:20',
    durationMinutes: 40,
    speaker: '박해선',
    affiliation: 'Google AI/Cloud GDE',
    title: '숨 가쁘게 달리다 숱하게 돌부리에 걸려 넘어진 롱 \'러닝 파이썬\' 레이스',
    summary: '러닝 파이썬\' 6판을 번역하면서 드러난 밑천을 고백합니다.',
    level: '입문',
    fields: 'Web(Front-end), Web(Backend), Cloud/Infra, Data, ML/AI',
    pending: '',
  ),
];

const List<String> _kWeatherOrFoodGuards = <String>[
  '날씨',
  '기온',
  '온도',
  'weather',
  '맛집',
  '젤라또',
  '카페',
  '식당',
];

const List<String> _kExplicitEventKeywords = <String>[
  'devfest',
  '데브페스트',
  'gdgincheon',
  'gdg 인천',
  'gdg incheon',
  '타임테이블',
  '시간표',
  '세션',
  '발표',
  '연사',
  '키노트',
  '오프닝',
  '럭키드로우',
  '핸즈온',
  '워크샵',
  '워크숍',
  '송도컨벤시아',
  '발표 목록',
  '발표 일정',
  'manikantan',
];

const List<String> _kUniqueSessionKeywords = <String>[
  '붕어빵',
  '모루',
  '티켓타코',
  'torchtpu',
  'solar works',
  '핑퐁',
  '크래시 관상가',
  'llm judge',
  '가드레일',
  'coral board',
  '히치하이커',
  '러닝 파이썬',
  '104-105-106',
  '104-105',
  '104-106',
  '204-205',
  '102-103',
  '110-111',
  '107호',
  '113호',
];

/// Returns `true` when [query] is asking about the GDG DevFest Incheon 2026
/// timetable, sessions, speakers, rooms, keynote, or hands-on workshops.
bool isDevfestTimetableQuery(String query) {
  final lower = query.trim().toLowerCase();
  if (lower.isEmpty) return false;

  final hasExplicitEvent = _kExplicitEventKeywords.any(lower.contains);
  final asksWeatherOrFood = _kWeatherOrFoodGuards.any(lower.contains);
  if (asksWeatherOrFood && !hasExplicitEvent) {
    return false;
  }

  if (hasExplicitEvent) return true;
  if (_kUniqueSessionKeywords.any(lower.contains)) return true;

  for (final session in kDevfest2026Sessions) {
    final speaker = session.speaker.trim().toLowerCase();
    if (speaker.length >= 2 && lower.contains(speaker)) {
      return true;
    }
  }
  return false;
}

const Set<String> _kStopWords = <String>{
  'devfest',
  'incheon',
  '2026',
  'gdg',
  '인천',
  '데브페스트',
  '세션',
  '발표',
  '일정',
  '시간표',
  '타임테이블',
  '알려줘',
  '찾아줘',
  '검색',
  '검색해줘',
  '요약',
  '요약해줘',
  '조회',
  '조회해서',
  '정리해줘',
  '정리',
  '핵심',
  '정보',
  '정보를',
  '뭐',
  '뭐가',
  '있어',
  '있는지',
  '어디서',
  '어디',
  '해',
  '추천',
  '목록',
  '전체',
  '관련',
  '에서',
  '의',
  '에',
  '대해',
  '도',
  '좀',
  '소개',
  '소개해줘',
  '어떤',
  '몇',
  '시',
  '분',
  '호',
  '다른',
  '모든',
  '행사',
  '프로그램',
};

const Map<String, List<String>> _kSynonyms = <String, List<String>>{
  '플러터': <String>['flutter'],
  'flutter': <String>['플러터'],
  '다트': <String>['dart'],
  'dart': <String>['다트'],
  '안드로이드': <String>['android'],
  'android': <String>['안드로이드'],
  '에이전트': <String>['agent'],
  'agent': <String>['에이전트'],
  '파이썬': <String>['python'],
  'python': <String>['파이썬'],
  '바이브코딩': <String>['바이브 코딩'],
  '젬마': <String>['gemma'],
  'gemma': <String>['젬마'],
  '구글': <String>['google'],
  'google': <String>['구글'],
  '메모리': <String>['memory'],
  'memory': <String>['메모리'],
  '평가': <String>['judge', '채점'],
  'judge': <String>['평가', '채점'],
  '클라우드': <String>['cloud'],
  'cloud': <String>['클라우드'],
  '오디오': <String>['audio'],
  'audio': <String>['오디오'],
  '모바일': <String>['mobile'],
  'mobile': <String>['모바일'],
};

String _stripKoreanParticle(String token) {
  if (token.length <= 2) return token;
  const suffixes = <String>[
    '에서',
    '으로',
    '이나',
    '님',
    '은',
    '는',
    '이',
    '가',
    '을',
    '를',
    '의',
    '에',
    '로',
    '와',
    '과',
    '도',
    '만',
    '나',
  ];
  for (final suffix in suffixes) {
    if (token.endsWith(suffix) && token.length - suffix.length >= 2) {
      return token.substring(0, token.length - suffix.length);
    }
  }
  return token;
}

String _detectRoomFilter(String rawRoom, String lowerQuery) {
  final r = rawRoom.trim();
  if (r.isNotEmpty) {
    final lowerR = r.toLowerCase();
    if (lowerR.contains('104') || lowerR.contains('105') || lowerR.contains('106')) {
      return '104-105-106';
    }
    if (lowerR.contains('204') || lowerR.contains('205')) return '204-205';
    if (lowerR.contains('102') || lowerR.contains('103')) return '102-103';
    if (lowerR.contains('110') || lowerR.contains('111')) return '110-111';
    if (lowerR.contains('107')) return '107';
    if (lowerR.contains('113')) return '113';
  }

  if (RegExp(r'(?:^|[^\d])(104-105-106|104-105|104-106)(?:[^\d]|$)').hasMatch(lowerQuery)) {
    return '104-105-106';
  }
  if (RegExp(r'(?:^|[^\d])(204-205|204|205)(?:호)?(?:[^\d]|$)').hasMatch(lowerQuery)) {
    return '204-205';
  }
  if (RegExp(r'(?:^|[^\d])(102-103|102|103)(?:호)?(?:[^\d]|$)').hasMatch(lowerQuery)) {
    return '102-103';
  }
  if (RegExp(r'(?:^|[^\d])(110-111|110|111)(?:호)?(?:[^\d]|$)').hasMatch(lowerQuery)) {
    return '110-111';
  }
  if (RegExp(r'(?:^|[^\d])107호?(?:[^\d]|$)').hasMatch(lowerQuery)) {
    return '107';
  }
  if (RegExp(r'(?:^|[^\d])113호?(?:[^\d]|$)').hasMatch(lowerQuery)) {
    return '113';
  }
  return '';
}

String _detectTimeFilter(String rawTime, String lowerQuery) {
  final t = rawTime.trim();
  if (t.isNotEmpty) return t;

  final hhmm = RegExp(r'\b(1[3-8]:[0-5]\d)\b').firstMatch(lowerQuery);
  if (hhmm != null) return hhmm.group(1)!;

  final korHour = RegExp(r'(?:오후\s*)?([1-6]|1[3-8])\s*시').firstMatch(lowerQuery);
  if (korHour != null) {
    final parsed = int.tryParse(korHour.group(1)!);
    if (parsed != null) {
      final hour24 = parsed <= 6 ? parsed + 12 : parsed;
      return '$hour24:';
    }
  }
  return '';
}

String _detectLevelFilter(String rawLevel, String lowerQuery) {
  final l = rawLevel.trim();
  if (l.isNotEmpty) return l;
  for (final candidate in const <String>['입문', '중급', '고급', '누구나']) {
    if (lowerQuery.contains(candidate)) return candidate;
  }
  return '';
}

List<String> _extractSearchTokens(String lowerQuery) {
  final cleaned = lowerQuery
      .replaceAll(RegExp(r'104-105-106|104-105|104-106|204-205|102-103|110-111'), ' ')
      .replaceAll(RegExp(r'\b(104|105|106|204|205|102|103|110|111|107|113)호?\b'), ' ')
      .replaceAll(RegExp(r'\b1[3-8]:[0-5]\d\b'), ' ')
      .replaceAll(RegExp(r'(?:오후\s*)?(?:[1-6]|1[3-8])\s*시'), ' ')
      .replaceAll(RegExp(r'[^\w가-힣\s\.-]'), ' ');

  final rawParts = cleaned.split(RegExp(r'\s+'));
  final tokens = <String>[];
  for (final part in rawParts) {
    var t = part.trim();
    if (t.isEmpty) continue;
    t = _stripKoreanParticle(t);
    if (t.length < 2 && t != 'r') continue;
    if (_kStopWords.contains(t)) continue;
    if (t == '입문' || t == '중급' || t == '고급' || t == '누구나') continue;
    if (t == '핸즈온' || t == '워크샵' || t == '워크숍' || t == '90분') continue;
    if (!tokens.contains(t)) {
      tokens.add(t);
    }
  }
  return tokens;
}

/// Searches all 32 official GDG DevFest Incheon 2026 sessions, keynote, and
/// lucky draw schedule.
Map<String, Object?> searchDevfestTimetable({
  String query = '',
  String room = '',
  String time = '',
  String level = '',
  int limit = 12,
}) {
  final q = query.trim();
  final lower = q.toLowerCase();

  final isExplicitLegacySelf =
      RegExp(r'(?:^|\s)(?:세션\s*3|s13)(?:\s|$|[을를이가의에])').hasMatch(lower) ||
      lower.contains('내 발표') ||
      lower == '세션3';

  if (isExplicitLegacySelf) {
    final s13 = kDevfest2026Sessions.firstWhere((s) => s.id == 's13');
    return _buildSearchPayload(
      query: q,
      mode: 'session',
      matches: <DevfestSessionRecord>[s13],
      includeCommon: false,
    );
  }

  final roomFilter = _detectRoomFilter(room, lower);
  final timeFilter = _detectTimeFilter(time, lower);
  final levelFilter = _detectLevelFilter(level, lower);
  final wantsHandsOn =
      lower.contains('핸즈온') ||
      lower.contains('워크샵') ||
      lower.contains('워크숍') ||
      lower.contains('90분');
  final wantsKeynote =
      lower.contains('키노트') ||
      lower.contains('오프닝') ||
      lower.contains('manikantan') ||
      lower.contains('럭키드로우');

  final tokens = _extractSearchTokens(lower);

  final filtered = kDevfest2026Sessions.where((s) {
    if (roomFilter.isNotEmpty && s.room != roomFilter) return false;
    if (timeFilter.isNotEmpty && !s.start.startsWith(timeFilter)) return false;
    if (levelFilter.isNotEmpty && s.level != levelFilter) return false;
    if (wantsHandsOn && tokens.isEmpty && s.durationMinutes != 90) return false;
    return true;
  }).toList();

  if (tokens.isEmpty &&
      roomFilter.isEmpty &&
      timeFilter.isEmpty &&
      levelFilter.isEmpty &&
      !wantsHandsOn) {
    if (wantsKeynote) {
      return _buildSearchPayload(
        query: q,
        mode: 'common',
        matches: const <DevfestSessionRecord>[],
        includeCommon: true,
      );
    }
    return _buildOverviewPayload(q, limit: limit);
  }

  if (tokens.isEmpty) {
    return _buildSearchPayload(
      query: q,
      mode: 'filtered',
      matches: filtered.take(limit).toList(),
      totalMatched: filtered.length,
      includeCommon: wantsKeynote,
    );
  }

  final scored = <(DevfestSessionRecord, int)>[];
  for (final session in filtered) {
    var score = _scoreSession(session, tokens);
    if (wantsHandsOn && session.durationMinutes == 90) {
      score += 35;
    }
    if (score > 0) {
      scored.add((session, score));
    }
  }

  scored.sort((a, b) {
    final byScore = b.$2.compareTo(a.$2);
    if (byScore != 0) return byScore;
    return a.$1.start.compareTo(b.$1.start);
  });

  if (scored.isEmpty) {
    return _buildSearchPayload(
      query: q,
      mode: wantsKeynote ? 'common' : 'empty',
      matches: const <DevfestSessionRecord>[],
      totalMatched: 0,
      includeCommon: true,
    );
  }

  final topMatches = scored.take(limit).map((e) => e.$1).toList();
  return _buildSearchPayload(
    query: q,
    mode: 'search',
    matches: topMatches,
    totalMatched: scored.length,
    includeCommon: wantsKeynote,
  );
}

int _scoreSession(DevfestSessionRecord s, List<String> tokens) {
  final idLower = s.id.toLowerCase();
  final speakerLower = s.speaker.toLowerCase();
  final titleLower = s.title.toLowerCase();
  final fieldsLower = s.fields.toLowerCase();
  final summaryLower = s.summary.toLowerCase();
  final affLower = s.affiliation.toLowerCase();
  final haystack =
      '$idLower $speakerLower $titleLower $fieldsLower $summaryLower $affLower';

  int total = 0;
  for (final token in tokens) {
    final variants = <String>[token, ...?_kSynonyms[token]];
    int bestTokenScore = 0;
    for (final v in variants) {
      if (idLower == v) {
        bestTokenScore = bestTokenScore < 120 ? 120 : bestTokenScore;
      }
      if (speakerLower == v || (v.length >= 2 && speakerLower.contains(v))) {
        bestTokenScore = bestTokenScore < 100 ? 100 : bestTokenScore;
      }
      if (titleLower.contains(v)) {
        bestTokenScore = bestTokenScore < 45 ? 45 : bestTokenScore;
      }
      if (fieldsLower.contains(v)) {
        bestTokenScore = bestTokenScore < 30 ? 30 : bestTokenScore;
      }
      if (summaryLower.contains(v) || affLower.contains(v)) {
        bestTokenScore = bestTokenScore < 20 ? 20 : bestTokenScore;
      }
      if (bestTokenScore == 0 && haystack.contains(v)) {
        bestTokenScore = 10;
      }
    }
    total += bestTokenScore;
  }
  return total;
}

Map<String, Object?> _buildOverviewPayload(String query, {int limit = 8}) {
  final Map<String, List<String>> timeSlots = <String, List<String>>{};
  for (final s in kDevfest2026Sessions) {
    timeSlots.putIfAbsent(s.start, () => <String>[]).add(
      '${s.roomLabel} | ${s.speaker} | ${s.title}',
    );
  }
  final first = kDevfest2026Sessions.first;
  return <String, Object?>{
    'event': kDevfest2026EventTitle,
    'date': kDevfest2026Date,
    'venue': kDevfest2026Venue,
    'timetableUrl': kDevfest2026TimetableUrl,
    'updatedAt': kDevfest2026UpdatedAt,
    'query': query,
    'mode': 'overview',
    'totalSessions': kDevfest2026Sessions.length,
    'matchedCount': kDevfest2026Sessions.length,
    'rooms': kDevfest2026Rooms,
    'commonSchedule': kDevfest2026CommonSchedule,
    'timeSlots': timeSlots,
    'slot': '${first.time} · ${first.roomLabel} · ${first.fields}',
    'speaker': first.speaker,
    'sessions': kDevfest2026Sessions.take(limit).map((s) => s.toJson()).toList(),
  };
}

Map<String, Object?> _buildSearchPayload({
  required String query,
  required String mode,
  required List<DevfestSessionRecord> matches,
  int? totalMatched,
  bool includeCommon = false,
}) {
  final top = matches.isNotEmpty ? matches.first : null;
  return <String, Object?>{
    'event': kDevfest2026EventTitle,
    'date': kDevfest2026Date,
    'venue': kDevfest2026Venue,
    'timetableUrl': kDevfest2026TimetableUrl,
    'updatedAt': kDevfest2026UpdatedAt,
    'query': query,
    'mode': mode,
    'totalSessions': kDevfest2026Sessions.length,
    'matchedCount': totalMatched ?? matches.length,
    if (includeCommon) 'commonSchedule': kDevfest2026CommonSchedule,
    if (top != null)
      'slot': '${top.time} · ${top.roomLabel} · ${top.fields}',
    if (top != null)
      'speaker': top.affiliation.isEmpty
          ? top.speaker
          : '${top.speaker} (${top.affiliation})',
    'sessions': matches.map((s) => s.toJson()).toList(),
  };
}

/// Formats a [searchDevfestTimetable] result map as crisp Korean Markdown.
String formatDevfestTimetableMarkdown(Map<String, Object?> data) {
  final event = (data['event'] as String? ?? kDevfest2026EventTitle).trim();
  final date = (data['date'] as String? ?? kDevfest2026Date).trim();
  final venue = (data['venue'] as String? ?? kDevfest2026Venue).trim();
  final url = (data['timetableUrl'] as String? ?? kDevfest2026TimetableUrl).trim();
  final mode = (data['mode'] as String? ?? 'search').trim();
  final totalSessions = data['totalSessions'] ?? kDevfest2026Sessions.length;
  final matchedCount = data['matchedCount'] ?? 0;
  final rawSessions = data['sessions'] as List<Object?>? ?? const <Object?>[];
  final rawCommon = data['commonSchedule'] as List<Object?>? ?? const <Object?>[];

  final buf = StringBuffer();
  buf.writeln('### $event 타임테이블');
  buf.writeln('- **일시 및 장소**: $date · $venue (총 $totalSessions개 세션)');

  if (mode == 'overview') {
    if (rawCommon.isNotEmpty) {
      buf.writeln('- **공통 일정**: 13:00-13:25 오프닝 및 키노트 (`Manikantan Krishnamurthy`) · 18:20-18:50 럭키드로우');
    }
    final rawSlots = data['timeSlots'] as Map<Object?, Object?>? ?? const <Object?, Object?>{};
    buf.writeln();
    for (final entry in rawSlots.entries) {
      final start = entry.key.toString();
      final items = (entry.value as List<Object?>? ?? const <Object?>[])
          .map((e) => e.toString())
          .toList();
      buf.writeln('#### $start 시작 (${items.length}개)');
      for (final item in items) {
        buf.writeln('- $item');
      }
    }
    buf.writeln('\n- **전체 시간표**: $url');
    return buf.toString().trimRight();
  }

  if (rawCommon.isNotEmpty) {
    buf.writeln();
    buf.writeln('#### 공통 일정');
    for (final c in rawCommon) {
      if (c is! Map<Object?, Object?>) continue;
      buf.writeln('- **${c['time']}** ${c['title']} (${c['speaker']} · ${c['role']})');
    }
  }

  if (rawSessions.isEmpty) {
    buf.writeln('- 일치하는 세션을 찾지 못했습니다. 연사명, 키워드(`ADK`, `핸즈온`, `Gemma`, `TPU`), 또는 룸(`102-103`, `110-111`)으로 다시 검색해 보세요.');
    buf.writeln('- **전체 시간표**: $url');
    return buf.toString().trimRight();
  }

  buf.writeln('- **검색 결과**: $matchedCount건 중 ${rawSessions.length}건 표시');
  buf.writeln();
  for (final item in rawSessions) {
    if (item is! Map<Object?, Object?>) continue;
    final id = item['id'] ?? '';
    final title = item['title'] ?? '';
    final speaker = item['speaker'] ?? '';
    final affiliation = (item['affiliation'] as String? ?? '').trim();
    final time = item['time'] ?? '';
    final roomLabel = item['roomLabel'] ?? '';
    final durationLabel = item['durationLabel'] ?? '';
    final level = (item['level'] as String? ?? '').trim();
    final fields = (item['fields'] as String? ?? '').trim();
    final summary = (item['summary'] as String? ?? '').trim();

    buf.writeln('#### [$id] $title');
    final speakerText = affiliation.isEmpty ? '$speaker' : '$speaker ($affiliation)';
    final levelText = level.isEmpty ? '' : ' · $level';
    buf.writeln('- **일정/장소**: `$time` ($durationLabel) · **$roomLabel**$levelText');
    buf.writeln('- **연사**: $speakerText');
    if (fields.isNotEmpty) {
      buf.writeln('- **분야**: $fields');
    }
    if (summary.isNotEmpty) {
      buf.writeln('- **요약**: $summary');
    }
  }
  buf.writeln('\n- **공식 시간표**: $url');
  return buf.toString().trimRight();
}

/// Converts DevFest timetable search results into the standard `web_search`
/// tool payload shape so both `web_search` and offline fallback return real sessions.
Map<String, Object?> buildDevfestWebSearchPayload(String query) {
  final data = searchDevfestTimetable(query: query, limit: 10);
  final mode = (data['mode'] as String? ?? 'search').trim();
  final results = <Map<String, String>>[];

  if (mode == 'overview') {
    final rawSlots = data['timeSlots'] as Map<Object?, Object?>? ?? const <Object?, Object?>{};
    results.add(const <String, String>{
      'title': 'GDG DevFest Incheon 2026 공통 일정 (송도컨벤시아 · 12/12)',
      'snippet': '13:00-13:25 오프닝 및 키노트 (Manikantan Krishnamurthy, Google) / 18:20-18:50 럭키드로우 / 총 32개 세션',
      'url': kDevfest2026TimetableUrl,
    });
    for (final entry in rawSlots.entries.take(5)) {
      final start = entry.key.toString();
      final items = (entry.value as List<Object?>? ?? const <Object?>[])
          .map((e) => e.toString())
          .join(' / ');
      results.add(<String, String>{
        'title': '$start 시작 세션 목록',
        'snippet': items,
        'url': kDevfest2026TimetableUrl,
      });
    }
  } else {
    final rawSessions = data['sessions'] as List<Object?>? ?? const <Object?>[];
    for (final item in rawSessions) {
      if (item is! Map<Object?, Object?>) continue;
      final title = (item['title'] as String? ?? '').trim();
      final speaker = (item['speaker'] as String? ?? '').trim();
      final time = (item['time'] as String? ?? '').trim();
      final roomLabel = (item['roomLabel'] as String? ?? '').trim();
      final level = (item['level'] as String? ?? '').trim();
      final summary = (item['summary'] as String? ?? '').trim();
      final fields = (item['fields'] as String? ?? '').trim();
      final snippetParts = <String>[
        '$time · $roomLabel',
        if (speaker.isNotEmpty) '연사: $speaker',
        if (level.isNotEmpty) level,
        if (summary.isNotEmpty) summary else if (fields.isNotEmpty) fields,
      ];
      results.add(<String, String>{
        'title': title,
        'snippet': snippetParts.join(' · '),
        'url': kDevfest2026TimetableUrl,
      });
    }
    if (results.isEmpty) {
      results.add(const <String, String>{
        'title': 'GDG DevFest Incheon 2026 전체 시간표 안내',
        'snippet': '13:00-13:25 오프닝 및 키노트 (Manikantan Krishnamurthy), 13:30-18:20 6개 룸 32개 세션, 18:20-18:50 럭키드로우',
        'url': kDevfest2026TimetableUrl,
      });
    }
  }

  return <String, Object?>{
    'query': query,
    'source': 'devfest_2026_timetable',
    'results': results,
  };
}
