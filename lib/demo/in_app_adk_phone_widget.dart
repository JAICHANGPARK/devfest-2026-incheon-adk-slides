import 'package:material_ui/material_ui.dart';

import '../theme/deck_theme.dart';
import 'adk_markdown_view.dart';
import 'demo_adk_runtime.dart';
import 'demo_scenarios.dart';

class _PhoneChatMessage {
  const _PhoneChatMessage({
    required this.isUser,
    required this.text,
    this.toolBadge,
    this.isStreaming = false,
  });

  final bool isUser;
  final String text;
  final String? toolBadge;
  final bool isStreaming;
}

/// Interactive Material 3 Flutter smartphone widget displayed on Slide 14/50
/// (`Before & After`) featuring both a real clickable Flutter Counter synced
/// to the 3D scene phone and an in-app `adk_dart` chatbot screen.
class InAppAdkPhoneWidget extends StatefulWidget {
  const InAppAdkPhoneWidget({
    super.key,
    required this.runtime,
    this.onCounterChanged,
    this.embeddedIn3dScreen = false,
    this.inputFocusNode,
  });

  final DemoAdkRuntime runtime;
  final ValueChanged<int>? onCounterChanged;
  final bool embeddedIn3dScreen;
  final FocusNode? inputFocusNode;

  @override
  State<InAppAdkPhoneWidget> createState() => _InAppAdkPhoneWidgetState();
}

class _InAppAdkPhoneWidgetState extends State<InAppAdkPhoneWidget> {
  final TextEditingController _chatCtrl = TextEditingController();
  final ScrollController _chatScrollCtrl = ScrollController();

  bool _expanded = true;
  int _tabIndex = 0; // 0: Counter, 1: ADK Chatbot
  int _count = 0;
  bool _sending = false;
  int? _streamingMsgIndex;

  final List<_PhoneChatMessage> _messages = <_PhoneChatMessage>[
    const _PhoneChatMessage(
      isUser: false,
      text:
          '안녕하세요! 별도 Python 서버 없이 **Flutter 앱 안에서 실행 중인 `adk_dart` 챗봇**입니다. 카운터 상태나 DevFest 세션 3, 송도 날씨를 물어보세요.',
    ),
  ];

  static const List<String> _quickPrompts = <String>[
    '현재 카운터 몇 번 눌렀어?',
    '너는 누구인가요?',
    '세션 3 요약해줘',
    '인천 송도 날씨 어때?',
  ];

  @override
  void dispose() {
    _chatCtrl.dispose();
    _chatScrollCtrl.dispose();
    super.dispose();
  }

  void _updateCounter(int nextCount) {
    final safe = nextCount < 0 ? 0 : nextCount;
    setState(() {
      _count = safe;
    });
    widget.onCounterChanged?.call(safe);
  }

