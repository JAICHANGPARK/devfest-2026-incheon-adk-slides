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
                    'macOS에서는 셸 환경변수(GEMINI_API_KEY / GOOGLE_API_KEY)를 자동 인식합니다. 키를 비워두면 오프라인 내장 러너로 동작합니다.',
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
                      '네트워크 지연·오류 시 오프라인 자동 폴백',
                      style: DeckText.body(13, color: DeckPalette.ink),
                    ),
                    subtitle: Text(
                      '현장 Wi-Fi 지연이나 API 오류 시 중단 없이 내장 러너로 전환합니다.',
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
        return ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              width: 550,
              decoration: BoxDecoration(
                color: DeckPalette.panel.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: DeckPalette.line,
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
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
                    padding: const EdgeInsets.fromLTRB(18, 14, 12, 12),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: DeckPalette.line)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: rt.isLiveGemini
                                ? DeckPalette.cyan
                                : DeckPalette.emerald,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'FLUTTER_ADK 실시간 실행 패널',
                                style: DeckText.mono(11.5, color: DeckPalette.emerald),
                              ),
                              Text(
                                rt.lastRunUsedFallback
                                    ? '자동 폴백 적용됨 (${rt.lastFallbackReason ?? '오프라인 전환'})'
                                    : rt.isLiveGemini
                                    ? '실시간 ${rt.model}${rt.mcpUrl.isNotEmpty ? ' + MCP' : ''}'
                                    : '오프라인 내장 러너 (실제 InMemoryRunner + FunctionTool)',
                                style: DeckText.body(
                                  12.5,
                                  color: rt.lastRunUsedFallback
                                      ? DeckPalette.amber
                                      : DeckPalette.inkDim,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Gemini Key / MCP 설정',
                          onPressed: _openSettings,
                          icon: const Icon(Icons.tune, size: 18, color: DeckPalette.inkDim),
                        ),
                        IconButton(
                          tooltip: '닫기 (L)',
                          onPressed: widget.onClose,
                          icon: const Icon(Icons.close, size: 18, color: DeckPalette.inkDim),
                        ),
                      ],
                    ),
                  ),

                  // Scenario selector chips (runs real adk_dart + pulses 3D Dashes).
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final spec in DemoScenarios.all.values)
                              ChoiceChip(
                                selected: rt.activeScenario == spec.id,
                                selectedColor: DeckPalette.cyan.withValues(alpha: 0.14),
                                backgroundColor: DeckPalette.panelElevated,
                                side: BorderSide(
                                  color: rt.activeScenario == spec.id
                                      ? DeckPalette.cyan
                                      : DeckPalette.line,
                                ),
                                label: Text(
                                  spec.shortLabel,
                                  style: DeckText.mono(
                                    10.5,
                                    color: rt.activeScenario == spec.id
                                        ? DeckPalette.cyan
                                        : DeckPalette.inkDim,
                                  ),
                                ),
                                onSelected: rt.isRunning
                                    ? null
                                    : (_) => rt.runScenario(spec.id),
                              ),
                          ],
                        ),
                        if (rt.activeAgentId != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const SizedBox(
                                width: 10,
                                height: 10,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: DeckPalette.amber,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '실행 중인 Dash: ${rt.activeAgentId}',
                                style: DeckText.mono(11, color: DeckPalette.amber),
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
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      children: [
                        if (rt.traces.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: DeckPalette.panelElevated,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: DeckPalette.line),
                            ),
                            child: Text(
                              '위 칩을 누르거나 아래에 질문을 입력하면\n실제 InMemoryRunner.runAsync() Stream<Event>가 실행됩니다.',
                              style: DeckText.body(13.5, color: DeckPalette.inkDim),
                            ),
                          ),
                        for (final trace in rt.traces) ...[
                          _TraceTile(entry: trace),
                          const SizedBox(height: 8),
                        ],
                        if (rt.streamedAnswer.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: DeckPalette.emerald.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: DeckPalette.emerald.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '실시간 스트리밍 응답 (Event.content)',
                                  style: DeckText.mono(10.5, color: DeckPalette.emerald),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  rt.streamedAnswer,
                                  style: DeckText.body(13.5, color: DeckPalette.ink),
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
                    padding: const EdgeInsets.all(12),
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
                            style: DeckText.body(13.5, color: DeckPalette.ink),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: true,
                              fillColor: DeckPalette.panelElevated,
                              hintText: 'ADK 에이전트에게 직접 질문하기 (Esc로 포커스 해제)',
                              hintStyle: DeckText.body(12.5, color: DeckPalette.inkMuted),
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
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: rt.isRunning ? null : () => _send(),
                          style: FilledButton.styleFrom(
                            backgroundColor: DeckPalette.cyan,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                          ),
                          icon: rt.isRunning
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.play_arrow, size: 18),
                          label: const Text('실행'),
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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: DeckPalette.panelElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _color.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: _color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(_kindLabel, style: DeckText.mono(10, color: _color)),
          ),
          const SizedBox(width: 6),
          if (entry.author.contains('dash')) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: DeckPalette.cyan.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                entry.author,
                style: DeckText.mono(9.5, color: DeckPalette.cyan),
              ),
            ),
            const SizedBox(width: 8),
          ] else
            const SizedBox(width: 4),
          Expanded(
            child: Text(
              entry.summary,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: DeckText.mono(
                11.5,
                color: DeckPalette.ink,
                weight: FontWeight.w400,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
