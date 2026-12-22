import '../api/json.dart';

/// « Comment ça marche » and the programme's terms, written once on the site
/// (`src/lib/reseller-program` in poma-original) and drawn here natively.
class ProgramDocument {
  const ProgramDocument({
    required this.title,
    required this.accent,
    required this.intro,
    required this.sections,
    this.notice,
  });

  factory ProgramDocument.fromJson(Json j) {
    final title = j.strings('title');
    return ProgramDocument(
      title: title.firstOrNull ?? '',
      accent: title.length > 1 ? title[1] : '',
      intro: j.str('intro'),
      notice: j.strOrNull('notice'),
      sections: j.list(
          'sections',
          (s) => (
                icon: s.str('icon'),
                title: s.str('title'),
                blocks: s.list('blocks', ProgramBlock.fromJson),
              )),
    );
  }

  final String title;
  final String accent;
  final String intro;

  /// On a translation of the terms: only the French text is binding.
  final String? notice;
  final List<({String icon, String title, List<ProgramBlock> blocks})> sections;
}

sealed class ProgramBlock {
  const ProgramBlock();

  factory ProgramBlock.fromJson(Json j) => switch (j.str('type')) {
        'list' => ListBlock(j.strings('items')),
        'cards' => CardsBlock(j.list(
            'cards',
            (c) => (
                  accent: c.str('tone') == 'accent',
                  icon: c.str('icon'),
                  title: c.str('title'),
                  items: c.strings('items'),
                ))),
        'steps' => StepsBlock(j.list(
            'steps', (s) => (label: s.str('label'), state: s.str('state')))),
        'rows' => RowsBlock(
            title: j.strOrNull('title'),
            note: j.strOrNull('note'),
            rows: j.list(
                'rows',
                (r) => (
                      label: r.str('label'),
                      value: r.str('value'),
                      strong: r.flag('strong'),
                    ))),
        'table' => TableBlock(j.strings('head'), _rows(j['rows'])),
        // A block this version does not know still shows its text, if any.
        _ => TextBlock(j.str('text'), j.strOrNull('tone')),
      };

  static List<List<String>> _rows(Object? value) => [
        if (value is List)
          for (final row in value)
            if (row is List) [for (final cell in row) '$cell'],
      ];
}

class TextBlock extends ProgramBlock {
  const TextBlock(this.text, this.tone);
  final String text;

  /// `warning`, `box`, `note`, `flow` or `null`.
  final String? tone;
}

class ListBlock extends ProgramBlock {
  const ListBlock(this.items);
  final List<String> items;
}

class CardsBlock extends ProgramBlock {
  const CardsBlock(this.cards);
  final List<({bool accent, String icon, String title, List<String> items})>
      cards;
}

class StepsBlock extends ProgramBlock {
  const StepsBlock(this.steps);
  final List<({String label, String state})> steps;
}

class RowsBlock extends ProgramBlock {
  const RowsBlock({required this.rows, this.title, this.note});
  final String? title;
  final String? note;
  final List<({String label, String value, bool strong})> rows;
}

class TableBlock extends ProgramBlock {
  const TableBlock(this.head, this.rows);
  final List<String> head;
  final List<List<String>> rows;
}

enum InlineKind { text, bold, italic, code, link }

class InlinePart {
  const InlinePart(this.kind, this.text, [this.href]);
  final InlineKind kind;
  final String text;
  final String? href;
}

final _inline = RegExp(
  r'\*\*(.+?)\*\*|`(.+?)`|(?<![\p{L}\p{N}])_(.+?)_(?![\p{L}\p{N}])|\[(.+?)\]\((/[^)\s]*)\)',
  unicode: true,
);

/// Same markup as the site: `**bold**`, `_italic_`, `` `code` `` and
/// `[label](/path)`. A lone marker stays plain text.
List<InlinePart> parseInline(String source) {
  final parts = <InlinePart>[];
  var cursor = 0;
  for (final m in _inline.allMatches(source)) {
    if (m.start > cursor) {
      parts.add(InlinePart(InlineKind.text, source.substring(cursor, m.start)));
    }
    parts.add(switch (m) {
      _ when m[1] != null => InlinePart(InlineKind.bold, m[1]!),
      _ when m[2] != null => InlinePart(InlineKind.code, m[2]!),
      _ when m[3] != null => InlinePart(InlineKind.italic, m[3]!),
      _ => InlinePart(InlineKind.link, m[4]!, m[5]),
    });
    cursor = m.end;
  }
  if (cursor < source.length) {
    parts.add(InlinePart(InlineKind.text, source.substring(cursor)));
  }
  return parts;
}
