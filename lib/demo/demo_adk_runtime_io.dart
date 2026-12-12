import 'dart:async';
import 'dart:convert';
import 'dart:io' show Directory, File, Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_adk/flutter_adk.dart';
import 'package:http/http.dart' as http;

import 'demo_adk_runtime_types.dart';
import 'demo_scenarios.dart';
import 'devfest_timetable_catalog.dart';
import 'offline_prompt_router.dart';
import 'weather_tool.dart';
import 'web_search_tool.dart';

/// Parses `.env` / `.env.local` key-value pairs for presentation API keys.
///
/// Strips optional `export ` prefixes, surrounding quotes, and ignores
/// comments or placeholder `YOUR_API_KEY` entries.
Map<String, String> parsePresentationDotEnv(String content) {
  final result = <String, String>{};
  for (final rawLine in content.split('\n')) {
    var line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    if (line.startsWith('export ')) {
      line = line.substring('export '.length).trim();
    }
    final eq = line.indexOf('=');
    if (eq <= 0) continue;
    final key = line.substring(0, eq).trim();
    var value = line.substring(eq + 1).trim();
    if (value.length >= 2 &&
        ((value.startsWith('"') && value.endsWith('"')) ||
            (value.startsWith("'") && value.endsWith("'")))) {
      value = value.substring(1, value.length - 1);
    }
    value = value.trim();
    if (key.isEmpty ||
        value.isEmpty ||
        value == 'YOUR_API_KEY' ||
        value.contains('YOUR_API_KEY')) {
      continue;
    }
    result[key] = value;
  }
  return result;
}

/// Offline-safe streaming [BaseLlm] tailored to each Dash agent role so every
/// `adk_dart` runner pattern (`Agent`, `SequentialAgent`, `ParallelAgent`,
/// `LoopAgent`, `FunctionTool`) executes genuinely inside the slides.
class RoleShowcaseLlm extends BaseLlm {
  RoleShowcaseLlm({
    required this.roleId,
    this.toolToCall,
    this.toolArgs = const <String, Object?>{},
    this.thoughtText,
    this.responseText,
    this.chunkDelay = const Duration(milliseconds: 28),
  }) : super(model: 'adk-dash-$roleId');

  final String roleId;
  final String? toolToCall;
  final Map<String, Object?> toolArgs;
  final String? thoughtText;
  final String? responseText;
  final Duration chunkDelay;

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    final FunctionResponse? latestToolResult = _findLatestToolResponse(request);
    if (latestToolResult == null && toolToCall != null) {
      yield LlmResponse(
        content: Content(
          role: 'model',
          parts: [
            Part.text(
              thoughtText ?? '[$roleId] 요청을 분석하고 $toolToCall 툴을 호출합니다.',
              thought: true,
            ),
          ],
        ),
        partial: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 110));

      yield LlmResponse(
        content: Content(
          role: 'model',
          parts: [
            Part.fromFunctionCall(
              name: toolToCall!,
              args: toolArgs,
              id: 'call_${roleId}_${DateTime.now().millisecondsSinceEpoch}',
            ),
          ],
        ),
        partial: false,
      );
      return;
    }

    if (thoughtText != null && latestToolResult == null) {
      yield LlmResponse(
        content: Content(
          role: 'model',
          parts: [Part.text(thoughtText!, thought: true)],
        ),
        partial: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 90));
    }

    final text = latestToolResult != null
        ? formatToolResultMarkdown(latestToolResult.name, latestToolResult.response)
        : (responseText ?? '### `$roleId` 완료\n작업을 정상적으로 완료했습니다.');

    final chunks = _splitChunks(text, 14);
    for (var i = 0; i < chunks.length; i++) {
      final isLast = i == chunks.length - 1;
      yield LlmResponse(
        content: Content.modelText(chunks[i]),
        partial: !isLast,
        turnComplete: isLast,
      );
      if (!isLast) {
        await Future<void>.delayed(chunkDelay);
      }
    }
  }

  static FunctionResponse? _findLatestToolResponse(LlmRequest request) {
    if (request.contents.isEmpty) return null;
    for (final p in request.contents.last.parts) {
      if (p.functionResponse != null) return p.functionResponse;
    }
    return null;
  }

  static List<String> _splitChunks(String text, int size) {
    final out = <String>[];
    for (var i = 0; i < text.length; i += size) {
      final end = (i + size < text.length) ? i + size : text.length;
      out.add(text.substring(i, end));
    }
    return out.isEmpty ? <String>[text] : out;
  }
}

Stream<T> _streamWithHardTimeout<T>(Stream<T> source, Duration timeout) {
  final controller = StreamController<T>();
  Timer? timer;
  StreamSubscription<T>? sub;

  void resetTimer() {
    timer?.cancel();
    timer = Timer(timeout, () {
      if (!controller.isClosed) {
        controller.addError(TimeoutException('Stream timed out', timeout));
        unawaited(controller.close());
      }
      final currentSub = sub;
      if (currentSub != null) {
        unawaited(currentSub.cancel());
      }
    });
  }

  controller.onListen = () {
    resetTimer();
    sub = source.listen(
      (event) {
        if (!controller.isClosed) {
          resetTimer();
          controller.add(event);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        timer?.cancel();
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      },
      onDone: () {
        timer?.cancel();
        if (!controller.isClosed) {
          unawaited(controller.close());
        }
      },
      cancelOnError: false,
    );
  };

  controller.onCancel = () {
    timer?.cancel();
    final currentSub = sub;
    if (currentSub != null) {
      unawaited(currentSub.cancel());
    }
  };

  return controller.stream;
}

/// Resilient [BaseLlm] wrapper that streams from [primary] up to [timeout]
/// and transparently falls back to [fallback] on slow network or API errors.
class FallbackLlm extends BaseLlm {
  FallbackLlm({
    required this.primary,
    required this.fallback,
    required this.timeout,
    this.onFallback,
    this.onSearchBypass,
  }) : super(model: primary.model);

  final BaseLlm primary;
  final BaseLlm fallback;
  final Duration timeout;
  final void Function(String reason)? onFallback;
  final void Function(String reason)? onSearchBypass;

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    Object? firstError;
    try {
      await for (final LlmResponse chunk in _streamWithHardTimeout(
        primary.generateContent(request, stream: stream),
        timeout,
      )) {
        yield chunk;
      }
      return;
    } catch (error) {
      firstError = error;
    }

    if (_hasGoogleSearchTool(request)) {
      onSearchBypass?.call(summarizeRuntimeError(firstError, timeout));
      try {
        await for (final LlmResponse chunk in _streamWithHardTimeout(
          primary.generateContent(
            _stripGoogleSearchTools(request),
            stream: stream,
          ),
          timeout,
        )) {
          yield chunk;
        }
        return;
      } catch (retryError) {
        firstError = retryError;
      }
    }

    onFallback?.call(summarizeRuntimeError(firstError, timeout));
    yield* fallback.generateContent(request, stream: stream);
  }

  static bool _hasGoogleSearchTool(LlmRequest request) {
    final List<ToolDeclaration>? tools = request.config.tools;
    if (tools == null) return false;
    return tools.any(
      (t) => t.googleSearch != null || t.googleSearchRetrieval != null,
    );
  }

  static LlmRequest _stripGoogleSearchTools(LlmRequest request) {
    final List<ToolDeclaration>? tools = request.config.tools;
    final List<ToolDeclaration> remaining = <ToolDeclaration>[];
    if (tools != null) {
      for (final ToolDeclaration t in tools) {
        final stripped = t.copyWith(
          googleSearch: null,
          googleSearchRetrieval: null,
        );
        final hasOtherTool =
            stripped.functionDeclarations.isNotEmpty ||
            stripped.urlContext != null ||
            stripped.codeExecution != null ||
            stripped.googleMaps != null ||
            stripped.enterpriseWebSearch != null ||
            stripped.retrieval != null ||
            stripped.computerUse != null;
        if (hasOtherTool) {
          remaining.add(stripped);
        }
      }
    }
    final nextToolsDict = Map<String, BaseTool>.of(request.toolsDict)
      ..remove('google_search');
    return LlmRequest(
      model: request.model,
      contents: List<Content>.from(request.contents),
      config: request.config.copyWith(
        tools: remaining.isEmpty ? null : remaining,
      ),
      liveConnectConfig: request.liveConnectConfig.copyWith(),
      toolsDict: nextToolsDict,
      cacheConfig: request.cacheConfig,
      cacheMetadata: request.cacheMetadata,
      cacheableContentsTokenCount: request.cacheableContentsTokenCount,
      previousInteractionId: request.previousInteractionId,
      isManagedAgent: request.isManagedAgent,
      serviceTier: request.serviceTier,
    );
  }
}

