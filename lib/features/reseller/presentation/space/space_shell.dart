import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/widgets/app_header_title.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/providers/settings_providers.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../shared/enums/enums.dart';
import '../../application/live_updates.dart';
import '../../application/session.dart';
import '../../application/space_data.dart';
import '../../data/models/account.dart';
import '../../data/reseller_config.dart';
import '../../domain/formats.dart';
import '../auth/login_screen.dart';
import 'delete_account_sheet.dart';
import 'share_sheet.dart';
import 'space_theme.dart';
import 'states.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

/// Who may open a page. The server checks again on every call: this only avoids
/// showing a page that could not load.
enum SpaceNeed {
  /// Anyone signed in (home: what an account without a space can do).
  any,

  /// An active account, with or without a shop.
  member,

  /// A validated reseller.
  full,
}

typedef _Tab = ({
  String path,
  String label,
  String short,
  IconData icon,
  List<String> covers,
  bool wideOnly
});

List<_Tab> get _fullTabs => [
      (
        path: '/space',
        label: tr('Accueil'),
        short: tr('Accueil'),
        icon: Icons.home_outlined,
        covers: [],
        wideOnly: false
      ),
      (
        path: '/space/orders',
        label: tr('Commandes'),
        short: tr('Commandes'),
        icon: Icons.inventory_2_outlined,
        covers: ['/space/customers'],
        wideOnly: false
      ),
      (
        path: '/space/customers',
        label: tr('Clients'),
        short: tr('Clients'),
        icon: Icons.people_outline,
        covers: [],
        wideOnly: true
      ),
      (
        path: '/space/storefront',
        label: tr('Ma boutique'),
        short: tr('Boutique'),
        icon: Icons.storefront_outlined,
        covers: ['/space/products'],
        wideOnly: false
      ),
      (
        path: '/space/earnings',
        label: tr('Revenus'),
        short: tr('Revenus'),
        icon: Icons.bar_chart,
        covers: ['/space/withdrawals', '/space/stats'],
        wideOnly: false
      ),
      (
        path: '/space/stats',
        label: tr('Statistiques'),
        short: tr('Statistiques'),
        icon: Icons.trending_up,
        covers: [],
        wideOnly: true
      ),
    ];

List<_Tab> get _liteTabs => [
      (
        path: '/space',
        label: tr('Accueil'),
        short: tr('Accueil'),
        icon: Icons.home_outlined,
        covers: [],
        wideOnly: false
      ),
      (
        path: '/space/share-products',
        label: tr('Produits à partager'),
        short: tr('Produits'),
        icon: Icons.inventory_2_outlined,
        covers: [],
        wideOnly: false
      ),
      (
        path: '/space/shares',
        label: tr('Mes partages'),
        short: tr('Partages'),
        icon: Icons.share_outlined,
        covers: [],
        wideOnly: false
      ),
      (
        path: '/space/wallet',
        label: tr('Mon portefeuille'),
        short: tr('Portefeuille'),
        icon: Icons.account_balance_wallet_outlined,
        covers: ['/space/withdrawals'],
        wideOnly: false
      ),
    ];

bool _under(String location, String path) =>
    location == path || (path != '/space' && location.startsWith('$path/'));

/// Frame of every page of the space: checks the session and the account, then
/// draws header and navigation around [child].
class SpacePage extends ConsumerWidget {
  const SpacePage({
    required this.location,
    required this.child,
    this.need = SpaceNeed.any,
    this.parent,
    this.title,
    super.key,
  });

  final String location;
  final Widget child;
  final SpaceNeed need;

  /// Page above this one (detail pages): where « back » leads when the page was
  /// opened from a link.
  final String? parent;
  final String? title;

  void _back(BuildContext context) {
    if (context.canPop()) return context.pop();
    if (parent != null) return context.go(parent!);
    if (location != '/space') return context.go('/space');
    unawaited(SystemNavigator.pop());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => SpaceLanguage(
      builder: (context) => PopScope<Object?>(
            canPop: context.canPop(),
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _back(context);
            },
            child: Theme(
              data: spaceTheme(Theme.of(context)),
              child: Builder(builder: (context) => _gate(context, ref)),
            ),
          ));

