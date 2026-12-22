import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/space_data.dart';
import '../../data/api/endpoints.dart';
import '../../data/models/sales.dart';
import '../../domain/formats.dart';
import 'share_sheet.dart';
import 'space_theme.dart';
import 'states.dart';
import 'wallet.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

void openOrder(BuildContext context, String reference) =>
    unawaited(context.push('/space/orders/${Uri.encodeComponent(reference)}'));

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  static Map<String?, String> get _statuses => {
        null: tr('Toutes'),
        'PENDING': tr('En attente'),
        'PAID': tr('Payées'),
        'DELIVERED': tr('Livrées'),
        'CANCELLED': tr('Annulées'),
      };
  static Map<String, String> get _periods => {
        'all': tr('Tout'),
        'month': tr('Ce mois'),
        'last_month': tr('Mois passé'),
      };
  String _query = '';
  String? _status;
  String _period = 'all';

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(recentOrdersProvider).value?.month;
    final filtered = _query.isNotEmpty || _status != null || _period != 'all';
    final bounds = Fmt.monthBounds(_period);
    return SpaceBody(
      title: tr('Commandes'),
      actions: [
        OutlinedButton.icon(
          onPressed: () => context.go('/space/customers'),
          icon: const Icon(Icons.people_outline, size: 18),
          label: Text(tr('Mes clients')),
        ),
        const ExportButton(),
      ],
      blocks: [
        if (month != null)
          SpaceStack(gap: 10, [
            Heading(Fmt.serverDate(month.label)),
            KpiGrid([
              Kpi(tr('Commandes'), '${month.count}'),
              Kpi(tr('Revenu client'), Fmt.ariary(month.revenue)),
              Kpi(tr('Vos gains'), Fmt.coins(month.earnings), highlight: true),
              Kpi(tr('Panier moyen'), Fmt.ariary(month.average)),
            ]),
          ]),
        SearchField(
          hint: tr('Référence de commande'),
          onChanged: (v) => setState(() => _query = v),
        ),
        ChoiceRow<String?>(
          options: _statuses,
          value: _status,
          onChanged: (v) => setState(() => _status = v),
        ),
        ChoiceRow<String>(
          options: _periods,
          value: _period,
          onChanged: (v) => setState(() => _period = v),
        ),
      ],
      slivers: [
        PagedSliver<ResellerOrder>(
          key: ValueKey((_query, _status, _period)),
          load: (api, page) async => (await api.orders(
            page: page,
            status: _status,
            query: _query,
            from: bounds?.from,
            to: bounds?.to,
          ))
              .orders,
          empty: StatePanel(
            icon: Icons.inventory_2_outlined,
            title: filtered ? tr('Aucun résultat') : tr('Aucune commande'),
            message: _query.isNotEmpty
                ? tr('Aucune commande trouvée pour « {0} ».', [_query])
                : filtered
                    ? tr('Aucune commande ne correspond à ces filtres.')
                    : tr(
                        'Partagez vos produits ou votre boutique pour commencer à recevoir des commandes.'),
            action: filtered
                ? null
                : FilledButton(
                    onPressed: () => context.go('/space/storefront'),
                    child: Text(tr('Partager ma boutique')),
                  ),
          ),
          itemBuilder: (_, order) => OrderTile(order),
        ),
      ],
    );
  }
}

class OrderTile extends StatelessWidget {
  const OrderTile(this.order, {super.key});
  final ResellerOrder order;