/// Real `adk_dart` / `flutter_adk` multi-scenario runtime embedded inside the
/// 3D presentation, pulsing matching 3D Dash agents on every [Event].
class DemoAdkRuntime extends ChangeNotifier {
  DemoAdkRuntime({
    String initialApiKey = const String.fromEnvironment('GEMINI_API_KEY'),
    String initialModel = const String.fromEnvironment(
      'GEMINI_MODEL',
      defaultValue: kDefaultGeminiModel,
    ),
    String initialMcpUrl = '',
    LiveModelProvider? initialProvider,
    String? initialLocalBaseUrl,
    String? initialLocalModel,
    String initialLocalApiKey = 'lm-studio',
    this._autoFallback = true,
    this._liveTimeout = kDefaultLiveTimeout,
    bool readProcessEnv = true,
    this._liveLlmBuilder,
    this.onAgentPulse,
  }) : _apiKey = _resolveInitialApiKey(initialApiKey, readProcessEnv),
       _model = _resolveInitialModel(initialModel, readProcessEnv),
       _mcpUrl = initialMcpUrl.trim(),
       _provider = _resolveInitialProvider(initialProvider, readProcessEnv),
       _localBaseUrl = _resolveInitialLocalBaseUrl(
         initialLocalBaseUrl,
         readProcessEnv,
       ),
       _localModel = _resolveInitialLocalModel(
         initialLocalModel,
         readProcessEnv,
       ),
       _localApiKey = initialLocalApiKey.trim().isEmpty
           ? 'lm-studio'
           : initialLocalApiKey.trim(),
       _allowLocalScenarioAutoConnect = readProcessEnv;

  static String _resolveInitialApiKey(
    String compileTimeKey,
    bool readProcessEnv,
  ) {
    final trimmed = compileTimeKey.trim();
    if (_isUsableSecretValue(trimmed)) return trimmed;
    if (!readProcessEnv) return '';

    final localOverride = _readDotEnvFile('.env.local');
    for (final key in const <String>['GEMINI_API_KEY', 'GOOGLE_API_KEY']) {
      final value = (localOverride[key] ?? '').trim();
      if (_isUsableSecretValue(value)) return value;
    }

    final envCandidates = <String?>[
      Platform.environment['GEMINI_API_KEY'],
      Platform.environment['GOOGLE_API_KEY'],
    ];
    for (final candidate in envCandidates) {
      final value = (candidate ?? '').trim();
      if (_isUsableSecretValue(value)) return value;
    }

    final dotEnv = _readDotEnvFile('.env');
    for (final key in const <String>['GEMINI_API_KEY', 'GOOGLE_API_KEY']) {
      final value = (dotEnv[key] ?? '').trim();
      if (_isUsableSecretValue(value)) return value;
    }
    return '';
  }

  static String _resolveInitialModel(
    String compileTimeModel,
    bool readProcessEnv,
  ) {
    final hasCompileTimeOverride =
        const String.fromEnvironment('GEMINI_MODEL').isNotEmpty;
    if (!hasCompileTimeOverride && readProcessEnv) {
      final localModel = (_readDotEnvFile('.env.local')['GEMINI_MODEL'] ?? '')
          .trim();
      if (localModel.isNotEmpty) return localModel;
      final envModel = (Platform.environment['GEMINI_MODEL'] ?? '').trim();
      if (envModel.isNotEmpty) return envModel;
      final dotEnvModel = (_readDotEnvFile('.env')['GEMINI_MODEL'] ?? '').trim();
      if (dotEnvModel.isNotEmpty) return dotEnvModel;
    }
    final trimmed = compileTimeModel.trim();
    return trimmed.isEmpty ? kDefaultGeminiModel : trimmed;
  }

  static bool _isUsableSecretValue(String value) {
    if (value.isEmpty) return false;
    return value != 'YOUR_API_KEY' && !value.contains('YOUR_API_KEY');
  }

  static Map<String, String> _readDotEnvFile(String fileName) {
    try {
      final cwd = Directory.current.path;
      final file = File('$cwd${Platform.pathSeparator}$fileName');
      if (!file.existsSync()) return const <String, String>{};
      return parsePresentationDotEnv(file.readAsStringSync());
    } catch (_) {
      return const <String, String>{};
    }
  }

  static LiveModelProvider _resolveInitialProvider(
    LiveModelProvider? explicit,
    bool readProcessEnv,
  ) {
    if (explicit != null) return explicit;
    if (const String.fromEnvironment('LOCAL_LLM_URL').isNotEmpty) {
      return LiveModelProvider.localOpenAi;
    }
    if (readProcessEnv) {
      final lmUrl = (Platform.environment['LM_STUDIO_URL'] ?? '').trim();
      final ollamaUrl = (Platform.environment['OLLAMA_HOST'] ?? '').trim();
      if (lmUrl.isNotEmpty || ollamaUrl.isNotEmpty) {
        return LiveModelProvider.localOpenAi;
      }
    }
    return LiveModelProvider.gemini;
  }

  static String _resolveInitialLocalBaseUrl(
    String? explicit,
    bool readProcessEnv,
  ) {
    if (explicit != null) return explicit.trim();
    const compileTime = String.fromEnvironment('LOCAL_LLM_URL');
    if (compileTime.trim().isNotEmpty) return compileTime.trim();
    if (readProcessEnv) {
      final lmUrl = (Platform.environment['LM_STUDIO_URL'] ?? '').trim();
      if (lmUrl.isNotEmpty) return lmUrl;
      final ollama = (Platform.environment['OLLAMA_HOST'] ?? '').trim();
      if (ollama.isNotEmpty) {
        final normalized = ollama.endsWith('/')
            ? ollama.substring(0, ollama.length - 1)
            : ollama;
        return normalized.endsWith('/v1') ? normalized : '$normalized/v1';
      }
    }
    return kDefaultLmStudioBaseUrl;
  }

