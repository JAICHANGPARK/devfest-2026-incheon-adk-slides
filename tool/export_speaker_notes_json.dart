import 'dart:convert';
import 'dart:io';

import 'package:adk_dart_3d_slides/talk/speaker_notes.dart';

/// Exports all [kSpeakerNotes] entries as formatted UTF-8 JSON so external
/// tooling (such as TTS & YouTube video builders) can consume them losslessly.
void main(List<String> args) {
  final outPath = args.isNotEmpty ? args.first : 'exports/speaker_notes.json';
  final file = File(outPath);
  file.parent.createSync(recursive: true);
  final payload = kSpeakerNotes.map((note) => note.toJson()).toList();
  const encoder = JsonEncoder.withIndent('  ');
  file.writeAsStringSync('${encoder.convert(payload)}\n', encoding: utf8);
  stdout.writeln('Exported ${payload.length} speaker notes -> ${file.path}');
}
