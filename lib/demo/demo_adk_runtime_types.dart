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
