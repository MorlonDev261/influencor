import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/space_data.dart';
import '../../data/reseller_config.dart';
import '../../data/api/endpoints.dart';
import '../../data/models/account.dart';
import '../../data/models/sales.dart';
import '../../data/models/shop.dart';
import '../../domain/formats.dart';
import '../../domain/share_content.dart';
import 'cards.dart';
import 'orders_screens.dart';
import 'referral_screens.dart';
import 'share_sheet.dart';
import 'space_shell.dart';
import 'space_theme.dart';
import 'states.dart';
import 'wallet.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

/// `/space`: the home that matches the state of the account.
class SpaceHomeScreen extends ConsumerWidget {
  const SpaceHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).value;
    if (profile == null) {
      return const SpaceBody(blocks: [Skeleton(rows: 4)]);
    }
    return switch (profile.access) {
      SpaceAccess.full => const _FullHome(),
      SpaceAccess.lite => const ReferralHomeScreen(),
      SpaceAccess.suspended => const _Suspended(),
      SpaceAccess.pending => const _Pending(),
      SpaceAccess.refused =>
        _Refused(reason: profile.application?.rejectionReason),
      SpaceAccess.none => const _NotYet(),
    };
  }
}

class _FullHome extends StatelessWidget {
  const _FullHome();

  @override
  Widget build(BuildContext context) => SpaceBody(blocks: [
        Loaded<Dashboard>(
          dashboardProvider,
          skeleton: const Skeleton(rows: 4, height: 110),
          builder: (context, d) => SpaceColumns(
            left: [
              _StoreRow(d),
              BalanceHero(amount: d.available),
              if (!d.store.setupCompleted) _Onboarding(d),
              SpaceCard(
                onTap: () => context.go('/space/earnings'),
                child: Row(children: [
                  const IconTile(Icons.monetization_on_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SpaceStack(gap: 2, [
                      Muted(tr('Commissions en attente')),
                      Text(Fmt.coins(d.pending),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900)),
                    ]),
                  ),
                  Icon(Icons.chevron_right, color: context.colors.muted),
                ]),
              ),
              const LevelCard(),
              const PromoCodeCard(),
            ],
            right: const [ActivityCard(), _RecentOrders(), SupportCard()],
          ),
        ),
      ]);
}

class _StoreRow extends StatelessWidget {
  const _StoreRow(this.dashboard);
  final Dashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final store = dashboard.store;
    final url = store.url;
    return SpaceCard(
      onTap: () => context.go('/space/storefront'),
      child: SpaceStack(gap: 12, [
        Row(children: [
          const IconTile(Icons.storefront_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Text(store.name,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          ),
          Icon(Icons.chevron_right, color: context.colors.muted),
        ]),
        if (url != null)
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (store.shareable)
              FilledButton.icon(
                onPressed: () => unawaited(showShareSheet(
                    context, ShareContent.store(store.name, url))),
                icon: const Icon(Icons.share_outlined, size: 18),
                label: Text(tr('Partager ma boutique')),
              ),
            CopyButton(
                text: url,
                label: tr('Copier le lien'),
                copied: tr('Lien copié')),
          ]),
      ]),
    );
  }
}

/// What is left to do before the shop is complete.
class _Onboarding extends StatelessWidget {
  const _Onboarding(this.dashboard);
  final Dashboard dashboard;

  @override
  Widget build(BuildContext context) => SpaceCard(
        title: tr('Terminez votre boutique'),
        icon: Icons.checklist,
        child: SpaceStack(gap: 10, [
          for (final step in dashboard.onboarding)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(
                switch (step.state) {
                  'done' => Icons.check_circle,
                  'locked' => Icons.lock_outline,
                  _ => Icons.radio_button_unchecked,
                },
                semanticLabel: switch (step.state) {
                  'done' => tr('Fait'),
                  'locked' => tr('Verrouillé'),
                  _ => tr('À faire'),
                },
                color: step.state == 'done'
                    ? context.colors.success
                    : context.colors.muted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SpaceStack(gap: 0, [
                  Text(trServer(step.label),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Muted(trServer(step.description)),
                ]),
              ),
            ]),
          FilledButton(
            onPressed: () => context.go('/space/storefront'),
            child: Text(tr('Personnaliser ma boutique')),
          ),
        ]),
      );
}

class _RecentOrders extends StatelessWidget {
  const _RecentOrders();

  @override
  Widget build(BuildContext context) => SpaceStack(gap: 10, [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Heading(tr('Commandes récentes')),
            TextButton(
              onPressed: () => context.go('/space/orders'),
              child: Text(tr('Voir tout')),
            ),
          ],
        ),
        Loaded<OrdersPage>(
          recentOrdersProvider,
          builder: (context, page) => page.orders.items.isEmpty
              ? SpaceCard(
                  child: Muted(tr(
                      'Vos commandes apparaîtront ici. Partagez le lien de votre boutique pour recevoir la première.')))
              : SpaceStack(
                  gap: 10,
                  [for (final o in page.orders.items.take(4)) OrderTile(o)]),
        ),
      ]);
}

