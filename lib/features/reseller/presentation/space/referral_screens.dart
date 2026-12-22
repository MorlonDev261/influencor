import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/space_data.dart';
import '../../data/api/endpoints.dart';
import '../../data/models/account.dart';
import '../../data/models/shop.dart';
import '../../data/reseller_config.dart';
import '../../domain/formats.dart';
import '../../domain/share_content.dart';
import 'cards.dart';
import 'share_sheet.dart';
import 'space_theme.dart';
import 'states.dart';
import 'wallet.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

/// Home of a « Revendeur simple »: no shop, only personal links.
class ReferralHomeScreen extends StatelessWidget {
  const ReferralHomeScreen({super.key});

  @override
  Widget build(BuildContext context) => SpaceBody(
        title: tr('Gagner en partageant'),
        subtitle: tr('Votre lien personnel, vos produits, vos récompenses.'),
        blocks: [
          Loaded<Referral?>(
            referralProvider,
            builder: (context, referral) => referral == null
                ? StatePanel(
                    icon: Icons.auto_awesome,
                    title: tr('Aucun lien de partage'),
                    message: tr(
                        "Le programme de partage s'active après l'examen d'une candidature revendeur."),
                  )
                : SpaceColumns(
                    left: [
                      _intro(context, referral),
                      _link(context, referral),
                      const LevelCard(),
                    ],
                    right: [
                      _rewards(referral),
                      _howItWorks(referral),
                      const AlertSettingsCard(),
                      const SupportCard(),
                    ],
                  ),
          ),
        ],
      );

  Widget _intro(BuildContext context, Referral r) => SpaceCard(
        child: SpaceStack(gap: 12, [
          BoldText(tr(
              'Publiez nos produits sur Facebook, TikTok, Instagram, WhatsApp ou vos autres réseaux avec votre lien personnel. Si une personne commande via votre lien, vous recevez **{0}**.',
              [trServer(r.rewardLabel)])),
          Muted(tr('{0} de la récompense, pas du prix du produit.',
              [Fmt.percent((r.rewardRate * 100).round())])),
          FilledButton(
            onPressed: () => context.go('/space/share-products'),
            child: Text(tr('Voir les produits à partager')),
          ),
        ]),
      );

  Widget _link(BuildContext context, Referral r) => SpaceCard(
        title: tr('Mon lien personnel'),
        icon: Icons.share_outlined,
        child: SpaceStack(gap: 10, [
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Muted(tr('Code')),
              SelectableText(r.code,
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: context.colors.primary)),
              TextButton(
                onPressed: () => unawaited(editPromoCode(context, r.code)),
                child: Text(tr('Modifier')),
              ),
            ],
          ),
          LinkBox(ShareContext.withCode(r.shareUrl, r.code)),
          FilledButton.icon(
            onPressed: () => unawaited(showShareSheet(
                context, ShareContent.promoCode(r.code, r.shareUrl))),
            icon: const Icon(Icons.share_outlined, size: 18),
            label: Text(tr('Partager mon lien')),
          ),
          Muted(tr('Chaque produit possède aussi son propre lien de partage.')),
        ]),
      );

  Widget _rewards(Referral r) => SpaceStack(gap: 10, [
        Heading(tr('Mes récompenses')),
        KpiGrid([
          Kpi(tr('En attente'), Fmt.coins(r.pending),
              hint: tr('Validées quand la commande est payée.')),
          Kpi(tr('Disponible'), Fmt.coins(r.available), highlight: true),
          Kpi(tr('Déjà payé'), Fmt.coins(r.totalWithdrawn)),
          Kpi(tr('Annulé'), Fmt.coins(r.cancelled),
              hint: tr('Commandes annulées ou remboursées.')),
        ]),
      ]);

  static List<String> get _steps => [
        tr('Choisissez un produit.'),
        tr('Touchez « Partager ».'),
        tr('Votre lien personnel est ajouté automatiquement.'),
        tr('Publiez-le sur vos réseaux.'),
        tr('Une personne commande via votre lien.'),
        tr('Vous recevez votre récompense.'),
      ];

  Widget _howItWorks(Referral r) => SpaceCard(
        title: tr('Comment ça marche'),
        child: SpaceStack(gap: 8, [
          for (final (i, step) in _steps.indexed)
            Text('${i + 1}. $step', style: const TextStyle(height: 1.4)),
          BoldText(tr(
              "L'attribution est conservée **{0} jours** après le clic. Une commande annulée ou remboursée annule la récompense correspondante. Vous pouvez aussi utiliser votre propre lien ou votre code pour vos achats : la récompense vous revient normalement.",
              [r.attributionDays])),
        ]),
      );
}

