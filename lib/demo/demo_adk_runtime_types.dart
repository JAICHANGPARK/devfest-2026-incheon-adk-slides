/// Default latest Gemini 4 model used when no override is configured.
const String kDefaultGeminiModel = 'gemini-4-hydrogen';

/// Official Gemini 4 preset model IDs selectable in the live settings dialog.
const List<String> kPresetGeminiModels = <String>[
  'gemini-4-hydrogen',
  'gemini-4-argon',
  'gemini-4-neon',
  'gemini-4-carbon',
];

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
