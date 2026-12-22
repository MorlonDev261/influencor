import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influencor/app/constants/app_constants.dart';
import 'package:influencor/features/reseller/domain/formats.dart';
import 'package:influencor/features/reseller/l10n/help_translations.dart';
import 'package:influencor/features/reseller/l10n/server_translations.dart';
import 'package:influencor/features/reseller/l10n/space_text.dart';
import 'package:influencor/features/reseller/l10n/space_translations.dart';

import 'support/reseller_harness.dart';

/// First argument of `tr('…')`, and both sentences of `trn(n, '…', '…')`.
final _literal = RegExp(
    r'''\btrn?\(\s*(?:[\w.!]+,\s*)?('(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*")(?:,\s*('(?:\\.|[^'\\])*'))?''');

String _read(String literal) => literal
    .substring(1, literal.length - 1)
    .replaceAll(r'\u00a0', '\u00a0')
    .replaceAllMapped(RegExp(r'\\(.)'), (m) => m[1] == 'n' ? '\n' : m[1]!);

/// What must be the same in the three languages of a sentence.
String _marks(String text) => [
      ...(RegExp(r'\{\d\}').allMatches(text).map((m) => m[0]!).toSet().toList()
        ..sort()),
      '${'**'.allMatches(text).length} bold',
      '${'`'.allMatches(text).length} code',
    ].join(' ');

/// French words that neither English nor Malagasy use.
final _french = RegExp(
    r'[éêèç]|\b(le|les|du|vous|votre|vos|une|est|dans|pour|avec|sur|aucun|mes)\b',
    caseSensitive: false);

/// Data, not words of the app: the slogan of the shop and the names of the
/// products, which come from the catalogue in French.
final _data = [
  'Votre boutique mobile de confiance',
  for (final (tier, key) in [
    ('full', '/api/reseller/products'),
    ('lite', '/api/referral/products'),
  ])
    for (final p in recordedJson(tier, key)['products'] as List)
      (p as Map)['name'] as String,
];

Iterable<String> _frenchWords(WidgetTester tester) =>
    _shown(tester).where((t) => _french.hasMatch(t) && !_data.any(t.contains));

/// Every text on screen, tooltips included.
Set<String> _shown(WidgetTester tester) => {
      for (final p in tester.renderObjectList<RenderParagraph>(
          find.byWidgetPredicate((w) => w is RichText, skipOffstage: false)))
        p.text.toPlainText(includePlaceholders: false),
      for (final t in tester.widgetList<Tooltip>(find.byType(Tooltip)))
        t.message ?? '',
    };

void main() {
  tearDown(() {
    SpaceText.code = 'fr';
    SpaceText.missing.clear();
  });

  group('translations', () {
    test('every sentence of the screens has both', () {
      final unknown = <String>[];
      for (final file in Directory('lib/features/reseller')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) =>
              f.path.endsWith('.dart') && !f.path.contains('translations'))) {
        for (final m in _literal.allMatches(file.readAsStringSync())) {
          for (final literal in [m[1]!, if (m[0]!.startsWith('trn')) m[2]!]) {
            final text = _read(literal);
            if (!spaceTranslations.containsKey(text)) unknown.add(text);
          }
        }
      }
      expect(unknown, isEmpty);
    });

    test('keep the variable parts and the markup of the French', () {
      for (final (french, (en, mg)) in [
        for (final e in [
          ...spaceTranslations.entries,
          ...serverTranslations.entries,
          ...helpTranslations.entries,
        ])
          (e.key, e.value),
      ]) {
        expect(_marks(en), _marks(french), reason: en);
        expect(_marks(mg), _marks(french), reason: mg);
        expect(en.trim(), isNotEmpty, reason: french);
        expect(mg.trim(), isNotEmpty, reason: french);
      }
    });

    test('server sentences are recognised, the others are kept', () {
      const order = '350 000 Ar via votre boutique. '
          'Gain prévu : 12 000 ArCoin, crédité au paiement.';
      expect(trServer(order), order);

      SpaceText.code = 'en';
      expect(
          trServer(order),
          '350 000 Ar through your shop. '
          'Expected earnings: 12 000 ArCoin, added when it is paid.');
      expect(trServer('Identifiant ou mot de passe incorrect.'),
          'Wrong email, phone or password.');
      expect(
          trServer('Motif : dossier incomplet'), 'Reason: dossier incomplet');
      expect(
          trServer('Phrase ajoutée plus tard.'), 'Phrase ajoutée plus tard.');

      SpaceText.code = 'mg';
      expect(trServer('Niveau Gold atteint'), 'Tonga amin’ny ambaratonga Gold');
    });

    test('the help is translated here, the terms by the server', () {
      Iterable<String> texts(Object? json, [String key = '']) => switch (json) {
            _
                when const ['icon', 'type', 'tone', 'state', 'value']
                    .contains(key) =>
              const [],
            final Map<dynamic, dynamic> m =>
              m.entries.expand((e) => texts(e.value, '${e.key}')),
            final List<dynamic> l => l.expand((v) => texts(v, key)),
            final String text => [text],
            _ => const [],
          };
      Iterable<String> page(String name) =>
          texts(recordedJson('full', '/api/reseller/program/$name'));

      SpaceText.code = 'mg';
      expect(page('about'), isNotEmpty);
      expect(
          page('about').where((t) => trServer(t) == t && _french.hasMatch(t)),
          isEmpty);

      for (final code in ['fr', 'en', 'mg']) {
        SpaceText.code = code;
        final terms = page('terms/$code');
        expect(terms, isNotEmpty);
        expect(terms.where((t) => trServer(t) != t), isEmpty);
        if (code != 'fr') expect(terms.where(_french.hasMatch), isEmpty);
      }
    });

    test('dates and counts follow the language', () {
      final day = DateTime.utc(2026, 12, 10, 9);
      expect(Fmt.longDate(day), '10 décembre 2026');
      expect(trn(0, '{0} vente', '{0} ventes'), '0 vente');
      expect(Fmt.serverDate('10 déc. 2026, 10:00'), '10 déc. 2026, 10:00');

      SpaceText.code = 'en';
      expect(Fmt.longDate(day), '10 December 2026');
      expect(trn(0, '{0} vente', '{0} ventes'), '0 sales');
      expect(trn(1, '{0} vente', '{0} ventes'), '1 sale');
      expect(Fmt.serverDate('10 déc. 2026, 10:00'), '10 Dec 2026, 10:00');
      expect(Fmt.serverDate('août 2026'), 'August 2026');
      // A name or a reference is never mistaken for a date.
      expect(Fmt.serverDate('Mars Rakoto'), 'Mars Rakoto');

      SpaceText.code = 'mg';
      expect(Fmt.longDate(day), '10 desambra 2026');
    });
  });

  if (!AppConstants.resellerEnabled) return;

  for (final language in ['en', 'mg']) {
    for (final (tier, pages) in [
      ('full', fullPages),
      ('lite', litePages),
      ('full', publicPages),
    ]) {
      testWidgets('no French left in $language: ${pages.first} ($tier)',
          (tester) async {
        final space = await pumpSpace(tester,
            server: FakeServer(tier: tier),
            size: const Size(320, 640),
            language: language);
        final left = <String>{};
        for (final page in pages) {
          await walk(tester, space, page, () {
            left.addAll([
              for (final text in _frenchWords(tester)) '$page: $text',
            ]);
          });
        }
        expect(left, isEmpty);
        expect(SpaceText.missing, isEmpty);
        await close(tester);
      });
    }
  }

  for (final (tier, pages) in [
    ('full', fullPages),
    ('lite', litePages),
    ('full', publicPages),
  ]) {
    testWidgets('Malagasy fits with text at 200 %: ${pages.first} ($tier)',
        (tester) async {
      final space = await pumpSpace(tester,
          server: FakeServer(tier: tier),
          size: const Size(360, 740),
          textScale: 2,
          language: 'mg');
      for (final page in pages) {
        await walk(tester, space, page);
      }
      await close(tester);
    });
  }

  for (final language in ['en', 'mg']) {
    testWidgets('the sheets have no French left in $language', (tester) async {
      final server = FakeServer();
      server.answers['GET /api/reseller/products'] = (
        200,
        {
          ...recordedJson('full', '/api/reseller/products'),
          'canCustomizePrices': true
        }
      );
      final space = await pumpSpace(tester,
          server: server, size: const Size(320, 640), language: language);
      // Set by the first page: the labels below are in that language.
      for (final (page, button, target) in [
        ('/space', 'withdraw', find.byKey(const ValueKey('withdraw'))),
        (
          '/space',
          'share',
          find.text(tr('Partager ma boutique'), skipOffstage: false)
        ),
        (
          '/space/earnings',
          'export',
          find.text(tr('Exporter'), skipOffstage: false)
        ),
        (
          '/space/products',
          'price',
          find.text(tr('Modifier le prix'), skipOffstage: false)
        ),
        (
          '/space/storefront',
          'colour',
          find.byTooltip(tr('Changer : {0}', [tr('Couleur principale')]),
              skipOffstage: false)
        ),
      ]) {
        space.go(page);
        await settle(tester);
        final view = find.byType(CustomScrollView).last;
        for (var i = 0; i < 20 && target.evaluate().isEmpty; i++) {
          await tester.drag(view, const Offset(0, -300));
          await settle(tester);
        }
        await tester.ensureVisible(target.first);
        await settle(tester);
        await tester.tap(target.first);
        await settle(tester);
        expect(tester.takeException(), isNull, reason: button);
        expect(_frenchWords(tester), isEmpty, reason: button);
        final exit = find.byTooltip(tr('Fermer'));
        expect(exit, findsWidgets, reason: button);
        await tester.tap(exit.last);
        await settle(tester);
      }
      expect(SpaceText.missing, isEmpty);
      await close(tester);
    });
  }

  testWidgets('the terms follow the app, or the language of the link',
      (tester) async {
    final space = await pumpSpace(tester, language: 'en');
    space.go('/pro/terms');
    await settle(tester);
    expect(find.textContaining('the French version prevails'), findsOneWidget);
    expect(find.text('1. Joining & Approval'), findsOneWidget);

    space.go('/pro/terms?lang=mg');
    await settle(tester);
    expect(find.text('1. Fidirana & Fankatoavana'), findsOneWidget);

    // Choosing a language on the page wins over the link.
    await tester.tap(find.byKey(const ValueKey('space-language')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('language-fr')));
    await settle(tester);
    expect(find.text('1. Adhésion & Validation'), findsOneWidget);

    space.go('/pro/terms?lang=fr');
    await settle(tester);
    expect(find.text('1. Adhésion & Validation'), findsOneWidget);
    expect(find.textContaining('prevails'), findsNothing);
    await close(tester);
  });

  testWidgets('the language is chosen in the menu and applies at once',
      (tester) async {
    final space = await pumpSpace(tester);
    expect(find.text('Accueil'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('space-menu')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('space-language')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('language-mg')));
    await settle(tester);

    expect(space.settings.value.languageCode, 'mg');
    expect(find.text('Fandraisana'), findsOneWidget);
    expect(find.text('Accueil'), findsNothing);
    expect(_frenchWords(tester), isEmpty);
    await close(tester);
  });

  testWidgets('changing the language keeps what was typed', (tester) async {
    await pumpSpace(tester, session: null);
    await tester.enterText(field('E-mail ou téléphone'), '0341234567');
    await tester.tap(find.byKey(const ValueKey('space-language')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('language-en')));
    await settle(tester);

    expect(field('Email or phone'), findsOneWidget);
    expect(find.text('0341234567'), findsOneWidget);
    expect(find.text('Forgotten password?'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a page opened without an account follows the language too',
      (tester) async {
    final space = await pumpSpace(tester, session: null);
    for (final page in publicPages) {
      for (final code in ['mg', 'fr']) {
        space.go(page);
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('space-language')));
        await settle(tester);
        await tester.tap(find.byKey(ValueKey('language-$code')));
        await settle(tester);
        if (code == 'mg') {
          expect(_frenchWords(tester), isEmpty, reason: page);
        }
      }
    }
    await close(tester);
  });

  testWidgets('a refusal of the server is said in the language of the app',
      (tester) async {
    final server = FakeServer()
      ..answers['POST /api/mobile/auth/login'] = (
        401,
        {
          'error': 'Identifiant ou mot de passe incorrect.',
          'code': 'INVALID_CREDENTIALS'
        }
      );
    await pumpSpace(tester, server: server, session: null, language: 'mg');
    await tester.enterText(field('E-mail na telefaonina'), '0341234567');
    await tester.enterText(field('Teny miafina'), 'wrong-password');
    await tapText(tester, 'Hiditra');
    expect(
        find.textContaining('Diso ny e-mail, ny telefaonina'), findsOneWidget);
    await close(tester);
  });
}