// ── Accounts without a space yet ─────────────────────────────────────────────

class _StatePage extends StatelessWidget {
  const _StatePage(this.blocks);
  final List<Widget> blocks;

  @override
  Widget build(BuildContext context) =>
      SpaceBody(maxWidth: 560, blocks: blocks);
}

class _Suspended extends StatelessWidget {
  const _Suspended();

  @override
  Widget build(BuildContext context) => _StatePage([
        StatePanel(
          icon: Icons.cancel_outlined,
          tone: Tone.danger,
          title: tr('Compte suspendu'),
          message: tr(
              'Votre compte revendeur a été suspendu. Veuillez contacter le support.'),
        ),
        SupportCard(),
      ]);
}

class _Pending extends StatelessWidget {
  const _Pending();

  @override
  Widget build(BuildContext context) => _StatePage([
        StatePanel(
          icon: Icons.schedule,
          tone: Tone.warning,
          title: tr("Demande en cours d'examen"),
          message: tr(
              "Votre demande a bien été reçue. Notre équipe l'examinera dans les meilleurs délais. Vous serez prévenu de la réponse par e-mail et, si vous l'autorisez, par notification."),
          action: Pill(tr('En attente de validation'), tone: Tone.warning),
        ),
        SupportCard(),
      ]);
}

/// No application in the app: it is sent on the website.
void _applyOnWebsite() =>
    unawaited(openOutside(ResellerConfig.becomeResellerUri));

class _Refused extends ConsumerStatefulWidget {
  const _Refused({this.reason});
  final String? reason;

  @override
  ConsumerState<_Refused> createState() => _RefusedState();
}

class _RefusedState extends ConsumerState<_Refused> with Submitting {
  Future<void> _activate() async {
    if (await submit((api) => api.activateSimpleReseller())) refreshSpace();
  }

  @override
  Widget build(BuildContext context) => _StatePage([
        SpaceCard(
          padding: const EdgeInsets.all(20),
          child: SpaceStack(gap: 14, [
            const Center(child: IconTile(Icons.auto_awesome, size: 52)),
            Text(
                tr("Votre demande de boutique revendeur n'a pas été retenue pour le moment."),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            if (widget.reason != null)
              Notice(tr('Motif : {0}', [widget.reason]), tone: Tone.warning),
            BoldText(tr(
                'Mais vous pouvez déjà commencer à gagner en recommandant nos produits. Activez le mode **Revendeur simple** : vous recevrez un lien personnel à partager, et **une partie de la récompense normalement attribuée à un revendeur officiel** pour chaque vente valide provenant de votre lien.')),
            InfoLine(Icons.share_outlined,
                tr('Un lien personnel pour chaque produit')),
            InfoLine(Icons.trending_up,
                tr('Une récompense sur chaque vente validée')),
            if (error != null) Notice(error!),
            BusyButton(
              label: busy
                  ? tr('Activation…')
                  : tr('Récolter ma petite commission'),
              busy: busy,
              onPressed: () => unawaited(_activate()),
            ),
            OutlinedButton(
              onPressed: _applyOnWebsite,
              child: Text(tr('Candidater sur le site')),
            ),
            Muted(tr(
                'Vous pourrez déposer une nouvelle candidature plus tard. Votre compte, votre lien et vos gains seront conservés.')),
            TextButton(
              onPressed: () => unawaited(context.push('/pro/help')),
              child: Text(tr('Comment ça marche')),
            ),
          ]),
        ),
      ]);
}

/// Signed in from an older app without a reseller space: the server no longer
/// signs such accounts in (`NOT_RESELLER`).
class _NotYet extends ConsumerWidget {
  const _NotYet();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _StatePage([
        SpaceCard(
          padding: const EdgeInsets.all(20),
          child: SpaceStack(gap: 14, [
            const Center(child: IconTile(Icons.storefront_outlined, size: 56)),
            Text(tr('Réservé aux revendeurs'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            Muted(
                tr("L'application est réservée aux revendeurs validés. Pour devenir revendeur, envoyez votre candidature sur le site Pôma Original."),
                align: TextAlign.center),
            FilledButton(
              onPressed: _applyOnWebsite,
              child: Text(tr('Candidater sur le site')),
            ),
            OutlinedButton(
              onPressed: () => unawaited(confirmSignOut(context, ref)),
              child: Text(tr('Se déconnecter')),
            ),
            TextButton(
              onPressed: () => unawaited(context.push('/pro/help')),
              child: Text(tr('Comment ça marche')),
            ),
          ]),
        ),
      ]);
}

class InfoLine extends StatelessWidget {
  const InfoLine(this.icon, this.text, {super.key});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, color: context.colors.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(
            child: Text(text,
                style: const TextStyle(fontWeight: FontWeight.w600))),
      ]);
}
