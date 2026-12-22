import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../application/space_data.dart';
import '../../data/api/endpoints.dart';
import '../../data/models/sales.dart';
import '../../domain/formats.dart';
import 'orders_screens.dart';
import 'space_theme.dart';
import 'states.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) => SpaceBody(
        title: tr('Clients'),
        subtitle: tr('Les personnes qui ont commandé depuis votre boutique.'),
        blocks: [
          SearchField(
            hint: tr('Prénom ou téléphone'),
            onChanged: (v) => setState(() => _query = v),
          ),
          const _PrivacyNote(),
        ],
        slivers: [
          PagedSliver<ResellerCustomer>(
            key: ValueKey(_query),
            load: (api, page) => api.customers(page: page, query: _query),
            empty: StatePanel(
              icon: Icons.people_outline,
              title: _query.isEmpty
                  ? tr("Aucun client pour l'instant")
                  : tr('Aucun résultat'),
              message: _query.isEmpty
                  ? tr(
                      "Vos clients apparaîtront ici lorsqu'une personne commandera depuis votre boutique.")
                  : tr('Aucun de vos clients ne correspond à « {0} ».',
                      [_query]),
              action: _query.isEmpty
                  ? FilledButton(
                      onPressed: () => context.go('/space/products'),
                      child: Text(tr('Partager mes produits')),
                    )
                  : null,
            ),
            itemBuilder: (_, customer) => _CustomerTile(customer),
          ),
        ],
      );
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) => Notice(
        tr("L'e-mail, l'adresse exacte et la localisation de vos clients restent protégés et ne vous sont jamais transmis. Le numéro de téléphone vous est montré pour la coordination de livraison. La livraison est assurée par Pôma Original."),
        tone: Tone.muted,
        icon: Icons.lock_outline,
      );
}

class _CustomerTile extends StatelessWidget {
  const _CustomerTile(this.customer);
  final ResellerCustomer customer;

  @override
  Widget build(BuildContext context) => SpaceCard(
        padding: const EdgeInsets.all(14),
        onTap: () => unawaited(context
            .push('/space/customers/${Uri.encodeComponent(customer.id)}')),
        child: Row(children: [
          Avatar(name: customer.name, image: customer.avatar),
          const SizedBox(width: 12),
          Expanded(
            child: SpaceStack(gap: 4, [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Heading(customer.label),
                  Pill(trServer(customer.status),
                      tone: switch (customer.status) {
                        'nouveau' => Tone.accent,
                        'fidèle' => Tone.success,
                        _ => Tone.muted,
                      }),
                ],
              ),
              Text(
                  '${trn(customer.orderCount, '{0} commande', '{0} commandes', [
                    Fmt.number(customer.orderCount)
                  ])} · '
                  '${Fmt.ariary(customer.totalSpent)}'),
              Muted([
                if (customer.phone != null) Fmt.phone(customer.phone!),
                tr('Dernière commande le {0}',
                    [Fmt.date(customer.lastOrderAt)]),
              ].join('\n')),
            ]),
          ),
          Icon(Icons.chevron_right, color: context.colors.muted),
        ]),
      );
}

class CustomerScreen extends StatelessWidget {
  const CustomerScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) => SpaceBody(blocks: [
        Loaded<ResellerCustomer>(
          customerProvider(id),
          notFound: tr(
              'Ce client est introuvable, ou aucune de ses commandes ne vient de votre boutique.'),
          builder: (context, c) => SpaceStack([
            Row(children: [
              Avatar(name: c.name, image: c.avatar, size: 64),
              const SizedBox(width: 14),
              Expanded(
                child: SpaceStack(gap: 2, [
                  Text(c.label,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w900)),
                  Muted(tr(
                      'Client depuis le {0}', [Fmt.longDate(c.firstOrderAt)])),
                ]),
              ),
            ]),
            if (c.phone != null) CallButton(c.phone!),
            KpiGrid([
              Kpi(tr('Commandes'), '${c.orderCount}'),
              Kpi(tr('Total généré'), Fmt.ariary(c.totalSpent)),
              Kpi(tr('Dernière commande'), Fmt.date(c.lastOrderAt)),
              Kpi(tr('Fréquence'),
                  c.averageDays == null ? '—' : tr('~{0} j', [c.averageDays])),
            ]),
            const _PrivacyNote(),
            SpaceColumns(
              left: [
                if (c.products.isNotEmpty)
                  SpaceCard(
                    title: tr('Produits achetés'),
                    child: SpaceStack(gap: 10, [
                      for (final p in c.products)
                        Row(children: [
                          SpaceImage(p.product.image, size: 44),
                          const SizedBox(width: 12),
                          Expanded(child: Text(p.product.name)),
                          Text(tr('×{0}', [p.quantity]),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                        ]),
                    ]),
                  ),
              ],
              right: [
                Heading(tr('Commandes passées chez vous')),
                for (final order in c.orders)
                  SpaceCard(
                    onTap: () => openOrder(context, order.reference),
                    child: SpaceStack(gap: 4, [
                      Heading('#${order.reference}'),
                      Muted('${Fmt.date(order.createdAt)} · '
                          '${Fmt.ariary(order.total)}'),
                      for (final item in order.items)
                        Text([
                          tr('{0} ×{1}', [item.product.name, item.quantity]),
                          if (item.markup > 0)
                            tr('marge +{0}', [Fmt.ariary(item.markup)]),
                        ].join(' · ')),
                    ]),
                  ),
              ],
            ),
          ]),
        ),
      ]);
}
