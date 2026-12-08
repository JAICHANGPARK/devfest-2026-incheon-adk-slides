import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'presenter_companion_server.dart';
import 'speaker_notes.dart';
import 'talk_controller.dart';

/// Desktop (`dart:io`) local loopback HTTP + SSE server for dual-monitor
/// presenter notes.
class PlatformPresenterCompanionServer extends ChangeNotifier
    implements PresenterCompanionServer {
  /// Creates a companion server bound to [talk].
  PlatformPresenterCompanionServer(this.talk, {this.preferredPort = 4848}) {
    talk.addListener(_onTalkChanged);
  }

  /// Slide deck controller observed for live state and remote commands.
  final TalkController talk;

  /// Preferred loopback port (falls back to ephemeral port `0` if busy).
  final int preferredPort;

  HttpServer? _server;
  final Set<HttpResponse> _sseClients = <HttpResponse>{};
  String? _lastError;
  bool _disposed = false;
  int _lastSentBeat = -1;
  bool _lastSentOverview = false;
  bool _lastSentBlank = false;

  @override
  bool get isSupported => true;

  @override
  bool get isRunning => _server != null;

  @override
  String? get url =>
      _server == null ? null : 'http://127.0.0.1:${_server!.port}';

  @override
  int get clientCount => _sseClients.length;

  @override
  String? get lastError => _lastError;

  @override
  Future<void> start() async {
    if (_disposed || _server != null) return;
    _lastError = null;
    try {
      try {
        _server = await HttpServer.bind(
          InternetAddress.loopbackIPv4,
          preferredPort,
        );
      } on SocketException {
        _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      }
      _server!.listen(
        _handleRequest,
        onError: (Object err) {
          _lastError = '$err';
          notifyListeners();
        },
      );
      _lastSentBeat = talk.globalBeatIndex;
      _lastSentOverview = talk.isOverview;
      _lastSentBlank = talk.isBlank;
      notifyListeners();
    } catch (e) {
      _lastError = '$e';
      _server = null;
      notifyListeners();
    }
  }

  @override
  Future<void> stop() async {
    for (final client in List<HttpResponse>.from(_sseClients)) {
      try {
        await client.close();
      } catch (_) {}
    }
    _sseClients.clear();
    final srv = _server;
    _server = null;
    if (srv != null) {
      await srv.close(force: true);
    }
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    talk.removeListener(_onTalkChanged);
    unawaited(stop());
    super.dispose();
  }

  void _onTalkChanged() {
    if (_server == null || _sseClients.isEmpty) return;
    final beat = talk.globalBeatIndex;
    final overview = talk.isOverview;
    final blank = talk.isBlank;
    if (beat == _lastSentBeat &&
        overview == _lastSentOverview &&
        blank == _lastSentBlank) {
      return;
    }
    _lastSentBeat = beat;
    _lastSentOverview = overview;
    _lastSentBlank = blank;
    _broadcastState();
  }

  Map<String, dynamic> _buildSnapshot() {
    final idx = talk.globalBeatIndex;
    final total = talk.totalBeats;
    final current = speakerNoteForIndex(idx);
    final next = idx + 1 < kSpeakerNotes.length
        ? kSpeakerNotes[idx + 1]
        : null;
    return <String, dynamic>{
      'page': idx + 1,
      'total': total,
      'sectionNumber': talk.section.number,
      'sectionTitle': talk.section.title,
      'isOverview': talk.isOverview,
      'isBlank': talk.isBlank,
      'note': current.toJson(),
      'nextNote': next?.toJson(),
      'checklist': kPreTalkChecklist,
      'qa': kExpectedQa.map((q) => q.toJson()).toList(growable: false),
    };
  }

  void _broadcastState() {
    if (_sseClients.isEmpty) return;
    final payload = 'data: ${jsonEncode(_buildSnapshot())}\n\n';
    final dead = <HttpResponse>[];
    for (final client in _sseClients) {
      try {
        client.write(payload);
      } catch (_) {
        dead.add(client);
      }
    }
    if (dead.isNotEmpty) {
      for (final d in dead) {
        _sseClients.remove(d);
      }
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final path = request.uri.path;
    final method = request.method;

    try {
      if (method == 'GET' && path == '/') {
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.html
          ..headers.set('Cache-Control', 'no-store')
          ..write(_presenterHtml);
        await request.response.close();
        return;
      }

      if (method == 'GET' && path == '/api/state') {
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..headers.set('Cache-Control', 'no-store')
          ..write(jsonEncode(_buildSnapshot()));
        await request.response.close();
        return;
      }

      if (method == 'GET' && path == '/events') {
        final res = request.response;
        res.statusCode = HttpStatus.ok;
        res.headers.set('Content-Type', 'text/event-stream; charset=utf-8');
        res.headers.set('Cache-Control', 'no-cache');
        res.headers.set('Connection', 'keep-alive');
        res.bufferOutput = false;
        _sseClients.add(res);
        res.write('data: ${jsonEncode(_buildSnapshot())}\n\n');
        if (!_disposed) notifyListeners();
        unawaited(
          res.done.whenComplete(() {
            _sseClients.remove(res);
            if (!_disposed) notifyListeners();
          }),
        );
        return;
      }

      if (method == 'POST' && path == '/api/action') {
        final body = await utf8.decoder.bind(request).join();
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) {
          final action = decoded['action'] as String?;
          switch (action) {
            case 'next':
              talk.next();
            case 'back':
              talk.back();
            case 'overview':
              talk.toggleOverview();
            case 'blank':
              talk.toggleBlank();
            case 'jump':
              final page = decoded['page'];
              if (page is int) {
                talk.jumpToGlobalBeat(page - 1);
              }
            default:
              request.response
                ..statusCode = HttpStatus.badRequest
                ..headers.contentType = ContentType.json
                ..write(jsonEncode(<String, String>{'error': 'Unknown action'}));
              await request.response.close();
              return;
          }
        }
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(_buildSnapshot()));
        await request.response.close();
        return;
      }

      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
    } catch (_) {
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } catch (_) {}
    }
  }
}