  Widget _gate(BuildContext context, WidgetRef ref) {
    // Browsers block calls to another site: the web version of the app sends
    // the user to the website instead.
    if (kIsWeb) return _frame(context, ref, const _OpenInBrowser());

    final session = ref.watch(sessionProvider);
    if (session.isLoading && !session.hasValue) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    // Same address: once signed in, the requested page opens by itself.
    if (session.value == null) return const LoginScreen(inSpace: true);
    ref.watch(pushRegistrationProvider);
    ref.watch(liveUpdatesProvider);

    final profile = ref.watch(profileProvider);
    if (!profile.hasValue) {
      return _frame(
        context,
        ref,
        SpaceBody(refreshable: false, blocks: [
          profile.hasError && !profile.isLoading
              ? ErrorPanel(profile.error!,
                  onRetry: () => ref.invalidate(profileProvider))
              : const Skeleton(rows: 4),
        ]),
      );
    }

    final access = profile.requireValue.access;
    final allowed = switch (need) {
      SpaceNeed.any => true,
      SpaceNeed.member =>
        access == SpaceAccess.full || access == SpaceAccess.lite,
      SpaceNeed.full => access == SpaceAccess.full,
    };
    if (!allowed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/space');
      });
      return _frame(context, ref,
          const SpaceBody(refreshable: false, blocks: [Skeleton(rows: 4)]));
    }
    return _frame(context, ref, child, access);
  }

  Widget _frame(BuildContext context, WidgetRef ref, Widget body,
      [SpaceAccess? access]) {
    final isFull = access == SpaceAccess.full;
    final tabs = isFull
        ? _fullTabs
        : access == SpaceAccess.lite
            ? _liteTabs
            : const <_Tab>[];
    final wide = context.isWide;
    final shown = [
      for (final t in tabs)
        if (wide || !t.wideOnly) t,
    ];
    var selected = shown.indexWhere((t) => _under(location, t.path));
    if (selected < 0) {
      selected = shown
          .indexWhere((t) => t.covers.any((path) => _under(location, path)));
    }
    final colors = context.colors;
    final detail = parent != null;

    final content = wide && shown.isNotEmpty
        ? Row(
            children: [
              NavigationRail(
                scrollable: true,
                labelType: NavigationRailLabelType.all,
                selectedIndex: selected < 0 ? null : selected,
                onDestinationSelected: (i) => context.go(shown[i].path),
                destinations: [
                  for (final t in shown)
                    NavigationRailDestination(
                        icon: Icon(t.icon), label: Text(t.label)),
                ],
              ),
              VerticalDivider(width: 1, color: colors.border),
              Expanded(child: body),
            ],
          )
        : body;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppHeaderTitle.heightWithBadge,
        automaticallyImplyLeading: false,
        leading: detail
            ? IconButton(
                tooltip: tr('Retour'),
                icon: const Icon(Icons.arrow_back),
                onPressed: () => _back(context),
              )
            : null,
        title: detail
            ? Text(title == null ? '' : tr(title!),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))
            : const AppHeaderTitle(showModeBadge: true),
        actions: [
          if (wide && access != null && tabs.isNotEmpty) const _LevelBadge(),
          if (wide && isFull) const _HeaderBalance(),
          if (isFull && location != '/space/notifications') const _Bell(),
          const _SpaceMenu(),
        ],
      ),
      body: SafeArea(top: false, child: content),
      bottomNavigationBar: wide || shown.isEmpty || detail
          ? null
          : NavigationBar(
              selectedIndex: selected < 0 ? 0 : selected,
              onDestinationSelected: (i) => context.go(shown[i].path),
              destinations: [
                for (final t in shown)
                  NavigationDestination(
                      icon: Icon(t.icon), label: t.short, tooltip: t.label),
              ],
            ),
    );
  }
}

