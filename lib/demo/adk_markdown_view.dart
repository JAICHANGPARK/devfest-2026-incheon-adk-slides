import 'package:material_ui/material_ui.dart';

import '../theme/deck_theme.dart';

/// Clean, zero-dependency Markdown renderer tailored for final agent responses
/// inside the 640px `LiveAdkPanel` (projector-safe contrast, selectable text).
class AdkMarkdownView extends StatelessWidget {
  const AdkMarkdownView({
    super.key,
    required this.markdown,
  });

  final String markdown;

  @override
  Widget build(BuildContext context) {
    final blocks = _parseBlocks(markdown);
    if (blocks.isEmpty) return const SizedBox.shrink();

    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < blocks.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _buildBlock(blocks[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildBlock(_MdBlock block) => switch (block) {
    _MdHeading(:final level, :final text) => Padding(
      padding: EdgeInsets.only(top: level <= 2 ? 4 : 2),
      child: Text.rich(
        TextSpan(
          children: _parseInlineSpans(
            text,
            DeckText.display(
              switch (level) {
                1 => 23.0,
                2 => 21.0,
                _ => 19.0,
              },
              color: DeckPalette.ink,
              weight: FontWeight.w800,
              height: 1.32,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ),
    ),
    _MdCodeBlock(:final language, :final code) => Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (language.isNotEmpty) ...[
            Text(
              language,
              style: DeckText.mono(
                13.5,
                color: const Color(0xFF94A3B8),
                weight: FontWeight.w600,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 6),
          ],
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              code,
              style: DeckText.mono(
                16.0,
                color: const Color(0xFFE2E8F0),
                weight: FontWeight.w500,
                letterSpacing: 0.0,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    ),
    _MdUnorderedList(:final items) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 9, right: 10, left: 2),
                child: Container(
                  width: 5.5,
                  height: 5.5,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: DeckPalette.emerald,
                  ),
                ),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: _parseInlineSpans(items[i], _baseBodyStyle),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    ),
    _MdOrderedList(:final items) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1, right: 8),
                child: Text(
                  '${items[i].$1}.',
                  style: DeckText.mono(
                    14.5,
                    color: DeckPalette.emerald,
                    weight: FontWeight.w700,
                    letterSpacing: 0.0,
                    height: 1.45,
                  ),
                ),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: _parseInlineSpans(items[i].$2, _baseBodyStyle),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    ),
    _MdBlockquote(:final text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text.rich(
        TextSpan(
          children: _parseInlineSpans(
            text,
            _baseBodyStyle.copyWith(
              color: DeckPalette.inkDim,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      ),
    ),
    _MdTable(:final headers, :final rows) => ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Table(
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        border: TableBorder.all(
          color: const Color(0xFFE2E8F0),
          width: 1,
        ),
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
            children: [
              for (final cell in headers)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: _parseInlineSpans(
                        cell,
                        _baseBodyStyle.copyWith(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          for (final row in rows)
            TableRow(
              decoration: const BoxDecoration(color: Colors.white),
              children: [
                for (var c = 0; c < headers.length; c++)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    child: Text.rich(
                      TextSpan(
                        children: _parseInlineSpans(
                          c < row.length ? row[c] : '',
                          _baseBodyStyle.copyWith(fontSize: 16.5),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    ),
    _MdDivider() => Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: DeckPalette.line.withValues(alpha: 0.7),
    ),
    _MdParagraph(:final text) => Text.rich(
      TextSpan(children: _parseInlineSpans(text, _baseBodyStyle)),
    ),
  };

  static final TextStyle _baseBodyStyle = DeckText.body(
    18.0,
    color: DeckPalette.ink,
    weight: FontWeight.w500,
    height: 1.48,
  );

  static List<_MdBlock> _parseBlocks(String raw) {
    final normalized = raw.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) return const <_MdBlock>[];

    final lines = normalized.split('\n');
    final blocks = <_MdBlock>[];
    var i = 0;

    while (i < lines.length) {
      final line = lines[i];
      final trimmed = line.trim();

      if (trimmed.isEmpty) {
        i++;
        continue;
      }

      // Fenced code block
      if (trimmed.startsWith('```')) {
        final lang = trimmed.substring(3).trim();
        i++;
        final buf = StringBuffer();
        while (i < lines.length && !lines[i].trim().startsWith('```')) {
          if (buf.isNotEmpty) buf.writeln();
          buf.write(lines[i]);
          i++;
        }
        if (i < lines.length && lines[i].trim().startsWith('```')) {
          i++;
        }
        blocks.add(_MdCodeBlock(lang, buf.toString()));
        continue;
      }

      // Heading (#..####)
      final headingMatch = RegExp(r'^(#{1,4})\s+(.+)$').firstMatch(trimmed);
      if (headingMatch != null) {
        blocks.add(
          _MdHeading(headingMatch.group(1)!.length, headingMatch.group(2)!.trim()),
        );
        i++;
        continue;
      }

      // Divider
      if (RegExp(r'^(-{3,}|\*{3,})$').hasMatch(trimmed)) {
        blocks.add(const _MdDivider());
        i++;
        continue;
      }

      // Markdown table
      if (trimmed.startsWith('|') &&
          i + 1 < lines.length &&
          _isTableSeparator(lines[i + 1].trim())) {
        final headers = _splitTableRow(trimmed);
        i += 2;
        final rows = <List<String>>[];
        while (i < lines.length && lines[i].trim().startsWith('|')) {
          rows.add(_splitTableRow(lines[i].trim()));
          i++;
        }
        if (headers.isNotEmpty) {
          blocks.add(_MdTable(headers, rows));
          continue;
        }
      }

      // Blockquote
      if (trimmed.startsWith('>')) {
        final quoteLines = <String>[];
        while (i < lines.length && lines[i].trim().startsWith('>')) {
          quoteLines.add(lines[i].trim().replaceFirst(RegExp(r'^>\s?'), ''));
          i++;
        }
        blocks.add(_MdBlockquote(quoteLines.join('\n')));
        continue;
      }

      // Unordered list
      final ulMatch = RegExp(r'^[-*•]\s+(.+)$').firstMatch(trimmed);
      if (ulMatch != null) {
        final items = <String>[];
        while (i < lines.length) {
          final m = RegExp(r'^[-*•]\s+(.+)$').firstMatch(lines[i].trim());
          if (m == null) break;
          items.add(m.group(1)!.trim());
          i++;
        }
        blocks.add(_MdUnorderedList(items));
        continue;
      }

      // Ordered list
      final olMatch = RegExp(r'^(\d+)\.\s+(.+)$').firstMatch(trimmed);
      if (olMatch != null) {
        final items = <(String, String)>[];
        while (i < lines.length) {
          final m = RegExp(r'^(\d+)\.\s+(.+)$').firstMatch(lines[i].trim());
          if (m == null) break;
          items.add((m.group(1)!, m.group(2)!.trim()));
          i++;
        }
        blocks.add(_MdOrderedList(items));
        continue;
      }

      // Paragraph (accumulate consecutive plain lines)
      final paraLines = <String>[trimmed];
      i++;
      while (i < lines.length) {
        final next = lines[i].trim();
        if (next.isEmpty ||
            next.startsWith('```') ||
            next.startsWith('#') ||
            next.startsWith('>') ||
            next.startsWith('|') ||
            RegExp(r'^(-{3,}|\*{3,})$').hasMatch(next) ||
            RegExp(r'^[-*•]\s+').hasMatch(next) ||
            RegExp(r'^\d+\.\s+').hasMatch(next)) {
          break;
        }
        paraLines.add(next);
        i++;
      }
      blocks.add(_MdParagraph(paraLines.join('\n')));
    }

    return blocks;
  }

  static bool _isTableSeparator(String line) =>
      line.startsWith('|') &&
      RegExp(r'^\|[\s:-]+(\|[\s:-]+)*\|?$').hasMatch(line);

  static List<String> _splitTableRow(String row) {
    var trimmed = row.trim();
    if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
    if (trimmed.endsWith('|')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed.split('|').map((c) => c.trim()).toList();
  }

  static final RegExp _inlinePattern = RegExp(
    r'(`[^`]+`|\*\*[^*]+\*\*|\[[^\]]+\]\([^)]+\)|\*[^*\n]+\*)',
  );

  static List<InlineSpan> _parseInlineSpans(String text, TextStyle base) {
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in _inlinePattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(
          TextSpan(text: text.substring(cursor, match.start), style: base),
        );
      }
      final token = match.group(0)!;
      if (token.startsWith('`') && token.endsWith('`') && token.length >= 2) {
        spans.add(
          TextSpan(
            text: ' ${token.substring(1, token.length - 1)} ',
            style: DeckText.mono(
              (base.fontSize ?? 16.0) - 2.0,
              color: const Color(0xFF0F172A),
              weight: FontWeight.w600,
              letterSpacing: 0.0,
              height: base.height ?? 1.4,
            ).copyWith(backgroundColor: const Color(0xFFE2E8F0)),
          ),
        );
      } else if (token.startsWith('**') &&
          token.endsWith('**') &&
          token.length >= 4) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: base.copyWith(fontWeight: FontWeight.w800),
          ),
        );
      } else if (token.startsWith('[') && token.contains('](')) {
        final closeBracket = token.indexOf('](');
        final label = token.substring(1, closeBracket);
        spans.add(
          TextSpan(
            text: label,
            style: base.copyWith(
              color: DeckPalette.cyan,
              decoration: TextDecoration.underline,
            ),
          ),
        );
      } else if (token.startsWith('*') &&
          token.endsWith('*') &&
          token.length >= 2) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: base.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      }
      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor), style: base));
    }
    return spans.isEmpty ? <InlineSpan>[TextSpan(text: text, style: base)] : spans;
  }
}

sealed class _MdBlock {
  const _MdBlock();
}

class _MdHeading extends _MdBlock {
  const _MdHeading(this.level, this.text);

  final int level;
  final String text;
}

class _MdParagraph extends _MdBlock {
  const _MdParagraph(this.text);

  final String text;
}

class _MdCodeBlock extends _MdBlock {
  const _MdCodeBlock(this.language, this.code);

  final String language;
  final String code;
}

class _MdUnorderedList extends _MdBlock {
  const _MdUnorderedList(this.items);

  final List<String> items;
}

class _MdOrderedList extends _MdBlock {
  const _MdOrderedList(this.items);

  final List<(String, String)> items;
}

class _MdBlockquote extends _MdBlock {
  const _MdBlockquote(this.text);

  final String text;
}

class _MdTable extends _MdBlock {
  const _MdTable(this.headers, this.rows);

  final List<String> headers;
  final List<List<String>> rows;
}

class _MdDivider extends _MdBlock {
  const _MdDivider();
}
