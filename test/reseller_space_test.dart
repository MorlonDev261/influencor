import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influencor/app/constants/app_constants.dart';
import 'package:influencor/core/providers/settings_providers.dart';
import 'package:influencor/features/reseller/application/space_data.dart';
import 'package:influencor/features/reseller/domain/space_links.dart';
import 'package:influencor/shared/enums/enums.dart';

import 'support/reseller_harness.dart';

void main() {
  if (!AppConstants.resellerEnabled) return;

  group('every page fits', () {
    for (final (name, size, theme, scale) in [
      ('320 px', const Size(320, 640), ThemeMode.light, 1.0),
      (
        '360 px, dark, text at 200 %',
        const Size(360, 740),
        ThemeMode.dark,
        2.0
      ),
      ('desktop, dark', const Size(1280, 800), ThemeMode.dark, 1.0),
    ]) {
      for (final (tier, pages) in [
        ('full', fullPages),
        ('lite', litePages),
        ('full', publicPages),
      ]) {
        testWidgets('$name: ${pages.first} ($tier)', (tester) async {
          final space = await pumpSpace(tester,
              server: FakeServer(tier: tier),
              size: size,
              theme: theme,
              textScale: scale);
          for (final page in pages) {
            await walk(tester, space, page);
          }
          await close(tester);
        });
      }
    }
  });

  group('sign-in', () {
    testWidgets('no account can be created in the app', (tester) async {
      final space = await pumpSpace(tester, session: null);
      for (final page in ['/pro', '/pro/login', '/space']) {
        await walk(tester, space, page, () {
          for (final text in [
            'Créer un compte',
            'Créer mon compte',
            'Devenir revendeur',
          ]) {
            expect(find.text(text), findsNothing, reason: '$page: $text');
          }
        });
      }
      expect(
          spaceRouteFor(
              Uri.parse('https://reseller.poma-original.com/register')),
          '/pro/login');
      await close(tester);
    });

    testWidgets('opens the requested page once signed in', (tester) async {
      final server = FakeServer()
        ..answers['POST /api/mobile/auth/login'] = (
          200,
          {
            'token': 'pma_new',
            'user': {'id': 'u1', 'name': 'Hasina'}
          }
        );
      final space = await pumpSpace(tester, server: server, session: null);
      space.go('/space/orders');
      await settle(tester);
      expect(find.text('Se connecter'), findsOneWidget);

      await tapText(tester, 'Se connecter');
      expect(server.sent('POST', '/api/mobile/auth/login'), isEmpty,
          reason: 'an empty form never leaves the phone');

      await tester.enterText(
          field('E-mail ou téléphone'), ' hasina@poma-demo.mg ');
      await tester.enterText(field('Mot de passe'), 'secret1');
      await tapText(tester, 'Se connecter');

      final body =
          jsonDecode(server.sent('POST', '/api/mobile/auth/login').single.body)
              as Map<String, dynamic>;
      expect(body['identifier'], 'hasina@poma-demo.mg');
      expect(space.store.session?.token, 'pma_new');
      expect(space.settings.value.reseller, isTrue);
      expect(space.location, '/space/orders');
      await tester.scrollUntilVisible(find.text('#D2363HKU'), 300,
          scrollable: find.byType(Scrollable).first);
      expect(server.sent('GET', '/api/reseller/orders').last.headers,
          containsPair('Authorization', 'Bearer pma_new'));
      await close(tester);
    });

    testWidgets('asks for the two-factor code only when the account needs it',
        (tester) async {
      final server = FakeServer()
        ..answers['POST /api/mobile/auth/login'] =
            (401, {'error': 'Code requis.', 'code': 'TWO_FACTOR_REQUIRED'});
      await pumpSpace(tester, server: server, session: null);
      expect(field('Code de vérification'), findsNothing);
      await tester.enterText(field('E-mail ou téléphone'), 'a@b.mg');
      await tester.enterText(field('Mot de passe'), 'secret1');
      await tapText(tester, 'Se connecter');
      expect(field('Code de vérification'), findsOneWidget);
      expect(find.text('Code requis.'), findsNothing);

      await tester.enterText(field('Code de vérification'), '123456');
      await tapText(tester, 'Se connecter');
      expect(server.sent('POST', '/api/mobile/auth/login').last.body,
          contains('"twoFactorCode":"123456"'));
      await close(tester);
    });

    testWidgets('shows the refusal of the server', (tester) async {
      final server = FakeServer()
        ..answers['POST /api/mobile/auth/login'] = (
          401,
          {'error': 'Identifiants incorrects.', 'code': 'INVALID_CREDENTIALS'}
        );
      final space = await pumpSpace(tester, server: server, session: null);
      await tester.enterText(field('E-mail ou téléphone'), 'a@b.mg');
      await tester.enterText(field('Mot de passe'), 'nope');
      await tapText(tester, 'Se connecter');
      expect(find.text('Identifiants incorrects.'), findsOneWidget);
      expect(space.store.session, isNull);
      await close(tester);
    });

    testWidgets('a session closed by the server returns to the sign-in',
        (tester) async {
      final server = FakeServer();
      final space = await pumpSpace(tester, server: server);
      server.answers['GET /api/reseller/orders'] =
          (401, {'error': 'Non authentifié.'});
      space.go('/space/orders');
      await settle(tester);
      expect(find.text('Votre session est terminée. Reconnectez-vous.'),
          findsOneWidget);
      expect(space.store.session, isNull);
      expect(space.settings.value.appMode, AppMode.reseller);
      await close(tester);
    });

    testWidgets('signing out forgets the session here and on the server',
        (tester) async {
      final space = await pumpSpace(tester);
      await tester.tap(find.byKey(const ValueKey('space-menu')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('reseller-sign-out')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('reseller-sign-out-confirm')));
      await settle(tester);
      expect(
          space.server.sent('POST', '/api/mobile/auth/logout'), hasLength(1));
      expect(space.store.session, isNull);
      expect(space.settings.value.appMode, AppMode.clipboard);
      expect(space.location, '/');
      await close(tester);
    });

    testWidgets('signing out works without network', (tester) async {
      final space = await pumpSpace(tester);
      space.server.offline = true;
      await tester.tap(find.byKey(const ValueKey('space-menu')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('reseller-sign-out')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('reseller-sign-out-confirm')));
      await settle(tester);
      expect(space.store.session, isNull);
      expect(space.location, '/');
      await close(tester);
    });
  });

  group('deleting the account', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('space-menu')));
      await settle(tester);
      final item = find.byKey(const ValueKey('delete-account'));
      await tester.ensureVisible(item);
      await settle(tester);
      await tester.tap(item);
      await settle(tester);
    }

    Future<void> confirm(WidgetTester tester) async {
      final button = find.byKey(const ValueKey('delete-account-confirm'));
      await tester.ensureVisible(button);
      await settle(tester);
      await tester.tap(button);
      await settle(tester);
    }

    for (final tier in ['full', 'lite']) {
      testWidgets('erases it, then leaves the space ($tier)', (tester) async {
        final space = await pumpSpace(tester, server: FakeServer(tier: tier));
        await open(tester);
        expect(space.server.sent('DELETE', '/api/profile'), isEmpty,
            reason: 'nothing happens before the confirmation');
        await confirm(tester);
        expect(space.server.sent('DELETE', '/api/profile').single.headers,
            containsPair('Authorization', 'Bearer pma_test'));
        expect(space.store.session, isNull);
        expect(space.settings.value.reseller, isFalse);
        expect(space.location, '/');
        expect(find.text('Votre compte a été supprimé.'), findsOneWidget);
        await close(tester);
      });
    }

    testWidgets('keeping the account sends nothing', (tester) async {
      final space = await pumpSpace(tester);
      await open(tester);
      await tapText(tester, 'Garder mon compte');
      expect(space.server.sent('DELETE', '/api/profile'), isEmpty);
      expect(space.store.session, isNotNull);
      await close(tester);
    });

    testWidgets('a refusal says why and keeps the session', (tester) async {
      const reason =
          'Votre solde revendeur n’est pas nul ou un retrait est en cours. Retirez votre solde ou contactez-nous avant de supprimer votre compte.';
      final server = FakeServer()
        ..answers['DELETE /api/profile'] =
            (409, {'error': reason, 'reason': 'reseller-balance'});
      final space = await pumpSpace(tester, server: server);
      await open(tester);
      await confirm(tester);
      expect(find.text(reason), findsOneWidget);
      expect(space.store.session, isNotNull);
      expect(space.location, '/space');
      await close(tester);
    });

    testWidgets('without network the account stays', (tester) async {
      final space = await pumpSpace(tester);
      await open(tester);
      space.server.offline = true;
      await confirm(tester);
      expect(
          find.text(
              'Connexion impossible. Vérifiez votre réseau, puis réessayez.'),
          findsWidgets);
      expect(space.store.session, isNotNull);
      await close(tester);
    });

    testWidgets('fits a small screen with large text', (tester) async {
      await pumpSpace(tester, size: const Size(320, 640), textScale: 2);
      await open(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Garder mon compte'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  });

  group('access', () {
    testWidgets('a « Revendeur simple » never reaches a shop page',
        (tester) async {
      final space = await pumpSpace(tester, server: FakeServer(tier: 'lite'));
      for (final page in ['/space/orders', '/space/storefront']) {
        space.go(page);
        await settle(tester);
        expect(space.location, '/space', reason: page);
      }
      expect(space.server.sent('GET', '/api/reseller/orders'), isEmpty);
      expect(find.text('Portefeuille'), findsOneWidget);
      expect(find.text('Commandes'), findsNothing);
      await close(tester);
    });

    for (final (name, profile, text) in [
      ('no application', <String, dynamic>{}, 'Réservé aux revendeurs'),
      (
        'pending application',
        {
          'application': {'status': 'PENDING'}
        },
        "Demande en cours d'examen"
      ),
      (
        'refused application',
        {
          'simpleResellerEligible': true,
          'application': {'status': 'REJECTED', 'rejectionReason': 'Dossier'}
        },
        'Motif : Dossier'
      ),
      (
        'suspended account',
        {
          'reseller': {'tier': 'FULL', 'status': 'SUSPENDED'}
        },
        'Compte suspendu'
      ),
    ]) {
      testWidgets('$name has its own home', (tester) async {
        final server = FakeServer()
          ..answers['GET /api/reseller'] = (200, profile);
        await pumpSpace(tester, server: server);
        expect(find.text(text), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        await close(tester);
      });
    }

    testWidgets('leaving the space and coming back keeps the session',
        (tester) async {
      final space = await pumpSpace(tester);
      expect(space.location, '/space');
      final settings =
          space.container.read(settingsControllerProvider.notifier);
      await settings.setAppMode(AppMode.clipboard);
      await settle(tester);
      expect(space.location, '/');
      space.go('/space/orders');
      await settle(tester);
      expect(space.location, '/', reason: 'closed while in the clipboard');
      await settings.setAppMode(AppMode.reseller);
      await settle(tester);
      expect(space.location, '/space');
      expect(space.store.session, isNotNull);
      await close(tester);
    });
  });

  group('network trouble', () {
    testWidgets('an unreachable server offers to try again', (tester) async {
      final server = FakeServer()..offline = true;
      await pumpSpace(tester, server: server);
      expect(find.text('Chargement impossible'), findsOneWidget);
      server.offline = false;
      await tapText(tester, 'Réessayer');
      expect(find.text('Solde disponible'), findsOneWidget);
      await close(tester);
    });

    testWidgets('a failed refresh keeps what is on screen', (tester) async {
      final space = await pumpSpace(tester);
      expect(find.text('Solde disponible'), findsOneWidget);
      space.server.offline = true;
      space.container.read(spaceRevisionProvider.notifier).refresh();
      await settle(tester);
      expect(find.text('Solde disponible'), findsOneWidget);
      expect(space.store.session, isNotNull);
      await close(tester);
    });
  });

  group('withdrawal', () {
    Future<Space> open(WidgetTester tester, FakeServer server) async {
      final space = await pumpSpace(tester, server: server);
      await tester.tap(find.byKey(const ValueKey('withdraw')));
      await settle(tester);
      return space;
    }

    testWidgets('sends the whole balance and the account, once',
        (tester) async {
      final server = FakeServer()
        ..answers['POST /api/reseller/withdrawals'] = (
          201,
          {
            'withdrawal': {'id': 'w1', 'amount': 103668, 'status': 'PENDING'}
          }
        );
      await open(tester, server);

      // The white button of the balance card must not whiten the one here.
      final button = tester
          .element(find.widgetWithText(FilledButton, 'Confirmer le retrait'));
      expect(
          FilledButtonTheme.of(button)
              .style
              ?.backgroundColor
              ?.resolve(const {}),
          isNot(Colors.white));

      await tapText(tester, 'Confirmer le retrait');
      expect(find.text('Saisissez un numéro Mobile Money malgache valide.'),
          findsOneWidget);
      expect(server.sent('POST', '/api/reseller/withdrawals'), isEmpty);

      await tester.enterText(field('Numéro Mobile Money'), '034 12 345 67');
      await tester.enterText(field('Nom du titulaire'), 'Hasina');
      await tester.pump();
      final confirm = find.text('Confirmer le retrait');
      await tester.ensureVisible(confirm);
      await settle(tester);
      // Two taps in the same frame, on a slow network.
      server.gate = Completer<void>();
      await tester.tap(confirm);
      await tester.tap(confirm, warnIfMissed: false);
      await settle(tester);
      expect(find.text('Envoi…'), findsOneWidget);
      server.gate!.complete();
      server.gate = null;
      await settle(tester);

      final sent = server.sent('POST', '/api/reseller/withdrawals');
      expect(sent, hasLength(1));
      final body = jsonDecode(sent.single.body) as Map<String, dynamic>;
      expect(body['amount'], 103668);
      expect(body['paymentMethod'], 'MOBILE_MONEY');
      expect(body['paymentProvider'], 'MVOLA');
      expect(body['remember'], isTrue);
      expect(find.text('Demande envoyée'), findsOneWidget);
      await close(tester);
    });

    testWidgets('refuses more than the balance before asking the server',
        (tester) async {
      final server = FakeServer();
      await open(tester, server);
      await tester.enterText(
          field('Montant à retirer (ArCoin)'), '999 999 999');
      await tapText(tester, 'Confirmer le retrait');
      expect(find.text('Ce montant dépasse votre solde disponible.'),
          findsOneWidget);
      expect(server.sent('POST', '/api/reseller/withdrawals'), isEmpty);
      await close(tester);
    });

    testWidgets('only one request at a time', (tester) async {
      final server = FakeServer()
        ..answers['GET /api/reseller/withdrawals'] = (
          200,
          {
            'withdrawals': [
              {'id': 'w1', 'amount': 10, 'status': 'PENDING'}
            ]
          }
        );
      await pumpSpace(tester, server: server);
      expect(find.text('Retrait en cours'), findsOneWidget);
      expect(
          tester
              .widget<FilledButton>(find.byKey(const ValueKey('withdraw')))
              .onPressed,
          isNull);
      await close(tester);
    });
  });

  group('shop', () {
    testWidgets('a price below the official one is refused, a good one saved',
        (tester) async {
      final server = FakeServer();
      final catalog =
          jsonDecode(jsonEncode(recordedJson('full', '/api/reseller/products')))
              as Map<String, dynamic>;
      catalog['canCustomizePrices'] = true;
      server.answers['GET /api/reseller/products'] = (200, catalog);
      final space = await pumpSpace(tester, server: server);
      space.go('/space/products');
      await settle(tester);
      final first = (catalog['products'] as List).first as Map;
      final edit = find.text('Modifier le prix').first;
      await tester.ensureVisible(edit);
      await tester.pump();
      await tester.tap(edit);
      await settle(tester);

      await tester.enterText(field('Votre prix de vente (Ar)'), '10');
      await tapText(tester, 'Enregistrer');
      expect(find.textContaining('ne peut pas être inférieur'), findsOneWidget);

      final price = (first['officialPrice'] as num).toInt() + 50000;
      await tester.enterText(field('Votre prix de vente (Ar)'), '$price');
      await tapText(tester, 'Enregistrer');
      final body =
          jsonDecode(server.sent('PATCH', '/api/reseller/products').single.body)
              as Map<String, dynamic>;
      expect(body, {'productId': first['id'], 'storePrice': price});
      await close(tester);
    });

    testWidgets('saves the name of the shop with everything else unchanged',
        (tester) async {
      final space = await pumpSpace(tester);
      space.go('/space/storefront');
      await settle(tester);
      await tester.ensureVisible(field('Nom de votre application'));
      await tester.enterText(field('Nom de votre application'), 'Hasina Tech');
      await tester.pump();
      await tapText(tester, 'Enregistrer');
      final body = jsonDecode(space.server
          .sent('PATCH', '/api/reseller/storefront')
          .single
          .body) as Map<String, dynamic>;
      expect(body['appName'], 'Hasina Tech');
      expect(body['storeName'], 'Hasina Mobile');
      expect((body['theme'] as Map)['preset'], 'ocean');
      await close(tester);
    });
  });

  testWidgets('a page without its own tab lights the one it belongs to',
      (tester) async {
    final space = await pumpSpace(tester);
    for (final (page, tab) in [
      ('/space', 0),
      ('/space/customers', 1),
      ('/space/products', 2),
      ('/space/stats', 3),
    ]) {
      space.go(page);
      await settle(tester);
      expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          tab,
          reason: page);
    }
    await close(tester);
  });

  testWidgets('the promo code is cleaned and sent under the expected name',
      (tester) async {
    final space = await pumpSpace(tester);
    await tapText(tester, 'Modifier');
    await tester.enterText(field('Nouveau code promo'), 'ha sina-26');
    await tapText(tester, 'Enregistrer');
    expect(
        jsonDecode(space.server
            .sent('PATCH', '/api/reseller/referral-code')
            .single
            .body),
        {'code': 'HASINA26'});
    await close(tester);
  });

  testWidgets('a notification is marked as read and opens its order',
      (tester) async {
    final space = await pumpSpace(tester);
    space.go('/space/notifications');
    await settle(tester);
    await tapText(tester, 'Nouvelle commande');
    expect(
        jsonDecode(space.server
            .sent('PATCH', '/api/reseller/notifications')
            .single
            .body),
        {'notificationId': 'n1'});
    expect(space.location, '/space/orders/ABCD1234');
    await tester.tap(find.byTooltip('Retour').last);
    await settle(tester);
    expect(space.location, '/space/notifications');
    await close(tester);
  });
}
