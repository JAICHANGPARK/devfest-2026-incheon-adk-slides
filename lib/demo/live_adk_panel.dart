import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/deck_theme.dart';
import 'demo_adk_runtime.dart';
import 'demo_scenarios.dart';

/// Right-side live `flutter_adk` / `adk_dart` execution drawer embedded inside
/// the 3D presentation canvas.
class LiveAdkPanel extends StatefulWidget {
  const LiveAdkPanel({
    super.key,
    required this.runtime,
    required this.inputFocusNode,
    required this.onClose,
  });

  final DemoAdkRuntime runtime;
  final FocusNode inputFocusNode;
  final VoidCallback onClose;

  @override
  State<LiveAdkPanel> createState() => _LiveAdkPanelState();
}

class _LiveAdkPanelState extends State<LiveAdkPanel> {
  final TextEditingController _promptController = TextEditingController();

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _send([String? overridePrompt]) {
    final text = (overridePrompt ?? _promptController.text).trim();
    if (text.isEmpty) return;
    if (overridePrompt == null) {
      _promptController.clear();
    }
    widget.inputFocusNode.unfocus();
    widget.runtime.runPrompt(text);
  }

  Future<void> _openSettings() async {
    final keyCtrl = TextEditingController(text: widget.runtime.apiKey);
    final modelCtrl = TextEditingController(text: widget.runtime.model);
    final mcpCtrl = TextEditingController(text: widget.runtime.mcpUrl);
    var autoFallback = widget.runtime.autoFallback;
    var timeoutSeconds = widget.runtime.liveTimeout.inSeconds;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final currentModel = modelCtrl.text.trim();
          return AlertDialog(
            backgroundColor: DeckPalette.panel,
            title: Text('ADK Runtime 연결 설정', style: DeckText.display(20)),
            content: SizedBox(
              width: 470,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'macOS에서는 셸 환경변수(GEMINI_API_KEY / GOOGLE_API_KEY)를 자동 인식합니다. 키가 없으면 로컬 폴백 러너로 동작합니다.',
                    style: DeckText.body(13),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Gemini 4 모델 프리셋',
                    style: DeckText.mono(11, color: DeckPalette.cyan),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final preset in kPresetGeminiModels)
                        ChoiceChip(
                          selected: currentModel == preset,
                          selectedColor: DeckPalette.cyan.withValues(alpha: 0.14),
                          backgroundColor: DeckPalette.panelElevated,
                          side: BorderSide(
                            color: currentModel == preset
                                ? DeckPalette.cyan
                                : DeckPalette.line,
                          ),
                          label: Text(
                            preset,
                            style: DeckText.mono(
                              11,
                              color: currentModel == preset
                                  ? DeckPalette.cyan
                                  : DeckPalette.inkDim,
                            ),
                          ),
                          onSelected: (_) {
                            setDialogState(() {
                              modelCtrl.text = preset;
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: modelCtrl,
                    onChanged: (_) => setDialogState(() {}),
                    style: DeckText.mono(13, color: DeckPalette.ink),
                    decoration: InputDecoration(
                      labelText: 'Gemini 모델 ID',
                      hintText: kDefaultGeminiModel,
                      labelStyle: DeckText.body(13),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: keyCtrl,
                    obscureText: true,
                    style: DeckText.mono(13, color: DeckPalette.ink),
                    decoration: InputDecoration(
                      labelText: 'Gemini API Key (선택)',
                      labelStyle: DeckText.body(13),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: mcpCtrl,
                    style: DeckText.mono(13, color: DeckPalette.ink),
                    decoration: InputDecoration(
                      labelText: 'MCP Streamable HTTP URL (선택)',
                      hintText: 'https://...',
                      labelStyle: DeckText.body(13),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: DeckPalette.emerald,
                    title: Text(
                      '네트워크 지연·오류 시 자동 폴백',
                      style: DeckText.body(13, color: DeckPalette.ink),
                    ),
                    subtitle: Text(
                      '현장 네트워크 지연이나 API 오류 시 중단 없이 로컬 러너로 전환합니다.',
                      style: DeckText.body(11.5, color: DeckPalette.inkDim),
                    ),
                    value: autoFallback,
                    onChanged: (val) {
                      setDialogState(() {
                        autoFallback = val;
                      });
                    },
                  ),
                  if (autoFallback) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '타임아웃:',
                          style: DeckText.mono(11, color: DeckPalette.inkDim),
                        ),
                        for (final sec in kPresetTimeoutSeconds)
                          ChoiceChip(
                            selected: timeoutSeconds == sec,
                            selectedColor:
                                DeckPalette.amber.withValues(alpha: 0.14),
                            backgroundColor: DeckPalette.panelElevated,
                            side: BorderSide(
                              color: timeoutSeconds == sec
                                  ? DeckPalette.amber
                                  : DeckPalette.line,
                            ),
                            label: Text(
                              '$sec초',
                              style: DeckText.mono(
                                11,
                                color: timeoutSeconds == sec
                                    ? DeckPalette.amber
                                    : DeckPalette.inkDim,
                              ),
                            ),
                            onSelected: (_) {
                              setDialogState(() {
                                timeoutSeconds = sec;
                              });
                            },
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(
                  '취소',
                  style: DeckText.mono(12, color: DeckPalette.inkDim),
                ),
              ),
              FilledButton(
                onPressed: () {
                  widget.runtime.configure(
                    apiKey: keyCtrl.text,
                    model: modelCtrl.text,
                    mcpUrl: mcpCtrl.text,
                    autoFallback: autoFallback,
                    timeoutSeconds: timeoutSeconds,
                  );
                  Navigator.of(ctx).pop();
                },
                child: const Text('적용'),
              ),
            ],
          );
        },
      ),
    );
    keyCtrl.dispose();
    modelCtrl.dispose();
    mcpCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.runtime,
      builder: (context, _) {
        final rt = widget.runtime;
        final visibleTraces = rt.traces.where((t) {
          if (t.kind == 'Fallback') return false;
          if (t.kind == 'FinalText' && rt.streamedAnswer.isNotEmpty) {
            return false;
          }
          return true;
        }).toList();
        final statusLabel = rt.lastRunUsedFallback
            ? '내장 러너 (자동 폴백)'
            : rt.isLiveGemini
            ? 'Live · ${rt.model}${rt.mcpUrl.isNotEmpty ? ' + MCP' : ''}'
            : '내장 러너 (InMemoryRunner)';
        final statusColor = rt.lastRunUsedFallback
            ? DeckPalette.amber
            : rt.isLiveGemini
            ? DeckPalette.cyan
            : DeckPalette.emerald;

        return ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              width: 640,
              decoration: BoxDecoration(
                color: DeckPalette.panel.withValues(alpha: 0.98),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: DeckPalette.line,
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header bar.
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 16, 14, 14),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: DeckPalette.line)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'flutter_adk 라이브 러너',
                                  overflow: TextOverflow.ellipsis,
                                  style: DeckText.display(
                                    18,
                                    color: DeckPalette.ink,
                                    weight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: statusColor.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Text(
                                  statusLabel,
                                  style: DeckText.mono(
                                    12.5,
                                    color: statusColor,
                                    weight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Gemini Key / MCP 설정',
                          onPressed: _openSettings,
                          icon: const Icon(Icons.tune, size: 20, color: DeckPalette.inkDim),
                        ),
                        IconButton(
                          tooltip: '닫기 (L)',
                          onPressed: widget.onClose,
                          icon: const Icon(Icons.close, size: 20, color: DeckPalette.inkDim),
                        ),
                      ],
                    ),
                  ),

                  // Single-row scenario bar (runs real adk_dart + pulses 3D Dashes).
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 44,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: DemoScenarios.all.values.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final spec = DemoScenarios.all.values.elementAt(index);
                              final selected = rt.activeScenario == spec.id;
                              return ChoiceChip(
                                selected: selected,
                                selectedColor: DeckPalette.cyan.withValues(alpha: 0.14),
                                backgroundColor: DeckPalette.panelElevated,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                side: BorderSide(
                                  color: selected ? DeckPalette.cyan : DeckPalette.line,
                                  width: selected ? 1.5 : 1.0,
                                ),
                                label: Text(
                                  spec.shortLabel,
                                  style: DeckText.mono(
                                    13.5,
                                    color: selected
                                        ? DeckPalette.cyan
                                        : DeckPalette.inkDim,
                                    weight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                onSelected: rt.isRunning
                                    ? null
                                    : (_) => rt.runScenario(spec.id),
                              );
                            },
                          ),
                        ),
                        if (rt.activeAgentId != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: DeckPalette.amber,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '실행 중: ${rt.activeAgentId}',
                                style: DeckText.mono(
                                  14,
                                  color: DeckPalette.amber,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Streamed Event timeline + response output.
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                      children: [
                        if (visibleTraces.isEmpty && rt.streamedAnswer.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: DeckPalette.panelElevated,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: DeckPalette.line),
                            ),
                            child: Text(
                              '시나리오를 선택하거나 프롬프트를 입력하면\nInMemoryRunner.runAsync() 이벤트 스트림이 실시간 실행됩니다.',
                              style: DeckText.body(15.5, color: DeckPalette.inkDim),
                            ),
                          ),
                        for (final trace in visibleTraces) ...[
                          _TraceTile(entry: trace),
                          const SizedBox(height: 10),
                        ],
                        if (rt.streamedAnswer.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: DeckPalette.emerald.withValues(alpha: 0.55),
                                width: 2.0,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '최종 응답 (Stream<Event>)',
                                  style: DeckText.mono(
                                    14,
                                    color: DeckPalette.emerald,
                                    weight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  rt.streamedAnswer,
                                  style: DeckText.body(
                                    17.5,
                                    color: DeckPalette.ink,
                                    weight: FontWeight.w600,
                                    height: 1.48,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Interactive prompt input.
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: DeckPalette.line)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _promptController,
                            focusNode: widget.inputFocusNode,
                            onSubmitted: (_) => _send(),
                            style: DeckText.body(
                              15.5,
                              color: DeckPalette.ink,
                              weight: FontWeight.w500,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              filled: true,
                              fillColor: DeckPalette.panelElevated,
                              hintText: '프롬프트 입력 (Esc: 포커스 해제)',
                              hintStyle: DeckText.body(
                                14.5,
                                color: DeckPalette.inkMuted,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: DeckPalette.line),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: DeckPalette.line),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          onPressed: rt.isRunning ? null : () => _send(),
                          style: FilledButton.styleFrom(
                            backgroundColor: DeckPalette.cyan,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                          ),
                          icon: rt.isRunning
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.play_arrow, size: 20),
                          label: Text(
                            '실행',
                            style: DeckText.body(
                              15,
                              color: Colors.white,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TraceTile extends StatelessWidget {
  const _TraceTile({required this.entry});

  final AdkTraceEntry entry;

  Color get _color => switch (entry.kind) {
    'UserContent' => DeckPalette.cyan,
    'Thought' => DeckPalette.indigo,
    'FunctionCall' => DeckPalette.amber,
    'FunctionResponse' => DeckPalette.magenta,
    'FinalText' => DeckPalette.emerald,
    'Fallback' => DeckPalette.amber,
    _ => DeckPalette.coral,
  };

  String get _kindLabel => switch (entry.kind) {
    'UserContent' => '사용자 입력',
    'Thought' => '추론',
    'FunctionCall' => '툴 호출',
    'FunctionResponse' => '툴 응답',
    'FinalText' => '응답 완료',
    'Fallback' => '자동 폴백',
    _ => '오류',
  };

  bool get _isProse => entry.kind == 'UserContent' || entry.kind == 'Thought';

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
            decoration: BoxDecoration(
              color: DeckPalette.panelElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _color.withValues(alpha: 0.34)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _kindLabel,
                        style: DeckText.mono(
                          13.5,
                          color: _color,
                          weight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    if (entry.author.contains('dash')) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: DeckPalette.cyan.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          entry.author,
                          style: DeckText.mono(
                            13.5,
                            color: DeckPalette.cyan,
                            weight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  entry.summary,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: _isProse
                      ? DeckText.body(
                          15.5,
                          color: DeckPalette.ink,
                          weight: FontWeight.w500,
                          height: 1.42,
                        )
                      : DeckText.mono(
                          14.5,
                          color: DeckPalette.ink,
                          weight: FontWeight.w500,
                          height: 1.42,
                          letterSpacing: 0.1,
                        ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 4.5,
            child: Container(color: _color),
          ),
        ],
      ),
    );
  }
}