// ── Products to share ────────────────────────────────────────────────────────

class ShareProductsScreen extends StatefulWidget {
  const ShareProductsScreen({super.key});

  @override
  State<ShareProductsScreen> createState() => _ShareProductsScreenState();
}

class _ShareProductsScreenState extends State<ShareProductsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) => SpaceBody(
        title: tr('Produits à partager'),
        subtitle: tr('Le lien de partage contient déjà votre identifiant.'),
        blocks: [
          SearchField(
            hint: tr('Rechercher un produit'),
            onChanged: (v) => setState(() => _query = v),
          ),
        ],
        slivers: [
          PagedSliver<ShareableProduct>(
            key: ValueKey(_query),
            load: (api, page) =>
                api.shareableProducts(page: page, query: _query),
            empty: NoProduct(query: _query),
            itemBuilder: (context, p) => SpaceCard(
              padding: const EdgeInsets.all(14),
              child: SpaceStack(gap: 10, [
                Row(children: [
                  SpaceImage(p.ref.image, size: 64),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SpaceStack(gap: 4, [
                      Text(p.ref.name,
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(Fmt.ariary(p.price)),
                    ]),
                  ),
                ]),
                Column(children: [
                  InfoRow(tr('Récompense normale'), Fmt.arCoin(p.baseReward)),
                  InfoRow(tr('Votre récompense'), Fmt.coins(p.yourReward),
                      strong: true),
                ]),
                FilledButton.icon(
                  onPressed: () => unawaited(showShareSheet(
                      context, ShareContent.product(p.ref.name, p.shareUrl))),
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: Text(tr('Partager')),
                ),
              ]),
            ),
          ),
        ],
      );
}

class NoProduct extends StatelessWidget {
  const NoProduct({required this.query, super.key});
  final String query;

  @override
  Widget build(BuildContext context) => StatePanel(
        icon: query.isEmpty ? Icons.inventory_2_outlined : Icons.search_off,
        title: query.isEmpty
            ? tr('Aucun produit disponible')
            : tr('Aucun résultat'),
        message: query.isEmpty
            ? tr('Le catalogue est vide pour le moment.')
            : tr('Aucun produit ne correspond à « {0} ». Essayez un autre mot.',
                [query]),
      );
}

// ── Results of the shares ────────────────────────────────────────────────────

class SharesScreen extends StatelessWidget {
  const SharesScreen({super.key});

  @override
  Widget build(BuildContext context) => SpaceBody(
        title: tr('Mes partages'),
        subtitle:
            tr('Commandes attribuées et récompenses, produit par produit.'),
        blocks: [
          Muted(tr(
              "Cette page liste les produits qui vous ont réellement rapporté une commande. Les clics et les vues sur les réseaux sociaux ne sont pas mesurés par l'application.")),
        ],
        slivers: [
          PagedSliver<ShareResultRow>(
            load: (api, page) => api.shares(page),
            empty: StatePanel(
              icon: Icons.share_outlined,
              title: tr("Aucun partage n'a encore rapporté"),
              message: tr(
                  "Vos produits partagés apparaîtront ici dès qu'une commande vous sera attribuée."),
              action: FilledButton(
                onPressed: () => context.go('/space/share-products'),
                child: Text(tr('Choisir un produit à partager')),
              ),
            ),
            itemBuilder: (_, s) => SpaceCard(
              padding: const EdgeInsets.all(14),
              child: SpaceStack(gap: 8, [
                Row(children: [
                  SpaceImage(s.product.image),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SpaceStack(gap: 4, [
                      Text(s.product.name,
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Muted(trn(s.orders, '{0} commande attribuée',
                          '{0} commandes attribuées')),
                    ]),
                  ),
                ]),
                Column(children: [
                  InfoRow(tr('En attente'), Fmt.coins(s.pending)),
                  InfoRow(tr('Disponibles'), Fmt.coins(s.validated)),
                  InfoRow(tr('Payées'), Fmt.coins(s.paid)),
                  InfoRow(tr('Annulées'), Fmt.coins(s.cancelled),
                      tone: Tone.muted),
                  InfoRow(tr('Total'), Fmt.coins(s.total), strong: true),
                ]),
              ]),
            ),
          ),
        ],
      );
}