  static String _resolveInitialLocalModel(
    String? explicit,
    bool readProcessEnv,
  ) {
    if (explicit != null && explicit.trim().isNotEmpty) {
      return explicit.trim();
    }
    const compileTime = String.fromEnvironment('LOCAL_LLM_MODEL');
    if (compileTime.trim().isNotEmpty) return compileTime.trim();
    if (readProcessEnv) {
      final lmModel = (Platform.environment['LM_STUDIO_MODEL'] ?? '').trim();
      if (lmModel.isNotEmpty) return lmModel;
      final ollamaModel = (Platform.environment['OLLAMA_MODEL'] ?? '').trim();
      if (ollamaModel.isNotEmpty) return ollamaModel;
    }
    return kDefaultLocalGemmaModel;
  }

  final BaseLlm Function(String model, String apiKey)? _liveLlmBuilder;
  final void Function(String agentId)? onAgentPulse;
  final bool _allowLocalScenarioAutoConnect;

  String _apiKey;
  String _model;
  String _mcpUrl;
  LiveModelProvider _provider;
  String _localBaseUrl;
  String _localModel;
  String _localApiKey;
  bool _autoFallback;
  Duration _liveTimeout;
  bool _lastRunUsedFallback = false;
  bool _fallbackTraceLogged = false;
  String? _lastFallbackReason;
  DemoScenarioId _activeScenario = DemoScenarioId.streamSingle;
  String? _activeAgentId;
  bool _running = false;
  int _runGeneration = 0;
  StreamSubscription<Event>? _activeSubscription;
  Completer<void>? _activeRunCompleter;
  String _streamedAnswer = '';
  String? _finalAnswerAuthor;
  String _activeUserPrompt = '';
  int _inAppCounter = 0;
  final List<AdkTraceEntry> _traces = <AdkTraceEntry>[];
  InMemorySessionService _localLlmSessionService = InMemorySessionService();
  String? _localLlmSessionId;
  final List<LocalChatTurn> _localChatTurns = <LocalChatTurn>[];

  String get apiKey => _apiKey;
  String get model => _model;
  String get mcpUrl => _mcpUrl;
  LiveModelProvider get provider => _provider;
  String get localBaseUrl => _localBaseUrl;
  String get localModel => _localModel;
  String get localApiKey => _localApiKey;
  bool get autoFallback => _autoFallback;
  Duration get liveTimeout => _liveTimeout;
  bool get lastRunUsedFallback => _lastRunUsedFallback;
  String? get lastFallbackReason => _lastFallbackReason;
  bool get isLiveLocal =>
      _provider == LiveModelProvider.localOpenAi && _localBaseUrl.isNotEmpty;
  bool get isLiveGemini =>
      _provider == LiveModelProvider.gemini && _apiKey.isNotEmpty;
  DemoScenarioId get activeScenario => _activeScenario;
  String? get activeAgentId => _activeAgentId;
  bool get isRunning => _running;
  String get streamedAnswer => _streamedAnswer;
  String? get finalAnswerAuthor => _finalAnswerAuthor;
  String get activeUserPrompt => _activeUserPrompt;
  int get inAppCounter => _inAppCounter;
  List<AdkTraceEntry> get traces => List<AdkTraceEntry>.unmodifiable(_traces);
  List<LocalChatTurn> get localChatTurns =>
      List<LocalChatTurn>.unmodifiable(_localChatTurns);
  String? get localLlmSessionId => _localLlmSessionId;

  /// Clears the Slide 30 Local Gemma 4 multi-turn ADK [Session] and thread.
  void resetLocalChatSession() {
    if (_running && _activeScenario == DemoScenarioId.localLlm) {
      cancelRun(notify: false);
    }
    _localLlmSessionService = InMemorySessionService();
    _localLlmSessionId = null;
    _localChatTurns.clear();
    if (_activeScenario == DemoScenarioId.localLlm) {
      _traces.clear();
      _streamedAnswer = '';
      _activeUserPrompt = '';
      _finalAnswerAuthor = null;
      _lastRunUsedFallback = false;
      _lastFallbackReason = null;
    }
    notifyListeners();
  }

  /// Updates the live in-app Flutter counter value exposed via `get_counter_state`.
  void setInAppCounter(int count) {
    final safe = count < 0 ? 0 : count;
    if (_inAppCounter == safe) return;
    _inAppCounter = safe;
  }

  /// Updates Gemini API key, model ID, local LLM endpoint/model, MCP URL,
  /// and fallback settings.
  void configure({
    required String apiKey,
    required String mcpUrl,
    String? model,
    LiveModelProvider? provider,
    String? localBaseUrl,
    String? localModel,
    String? localApiKey,
    bool? autoFallback,
    int? timeoutSeconds,
  }) {
    _apiKey = apiKey.trim();
    _mcpUrl = mcpUrl.trim();
    if (model != null && model.trim().isNotEmpty) {
      _model = model.trim();
    }
    if (provider != null) {
      _provider = provider;
    }
    if (localBaseUrl != null) {
      _localBaseUrl = localBaseUrl.trim();
    }
    if (localModel != null && localModel.trim().isNotEmpty) {
      _localModel = localModel.trim();
    }
    if (localApiKey != null && localApiKey.trim().isNotEmpty) {
      _localApiKey = localApiKey.trim();
    }
    if (autoFallback != null) {
      _autoFallback = autoFallback;
    }
    if (timeoutSeconds != null && timeoutSeconds > 0) {
      _liveTimeout = Duration(seconds: timeoutSeconds);
    }
    notifyListeners();
  }