  @override
  Widget build(BuildContext context) => SpaceCard(
        padding: const EdgeInsets.all(14),
        onTap: () => openOrder(context, order.reference),
        child: Row(
          children: [
            Expanded(
              child: SpaceStack(gap: 4, [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Heading('#${order.reference}'),
                    Pill.order(order.status),
                  ],
                ),
                Muted('${order.customer.label} · '
                    '${Fmt.shortDate(order.createdAt)}'),
                Text(Fmt.ariary(order.total),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
            Icon(Icons.chevron_right, color: context.colors.muted),
          ],
        ),
      );
}

// ── Order detail ─────────────────────────────────────────────────────────────

class OrderScreen extends StatelessWidget {
  const OrderScreen(this.reference, {super.key});
  final String reference;

  @override
  Widget build(BuildContext context) => SpaceBody(blocks: [
        Loaded<ResellerOrder>(
          orderProvider(reference),
          notFound: tr(
              "Cette commande est introuvable, ou elle n'appartient pas à votre boutique."),
          builder: (context, order) => SpaceStack([
            _header(order),
            if (!_closed.contains(order.status)) _Progress(order),
            KpiGrid([
              Kpi(tr('Total client'), Fmt.ariary(order.total)),
              Kpi(tr('Récompense'), Fmt.coins(order.earningsReward)),
              Kpi(tr('Marge boutique'), Fmt.coins(order.earningsMarkup)),
              Kpi(tr('Gain total'), Fmt.coins(order.earningsTotal),
                  highlight: true),
            ]),
            SpaceColumns(
              left: [
                _items(order),
                if (order.commissions.isNotEmpty) _commissions(order)
              ],
              right: [
                _customer(context, order),
                _attribution(order),
                if (order.payment != null) _payment(order),
              ],
            ),
          ]),
        ),
      ]);

  static const _closed = ['CANCELLED', 'REFUNDED', 'PARTIALLY_REFUNDED'];

  Widget _header(ResellerOrder order) => SpaceStack(gap: 6, [
        Semantics(
          header: true,
          child: SelectableText('#${order.reference}',
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        ),
        Muted(Fmt.longDate(order.createdAt, weekday: true)),
        Wrap(spacing: 8, runSpacing: 6, children: [
          Pill.order(order.status),
          if (order.payment != null) Pill.payment(order.payment!.status),
          if (order.attribution == 'subdomain')
            Pill(tr('Boutique'), icon: Icons.storefront_outlined)
          else if (order.attribution == 'referral')
            Pill(tr('Lien'), icon: Icons.share_outlined),
        ]),
      ]);

  Widget _items(ResellerOrder order) => SpaceCard(
        title: tr('Articles commandés'),
        child: SpaceStack(gap: 10, [
          for (final item in order.items)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SpaceImage(item.product.image, size: 60),
                const SizedBox(width: 12),
                Expanded(
                  child: SpaceStack(gap: 2, [
                    Text(item.label,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    Muted([
                      if (item.color != null) tr('Couleur : {0}', [item.color]),
                      tr('Quantité : {0}', [item.quantity]),
                      if (item.officialPrice != null)
                        tr('Prix officiel : {0}',
                            [Fmt.ariary(item.officialPrice!)]),
                      tr('Prix boutique : {0}', [Fmt.ariary(item.storePrice)]),
                      if (item.markup > 0)
                        tr('Marge : +{0}', [Fmt.ariary(item.markup)]),
                      tr('Récompense : {0}',
                          [Fmt.coins(item.baseReward * item.quantity)]),
                    ].join('\n')),
                  ]),
                ),
              ],
            ),
          const Divider(),
          Column(children: [
            if (order.subtotal != order.total)
              InfoRow(tr('Sous-total'), Fmt.ariary(order.subtotal)),
            if (order.discount > 0)
              InfoRow(tr('Remise'), '-${Fmt.ariary(order.discount)}',
                  tone: Tone.success),
            if (order.promoCode != null)
              InfoRow(tr('Code promo'), order.promoCode!),
            InfoRow(tr('Total'), Fmt.ariary(order.total), strong: true),
          ]),
        ]),
      );

  Widget _commissions(ResellerOrder order) => SpaceCard(
        title: tr('Commissions'),
        icon: Icons.trending_up,
        child: SpaceStack(gap: 12, [
          for (final c in order.commissions)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Labels.source[c.type] ?? tr('Commission'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Muted('${Labels.commission[c.status] ?? c.status} · '
                        '${Fmt.date(c.createdAt)}'),
                  ],
                ),
                Text(Fmt.coins(c.amount),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
        ]),
      );

  Widget _customer(BuildContext context, ResellerOrder order) {
    final customer = order.customer;
    return SpaceCard(
      title: tr('Client'),
      icon: Icons.person_outline,
      child: SpaceStack(gap: 10, [
        Row(children: [
          Avatar(name: customer.name, image: customer.avatar),
          const SizedBox(width: 12),
          Expanded(
            child: SpaceStack(gap: 2, [
              Text(customer.label,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              Muted(customer.registered
                  ? tr('Compte enregistré')
                  : tr('Commande invité')),
            ]),
          ),
        ]),
        if (customer.phone != null)
          CallButton(customer.phone!)
        else
          Muted(tr('Téléphone non renseigné')),
        if (customer.id != null)
          TextButton(
            onPressed: () => unawaited(context
                .push('/space/customers/${Uri.encodeComponent(customer.id!)}')),
            child: Text(tr('Voir la fiche client')),
          ),
      ]),
    );
  }

  Widget _attribution(ResellerOrder order) => SpaceCard(
        title: tr('Attribution'),
        icon: order.attribution == 'subdomain'
            ? Icons.storefront_outlined
            : Icons.share_outlined,
        child: BoldText(switch (order.attribution) {
          'subdomain' =>
            tr('Ce client a commandé depuis votre **boutique personnelle**.'),
          'referral' when order.promoCode != null => tr(
              'Ce client a commandé via votre **lien de partage** (code {0}).',
              [order.promoCode]),
          'referral' =>
            tr('Ce client a commandé via votre **lien de partage**.'),
          _ => tr('Source inconnue'),
        }),
      );

  Widget _payment(ResellerOrder order) {
    final p = order.payment!;
    return SpaceCard(
      title: tr('Paiement'),
      icon: Icons.credit_card,
      child: Column(children: [
        InfoRow(tr('Méthode'), p.method.replaceAll('_', ' ')),
        InfoRow(tr('Montant'), Fmt.ariary(p.amount)),
        InfoRow(tr('Statut'), Labels.payment[p.status] ?? p.status),
        InfoRow(tr('Mise à jour'), Fmt.longDate(p.updatedAt)),
      ]),
    );
  }
}

class CallButton extends StatelessWidget {
  const CallButton(this.phone, {super.key});
  final String phone;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: () async {
          final ok = await openOutside(Uri(
              scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), '')));
          if (!ok && context.mounted) {
            context
                .toast(tr('Appel impossible sur cet appareil : {0}', [phone]));
          }
        },
        icon: const Icon(Icons.phone_outlined, size: 18),
        label: Text(Fmt.phone(phone)),
      );
}