const String _presenterHtml = r'''<!DOCTYPE html>
<html lang="ko">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>발표자 노트 · ADK Dart DevFest 2026 인천</title>
  <style>
    :root {
      --bg: #0b1220;
      --panel: #111a2e;
      --card: #16223b;
      --line: rgba(148, 163, 184, 0.2);
      --ink: #f8fafc;
      --dim: #94a3b8;
      --cyan: #38bdf8;
      --emerald: #34d399;
      --amber: #fbbf24;
      --coral: #fb7185;
      --script-size: 20px;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: -apple-system, BlinkMacSystemFont, "Apple SD Gothic Neo", "Noto Sans KR", sans-serif;
      background: var(--bg);
      color: var(--ink);
      min-height: 100vh;
      display: flex;
      flex-direction: column;
    }
    header {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      gap: 12px;
      padding: 14px 20px;
      background: var(--panel);
      border-bottom: 1px solid var(--line);
      position: sticky;
      top: 0;
      z-index: 10;
    }
    .badge {
      padding: 4px 10px;
      border-radius: 999px;
      font-size: 13px;
      font-weight: 700;
      background: rgba(56, 189, 248, 0.16);
      color: var(--cyan);
      border: 1px solid rgba(56, 189, 248, 0.35);
    }
    .dur {
      padding: 4px 10px;
      border-radius: 999px;
      font-size: 13px;
      font-weight: 600;
      background: rgba(251, 191, 36, 0.14);
      color: var(--amber);
      border: 1px solid rgba(251, 191, 36, 0.3);
    }
    .spacer { flex: 1; }
    .timer {
      font-variant-numeric: tabular-nums;
      font-size: 18px;
      font-weight: 700;
      color: var(--emerald);
      margin-right: 4px;
    }
    .timer.warn { color: var(--amber); }
    .timer.over { color: var(--coral); }
    button {
      background: var(--card);
      color: var(--ink);
      border: 1px solid var(--line);
      border-radius: 8px;
      padding: 6px 12px;
      font-size: 13px;
      font-weight: 600;
      cursor: pointer;
    }
    button:hover { border-color: var(--cyan); }
    button.primary {
      background: rgba(56, 189, 248, 0.2);
      border-color: rgba(56, 189, 248, 0.45);
      color: var(--cyan);
    }
    button.active {
      background: var(--cyan);
      color: #08101e;
      border-color: var(--cyan);
    }
    main {
      flex: 1;
      max-width: 1120px;
      width: 100%;
      margin: 0 auto;
      padding: 20px;
      display: flex;
      flex-direction: column;
      gap: 16px;
    }
    .tabs { display: flex; gap: 8px; }
    .card {
      background: var(--panel);
      border: 1px solid var(--line);
      border-radius: 14px;
      padding: 18px 20px;
    }
    .sec { color: var(--cyan); font-size: 13px; font-weight: 700; margin-bottom: 6px; }
    h1 { margin: 0 0 12px 0; font-size: 24px; line-height: 1.3; }
    .cue {
      background: rgba(56, 189, 248, 0.08);
      border-left: 3px solid var(--cyan);
      padding: 10px 14px;
      border-radius: 8px;
      font-size: 15px;
      line-height: 1.5;
      color: #e2e8f0;
      margin-bottom: 12px;
    }
    .tip {
      background: rgba(52, 211, 153, 0.1);
      border-left: 3px solid var(--emerald);
      padding: 10px 14px;
      border-radius: 8px;
      font-size: 14px;
      line-height: 1.5;
      color: #d1fae5;
      margin-bottom: 12px;
    }
    .script {
      font-size: var(--script-size);
      line-height: 1.72;
      white-space: pre-wrap;
      color: #f8fafc;
    }
    .next-card {
      background: var(--card);
      border: 1px solid var(--line);
      border-radius: 12px;
      padding: 14px 18px;
    }
    .next-label { font-size: 12px; font-weight: 700; color: var(--dim); margin-bottom: 4px; }
    .next-title { font-size: 16px; font-weight: 700; margin-bottom: 4px; }
    .next-cue { font-size: 13.5px; color: var(--dim); line-height: 1.45; }
    .qa-item {
      background: var(--card);
      border: 1px solid var(--line);
      border-radius: 10px;
      padding: 14px 16px;
      margin-bottom: 10px;
    }
    .qa-q { font-weight: 700; color: var(--cyan); margin-bottom: 6px; font-size: 15px; }
    .qa-a { color: #e2e8f0; font-size: 14.5px; line-height: 1.55; }
    .check-row {
      display: flex;
      gap: 10px;
      align-items: flex-start;
      padding: 8px 0;
      border-bottom: 1px solid var(--line);
      font-size: 14.5px;
      line-height: 1.5;
    }
    .check-row:last-child { border-bottom: none; }
    .hidden { display: none; }
  </style>
</head>
<body>
  <header>
    <span class="badge" id="pageBadge">1 / 77</span>
    <span class="dur" id="durBadge">20초</span>
    <button onclick="sendAction('back')">← 이전</button>
    <button class="primary" onclick="sendAction('next')">다음 →</button>
    <button onclick="sendAction('overview')">전체 맵 (O)</button>
    <button onclick="sendAction('blank')">블랙아웃 (B)</button>
    <div class="spacer"></div>
    <span class="timer" id="timerText">00:00 / 40:00</span>
    <button id="timerToggle" onclick="toggleTimer()">시작</button>
    <button onclick="resetTimer()">리셋</button>
    <button onclick="changeFont(-2)">A-</button>
    <button onclick="changeFont(2)">A+</button>
  </header>

  <main>
    <div class="tabs">
      <button id="tabNoteBtn" class="active" onclick="switchTab('note')">현재 슬라이드 노트</button>
      <button id="tabQaBtn" onclick="switchTab('qa')">체크리스트 · 예상 Q&amp;A Top 6</button>
    </div>

    <section id="noteView">
      <div class="card">
        <div class="sec" id="secLabel">00 시작하며</div>
        <h1 id="noteTitle">-</h1>
        <div class="cue" id="noteCue">-</div>
        <div class="tip hidden" id="noteTip"></div>
        <div class="script" id="noteScript">-</div>
      </div>

      <div class="next-card" style="margin-top: 14px;">
        <div class="next-label" id="nextLabel">다음 슬라이드</div>
        <div class="next-title" id="nextTitle">-</div>
        <div class="next-cue" id="nextCue">-</div>
      </div>
    </section>

    <section id="qaView" class="hidden">
      <div class="card" style="margin-bottom: 14px;">
        <div class="sec">발표 전 1분 사전 체크리스트</div>
        <div id="checklistBox"></div>
      </div>
      <div class="card">
        <div class="sec">예상 Q&amp;A Top 5</div>
        <div id="qaBox"></div>
      </div>
    </section>
  </main>

  <script>
    let fontSize = 20;
    let timerRunning = false;
    let elapsedSec = 0;
    let lastChecklistCount = -1;

    function changeFont(delta) {
      fontSize = Math.max(14, Math.min(30, fontSize + delta));
      document.documentElement.style.setProperty('--script-size', fontSize + 'px');
    }

    function switchTab(tab) {
      const isNote = tab === 'note';
      document.getElementById('noteView').classList.toggle('hidden', !isNote);
      document.getElementById('qaView').classList.toggle('hidden', isNote);
      document.getElementById('tabNoteBtn').classList.toggle('active', isNote);
      document.getElementById('tabQaBtn').classList.toggle('active', !isNote);
    }

    function renderTimer() {
      const m = String(Math.floor(elapsedSec / 60)).padStart(2, '0');
      const s = String(elapsedSec % 60).padStart(2, '0');
      const el = document.getElementById('timerText');
      el.textContent = m + ':' + s + ' / 40:00';
      el.classList.toggle('warn', elapsedSec >= 33 * 60 && elapsedSec < 38 * 60);
      el.classList.toggle('over', elapsedSec >= 38 * 60);
    }

    function toggleTimer() {
      timerRunning = !timerRunning;
      document.getElementById('timerToggle').textContent = timerRunning ? '일시정지' : '시작';
    }

    function resetTimer() {
      timerRunning = false;
      elapsedSec = 0;
      document.getElementById('timerToggle').textContent = '시작';
      renderTimer();
    }

    setInterval(() => {
      if (timerRunning) {
        elapsedSec++;
        renderTimer();
      }
    }, 1000);

    async function sendAction(action) {
      try {
        const res = await fetch('/api/action', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ action })
        });
        if (res.ok) applyState(await res.json());
      } catch (_) {}
    }

    function applyState(state) {
      if (!state || !state.note) return;
      document.getElementById('pageBadge').textContent = state.page + ' / ' + state.total;
      document.getElementById('durBadge').textContent = state.note.durationLabel || '';
      document.getElementById('secLabel').textContent = state.note.sectionLabel || '';
      document.getElementById('noteTitle').textContent = state.note.title || '';
      document.getElementById('noteCue').textContent = '화면/동작: ' + (state.note.cue || '');
      const tipEl = document.getElementById('noteTip');
      if (state.note.demoTip) {
        tipEl.textContent = '데모 팁: ' + state.note.demoTip;
        tipEl.classList.remove('hidden');
      } else {
        tipEl.classList.add('hidden');
      }
      document.getElementById('noteScript').textContent = state.note.script || '';

      if (state.nextNote) {
        document.getElementById('nextLabel').textContent =
          '다음 슬라이드 (' + state.nextNote.page + ' / ' + state.total + ')';
        document.getElementById('nextTitle').textContent = state.nextNote.title;
        document.getElementById('nextCue').textContent = state.nextNote.cue;
      } else {
        document.getElementById('nextLabel').textContent = '마지막 슬라이드';
        document.getElementById('nextTitle').textContent = '발표 종료';
        document.getElementById('nextCue').textContent = 'Q&A 마무리 후 감사 인사로 종료합니다.';
      }

      if (lastChecklistCount !== (state.checklist || []).length) {
        lastChecklistCount = (state.checklist || []).length;
        const cBox = document.getElementById('checklistBox');
        cBox.innerHTML = '';
        (state.checklist || []).forEach((item) => {
          const row = document.createElement('label');
          row.className = 'check-row';
          const cb = document.createElement('input');
          cb.type = 'checkbox';
          const span = document.createElement('span');
          span.textContent = item;
          row.appendChild(cb);
          row.appendChild(span);
          cBox.appendChild(row);
        });

        const qBox = document.getElementById('qaBox');
        qBox.innerHTML = '';
        (state.qa || []).forEach((item) => {
          const wrap = document.createElement('div');
          wrap.className = 'qa-item';
          const q = document.createElement('div');
          q.className = 'qa-q';
          q.textContent = item.question;
          const a = document.createElement('div');
          a.className = 'qa-a';
          a.textContent = item.answer;
          wrap.appendChild(q);
          wrap.appendChild(a);
          qBox.appendChild(wrap);
        });
      }
    }

    function connectEvents() {
      const es = new EventSource('/events');
      es.onmessage = (ev) => {
        try { applyState(JSON.parse(ev.data)); } catch (_) {}
      };
      es.onerror = () => {
        es.close();
        setTimeout(connectEvents, 1500);
      };
    }

    document.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowRight' || e.key === ' ' || e.key === 'PageDown') {
        e.preventDefault();
        sendAction('next');
      } else if (e.key === 'ArrowLeft' || e.key === 'Backspace' || e.key === 'PageUp') {
        e.preventDefault();
        sendAction('back');
      }
    });

    fetch('/api/state').then((r) => r.json()).then(applyState).catch(() => {});
    connectEvents();
  </script>
</body>
</html>
''';