  void _askAboutCounter() {
    setState(() {
      _tabIndex = 1;
    });
    _sendChatPrompt('현재 카운터 몇 번 눌렀는지 알려주고 응원해줘');
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollCtrl.hasClients) {
        _chatScrollCtrl.animateTo(
          _chatScrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendChatPrompt([String? preset]) async {
    if (_sending) return;
    final text = (preset ?? _chatCtrl.text).trim();
    if (text.isEmpty) return;

    FocusManager.instance.primaryFocus?.unfocus();
    if (preset == null) {
      _chatCtrl.clear();
    }

    final lower = text.toLowerCase();
    final isCounterQuery =
        lower.contains('카운터') ||
        lower.contains('몇 번') ||
        lower.contains('count') ||
        lower.contains('버튼');

    setState(() {
      _messages.add(_PhoneChatMessage(isUser: true, text: text));
      _sending = true;
    });
    _scrollToBottom();

    final rt = widget.runtime;
    if (isCounterQuery && !rt.isLiveGemini && !rt.isLiveLocal) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;
      setState(() {
        _messages.add(
          _PhoneChatMessage(
            isUser: false,
            toolBadge: 'get_counter_state() -> {"count": $_count}',
            text:
                '현재 인앱 카운터는 **$_count회** 눌렸습니다! `Flutter` 위젯 상태와 `adk_dart` 에이전트가 같은 Dart 메모리 안에서 즉시 상태를 공유합니다.',
          ),
        );
        _sending = false;
      });
      _scrollToBottom();
      return;
    }

    setState(() {
      _streamingMsgIndex = _messages.length;
      _messages.add(
        const _PhoneChatMessage(
          isUser: false,
          text: '생각 중...',
          isStreaming: true,
        ),
      );
    });
    _scrollToBottom();

    void onRuntimeUpdate() {
      if (!mounted || _streamingMsgIndex == null) return;
      final idx = _streamingMsgIndex!;
      if (idx < 0 || idx >= _messages.length) return;
      String? toolUsed;
      for (final t in rt.traces.reversed) {
        if (t.kind == 'FunctionCall') {
          toolUsed = t.summary;
          break;
        }
      }
      final answer = rt.streamedAnswer.trim();
      setState(() {
        _messages[idx] = _PhoneChatMessage(
          isUser: false,
          toolBadge: toolUsed,
          text: answer.isEmpty ? '도구 및 응답 처리 중...' : answer,
          isStreaming: rt.isRunning,
        );
      });
      _scrollToBottom();
    }

    rt.addListener(onRuntimeUpdate);
    try {
      await rt.runScenario(DemoScenarioId.streamSingle, customPrompt: text);
    } finally {
      rt.removeListener(onRuntimeUpdate);
      if (mounted) {
        String? toolUsed;
        for (final t in rt.traces.reversed) {
          if (t.kind == 'FunctionCall') {
            toolUsed = t.summary;
            break;
          }
        }
        final finalText = rt.streamedAnswer.trim();
        setState(() {
          if (_streamingMsgIndex != null &&
              _streamingMsgIndex! < _messages.length) {
            _messages[_streamingMsgIndex!] = _PhoneChatMessage(
              isUser: false,
              toolBadge: toolUsed,
              text: finalText.isEmpty ? '응답이 완료되었습니다.' : finalText,
              isStreaming: false,
            );
          }
          _streamingMsgIndex = null;
          _sending = false;
        });
        _scrollToBottom();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.embeddedIn3dScreen && !_expanded) {
      return Align(
        alignment: Alignment.topRight,
        child: FilledButton.icon(
          onPressed: () => setState(() => _expanded = true),
          style: FilledButton.styleFrom(
            backgroundColor: DeckPalette.cyan,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          icon: const Icon(Icons.smartphone_rounded, size: 18),
          label: Text(
            '실제 Flutter 앱 열기 (카운터 · 챗봇)',
            style: DeckText.display(
              14,
              color: Colors.white,
              weight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    final screenContent = ClipRRect(
      borderRadius: BorderRadius.circular(widget.embeddedIn3dScreen ? 18 : 23),
      child: Column(
        children: [
          // Simulated phone speaker notch + status bar
          Container(
            color: _tabIndex == 0
                ? const Color(0xFF0284C7)
                : const Color(0xFF0F766E),
            padding: EdgeInsets.fromLTRB(
              16,
              widget.embeddedIn3dScreen ? 7 : 8,
              widget.embeddedIn3dScreen ? 14 : 12,
              4,
            ),
            child: Row(
              children: [
                Text(
                  '9:41',
                  style: DeckText.mono(
                    11.5,
                    color: const Color(0xFFE0F2FE),
                    weight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Container(
                  width: 68,
                  height: 11,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const Spacer(),
                if (widget.embeddedIn3dScreen)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '3D Live Widget',
                      style: DeckText.mono(
                        9.5,
                        color: const Color(0xFFE0F2FE),
                        weight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  Tooltip(
                    message: '폰 화면 접기',
                    child: InkWell(
                      onTap: () => setState(() => _expanded = false),
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_fullscreen_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Interactive Active Tab Screen
          Expanded(
            child: Material(
              color: const Color(0xFFF8FAFC),
              child: _tabIndex == 0
                  ? _buildCounterTab()
                  : _buildChatbotTab(),
            ),
          ),

          // Material 3 Bottom Navigation Bar (Counter vs ADK Chatbot)
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: _PhoneNavButton(
                    icon: Icons.touch_app_rounded,
                    label: '카운터 앱',
                    active: _tabIndex == 0,
                    activeColor: const Color(0xFF0284C7),
                    onTap: () => setState(() => _tabIndex = 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PhoneNavButton(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'ADK 챗봇',
                    active: _tabIndex == 1,
                    activeColor: const Color(0xFF0F766E),
                    onTap: () => setState(() => _tabIndex = 1),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (widget.embeddedIn3dScreen) {
      return SizedBox.expand(child: screenContent);
    }

    return SizedBox(
      width: 392,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFF334155), width: 3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.24),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        padding: const EdgeInsets.all(10),
        child: screenContent,
      ),
    );
  }

  Widget _buildCounterTab() {
    return Stack(
      children: [
        Column(
          children: [
            Container(
              width: double.infinity,
              color: const Color(0xFF0284C7),
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
              child: Text(
                'Flutter + adk_dart',
                style: DeckText.display(
                  20,
                  color: Colors.white,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: SelectionArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    widget.embeddedIn3dScreen ? 14 : 22,
                    20,
                    84,
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: const Color(0xFF10B981).withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF10B981),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'In-App Agent · Local',
                                overflow: TextOverflow.ellipsis,
                                style: DeckText.mono(
                                  11.5,
                                  color: const Color(0xFF065F46),
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: widget.embeddedIn3dScreen ? 18 : 36),
                      Text(
                        'You have pushed the button:',
                        textAlign: TextAlign.center,
                        style: DeckText.body(
                          15,
                          color: const Color(0xFF475569),
                          weight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$_count',
                        style: DeckText.display(
                          widget.embeddedIn3dScreen ? 64 : 72,
                          color: const Color(0xFF0F172A),
                          weight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: widget.embeddedIn3dScreen ? 12 : 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _count > 0
                                ? () => _updateCounter(_count - 1)
                                : null,
                            icon: const Icon(Icons.remove, size: 16),
                            label: const Text('1 감소'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _count > 0
                                ? () => _updateCounter(0)
                                : null,
                            child: const Text('초기화'),
                          ),
                        ],
                      ),
                      SizedBox(height: widget.embeddedIn3dScreen ? 12 : 18),
                      FilledButton.icon(
                        onPressed: _askAboutCounter,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0F766E),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        icon: const Icon(Icons.smart_toy_outlined, size: 18),
                        label: const Text('AI 챗봇에게 카운트 묻기'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        Positioned(
          right: 18,
          bottom: 18,
          child: FloatingActionButton(
            key: const ValueKey('in_app_counter_fab'),
            heroTag: 'in_app_counter_fab',
            backgroundColor: const Color(0xFF0284C7),
            foregroundColor: Colors.white,
            onPressed: () => _updateCounter(_count + 1),
            child: const Icon(Icons.add, size: 28),
          ),
        ),
      ],
    );
  }

  Widget _buildChatbotTab() {
    return ListenableBuilder(
      listenable: widget.runtime,
      builder: (context, _) {
        final rt = widget.runtime;
        final modeLabel = rt.isLiveLocal
            ? 'Local'
            : rt.isLiveGemini
            ? 'Live Gemini'
            : 'InMemoryRunner';

        return Column(
          children: [
            Container(
              width: double.infinity,
              color: const Color(0xFF0F766E),
              padding: const EdgeInsets.fromLTRB(16, 6, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'adk_dart 인앱 챗봇',
                      style: DeckText.display(
                        18,
                        color: Colors.white,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      modeLabel,
                      style: DeckText.mono(10.5, color: Colors.white),
                    ),
                  ),
                  IconButton(
                    tooltip: '대화 초기화',
                    onPressed: _sending
                        ? null
                        : () => setState(() {
                              _messages
                                ..clear()
                                ..add(
                                  const _PhoneChatMessage(
                                    isUser: false,
                                    text:
                                        '대화를 초기화했습니다. 카운터 값이나 DevFest 세션 3, 송도 날씨를 질문해 보세요!',
                                  ),
                                );
                            }),
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            // Quick prompt suggestions
            Container(
              height: 48,
              color: const Color(0xFFF1F5F9),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                itemCount: _quickPrompts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) => ActionChip(
                  label: Text(
                    _quickPrompts[i],
                    style: DeckText.body(
                      13.5,
                      color: DeckPalette.ink,
                      weight: FontWeight.w600,
                    ),
                  ),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  onPressed: _sending
                      ? null
                      : () => _sendChatPrompt(_quickPrompts[i]),
                ),
              ),
            ),

            // Scrollable Chat Bubbles
            Expanded(
              child: SelectionArea(
                child: ListView.separated(
                  controller: _chatScrollCtrl,
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _ChatBubble(msg: _messages[i]),
                ),
              ),
            ),

            // Chat Input Bar
            Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatCtrl,
                      focusNode: widget.inputFocusNode,
                      style: DeckText.body(15.5, color: DeckPalette.ink),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: '인앱 챗봇에 메시지 입력...',
                        hintStyle: DeckText.body(
                          14.5,
                          color: DeckPalette.inkMuted,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _sendChatPrompt(),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    onPressed: _sending ? null : () => _sendChatPrompt(),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                    ),
                    icon: Icon(
                      _sending ? Icons.hourglass_top_rounded : Icons.send_rounded,
                      size: 18,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PhoneNavButton extends StatelessWidget {
  const _PhoneNavButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? activeColor.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: active ? activeColor : DeckPalette.inkMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: DeckText.body(
                14.5,
                color: active ? activeColor : DeckPalette.inkDim,
                weight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.msg});

  final _PhoneChatMessage msg;

  @override
  Widget build(BuildContext context) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 270),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(0xFF0284C7),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            msg.text,
            style: DeckText.body(15.5, color: Colors.white, weight: FontWeight.w600),
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 310),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (msg.toolBadge != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  msg.toolBadge!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DeckText.mono(
                    12.5,
                    color: const Color(0xFFB45309),
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
            AdkMarkdownView(markdown: msg.text),
          ],
        ),
      ),
    );
  }
}