  /// Probes the configured OpenAI-compatible local server (`/models`) to
  /// verify reachability and discover loaded Gemma 4 models.
  Future<({bool reachable, List<String> models, String? error})>
  probeLocalServer() async {
    final base = _localBaseUrl.endsWith('/')
        ? _localBaseUrl.substring(0, _localBaseUrl.length - 1)
        : _localBaseUrl;
    if (base.isEmpty) {
      return (reachable: false, models: const <String>[], error: 'URL이 비어 있습니다');
    }
    try {
      final res = await http
          .get(
            Uri.parse('$base/models'),
            headers: _localApiKey.isNotEmpty
                ? <String, String>{'Authorization': 'Bearer $_localApiKey'}
                : const <String, String>{},
          )
          .timeout(const Duration(milliseconds: 2500));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return (
          reachable: false,
          models: const <String>[],
          error: 'HTTP ${res.statusCode}',
        );
      }
      final decoded = jsonDecode(res.body);
      final models = <String>[];
      if (decoded is Map<String, Object?>) {
        final data = decoded['data'] as List<Object?>?;
        if (data != null) {
          for (final item in data) {
            if (item is Map<String, Object?>) {
              final id = (item['id'] as String? ?? '').trim();
              if (id.isNotEmpty) models.add(id);
            }
          }
        }
      }
      return (reachable: true, models: models, error: null);
    } catch (e) {
      return (
        reachable: false,
        models: const <String>[],
        error: summarizeRuntimeError(e, const Duration(seconds: 2)),
      );
    }
  }

  /// Cancels any currently running scenario immediately so the user can
  /// edit the prompt or resend without waiting for a stalled network stream.
  void cancelRun({bool notify = true}) {
    if (!_running && _activeSubscription == null) return;
    _runGeneration += 1;
    _running = false;
    _activeAgentId = null;

    final sub = _activeSubscription;
    _activeSubscription = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }

    final completer = _activeRunCompleter;
    _activeRunCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }

    if (_localChatTurns.isNotEmpty && _localChatTurns.last.isStreaming) {
      _localChatTurns[_localChatTurns.length - 1] = _localChatTurns.last
          .copyWith(isStreaming: false);
    }

    if (notify) {
      _traces.add(
        AdkTraceEntry(
          author: 'runtime',
          kind: 'Canceled',
          summary: '사용자가 실행을 중지했습니다.',
          timestamp: DateTime.now(),
        ),
      );
      notifyListeners();
    }
  }

  @override
  void dispose() {
    cancelRun(notify: false);
    super.dispose();
  }

  /// Runs any free-form prompt on the currently selected scenario.
  Future<void> runPrompt(String prompt, {bool restartIfRunning = false}) =>
      runScenario(
        _activeScenario,
        customPrompt: prompt,
        restartIfRunning: restartIfRunning,
      );

  /// Executes [scenario] using real `adk_dart` agents or ADK 2.0 [Workflow],
  /// pulsing each matching 3D Dash in the scene as events stream in.
  Future<void> runScenario(
    DemoScenarioId scenario, {
    String? customPrompt,
    bool restartIfRunning = false,
  }) async {
    if (_running) {
      if (!restartIfRunning) return;
      cancelRun(notify: false);
    }
    final spec = DemoScenarios.of(scenario);
    final prompt = (customPrompt ?? spec.defaultPrompt).trim();
    if (prompt.isEmpty) return;

    final int runId = ++_runGeneration;
    _activeScenario = scenario;
    _activeAgentId = null;
    _running = true;
    _lastRunUsedFallback = false;
    _fallbackTraceLogged = false;
    _lastFallbackReason = null;
    _activeUserPrompt = prompt;
    _streamedAnswer = '';
    _finalAnswerAuthor = null;
    _traces
      ..clear()
      ..add(
        AdkTraceEntry(
          author: 'user',
          kind: 'UserContent',
          summary: prompt,
          timestamp: DateTime.now(),
        ),
      );
    if (scenario == DemoScenarioId.localLlm) {
      if (_localChatTurns.isNotEmpty &&
          _localChatTurns.last.isStreaming &&
          _localChatTurns.last.answer.isEmpty) {
        _localChatTurns[_localChatTurns.length - 1] = LocalChatTurn(
          userPrompt: prompt,
          isStreaming: true,
        );
      } else {
        _localChatTurns.add(LocalChatTurn(userPrompt: prompt, isStreaming: true));
      }
    }
    notifyListeners();

    try {
      if (scenario == DemoScenarioId.workflowDag) {
        await _runWorkflowDagScenario(prompt);
      } else {
        await _runAgentScenario(scenario, prompt, runId: runId);
      }
    } catch (error) {
      if (_runGeneration != runId) return;
      final bool allowFallback =
          isLiveGemini ||
          isLiveLocal ||
          (scenario == DemoScenarioId.localLlm &&
              _allowLocalScenarioAutoConnect &&
              _localBaseUrl.isNotEmpty) ||
          _mcpUrl.isNotEmpty;
      if (allowFallback &&
          _autoFallback &&
          scenario != DemoScenarioId.workflowDag) {
        _recordFallback(summarizeRuntimeError(error, _liveTimeout));
        try {
          await _runAgentScenario(
            scenario,
            prompt,
            forceOffline: true,
            runId: runId,
          );
        } catch (fallbackError) {
          if (_runGeneration == runId) {
            _appendTrace('runtime', 'Error', fallbackError.toString());
          }
        }
      } else {
        _appendTrace('runtime', 'Error', error.toString());
      }
    } finally {
      if (_runGeneration == runId) {
        if (scenario == DemoScenarioId.localLlm && _localChatTurns.isNotEmpty) {
          _localChatTurns[_localChatTurns.length - 1] = _localChatTurns.last
              .copyWith(
                answer: _streamedAnswer,
                usedFallback: _lastRunUsedFallback,
                isStreaming: false,
              );
        }
        _activeAgentId = null;
        _running = false;
        notifyListeners();
      }
    }
  }

  Future<void> _runAgentScenario(
    DemoScenarioId scenario,
    String prompt, {
    bool forceOffline = false,
    required int runId,
  }) async {
    final BaseAgent rootAgent = _buildAgentForScenario(
      scenario,
      prompt,
      forceOffline: forceOffline,
    );
    final Runner runner;
    final Session session;
    if (scenario == DemoScenarioId.localLlm) {
      runner = Runner(
        appName: 'devfest_2026_incheon_slides',
        agent: rootAgent,
        sessionService: _localLlmSessionService,
      );
      if (_localLlmSessionId == null) {
        final created = await _localLlmSessionService.createSession(
          appName: runner.appName,
          userId: 'devfest_audience',
          sessionId: 's_localLlm_${DateTime.now().millisecondsSinceEpoch}',
        );
        _localLlmSessionId = created.id;
      }
      final existing = await _localLlmSessionService.getSession(
        appName: runner.appName,
        userId: 'devfest_audience',
        sessionId: _localLlmSessionId!,
      );
      session =
          existing ??
          await _localLlmSessionService.createSession(
            appName: runner.appName,
            userId: 'devfest_audience',
            sessionId: _localLlmSessionId!,
          );
    } else {
      final inMemory = InMemoryRunner(
        agent: rootAgent,
        appName: 'devfest_2026_incheon_slides',
      );
      runner = inMemory;
      session = await inMemory.sessionService.createSession(
        appName: runner.appName,
        userId: 'devfest_audience',
        sessionId: 's_${scenario.name}_${DateTime.now().millisecondsSinceEpoch}',
      );
    }
    if (_runGeneration != runId) return;

    final Map<String, StringBuffer> agentBuffers = <String, StringBuffer>{};
    final completer = Completer<void>();
    _activeRunCompleter = completer;

    final Stream<Event> eventStream = runner.runAsync(
      userId: 'devfest_audience',
      sessionId: session.id,
      newMessage: Content.userText(prompt),
      runConfig: RunConfig(streamingMode: StreamingMode.sse),
    );

    _activeSubscription = eventStream.listen(
      (Event event) {
        if (_runGeneration != runId) return;
        _pulseAgent(event.author);
        _recordEvent(event, agentBuffers);
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!completer.isCompleted) {
          if (_runGeneration == runId) {
            completer.completeError(error, stackTrace);
          } else {
            completer.complete();
          }
        }
      },
      onDone: () {
        if (!completer.isCompleted) {
          completer.complete();
        }
      },
      cancelOnError: true,
    );

    try {
      await completer.future;
    } finally {
      if (_runGeneration == runId) {
        _activeSubscription = null;
        _activeRunCompleter = null;
      }
    }
  }

  Future<void> _runWorkflowDagScenario(String input) async {
    final FunctionNode securityCheck = node(
      (WorkflowContext _, Object? payload) async {
        _pulseAgent('security_dash');
        _appendTrace('security_dash', 'Thought', '의존성 보안·API 키 노출 점검 시작 ($payload)');
        await Future<void>.delayed(const Duration(milliseconds: 220));
        _pulseAgent('security_dash');
        _appendTrace('security_dash', 'FinalText', '보안 점검 통과 (위험 0건)');
        return '보안 통과(0건)';
      },
      name: 'security_dash',
    );

    final FunctionNode perfCheck = node(
      (WorkflowContext _, Object? payload) async {
        _pulseAgent('perf_dash');
        _appendTrace('perf_dash', 'Thought', 'WASM·60fps 프레임 타임 측정 중...');
        await Future<void>.delayed(const Duration(milliseconds: 260));
        _pulseAgent('perf_dash');
        _appendTrace('perf_dash', 'FinalText', '평균 4.2ms · 메모리 안정');
        return '성능 통과(4.2ms)';
      },
      name: 'perf_dash',
    );

    final JoinNode joinNode = JoinNode(
      name: 'join_dash',
      dependsOn: const <String>['security_dash', 'perf_dash'],
    );

    final FunctionNode approvalGate = node(
      (WorkflowContext _, Object? payload) async {
        _pulseAgent('join_dash');
        final merged = payload as Map<String, Object?>;
        _appendTrace(
          'join_dash',
          'FunctionResponse',
          '병렬 결과 취합 → ${jsonEncode(merged)}',
        );
        await Future<void>.delayed(const Duration(milliseconds: 180));

        _pulseAgent('approval_dash');
        final fallbackSummary =
            '### ADK 2.0 Workflow DAG 실행 완료\n'
            '- **security_dash**: ${merged['security_dash']}\n'
            '- **perf_dash**: ${merged['perf_dash']}\n'
            '- **approval_dash**: HITL 게이트 승인 완료, 프로덕션 배포 준비 완료';

        if (isLiveGemini || isLiveLocal) {
          final BaseLlm approvalModel = _resolvePrimaryOrFallbackLlm(
            roleId: 'approval_dash',
            scenario: DemoScenarioId.workflowDag,
            offlineFallback: RoleShowcaseLlm(
              roleId: 'approval_dash',
              thoughtText: '병렬 DAG 점검 결과를 검토하고 배포 승인 요약을 작성합니다.',
              responseText: fallbackSummary,
            ),
          );
          final Agent approvalAgent = Agent(
            name: 'approval_dash',
            model: approvalModel,
            instruction:
                '당신은 ADK 2.0 Workflow DAG의 최종 배포 승인 게이트(approval_dash)입니다. '
                '전달된 보안/성능 병렬 점검 결과를 바탕으로 한국어 Markdown 3줄 이내로 배포 승인 판정을 작성하세요.',
          );
          final InMemoryRunner runner = InMemoryRunner(
            agent: approvalAgent,
            appName: 'devfest_2026_incheon_slides',
          );
          final Session session = await runner.sessionService.createSession(
            appName: runner.appName,
            userId: 'devfest_audience',
            sessionId:
                's_workflow_approval_${DateTime.now().millisecondsSinceEpoch}',
          );
          final Map<String, StringBuffer> agentBuffers =
              <String, StringBuffer>{};
          await for (final Event event in runner.runAsync(
            userId: 'devfest_audience',
            sessionId: session.id,
            newMessage: Content.userText(
              '배포 대상: $input\n병렬 점검 결과: ${jsonEncode(merged)}\n최종 승인 리포트를 작성해 주세요.',
            ),
            runConfig: RunConfig(streamingMode: StreamingMode.sse),
          )) {
            _pulseAgent(event.author);
            _recordEvent(event, agentBuffers);
            notifyListeners();
          }
          if (_streamedAnswer.trim().isNotEmpty) {
            return _streamedAnswer;
          }
        }

        _streamedAnswer = fallbackSummary;
        _finalAnswerAuthor = 'approval_dash';
        _appendTrace('approval_dash', 'FinalText', 'HITL 승인 및 배포 게이트 통과');
        return fallbackSummary;
      },
      name: 'approval_dash',
    );

    final Workflow workflow = Workflow(
      name: 'release_audit_dag',
      nodes: <BaseNode>[
        securityCheck,
        perfCheck,
        joinNode,
        approvalGate,
      ],
      edges: <Edge>[
        Edge(fromNode: joinNode, toNode: approvalGate),
      ],
    );

    await workflow.runWorkflow(input: input);
  }

  BaseLlm _resolvePrimaryOrFallbackLlm({
    required String roleId,
    required DemoScenarioId scenario,
    required BaseLlm offlineFallback,
    bool forceOffline = false,
  }) {
    final bool useLocalForScenario =
        !forceOffline &&
        _localBaseUrl.isNotEmpty &&
        (_provider == LiveModelProvider.localOpenAi ||
            (scenario == DemoScenarioId.localLlm &&
                _allowLocalScenarioAutoConnect));
    if (useLocalForScenario) {
      final primary =
          _liveLlmBuilder?.call(_localModel, _localApiKey) ??
          LiteLlm(
            model: _localModel,
            baseUrl: _localBaseUrl,
            apiKey: _localApiKey.isEmpty ? 'lm-studio' : _localApiKey,
          );
      if (_autoFallback) {
        final Duration localTimeout = _liveLlmBuilder != null
            ? _liveTimeout
            : (_liveTimeout < const Duration(seconds: 30)
                  ? const Duration(seconds: 30)
                  : _liveTimeout);
        return FallbackLlm(
          primary: primary,
          fallback: offlineFallback,
          timeout: localTimeout,
          onFallback: _recordFallback,
        );
      }
      return primary;
    }
    if (isLiveGemini && !forceOffline) {
      final primary =
          _liveLlmBuilder?.call(_model, _apiKey) ??
          Gemini(
            model: _model,
            environment: <String, String>{
              'GEMINI_API_KEY': _apiKey,
              'GOOGLE_API_KEY': _apiKey,
            },
          );
      if (_autoFallback) {
        return FallbackLlm(
          primary: primary,
          fallback: offlineFallback,
          timeout: _liveTimeout,
          onFallback: _recordFallback,
          onSearchBypass: (reason) => _appendTrace(
            roleId,
            'GoogleSearch',
            'Google Search 할당량 제한($reason) -> 일반 Gemini 호출로 자동 전환',
          ),
        );
      }
      return primary;
    }
    return offlineFallback;
  }

  BaseAgent _buildAgentForScenario(
    DemoScenarioId scenario,
    String prompt, {
    bool forceOffline = false,
  }) {
    BaseLlm modelFor(
      String roleId, {
      String? toolToCall,
      Map<String, Object?> toolArgs = const <String, Object?>{},
      String? thoughtText,
      String? responseText,
    }) {
      final offline = RoleShowcaseLlm(
        roleId: roleId,
        toolToCall: toolToCall,
        toolArgs: toolArgs,
        thoughtText: thoughtText,
        responseText: responseText,
      );
      return _resolvePrimaryOrFallbackLlm(
        roleId: roleId,
        scenario: scenario,
        offlineFallback: offline,
        forceOffline: forceOffline,
      );
    }

    final FunctionTool counterStateTool = FunctionTool(
      name: 'get_counter_state',
      description: '현재 Flutter 앱 메모리에 저장된 인앱 카운터 횟수를 조회합니다.',
      declaration: FunctionDeclaration(
        name: 'get_counter_state',
        description: '현재 Flutter 앱 메모리에 저장된 인앱 카운터 횟수를 조회합니다.',
        parameters: <String, dynamic>{
          'type': 'object',
          'properties': <String, dynamic>{},
        },
      ),
      func: () => <String, Object?>{
        'count': _inAppCounter,
        'source': 'flutter_widget_memory',
      },
    );

    final FunctionTool sessionInfoTool = FunctionTool(
      name: 'get_devfest_session_info',
      description:
          'GDG DevFest 2026 인천 전체 타임테이블(총 32개 세션, 키노트, 럭키드로우, 연사, 룸, 시간대, 핸즈온)을 검색합니다.',
      declaration: FunctionDeclaration(
        name: 'get_devfest_session_info',
        description:
            'GDG DevFest 2026 인천 전체 타임테이블(총 32개 세션, 키노트, 럭키드로우, 연사, 룸, 시간대, 핸즈온)을 검색합니다.',
        parameters: <String, dynamic>{
          'type': 'object',
          'properties': <String, dynamic>{
            'query': <String, dynamic>{
              'type': 'string',
              'description': '검색 키워드, 연사명, 세션명, 또는 질문 (예: ADK, 박해선, 핸즈온, 전체)',
            },
            'room': <String, dynamic>{
              'type': 'string',
              'description': '룸 번호 필터 (예: 104-105-106, 204-205, 102-103, 113, 107, 110-111)',
            },
            'time': <String, dynamic>{
              'type': 'string',
              'description': '시작 시간 필터 (예: 13:30, 14:20, 15:10, 16:00, 16:50, 17:40)',
            },
            'level': <String, dynamic>{
              'type': 'string',
              'description': '난이도 필터 (누구나, 입문, 중급, 고급)',
            },
            'session': <String, dynamic>{
              'type': 'string',
              'description': '하위 호환용 세션 지정 (예: 세션 3)',
            },
          },
        },
      ),
      func: ({
        String query = '',
        String session = '',
        String room = '',
        String time = '',
        String level = '',
      }) {
        final effectiveQuery = query.trim().isNotEmpty ? query : session;
        return searchDevfestTimetable(
          query: effectiveQuery,
          room: room,
          time: time,
          level: level,
        );
      },
    );

    final FunctionTool weatherTool = FunctionTool(
      name: 'get_incheon_weather',
      description: '인천 송도 현재 날씨를 조회합니다.',
      declaration: FunctionDeclaration(
        name: 'get_incheon_weather',
        description: '인천 송도 현재 날씨를 조회합니다.',
        parameters: <String, dynamic>{
          'type': 'object',
          'properties': <String, dynamic>{
            'city': <String, dynamic>{
              'type': 'string',
              'description': '날씨를 조회할 도시명',
            },
          },
        },
      ),
      func: ({String city = '인천 송도'}) => fetchIncheonWeather(
        city: city,
        allowNetwork: _allowLocalScenarioAutoConnect,
      ),
    );

    final FunctionTool openApiTool = FunctionTool(
      name: 'query_openapi_catalog',
      description: '외부 \$ref가 포함된 OpenAPI 스펙 엔드포인트를 조회합니다.',
      declaration: FunctionDeclaration(
        name: 'query_openapi_catalog',
        description: '외부 \$ref가 포함된 OpenAPI 스펙 엔드포인트를 조회합니다.',
        parameters: <String, dynamic>{
          'type': 'object',
          'properties': <String, dynamic>{
            'service': <String, dynamic>{
              'type': 'string',
              'description': '조회할 서비스 이름 (예: adk_catalog)',
            },
          },
        },
      ),
      func: ({String service = 'adk_catalog'}) => <String, Object?>{
        'service': service,
        'endpoints': 'GET /agents, POST /runs',
        'refStatus': '외부 \$ref 순환 참조 검증 완료',
      },
    );

    final FunctionTool mcpTool = FunctionTool(
      name: 'call_remote_mcp',
      description: '원격 Streamable HTTP MCP 서버의 도구를 호출합니다.',
      declaration: FunctionDeclaration(
        name: 'call_remote_mcp',
        description: '원격 Streamable HTTP MCP 서버의 도구를 호출합니다.',
        parameters: <String, dynamic>{
          'type': 'object',
          'properties': <String, dynamic>{
            'server': <String, dynamic>{
              'type': 'string',
              'description': '호출할 MCP 서버 이름 (예: devfest_mcp)',
            },
          },
        },
      ),
      func: ({String server = 'devfest_mcp'}) => <String, Object?>{
        'server': server,
        'transport': 'StreamableHTTP (2025-11-25)',
        'tools': 'search_docs, list_sessions',
      },
    );

    final String tavilyKey = () {
      const defineKey = String.fromEnvironment('TAVILY_API_KEY');
      if (defineKey.trim().isNotEmpty) return defineKey.trim();
      if (_allowLocalScenarioAutoConnect) {
        return (Platform.environment['TAVILY_API_KEY'] ?? '').trim();
      }
      return '';
    }();

    final FunctionTool webSearchTool = FunctionTool(
      name: 'web_search',
      description:
          '실시간 웹 검색, 맛집·장소 추천, 최신 릴리즈·pub.dev 패키지 조회가 필요할 때만 호출합니다. 이름·인사·일반 개념 질문에는 호출하지 마세요.',
      declaration: FunctionDeclaration(
        name: 'web_search',
        description:
            '실시간 웹 검색, 맛집·장소 추천, 최신 릴리즈·pub.dev 패키지 조회가 필요할 때만 호출합니다. 이름·인사·일반 개념 질문에는 호출하지 마세요.',
        parameters: <String, dynamic>{
          'type': 'object',
          'properties': <String, dynamic>{
            'query': <String, dynamic>{
              'type': 'string',
              'description': '검색 질의어',
            },
          },
          'required': <String>['query'],
        },
      ),
      func: ({String query = 'adk_dart'}) => executeWebSearch(
        query,
        allowNetwork: _allowLocalScenarioAutoConnect,
        timeout: _liveTimeout,
        tavilyApiKey: tavilyKey,
      ),
    );

    final List<Object> optionalLiveMcp = (!forceOffline && _mcpUrl.isNotEmpty)
        ? <Object>[
            McpToolset(
              connectionParams: StreamableHTTPConnectionParams(url: _mcpUrl),
            ),
          ]
        : const <Object>[];

    final List<Object> optionalGoogleSearch = (isLiveGemini && !forceOffline)
        ? <Object>[googleSearch]
        : const <Object>[];

    final OfflineStreamPlan singlePlan = buildOfflineStreamSinglePlan(prompt);
    final OfflineStreamPlan localPlan = buildOfflineLocalLlmPlan(
      prompt,
      localModel: _localModel,
    );

    return switch (scenario) {
      DemoScenarioId.streamSingle => Agent(
        name: 'stream_dash',
        model: modelFor(
          'stream_dash',
          toolToCall: singlePlan.toolToCall,
          toolArgs: singlePlan.toolArgs,
          thoughtText: singlePlan.thoughtText,
          responseText: singlePlan.directMarkdownResponse,
        ),
        instruction:
            'You are stream_dash, a helpful AI agent built with adk_dart inside the DevFest 2026 Incheon presentation. '
            'Answer the user question directly in clean Korean Markdown. '
            'Call get_counter_state when the user asks about the in-app Flutter counter count or button clicks, '
            'and call get_devfest_session_info (which searches all 32 sessions, speakers, rooms, times, hands-on workshops, keynote, and lucky draw) or get_incheon_weather when the user asks about DevFest sessions/timetable or Incheon weather.',
        tools: <Object>[
          counterStateTool,
          sessionInfoTool,
          weatherTool,
          ...optionalLiveMcp,
        ],
      ),
      DemoScenarioId.localLlm => Agent(
        name: 'gemma_dash',
        model: modelFor(
          'gemma_dash',
          toolToCall: localPlan.toolToCall,
          toolArgs: localPlan.toolArgs,
          thoughtText: localPlan.thoughtText,
          responseText: localPlan.directMarkdownResponse,
        ),
        instruction:
            '당신은 로컬 LM Studio/Ollama(Gemma 4)에서 실행 중인 ADK 에이전트 gemma_dash입니다.\n'
            '규칙:\n'
            '1. 이전 대화 맥락과 도구 결과를 기억하고 후속 질문에도 한국어 Markdown으로 자연스럽게 이어서 답변하세요. 이름 질문·인사·일반 대화에는 도구를 호출하지 마세요.\n'
            '2. GDG DevFest 2026 인천 행사 일정, 세션, 연사, 룸, 시간대, 핸즈온, 키노트 질문에는 get_devfest_session_info 도구를 호출해 반환된 모든 세션을 빠뜨리지 말고 시간·룸·연사·제목과 함께 정리하세요.\n'
            '3. adk_dart·flutter_adk·Flutter 최신 릴리즈·맛집/장소 추천·외부 정보가 필요한 질문(후속 질문 포함)에는 web_search 도구를 호출하고 결과를 한국어 Markdown으로 요약하세요.',
        tools: <Object>[sessionInfoTool, webSearchTool, ...optionalLiveMcp],
      ),
      DemoScenarioId.sequential => SequentialAgent(
        name: 'relay_pipeline',
        subAgents: <BaseAgent>[
          Agent(
            name: 'scout_dash',
            model: modelFor(
              'scout_dash',
              thoughtText: '1단계 조사 중: adk_dart 핵심 키워드 수집',
              responseText: '### 1단계 조사 결과 (`scout_dash`)\n- 핵심 키워드: `Stream<Event>`, `Workflow 2.0 DAG`, `MCP`, `A2A`',
            ),
            instruction:
                'Gather 3 key technical facts in Korean Markdown. '
                'Use google_search when available for fresh facts.',
            tools: optionalGoogleSearch,
          ),
          Agent(
            name: 'writer_dash',
            model: modelFor(
              'writer_dash',
              thoughtText: '2단계 작성 중: 수집된 키워드로 요약문 구성',
              responseText: '### 2단계 초안 (`writer_dash`)\nPython 백엔드 없이 Flutter 앱 안에서 `adk_dart`가 직접 실행됩니다.',
            ),
            instruction: 'Draft a concise Korean Markdown summary from previous output.',
          ),
          Agent(
            name: 'reviewer_dash',
            model: modelFor(
              'reviewer_dash',
              thoughtText: '3단계 검수 중: 기술 용어 및 톤 확인',
              responseText: '''### DevFest 2026 인천 · `adk_dart` 핵심 요약
1. **단일 Dart 런타임**: 별도 에이전트 서버 없이 Flutter 앱 내 직접 실행
2. **멀티 에이전트**: `SequentialAgent` · `ParallelAgent` · `Workflow DAG` 협업
3. **표준 연동**: `adk_mcp` · `A2A`로 외부 도구 및 타 언어 에이전트 연결''',
            ),
            instruction: 'Review and finalize the Korean Markdown draft.',
          ),
        ],
      ),
      DemoScenarioId.parallel => ParallelAgent(
        name: 'scout_squad',
        subAgents: <BaseAgent>[
          Agent(
            name: 'web_dash',
            model: modelFor(
              'web_dash',
              thoughtText: '웹/커뮤니티 동향 병렬 탐색 중...',
              responseText: '#### `web_dash` · 웹 생태계\n- Flutter Web/WASM 및 MCP 생태계 동향 수집 완료',
            ),
            instruction:
                'Summarize web/ecosystem perspective in Korean Markdown. '
                'Use google_search when available for ecosystem trends.',
            tools: optionalGoogleSearch,
          ),
          Agent(
            name: 'repo_dash',
            model: modelFor(
              'repo_dash',
              thoughtText: 'adk_dart 패키지 구조 병렬 분석 중...',
              responseText: '#### `repo_dash` · 패키지 구성\n- `adk` · `adk_dart` · `flutter_adk` · `adk_mcp` · `adk_litertlm` 5종 확인',
            ),
            instruction: 'Summarize repository packages in Korean Markdown.',
          ),
          Agent(
            name: 'docs_dash',
            model: modelFor(
              'docs_dash',
              thoughtText: '플랫폼 지원 매트릭스 병렬 정리 중...',
              responseText: '#### `docs_dash` · 플랫폼 호환성\n- **Streamable HTTP**: 전 플랫폼 지원 · **Stdio**: VM/Desktop 전용',
            ),
            instruction: 'Summarize platform support constraints in Korean Markdown.',
          ),
        ],
      ),
      DemoScenarioId.loop => LoopAgent(
        name: 'review_loop',
        maxIterations: 2,
        subAgents: <BaseAgent>[
          Agent(
            name: 'drafter_dash',
            model: modelFor(
              'drafter_dash',
              thoughtText: '오프닝 멘트 생성·다듬기 중...',
              responseText: '#### 오프닝 초안 (`drafter_dash`)\n> "매번 Python 백엔드부터 띄우셨나요? 오늘은 Flutter 앱 안에서 ADK를 직접 실행합니다."',
            ),
            instruction: 'Draft and refine a crisp Korean opening line in Markdown.',
          ),
          Agent(
            name: 'critic_dash',
            model: modelFor(
              'critic_dash',
              thoughtText: '청중 관점에서 전달력·간결성 평가 중...',
              responseText: '''### 오프닝 멘트 검수 완료 (`critic_dash`)
> **"매번 Python 백엔드부터 띄우셨나요? 이제 Flutter 앱 안에서 ADK를 직접 실행하세요."**

- 전달력과 간결성 기준을 충족해 최종 확정되었습니다.''',
            ),
            instruction: 'Critique and polish the opening line in Korean Markdown.',
          ),
        ],
      ),
      DemoScenarioId.toolsFoundry => Agent(
        name: 'tool_dash',
        model: modelFor(
          'tool_dash',
          toolToCall: prompt.contains('날씨') ? 'get_incheon_weather' : 'query_openapi_catalog',
          toolArgs: const <String, Object?>{'city': '인천 송도'},
          thoughtText: 'tool_dash: FunctionTool과 OpenAPI 스키마를 확인합니다.',
        ),
        instruction: 'Use weather and OpenAPI tools and reply in Korean Markdown.',
        tools: <Object>[weatherTool, openApiTool],
      ),
      DemoScenarioId.mcpA2a => SequentialAgent(
        name: 'bridge_coordinator',
        subAgents: <BaseAgent>[
          Agent(
            name: 'coordinator_dash',
            model: modelFor(
              'coordinator_dash',
              toolToCall: 'call_remote_mcp',
              toolArgs: const <String, Object?>{'server': 'devfest_mcp'},
              thoughtText: 'coordinator_dash: 원격 MCP 서버에서 도구 목록을 가져옵니다.',
            ),
            instruction: 'Call MCP tool and route to Python/Go A2A agents in Korean Markdown.',
            tools: <Object>[mcpTool, ...optionalLiveMcp],
          ),
          Agent(
            name: 'python_dash',
            model: modelFor(
              'python_dash',
              thoughtText: 'A2A AgentCard 수신 → 데이터 분석 태스크 처리 중',
              responseText: '#### `python_dash` (Python A2A)\n- 세션 3 관심도 상위 키워드 데이터 분석 완료',
            ),
            instruction: 'Act as a remote Python A2A analytics agent.',
          ),
          Agent(
            name: 'go_dash',
            model: modelFor(
              'go_dash',
              thoughtText: 'A2A JSON-RPC 태스크 수신 → 서버 상태 검증 중',
              responseText: '#### `go_dash` (Go A2A)\n- 백엔드 헬스체크 **OK** · 분산 트레이스 병합 완료',
            ),
            instruction: 'Act as a remote Go A2A infrastructure agent.',
          ),
        ],
      ),
      DemoScenarioId.workflowDag => throw StateError('Handled by _runWorkflowDagScenario'),
    };
  }

  void _recordFallback(String reason) {
    _lastRunUsedFallback = true;
    _lastFallbackReason = reason;
    if (!_fallbackTraceLogged) {
      _fallbackTraceLogged = true;
      _appendTrace(
        'runtime',
        'Fallback',
        '실시간 API 지연/오류($reason) → 오프라인 내장 러너로 자동 전환',
      );
    } else {
      notifyListeners();
    }
  }

  void _pulseAgent(String agentId) {
    _activeAgentId = agentId;
    onAgentPulse?.call(agentId);
  }

  void _appendTrace(String author, String kind, String summary) {
    _traces.add(
      AdkTraceEntry(
        author: author,
        kind: kind,
        summary: summary,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void _recordEvent(Event event, Map<String, StringBuffer> agentBuffers) {
    final Object? rawGrounding = event.groundingMetadata;
    if (rawGrounding is Map) {
      final queries = rawGrounding['webSearchQueries'];
      final chunks = rawGrounding['groundingChunks'];
      final queryList = queries is List
          ? queries.map((e) => '$e').where((s) => s.trim().isNotEmpty).toList()
          : const <String>[];
      final chunkCount = chunks is List ? chunks.length : 0;
      if (queryList.isNotEmpty || chunkCount > 0) {
        final qText = queryList.isNotEmpty
            ? '검색: ${queryList.join(', ')}'
            : 'Google Search Grounding';
        final cText = chunkCount > 0 ? ' (출처 $chunkCount건)' : '';
        _traces.add(
          AdkTraceEntry(
            author: event.author,
            kind: 'GoogleSearch',
            summary: '$qText$cText',
            timestamp: DateTime.now(),
          ),
        );
      }
    }
    final parts = event.content?.parts ?? const <Part>[];
    for (final part in parts) {
      if (part.functionCall != null) {
        final fc = part.functionCall!;
        if (fc.name == 'call_remote_mcp') {
          onAgentPulse?.call('mcp_dash');
        }
        _traces.add(
          AdkTraceEntry(
            author: event.author,
            kind: 'FunctionCall',
            summary: '${fc.name}(${jsonEncode(fc.args)})',
            timestamp: DateTime.now(),
          ),
        );
      } else if (part.functionResponse != null) {
        final fr = part.functionResponse!;
        if (fr.name == 'call_remote_mcp') {
          onAgentPulse?.call('mcp_dash');
        }
        // Clear any pre-tool narration so post-tool final Markdown renders cleanly.
        agentBuffers[event.author]?.clear();
        _traces.add(
          AdkTraceEntry(
            author: event.author,
            kind: 'FunctionResponse',
            summary: '${fr.name} → ${jsonEncode(fr.response)}',
            timestamp: DateTime.now(),
          ),
        );
        if (_activeScenario == DemoScenarioId.localLlm &&
            fr.name == 'web_search' &&
            _localChatTurns.isNotEmpty) {
          _localChatTurns[_localChatTurns.length - 1] = _localChatTurns.last
              .copyWith(webSearchData: Map<String, Object?>.from(fr.response));
        }
      } else if (part.text != null && part.text!.isNotEmpty) {
        if (part.thought) {
          if (event.partial == true &&
              _traces.isNotEmpty &&
              _traces.last.kind == 'Thought' &&
              _traces.last.author == event.author &&
              _traces.last.isPartial) {
            final prev = _traces.last;
            _traces[_traces.length - 1] = AdkTraceEntry(
              author: prev.author,
              kind: prev.kind,
              summary: '${prev.summary}${part.text!}',
              timestamp: DateTime.now(),
              isPartial: true,
            );
          } else {
            _traces.add(
              AdkTraceEntry(
                author: event.author,
                kind: 'Thought',
                summary: part.text!,
                timestamp: DateTime.now(),
                isPartial: event.partial ?? false,
              ),
            );
          }
        } else {
          final buf = agentBuffers.putIfAbsent(event.author, StringBuffer.new);
          if (event.partial == true) {
            buf.write(part.text);
          } else {
            if (buf.isEmpty || !buf.toString().endsWith(part.text!)) {
              buf.write(part.text);
            }
            _traces.add(
              AdkTraceEntry(
                author: event.author,
                kind: 'FinalText',
                summary: buf.toString(),
                timestamp: DateTime.now(),
              ),
            );
          }
          _finalAnswerAuthor = event.author;
          _streamedAnswer = formatFinalAnswerMarkdown(
            _activeScenario,
            agentBuffers,
          );
          if (_activeScenario == DemoScenarioId.localLlm &&
              _localChatTurns.isNotEmpty) {
            _localChatTurns[_localChatTurns.length - 1] = _localChatTurns.last
                .copyWith(
                  answer: _streamedAnswer,
                  usedFallback: _lastRunUsedFallback,
                );
          }
        }
      }
    }
  }
}