// ── Wallet ───────────────────────────────────────────────────────────────────

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  var _hidden = false;
  var _withdrawals = false;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).value;
    final account = profile?.account;
    String amount(double v) => _hidden ? '*** ArCoin' : Fmt.arCoin(v);
    return SpaceBody(
      title: tr('Mon portefeuille'),
      actions: const [ExportButton(full: false)],
      blocks: [
        if (account == null)
          const Skeleton(rows: 3)
        else
          SpaceColumns(
            left: [
              BalanceHero(
                title: tr('Solde disponible au retrait'),
                amount: account.balance,
                hidden: _hidden,
                trailing: IconButton(
                  tooltip: _hidden
                      ? tr('Afficher les soldes')
                      : tr('Masquer les soldes'),
                  color: Colors.white,
                  icon: Icon(_hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _hidden = !_hidden),
                ),
              ),
              KpiGrid([
                Kpi(tr('Total gagné'),
                    amount(account.balance + account.totalWithdrawn)),
                Kpi(tr('Total retiré'), amount(account.totalWithdrawn),
                    hint: tr('Déjà payé')),
                Kpi(tr('En attente'), amount(account.pendingBalance),
                    hint: tr('En cours de validation')),
              ]),
              Muted(Fmt.parity(
                  ref.watch(arcoinProvider).value ?? const ArCoinSettings())),
            ],
            right: [
              const PayoutCard(),
              _Upgrade(profile?.application),
            ],
          ),
        ChoiceRow<bool>(
          options: {false: tr('Commissions'), true: tr('Retraits')},
          value: _withdrawals,
          onChanged: (v) => setState(() => _withdrawals = v),
        ),
      ],
      slivers: [
        if (_withdrawals)
          const WithdrawalsSliver()
        else
          const CommissionsSliver(),
      ],
    );
  }
}

class _Upgrade extends StatelessWidget {
  const _Upgrade(this.application);
  final ResellerApplication? application;

  @override
  Widget build(BuildContext context) {
    final pending = application?.pending ?? false;
    final reason = application?.rejectionReason;
    return SpaceCard(
      title: tr('Passez au niveau supérieur'),
      icon: Icons.auto_awesome,
      child: SpaceStack(gap: 8, [
        for (final feature in [
          tr('Votre propre boutique avec sous-domaine'),
          tr('Thème et identité personnalisés'),
          tr('Prix et marges que vous fixez'),
          tr('Accès à la liste de vos clients'),
        ])
          Row(children: [
            Icon(Icons.check, size: 18, color: context.colors.success),
            const SizedBox(width: 8),
            Expanded(child: Text(feature)),
          ]),
        if ((application?.rejected ?? false) && reason != null)
          Notice(tr('Motif du dernier refus : {0}', [reason]),
              tone: Tone.warning),
        Muted(tr(
            "Votre compte, vos gains et votre lien actuel sont conservés — rien n'est perdu.")),
        if (pending)
          Notice(tr("Votre demande est en cours d'examen."),
              tone: Tone.accent, icon: Icons.schedule)
        else
          OutlinedButton(
            onPressed: () =>
                unawaited(openOutside(ResellerConfig.becomeResellerUri)),
            child: Text(tr('Candidater sur le site')),
          ),
      ]),
    );
  }
}
