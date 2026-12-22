import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../application/space_data.dart';
import '../../data/api/endpoints.dart';
import '../../data/models/sales.dart';
import '../../domain/formats.dart';
import 'cards.dart';
import 'orders_screens.dart';
import 'space_theme.dart';
import 'states.dart';
import 'wallet.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  var _withdrawals = false;

  @override
  Widget build(BuildContext context) => SpaceBody(
        title: tr('Revenus'),
        actions: [
          OutlinedButton.icon(
            onPressed: () => context.go('/space/stats'),
            icon: const Icon(Icons.trending_up, size: 18),
            label: Text(tr('Statistiques')),
          ),
          const ExportButton(),
        ],
        blocks: [
          Loaded<EarningsPage>(
            earningsProvider,
            builder: (context, data) => SpaceStack([
              SpaceColumns(
                left: [
                  BalanceHero(amount: data.available),
                  SpaceCard(
                    title: tr('En attente'),
                    icon: Icons.schedule,
                    child: SpaceStack(gap: 4, [
                      Text(Fmt.coins(data.pending),
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w900)),
                      Muted(tr('Validé quand la commande est payée.')),
                    ]),
                  ),
                  _RecentMovements(data.entries.items),
                ],
                right: [
                  const EarningsTrendCard(),
                  KpiGrid([
                    Kpi(tr('Récompenses plateforme'),
                        Fmt.coins(data.platformRewards)),
                    Kpi(tr('Marges boutique'), Fmt.coins(data.productMargins)),
                    if (data.levelBonuses != 0)
                      Kpi(tr('Bonus de niveau'), Fmt.coins(data.levelBonuses)),
                    if (data.adjustments != 0)
                      Kpi(tr('Ajustements'), Fmt.coins(data.adjustments)),
                    Kpi(tr('Gains totaux'), Fmt.coins(data.totalEarnings)),
                    Kpi(tr('Déjà retiré'), Fmt.coins(data.totalWithdrawn)),
                  ]),
                ],
              ),
              BoldText(tr(
                  "{0}. Votre gain sur une vente = **récompense plateforme + marge de votre boutique** (marge convertie d'Ariary en ArCoin).",
                  [Fmt.parity(data.arcoin)])),
            ]),
          ),
          ChoiceRow<bool>(
            options: {false: tr('Détail des ventes'), true: tr('Mes retraits')},
            value: _withdrawals,
            onChanged: (v) => setState(() => _withdrawals = v),
          ),
          if (_withdrawals) const PayoutCard(),
        ],
        slivers: [
          if (_withdrawals)
            const WithdrawalsSliver()
          else
            PagedSliver<EarningEntry>(
              load: (api, page) async => (await api.earnings(page)).entries,
              empty: StatePanel(
                icon: Icons.bar_chart,
                title: tr("Aucun revenu pour l'instant"),
                message: tr(
                    'Vos récompenses et marges apparaîtront après vos premières ventes.'),
                action: FilledButton(
                  onPressed: () => context.go('/space/products'),
                  child: Text(tr('Partager mes produits')),
                ),
              ),
              itemBuilder: (_, entry) => _EntryTile(entry),
            ),
        ],
      );
}

class _EntryTile extends StatelessWidget {
  const _EntryTile(this.e);
  final EarningEntry e;

  @override
  Widget build(BuildContext context) => SpaceCard(
        padding: const EdgeInsets.all(14),
        onTap: () => openOrder(context, e.reference),
        child: SpaceStack(gap: 8, [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SpaceImage(e.product.image, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: SpaceStack(gap: 4, [
                Text(tr('{0} ×{1}', [e.product.name, e.quantity]),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Muted('#${e.reference} · ${Fmt.date(e.createdAt)}\n'
                    '${Labels.source[e.source] ?? e.source}'),
                Align(
                    alignment: Alignment.centerLeft,
                    child: Pill.commission(e.status)),
              ]),
            ),
          ]),
          Column(children: [
            if (e.officialPrice != null)
              InfoRow(tr('Prix officiel'), Fmt.ariary(e.officialPrice!)),
            if (e.storePrice != null)
              InfoRow(tr('Votre prix'), Fmt.ariary(e.storePrice!)),
            InfoRow(tr('Récompense'), Fmt.coins(e.baseReward)),
            if (e.markup > 0) InfoRow(tr('Marge'), Fmt.coins(e.markup)),
            InfoRow(tr('Gain total'), Fmt.coins(e.total), strong: true),
          ]),
        ]),
      );
}

class _RecentMovements extends StatelessWidget {
  const _RecentMovements(this.entries);
  final List<EarningEntry> entries;

