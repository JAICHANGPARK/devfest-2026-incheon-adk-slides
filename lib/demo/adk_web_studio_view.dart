import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/deck_theme.dart';
import 'adk_markdown_view.dart';
import 'adk_web_native_view.dart';
import 'demo_adk_runtime.dart';
import 'demo_scenarios.dart';

/// Full-screen Orbital Command Monitor studio (`Page 51/54`) supporting both:
/// 1) Live embedded `adk web` (`/dev-ui`) via macOS `WKWebView` when a local
///    `adk web` server is reachable on `http://127.0.0.1:8000`, and
/// 2) Built-in `adk_dart` Dev Web UI console fallback (`Events`, `Trace`,
///    `State`, `사용법`) for offline, Web, widget tests, and PDF export.
class AdkWebStudioView extends StatefulWidget {
  const AdkWebStudioView({
    super.key,
    required this.runtime,
    required this.inputFocusNode,
    this.onBackTo3d,
    this.disableNativeWebView = false,
    this.initialUrl = 'http://127.0.0.1:8000/dev-ui/',
  });

  final DemoAdkRuntime runtime;
  final FocusNode inputFocusNode;
  final VoidCallback? onBackTo3d;
  final bool disableNativeWebView;
  final String initialUrl;

  @override
  State<AdkWebStudioView> createState() => _AdkWebStudioViewState();
}

class _AdkWebStudioViewState extends State<AdkWebStudioView> {
  late final TextEditingController _urlCtrl;
  final TextEditingController _promptCtrl = TextEditingController();

  bool _probing = false;
  bool _serverReachable = false;
  bool _useNativeWebView = false;
  bool _forceOpenNative = false;
  bool _webLoading = false;
  bool _copiedCmd = false;
  int _reloadNonce = 0;
  int _inspectorTab = 0; // 0: Events, 1: Trace, 2: State, 3: 사용법
  String? _statusHint;
  String? _probeDetail;
  String? _webError;
  Timer? _autoProbeTimer;

  static const String _demoScriptCmd = './scripts/run_adk_web_demo.sh';
  static const String _manualCliCmd =
      'dart pub global activate adk && adk create my_agent && cd my_agent && dart pub get && adk web --port 8000 .';

  static const List<(String label, String prompt)> _presets =
      <(String label, String prompt)>[
        ('세션 3 정보 조회', 'DevFest 2026 인천 세션 3 핵심 정보를 조회해서 정리해줘'),
        ('인천 송도 날씨 조회', '인천 송도 날씨와 OpenAPI 카탈로그를 툴로 조회해줘'),
        ('adk web 동작 원리', 'adk web --port 8000 으로 실행한 에이전트가 어떻게 동작하는지 요약해줘'),
        (
          'DevFest 전체 ADK·핸즈온 검색',
          'DevFest 2026 인천에서 ADK 관련 세션과 90분 핸즈온 일정을 알려줘',
        ),
      ];