class _LevelBadge extends ConsumerWidget {
  const _LevelBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(levelProvider).value;
    if (level == null) return const SizedBox.shrink();
    final color = context.colors.level(level.level);
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Row(children: [
        Icon(Icons.military_tech_outlined, size: 20, color: color),
        const SizedBox(width: 4),
        Text(trServer(level.label),
            semanticsLabel: tr('Niveau {0}', [trServer(level.label)]),
            style: TextStyle(color: color, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

class _HeaderBalance extends ConsumerWidget {
  const _HeaderBalance();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(profileProvider).value?.account?.balance;
    if (balance == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Pill(Fmt.coins(balance),
          tone: Tone.accent, icon: Icons.account_balance_wallet_outlined),
    );
  }
}

class _Bell extends ConsumerWidget {
  const _Bell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadProvider).value ?? 0;
    return IconButton(
      tooltip: unread == 0
          ? tr('Notifications')
          : trn(unread, 'Notifications, {0} non lue',
              'Notifications, {0} non lues'),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_none),
      ),
      onPressed: () => context.push('/space/notifications'),
    );
  }
}

/// Leaves the space for the clipboard; the session is kept. The router follows
/// the mode.
Future<void> backToClipboard(WidgetRef ref) =>
    ref.read(settingsControllerProvider.notifier).setAppMode(AppMode.clipboard);

Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final strings = ref.read(appStringsProvider);
  final ok = await showConfirmDialog(
    context,
    title: strings.resellerSignOutTitle,
    message: strings.resellerSignOutBody,
    confirmLabel: strings.resellerSignOut,
    cancelLabel: strings.cancel,
    confirmKey: const ValueKey('reseller-sign-out-confirm'),
  );
  if (ok) await ref.read(sessionProvider.notifier).signOut();
}

class _SpaceMenu extends ConsumerWidget {
  const _SpaceMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final signedIn = ref.watch(sessionProvider).value != null;
    PopupMenuItem<VoidCallback> item(
            IconData icon, String label, VoidCallback action,
            {Key? key}) =>
        PopupMenuItem(
          key: key,
          value: action,
          child: Row(children: [
            Icon(icon, size: 20, color: context.colors.muted),
            const SizedBox(width: 12),
            Flexible(child: Text(label)),
          ]),
        );
    return PopupMenuButton<VoidCallback>(
      key: const ValueKey('space-menu'),
      tooltip: tr('Menu'),
      icon: const Icon(Icons.more_vert),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        item(
          dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          dark ? tr('Thème clair') : tr('Thème sombre'),
          () => unawaited(ref
              .read(settingsControllerProvider.notifier)
              .setThemeMode(dark ? ThemeMode.light : ThemeMode.dark)),
        ),
        item(Icons.language, strings.language,
            () => unawaited(chooseLanguage(context, ref)),
            key: const ValueKey('space-language')),
        item(Icons.help_outline, tr('Aide et règles'),
            () => unawaited(context.push('/pro/help'))),
        item(Icons.gavel_outlined, tr('Conditions du programme'),
            () => unawaited(context.push('/pro/terms'))),
        item(Icons.content_paste, tr('Retour au presse-papiers'),
            () => unawaited(backToClipboard(ref))),
        item(Icons.logout, strings.resellerSignOut,
            () => unawaited(confirmSignOut(context, ref)),
            key: const ValueKey('reseller-sign-out')),
        if (signedIn)
          item(Icons.delete_forever_outlined, tr('Supprimer mon compte'),
              () => unawaited(showDeleteAccount(context, ref)),
              key: const ValueKey('delete-account')),
      ],
    );
  }
}

class _OpenInBrowser extends ConsumerWidget {
  const _OpenInBrowser();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    return SpaceBody(refreshable: false, blocks: [
      StatePanel(
        icon: Icons.open_in_browser,
        title: strings.accessPro,
        message: strings.resellerUnsupportedBody,
        action: FilledButton(
          onPressed: () => unawaited(openOutside(ResellerConfig.homeUri)),
          child: Text(strings.resellerOpenInBrowser),
        ),
      ),
    ]);
  }
}