  static Iterable<(String, double, IconData, Tone, EarningEntry)> _of(
      EarningEntry e) sync* {
    if (e.status == 'PENDING') {
      yield (
        tr('Commission en attente'),
        e.total,
        Icons.schedule,
        Tone.warning,
        e
      );
    } else if (e.status == 'CANCELLED') {
      yield (tr('Commission annulée'), e.total, Icons.block, Tone.muted, e);
    } else {
      if (e.baseReward > 0) {
        yield (
          tr('Récompense'),
          e.baseReward,
          Icons.card_giftcard,
          Tone.success,
          e
        );
      }
      if (e.markup > 0) {
        yield (
          tr('Marge boutique'),
          e.markup,
          Icons.storefront_outlined,
          Tone.success,
          e
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final movements = entries.expand(_of).take(4).toList();
    return SpaceCard(
      title: tr('Mouvements récents'),
      child: movements.isEmpty
          ? Muted(tr("Aucun mouvement pour l'instant."))
          : SpaceStack(gap: 12, [
              for (final (label, amount, icon, tone, e) in movements)
                Row(children: [
                  IconTile(icon, tone: tone, size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SpaceStack(gap: 0, [
                      Text(label,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Muted('${Fmt.dayMonth(e.createdAt)} · ${e.product.name}',
                          size: 12),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${e.status == 'CANCELLED' ? '' : '+'}'
                      '${Fmt.coins(amount)}',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context.colors.tone(tone),
                        decoration: e.status == 'CANCELLED'
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                ]),
            ]),
    );
  }
}

// ── Statistics ───────────────────────────────────────────────────────────────

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  String _period = '30d';

  @override
  Widget build(BuildContext context) => SpaceBody(
        title: tr('Statistiques'),
        blocks: [
          ChoiceRow<String>(
            options: SalesStats.periods,
            value: _period,
            onChanged: (v) => setState(() => _period = v),
          ),
          Loaded<SalesStats>(
            statsProvider(_period),
            builder: (context, s) =>
                SpaceStack([_figures(s), _topProducts(context, s)]),
          ),
        ],
      );

  static Widget _figures(SalesStats s) {
    final rate = s.conversionRate;
    final since = s.conversionSince;
    final sales = trn(s.conversionOrders, '{0} vente', '{0} ventes',
        [Fmt.number(s.conversionOrders)]);
    final visits = trn(s.conversionPeople, '{0} visite', '{0} visites',
        [Fmt.number(s.conversionPeople)]);
    return KpiGrid([
      Kpi(tr('Ventes'), Fmt.number(s.orderCount),
          hint: tr('Hors commandes annulées ou remboursées')),
      Kpi(tr("Chiffre d'affaires"), Fmt.ariary(s.revenue),
          hint: s.orderCount > 0
              ? tr('Panier moyen : {0}', [Fmt.ariary(s.averageOrder)])
              : null),
      Kpi(tr('Vos gains'), Fmt.coins(s.earnings),
          hint: tr('Récompenses et marges, en attente comprises'),
          highlight: true),
      Kpi(tr('Taux de conversion'), rate == null ? '—' : Fmt.percent(rate),
          hint: rate == null
              ? tr("Personne n'est encore venu sur cette période")
              : since == null
                  ? tr('{0} pour {1}', [sales, visits])
                  : tr('{0} pour {1}, depuis le {2}',
                      [sales, visits, Fmt.date(since)])),
    ]);
  }

  static Widget _topProducts(BuildContext context, SalesStats s) {
    if (s.topProducts.isEmpty) {
      return StatePanel(
        icon: Icons.emoji_events_outlined,
        title: tr('Aucune vente sur cette période'),
        message: tr(
            'Vos produits les plus vendus apparaîtront ici. Choisissez une période plus longue, ou partagez un produit.'),
        action: FilledButton(
          onPressed: () => context.go('/space/products'),
          child: Text(tr('Partager mes produits')),
        ),
      );
    }
    final best = math.max(1, s.topProducts.first.quantity);
    return SpaceCard(
      title: tr('Meilleurs produits'),
      child: SpaceStack([
        for (final (i, p) in s.topProducts.indexed)
          Row(children: [
            SizedBox(width: 26, child: Heading('${i + 1}')),
            SpaceImage(p.product.image, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: SpaceStack(gap: 5, [
                Text(p.product.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Muted(trn(p.quantity, '{0} vendu', '{0} vendus',
                    [Fmt.number(p.quantity)])),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: p.quantity / best,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(6),
                    color: context.colors.chart1,
                    backgroundColor: context.colors.soft,
                  ),
                ),
                Muted('${Fmt.ariary(p.revenue)} · '
                    'Gain : ${Fmt.coins(p.earnings)}'),
              ]),
            ),
          ]),
      ]),
    );
  }
}