  bool get _canUseNative =>
      kSupportsNativeAdkWebView && !widget.disableNativeWebView;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.initialUrl);
    if (_canUseNative) {
      _probeServer(autoSwitch: true);
    }
  }

  @override
  void dispose() {
    _autoProbeTimer?.cancel();
    _autoProbeTimer = null;
    _urlCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  void _syncAutoProbeTimer() {
    final shouldPoll = _canUseNative && _useNativeWebView && !_serverReachable;
    if (!shouldPoll) {
      _autoProbeTimer?.cancel();
      _autoProbeTimer = null;
      return;
    }
    if (_autoProbeTimer != null) return;
    _autoProbeTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _probeServer(autoSwitch: true, silent: true),
    );
  }

  Future<void> _probeServer({bool autoSwitch = false, bool silent = false}) async {
    if (_probing) return;
    if (!silent) {
      setState(() {
        _probing = true;
        _statusHint = 'adk web 서버 확인 중...';
      });
    } else {
      _probing = true;
    }

    final raw = _urlCtrl.text.trim();
    final result = await probeAdkWebServer(raw);

    if (!mounted) return;
    final wasReachable = _serverReachable;
    setState(() {
      _probing = false;
      _serverReachable = result.reachable;
      _probeDetail = result.detail;
      if (result.reachable) {
        _webError = null;
        _forceOpenNative = false;
        if (_canUseNative && (autoSwitch || !_useNativeWebView)) {
          _useNativeWebView = true;
          if (!wasReachable || autoSwitch) {
            _reloadNonce++;
          }
        }
      }
      _statusHint = result.reachable
          ? '실제 adk web (/list-apps) 응답 확인됨'
          : '로컬 adk web 미실행 (내장 adk_dart 콘솔 자동 사용)';
    });
    _syncAutoProbeTimer();
  }

  void _sendPrompt([String? preset]) {
    final text = (preset ?? _promptCtrl.text).trim();
    if (text.isEmpty) return;
    if (preset == null) _promptCtrl.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    widget.runtime.runScenario(DemoScenarioId.streamSingle, customPrompt: text);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(22, 16, 22, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF070C18),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: DeckPalette.cyan.withValues(alpha: 0.45),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xCC020617),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: (_useNativeWebView && _canUseNative)
                  ? _buildNativeWebViewPane()
                  : _buildBuiltinConsolePane(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFF0B1120),
        border: Border(bottom: BorderSide(color: Color(0xFF1E293B))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: DeckPalette.cyan.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: DeckPalette.cyan.withValues(alpha: 0.5),
              ),
            ),
            child: Text(
              'ADK WEB · ORBITAL DEV UI',
              style: DeckText.mono(
                12.5,
                color: const Color(0xFF7DD3FC),
                weight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: (_serverReachable ? DeckPalette.emerald : DeckPalette.cyan)
                  .withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _serverReachable
                      ? Icons.check_circle_rounded
                      : Icons.terminal_rounded,
                  size: 14,
                  color: _serverReachable
                      ? const Color(0xFF34D399)
                      : const Color(0xFF38BDF8),
                ),
                const SizedBox(width: 5),
                Text(
                  _serverReachable ? '실제 adk web 연결됨' : '내장 adk_dart 모드',
                  style: DeckText.body(
                    12.5,
                    color: Colors.white,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 34,
              child: TextField(
                controller: _urlCtrl,
                style: DeckText.mono(13, color: Colors.white),
                onSubmitted: (_) => _probeServer(autoSwitch: true),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  filled: true,
                  fillColor: const Color(0xFF0F172A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Color(0xFF334155)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Color(0xFF334155)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _probing ? null : () => _probeServer(autoSwitch: true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1D4ED8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 34),
            ),
            child: Text(
              _probing ? '확인 중...' : '연결 확인',
              style: DeckText.body(13, color: Colors.white, weight: FontWeight.w700),
            ),
          ),
          if (_canUseNative) ...[
            const SizedBox(width: 8),
            _ModeToggle(
              useNative: _useNativeWebView,
              onSelectNative: (v) {
                setState(() {
                  _useNativeWebView = v;
                  if (v) {
                    _webError = null;
                    if (_serverReachable) {
                      _reloadNonce++;
                    }
                  }
                });
                _syncAutoProbeTimer();
                if (v && !_serverReachable) {
                  _probeServer(autoSwitch: true);
                }
              },
            ),
            if (_useNativeWebView) ...[
              const SizedBox(width: 6),
              IconButton(
                tooltip: '새로고침',
                onPressed: () => setState(() => _reloadNonce++),
                icon: const Icon(Icons.refresh_rounded, color: Colors.white70, size: 20),
              ),
            ],
          ],
          if (widget.onBackTo3d != null) ...[
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: widget.onBackTo3d,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFF475569)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: const Size(0, 34),
              ),
              icon: const Icon(Icons.rocket_launch_rounded, size: 15),
              label: Text(
                '3D 함교로 복귀',
                style: DeckText.body(13, color: Colors.white, weight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNativeWebViewPane() {
    if ((!_serverReachable && !_forceOpenNative) || _webError != null) {
      return _buildNativeOfflineGuide();
    }
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          color: const Color(0xFF0F172A),
          child: Text(
            _statusHint ??
                '실제 로컬 adk web 서버(/dev-ui/)가 우주선 모니터 안에서 직접 실행 중입니다.',
            style: DeckText.body(13, color: const Color(0xFF7DD3FC)),
          ),
        ),
        if (_webLoading)
          const LinearProgressIndicator(
            minHeight: 2,
            backgroundColor: Color(0xFF0F172A),
            valueColor: AlwaysStoppedAnimation<Color>(DeckPalette.cyan),
          ),
        Expanded(
          child: AdkWebNativeView(
            url: _urlCtrl.text.trim(),
            reloadNonce: _reloadNonce,
            onLoadStart: () {
              if (!mounted) return;
              setState(() {
                _webLoading = true;
                _webError = null;
              });
            },
            onLoadFinish: () {
              if (!mounted) return;
              setState(() => _webLoading = false);
            },
            onLoadError: (String message) {
              if (!mounted) return;
              setState(() {
                _webLoading = false;
                _webError = message;
              });
            },
          ),
        ),
      ],
    );
  }

  Future<void> _copyCommand(String cmd) async {
    await Clipboard.setData(ClipboardData(text: cmd));
    if (!mounted) return;
    setState(() => _copiedCmd = true);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copiedCmd = false);
      }
    });
  }

  Widget _buildNativeOfflineGuide() {
    final bool hasLoadError = _webError != null && _webError!.isNotEmpty;
    final String title = hasLoadError
        ? 'adk web 페이지 로드 오류'
        : '로컬 adk web 서버에 연결 대기 중';
    final String subtitle = hasLoadError
        ? _webError!
        : '현재 ${_urlCtrl.text.trim()} 에 실행 중인 adk web 서버가 없어 연결을 기다리고 있습니다. 터미널에서 아래 명령어를 실행하면 2초마다 자동 감지하여 실제 Dev UI를 바로 띄웁니다.';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF0B1222),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: hasLoadError
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.6)
                    : DeckPalette.cyan.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      hasLoadError
                          ? Icons.warning_amber_rounded
                          : Icons.podcasts_rounded,
                      color: hasLoadError
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFF38BDF8),
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: DeckText.body(
                          18,
                          color: Colors.white,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (!_serverReachable)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: DeckPalette.cyan.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: DeckPalette.cyan.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          '2초마다 자동 감지 중...',
                          style: DeckText.body(
                            12.5,
                            color: const Color(0xFF7DD3FC),
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  subtitle,
                  style: DeckText.body(
                    14,
                    color: const Color(0xFFCBD5E1),
                    height: 1.5,
                  ),
                ),
                if (!hasLoadError && _probeDetail != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '감지 상세: $_probeDetail',
                    style: DeckText.mono(
                      12.5,
                      color: const Color(0xFFFBBF24),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  '1) 저장소 데모 스크립트로 바로 실행',
                  style: DeckText.body(
                    13.5,
                    color: const Color(0xFF34D399),
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                _commandBox(_demoScriptCmd),
                const SizedBox(height: 14),
                Text(
                  '2) 또는 새 프로젝트 생성 후 직접 실행',
                  style: DeckText.body(
                    13.5,
                    color: const Color(0xFF7DD3FC),
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                _commandBox(_manualCliCmd),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _probing
                          ? null
                          : () {
                              setState(() => _webError = null);
                              _probeServer(autoSwitch: true);
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1D4ED8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: Text(
                        _probing ? '확인 중...' : '지금 연결 확인',
                        style: DeckText.body(
                          13.5,
                          color: Colors.white,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _forceOpenNative = true;
                          _webError = null;
                          _reloadNonce++;
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF7DD3FC),
                        side: BorderSide(
                          color: DeckPalette.cyan.withValues(alpha: 0.65),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                      ),
                      icon: const Icon(Icons.open_in_browser_rounded, size: 17),
                      label: Text(
                        '바로 열기 (WebView)',
                        style: DeckText.body(
                          13.5,
                          color: const Color(0xFF7DD3FC),
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _useNativeWebView = false;
                          _webError = null;
                        });
                        _syncAutoProbeTimer();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFF475569)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                      ),
                      icon: const Icon(Icons.terminal_rounded, size: 17),
                      label: Text(
                        '내장 콘솔로 전환',
                        style: DeckText.body(
                          13.5,
                          color: Colors.white,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _commandBox(String cmd) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF070C18),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SelectableText(
              cmd,
              style: DeckText.mono(13, color: const Color(0xFFE2E8F0)),
            ),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () => _copyCommand(cmd),
            icon: Icon(
              _copiedCmd ? Icons.check_rounded : Icons.copy_rounded,
              size: 15,
              color: const Color(0xFF38BDF8),
            ),
            label: Text(
              _copiedCmd ? '복사됨' : '명령어 복사',
              style: DeckText.body(
                12.5,
                color: const Color(0xFF7DD3FC),
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBuiltinConsolePane() {
    return ListenableBuilder(
      listenable: widget.runtime,
      builder: (context, _) {
        return Row(
          children: [
            // Left: Official adk-web Inspector (`Events` / `Trace` / `State` / `사용법`).
            Expanded(
              flex: 43,
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF0B1222),
                  border: Border(right: BorderSide(color: Color(0xFF1E293B))),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      color: const Color(0xFF111B33),
                      child: Text(
                        'dart pub global activate adk  ·  adk create my_agent  ·  adk web --port 8000 .',
                        style: DeckText.mono(
                          12.5,
                          color: const Color(0xFF34D399),
                          weight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                      child: Row(
                        children: [
                          for (final (idx, label) in const [
                            (0, 'Events'),
                            (1, 'Trace'),
                            (2, 'State'),
                            (3, '사용법'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => setState(() => _inspectorTab = idx),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _inspectorTab == idx
                                        ? DeckPalette.cyan.withValues(alpha: 0.22)
                                        : const Color(0xFF131D33),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _inspectorTab == idx
                                          ? DeckPalette.cyan
                                          : const Color(0xFF28354E),
                                    ),
                                  ),
                                  child: Text(
                                    label,
                                    style: DeckText.body(
                                      13.5,
                                      color: _inspectorTab == idx
                                          ? Colors.white
                                          : const Color(0xFF94A3B8),
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
                        child: _buildInspectorBody(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Right: adk-web Chat & Streaming Output Console.
            Expanded(
              flex: 57,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xFF0E1629),
                      border: Border(
                        bottom: BorderSide(color: Color(0xFF1E293B)),
                      ),
                    ),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _chip('app: my_agent', const Color(0xFF38BDF8)),
                        _chip('session: orbital_s1', const Color(0xFF34D399)),
                        for (final (label, prompt) in _presets)
                          ActionChip(
                            label: Text(
                              label,
                              style: DeckText.body(
                                13,
                                color: Colors.white,
                                weight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: const Color(0xFF1E293B),
                            side: const BorderSide(color: Color(0xFF334155)),
                            onPressed: () => _sendPrompt(prompt),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.runtime.activeUserPrompt.isNotEmpty)
                            Align(
                              alignment: Alignment.centerRight,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1D4ED8),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  widget.runtime.activeUserPrompt,
                                  style: DeckText.body(
                                    15,
                                    color: Colors.white,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          if (widget.runtime.streamedAnswer.isEmpty)
                            Text(
                              '우측 상단 프리셋을 누르거나 아래 입력창에 질문을 입력하면 adk_dart 실행 스트림과 Events / Trace / State가 실시간으로 채워집니다.',
                              style: DeckText.body(
                                14.5,
                                color: const Color(0xFF94A3B8),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: AdkMarkdownView(
                                markdown: widget.runtime.streamedAnswer,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    decoration: const BoxDecoration(
                      color: Color(0xFF0B1120),
                      border: Border(top: BorderSide(color: Color(0xFF1E293B))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _promptCtrl,
                            focusNode: widget.inputFocusNode,
                            style: DeckText.body(14.5, color: Colors.white),
                            onSubmitted: (_) => _sendPrompt(),
                            decoration: InputDecoration(
                              hintText: 'my_agent에게 메시지 보내기 (adk web /run_sse 시뮬레이션)...',
                              hintStyle: DeckText.body(
                                14,
                                color: const Color(0xFF64748B),
                              ),
                              isDense: true,
                              filled: true,
                              fillColor: const Color(0xFF111827),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          onPressed: () => _sendPrompt(),
                          style: FilledButton.styleFrom(
                            backgroundColor: DeckPalette.cyan,
                            foregroundColor: const Color(0xFF0F172A),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          icon: const Icon(Icons.send_rounded, size: 17),
                          label: Text(
                            '전송',
                            style: DeckText.body(
                              14,
                              color: const Color(0xFF0F172A),
                              weight: FontWeight.w800,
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
        );
      },
    );
  }

  Widget _buildInspectorBody() {
    final traces = widget.runtime.traces;
    switch (_inspectorTab) {
      case 0:
        if (traces.isEmpty) {
          return Text(
            '대기 중: 실행이 시작되면 adk web Events 스트림이 여기에 표시됩니다.',
            style: DeckText.body(14, color: const Color(0xFF94A3B8)),
          );
        }
        return Column(
          children: [
            for (final t in traces)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF131D33),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF233252)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          t.author,
                          style: DeckText.mono(
                            13,
                            color: const Color(0xFF38BDF8),
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            t.kind,
                            style: DeckText.mono(
                              12,
                              color: const Color(0xFF34D399),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      t.summary,
                      style: DeckText.body(13.5, color: const Color(0xFFE2E8F0)),
                    ),
                  ],
                ),
              ),
          ],
        );
      case 1:
        const spans = <(String name, double widthFactor, Color color, String ms)>[
          ('invocation (adk web /run_sse)', 0.96, Color(0xFF38BDF8), '410ms'),
          ('llm_request (Gemini / LiteLlm)', 0.62, Color(0xFF818CF8), '245ms'),
          ('function_tool (get_session_info)', 0.34, Color(0xFF34D399), '68ms'),
          ('final_response (Stream<Event>)', 0.48, Color(0xFFFBBF24), '97ms'),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (name, wf, color, ms) in spans)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          name,
                          style: DeckText.mono(13, color: Colors.white),
                        ),
                        Text(
                          ms,
                          style: DeckText.mono(12.5, color: color),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    FractionallySizedBox(
                      widthFactor: wf,
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      case 2:
        final stateJson = const JsonEncoder.withIndent('  ').convert(
          <String, Object?>{
            'appName': 'my_agent',
            'userId': 'u1',
            'sessionId': 'orbital_s1',
            'provider': widget.runtime.provider.name,
            'model': widget.runtime.provider == LiveModelProvider.localOpenAi
                ? widget.runtime.localModel
                : widget.runtime.model,
            'eventsCount': traces.length,
            'lastPrompt': widget.runtime.activeUserPrompt,
          },
        );
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF070C18),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF1E293B)),
          ),
          child: SelectableText(
            stateJson,
            style: DeckText.mono(13.5, color: const Color(0xFF7DD3FC)),
          ),
        );
      default:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF070C18),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF1E293B)),
          ),
          child: SelectableText(
            '''// 1) 터미널에서 CLI 설치 및 프로젝트 생성
dart pub global activate adk
adk create my_agent && cd my_agent && dart pub get
adk web --port 8000 .

// 2) agent.dart (adk 2026.12.11 브리지 자동 인식)
final rootAgent = Agent(
  name: 'my_agent',
  model: Gemini(model: 'gemini-4-hydrogen'),
  instruction: 'DevFest 2026 인천 참가자 도우미',
);''',
            style: DeckText.mono(13, color: const Color(0xFFE2E8F0), height: 1.45),
          ),
        );
    }
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: DeckText.mono(12.5, color: color, weight: FontWeight.w700),
      ),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({
    required this.useNative,
    required this.onSelectNative,
  });

  final bool useNative;
  final ValueChanged<bool> onSelectNative;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn('실제 adk web', useNative, () => onSelectNative(true)),
          _btn('내장 콘솔', !useNative, () => onSelectNative(false)),
        ],
      ),
    );
  }

  Widget _btn(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: active ? DeckPalette.cyan.withValues(alpha: 0.24) : null,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: DeckText.body(
            12.5,
            color: active ? Colors.white : const Color(0xFF94A3B8),
            weight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
