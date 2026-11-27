import 'dart:async';

/// Default latest Gemini 4 model used when no override is configured.
const String kDefaultGeminiModel = 'gemini-4-hydrogen';

/// Official Gemini 4 preset model IDs selectable in the live settings dialog.
const List<String> kPresetGeminiModels = <String>[
  'gemini-4-hydrogen',
  'gemini-4-argon',
  'gemini-4-neon',
  'gemini-4-carbon',
];

/// Default request timeout before falling back to the built-in offline runner.
const Duration kDefaultLiveTimeout = Duration(seconds: 8);

/// Preset timeout durations (in seconds) exposed in settings.
const List<int> kPresetTimeoutSeconds = <int>[5, 8, 15];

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
