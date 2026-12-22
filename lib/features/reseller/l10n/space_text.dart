import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers/settings_providers.dart';
import 'help_translations.dart';
import 'server_translations.dart';
import 'space_translations.dart';

/// Words of the reseller space, in the language of the app.
///
/// The French sentence is the key: it stays readable in the screens, and a
/// sentence without translation is shown in French rather than not at all.
abstract final class SpaceText {
  /// `fr`, `en` or `mg`. Set by [SpaceLanguage].
  static String code = 'fr';

  /// Sentences asked for without a translation, so that tests can list them.
  @visibleForTesting
  static final missing = <String>{};

  static String? _pick((String en, String mg)? found) => switch (code) {
        'en' => found?.$1,
        'mg' => found?.$2,
        _ => null,
      };
}

/// [french] in the language of the app, `{0}`, `{1}`… replaced by [values].
String tr(String french, [List<Object?> values = const []]) {
  var text = french;
  if (SpaceText.code != 'fr') {
    final found = SpaceText._pick(spaceTranslations[french]);
    if (found == null) SpaceText.missing.add(french);
    text = found ?? french;
  }
  return _fill(text, values);
}

/// [tr] for a counted sentence. French and Malagasy keep the singular for zero,
/// English does not.
String trn(num count, String one, String many, [List<Object?>? values]) {
  final plural = SpaceText.code == 'en' ? count != 1 : count > 1;
  return tr(plural ? many : one, values ?? [count]);
}

String _fill(String text, List<Object?> values) => values.isEmpty
    ? text
    : text.replaceAllMapped(
        RegExp(r'\{(\d)\}'), (m) => '${values[int.parse(m[1]!)]}');

/// Words written by the server, always in French. Known ones are translated,
/// the others (a name, a reason typed by a person) are shown as they come.
String trServer(String french) {
  if (SpaceText.code == 'fr' || french.isEmpty) return french;
  final exact = SpaceText._pick(serverTranslations[french] ??
      helpTranslations[french] ??
      spaceTranslations[french]);
  if (exact != null) return exact;
  for (final (pattern, translation) in _templates) {
    final m = pattern.firstMatch(french);
    if (m == null) continue;
    return _fill(SpaceText._pick(translation)!,
        [for (var i = 1; i <= m.groupCount; i++) trServer(m[i]!)]);
  }
  return french;
}

/// Server sentences with a variable part: `{0}` matches anything.
final _templates = [
  for (final e in [
    ...serverTranslations.entries,
    ...helpTranslations.entries,
  ])
    if (e.key.contains('{0}'))
      (
        RegExp(
            '^${RegExp.escape(e.key).replaceAll(RegExp(r'\\\{\d\\\}'), '(.+?)')}\$',
            dotAll: true),
        e.value
      ),
];

/// Applies the language of the app to the page below.
///
/// When it changes, everything below is drawn again, `const` widgets included,
/// and keeps its state: a form being filled is not lost.
class SpaceLanguage extends ConsumerStatefulWidget {
  const SpaceLanguage({required this.builder, super.key});
  final WidgetBuilder builder;

  @override
  ConsumerState<SpaceLanguage> createState() => _SpaceLanguageState();
}

class _SpaceLanguageState extends ConsumerState<SpaceLanguage> {
  String? _code;

  @override
  Widget build(BuildContext context) {
    final code = ref.watch(settingsProvider.select((s) => s.languageCode));
    SpaceText.code = code;
    if (_code != null && _code != code) {
      void redraw(Element element) {
        element
          ..markNeedsBuild()
          ..visitChildren(redraw);
      }

      // Not `visitChildElements`, refused while building: these widgets are only
      // marked, and Flutter builds them right after this one.
      (context as Element).visitChildren(redraw);
    }
    _code = code;
    return Builder(builder: widget.builder);
  }
}

/// Same choice as in the settings of the app, which the space has no way to
/// open.
Future<void> chooseLanguage(BuildContext context, WidgetRef ref) async {
  final strings = ref.read(appStringsProvider);
  final controller = ref.read(settingsControllerProvider.notifier);
  final current = ref.read(settingsProvider).languageCode;
  final picked = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(strings.language),
      children: [
        for (final (code, name) in const [
          ('mg', 'Malagasy'),
          ('fr', 'Français'),
          ('en', 'English'),
        ])
          SimpleDialogOption(
            key: ValueKey('language-$code'),
            onPressed: () => Navigator.pop(context, code),
            child: Semantics(
              selected: code == current,
              child: Row(children: [
                Icon(code == current ? Icons.check : null, size: 20),
                const SizedBox(width: 12),
                Expanded(child: Text(name)),
              ]),
            ),
          ),
      ],
    ),
  );
  if (picked != null) await controller.setLanguage(picked);
}
