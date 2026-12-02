import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/deck_theme.dart';

/// Interactive Flutter widget mounted inside the Page 14 "Before: 앱 + 별도 서버"
/// 3D mobile handset (`WidgetComponent`), demonstrating HTTP/JSON round-trips
/// with an external backend server in contrast to the adjacent in-app `adk_dart`
/// phone.
class BeforeServerPhoneWidget extends StatefulWidget {
  /// Creates a [BeforeServerPhoneWidget].
  const BeforeServerPhoneWidget({
    super.key,
    this.autoAnimate = true,
  });

  /// Whether to periodically cycle sample HTTP/JSON chat exchanges.
  final bool autoAnimate;

  @override
  State<BeforeServerPhoneWidget> createState() =>
      _BeforeServerPhoneWidgetState();
}

class _BeforeServerPhoneWidgetState extends State<BeforeServerPhoneWidget> {
  final ScrollController _scrollCtrl = ScrollController();
  Timer? _autoTimer;
  Timer? _pendingReplyTimer;
  bool _waitingHttp = false;
  int _cycleIndex = 0;

  static const List<({String chip, String prompt, String badge, String reply})>
      _presets =
      <({String chip, String prompt, String badge, String reply})>[
        (
          chip: '세션 3 위치?',
          prompt: '세션 3 어디서 해?',
          badge: '200 OK · JSON · 420ms',
          reply: '104-106호 · 15:10 시작입니다.\n(Python 서버 REST 응답)',
        ),
        (
          chip: '카운터 동기화',
          prompt: '현재 카운터 몇 번 눌렀어?',
          badge: '상태 동기화 필요 · 490ms',
          reply: '앱 내부 상태를 몰라요.\n별도 /api/state 동기화가 필요합니다.',
        ),
        (
          chip: '송도 날씨',
          prompt: '인천 송도 날씨 알려줘',
          badge: '200 OK · JSON 파싱 · 380ms',
          reply: '맑음 11도입니다.\n(프록시 -> 외부 API -> JSON 반환)',
        ),
      ];

  late List<_BeforeChatMessage> _messages;

  @override
  void initState() {
    super.initState();
    _resetInitialMessages();
    if (widget.autoAnimate) {
      _autoTimer = Timer.periodic(const Duration(milliseconds: 3600), (_) {
        if (!mounted || _waitingHttp) return;
        _cycleIndex = (_cycleIndex + 1) % _presets.length;
        if (_cycleIndex == 0) {
          setState(_resetInitialMessages);
          return;
        }
        _triggerPreset(_presets[_cycleIndex], delayMs: 850);
      });
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _pendingReplyTimer?.cancel();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _resetInitialMessages() {
    final first = _presets.first;
    _messages = <_BeforeChatMessage>[
      _BeforeChatMessage(isUser: true, text: first.prompt),
      _BeforeChatMessage(isUser: false, badge: first.badge, text: first.reply),
    ];
  }

  void _triggerPreset(
    ({String chip, String prompt, String badge, String reply}) preset, {
    int delayMs = 450,
  }) {
    if (_waitingHttp) return;
    _pendingReplyTimer?.cancel();
    setState(() {
      _waitingHttp = true;
      if (_messages.length > 4) {
        _messages = _messages.sublist(_messages.length - 2);
      }
      _messages.add(_BeforeChatMessage(isUser: true, text: preset.prompt));
    });
    _scrollToBottom();

    _pendingReplyTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      setState(() {
        _waitingHttp = false;
        _messages.add(
          _BeforeChatMessage(
            isUser: false,
            badge: preset.badge,
            text: preset.reply,
          ),
        );
      });
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8FAFC),
      child: Column(
        children: [
          // Top status strip
          Container(
            color: const Color(0xFF7C2D12),
            padding: const EdgeInsets.fromLTRB(14, 7, 14, 4),
            child: Row(
              children: [
                Text(
                  '9:41',
                  style: DeckText.mono(
                    11.5,
                    color: Colors.white,
                    weight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEA580C).withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFFFDBA74).withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    'HTTP · REST',
                    style: DeckText.mono(
                      10.0,
                      color: const Color(0xFFFFEDD5),
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // App Bar
          Container(
            color: const Color(0xFF9A3412),
            padding: const EdgeInsets.fromLTRB(14, 7, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '기존 앱 (REST 클라이언트)',
                    overflow: TextOverflow.ellipsis,
                    style: DeckText.display(
                      14.5,
                      color: Colors.white,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _waitingHttp
                              ? const Color(0xFFFBBF24)
                              : const Color(0xFFF97316),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'POST /api/chat',
                        style: DeckText.mono(
                          10.0,
                          color: const Color(0xFFFFEDD5),
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Chat feed
          Expanded(
            child: SelectionArea(
              child: ListView(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                children: [
                  for (final msg in _messages) ...[
                    _BeforeBubble(msg: msg),
                    const SizedBox(height: 8),
                  ],
                  if (_waitingHttp)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFFDBA74),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFEA580C),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'HTTP POST /api/chat -> JSON 직렬화 대기 중...',
                                style: DeckText.mono(
                                  11.0,
                                  color: const Color(0xFF9A3412),
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Quick prompt chips
          Container(
            height: 40,
            color: const Color(0xFFF1F5F9),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              itemCount: _presets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 5),
              itemBuilder: (context, i) => ActionChip(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                label: Text(
                  _presets[i].chip,
                  style: DeckText.body(
                    11.5,
                    color: DeckPalette.ink,
                    weight: FontWeight.w600,
                  ),
                ),
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                onPressed: _waitingHttp
                    ? null
                    : () => _triggerPreset(_presets[i]),
              ),
            ),
          ),

          // Non-editable visual composer bar (never steals slide keyboard focus)
          Container(
            padding: const EdgeInsets.fromLTRB(10, 7, 8, 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'POST /api/chat · JSON 왕복',
                      overflow: TextOverflow.ellipsis,
                      style: DeckText.mono(
                        11.5,
                        color: DeckPalette.inkMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  visualDensity: VisualDensity.compact,
                  onPressed: _waitingHttp
                      ? null
                      : () {
                          _cycleIndex = (_cycleIndex + 1) % _presets.length;
                          _triggerPreset(_presets[_cycleIndex]);
                        },
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFEA580C),
                  ),
                  icon: Icon(
                    _waitingHttp
                        ? Icons.hourglass_top_rounded
                        : Icons.send_rounded,
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BeforeChatMessage {
  const _BeforeChatMessage({
    required this.isUser,
    required this.text,
    this.badge,
  });

  final bool isUser;
  final String text;
  final String? badge;
}

class _BeforeBubble extends StatelessWidget {
  const _BeforeBubble({required this.msg});

  final _BeforeChatMessage msg;

  @override
  Widget build(BuildContext context) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 215),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFEA580C),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            msg.text,
            style: DeckText.body(
              13.0,
              color: Colors.white,
              weight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 242),
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (msg.badge != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEDD5),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  msg.badge!,
                  style: DeckText.mono(
                    10.0,
                    color: const Color(0xFF9A3412),
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 5),
            ],
            Text(
              msg.text,
              style: DeckText.body(
                13.0,
                color: DeckPalette.ink,
                weight: FontWeight.w500,
                height: 1.38,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
