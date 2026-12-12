import 'dart:async';

/// Target LLM backend used for live agent execution in the slide HUD.
enum LiveModelProvider { gemini, localOpenAi }

/// Default latest Gemini 4 model used when no override is configured.
const String kDefaultGeminiModel = 'gemini-4-hydrogen';

/// Official Gemini 4 preset model IDs selectable in the live settings dialog.
const List<String> kPresetGeminiModels = <String>[
  'gemini-4-hydrogen',
  'gemini-4-neon',
  'gemini-4-carbon',
];

/// Default OpenAI-compatible local server endpoints for LM Studio and Ollama.
const String kDefaultLmStudioBaseUrl = 'http://localhost:1234/v1';
const String kDefaultOllamaBaseUrl = 'http://localhost:11434/v1';

/// Default local Gemma 4 model ID used with LM Studio (`LiteLlm`).
const String kDefaultLocalGemmaModel = 'google/gemma-4-e2b-it';

/// Preset local Gemma 4 model IDs for LM Studio and Ollama.
const List<String> kPresetLocalModels = <String>[
  'google/gemma-4-e2b-it',
  'google/gemma-4-e4b-it',
  'gemma4:e2b',
  'gemma4:e4b',
  'gemma4:26b',
];

/// Default request timeout before falling back to the built-in offline runner.
const Duration kDefaultLiveTimeout = Duration(seconds: 20);

/// Preset timeout durations (in seconds) exposed in settings.
const List<int> kPresetTimeoutSeconds = <int>[10, 20, 30];

/// Produces a concise human-readable Korean reason for fallback notices.
String summarizeRuntimeError(Object error, Duration timeout) {
  if (error is TimeoutException) {
    return '응답 시간 초과(${timeout.inSeconds}초)';
  }
  final raw = error.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  if (raw.length <= 90) return raw;
  return '${raw.substring(0, 87)}...';
}

/// Represents a single captured runtime event or workflow node transition
/// rendered in the live slide HUD.
class AdkTraceEntry {
  const AdkTraceEntry({
    required this.author,
    required this.kind,
    required this.summary,
    required this.timestamp,
    this.isPartial = false,
  });

  final String author;
  final String kind;
  final String summary;
  final DateTime timestamp;
  final bool isPartial;
}

/// Represents a single user+assistant turn in the Slide 30 Local Gemma 4
/// multi-turn conversation thread.
class LocalChatTurn {
  const LocalChatTurn({
    required this.userPrompt,
    this.answer = '',
    this.webSearchData,
    this.usedFallback = false,
    this.isStreaming = false,
  });

  final String userPrompt;
  final String answer;
  final Map<String, Object?>? webSearchData;
  final bool usedFallback;
  final bool isStreaming;

  LocalChatTurn copyWith({
    String? userPrompt,
    String? answer,
    Map<String, Object?>? webSearchData,
    bool? usedFallback,
    bool? isStreaming,
  }) => LocalChatTurn(
    userPrompt: userPrompt ?? this.userPrompt,
    answer: answer ?? this.answer,
    webSearchData: webSearchData ?? this.webSearchData,
    usedFallback: usedFallback ?? this.usedFallback,
    isStreaming: isStreaming ?? this.isStreaming,
  );
}