class _Progress extends StatelessWidget {
  const _Progress(this.order);
  final ResellerOrder order;

  static Map<String, String> get _steps => {
        'PENDING': tr('Commandée'),
        'PAID': tr('Payée'),
        'SHIPPED': tr('Expédiée'),
        'DELIVERED': tr('Livrée'),
      };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // « En traitement » comes after the order and before the payment.
    final current = order.status == 'PROCESSING'
        ? 0
        : _steps.keys.toList().indexOf(order.status);
    final statuses = order.earningsStatuses;
    return SpaceCard(
      title: tr('Progression'),
      child: SpaceStack(gap: 12, [
        Wrap(spacing: 14, runSpacing: 8, children: [
          for (final (i, label) in _steps.values.indexed)
            MergeSemantics(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                    i <= current
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    semanticLabel: i <= current ? tr('Fait') : tr('À venir'),
                    size: 20,
                    color: i <= current ? c.success : c.muted),
                const SizedBox(width: 6),
                Text(label,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: i <= current ? c.text : c.muted)),
              ]),
            ),
        ]),
        if (statuses.contains('PENDING'))
          Notice(
              tr(
                  'Votre commission sera validée une fois la commande entièrement livrée et payée.'),
              tone: Tone.warning,
              icon: Icons.schedule)
        else if (statuses.isNotEmpty &&
            statuses.every((s) => s == 'VALIDATED' || s == 'PAID'))
          Notice(tr('Commission validée — disponible dans votre portefeuille.'),
              tone: Tone.success),
      ]),
    );
  }
}
