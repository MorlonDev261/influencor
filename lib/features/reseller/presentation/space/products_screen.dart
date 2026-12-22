import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/space_data.dart';
import '../../data/api/endpoints.dart';
import '../../data/models/account.dart';
import '../../data/models/shop.dart';
import '../../domain/formats.dart';
import '../../domain/share_content.dart';
import 'referral_screens.dart';
import 'share_sheet.dart';
import 'space_theme.dart';
import 'states.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

enum _Filter { all, customized, hidden }

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  String _query = '';
  var _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    // Rights, links and parity are the same on every page of the catalogue.
    final catalog = ref.watch(showcaseProvider).value;
    return SpaceBody(
      title: tr('Produits'),
      subtitle: tr('Prix officiel, votre prix, marge et gain total par vente.'),
      blocks: [
        if (catalog != null && !catalog.canCustomizePrices)
          StatePanel(
            icon: Icons.lock_outline,
            tone: Tone.warning,
            title: tr("Personnalisez d'abord votre boutique."),
            message: tr(
                'Avant de définir vos propres prix, choisissez le nom et le thème que vos clients verront.'),
            action: FilledButton(
              onPressed: () => context.go('/space/storefront'),
              child: Text(tr('Personnaliser ma boutique')),
            ),
          ),
        SearchField(
          hint: tr('Rechercher un produit'),
          onChanged: (v) => setState(() => _query = v),
        ),
        ChoiceRow<_Filter>(
          options: {
            _Filter.all: tr('Tous'),
            _Filter.customized: tr('Personnalisés'),
            _Filter.hidden: tr('Masqués'),
          },
          value: _filter,
          onChanged: (v) => setState(() => _filter = v),
        ),
      ],
      slivers: [
        PagedSliver<ShopProduct>(
          key: ValueKey((_query, _filter)),
          load: (api, page) async => (await api.products(
            page: page,
            query: _query,
            customized: _filter == _Filter.customized,
            hidden: _filter == _Filter.hidden,
          ))
              .products,
          empty: _query.isNotEmpty || _filter == _Filter.all
              ? NoProduct(query: _query)
              : StatePanel(
                  icon: _filter == _Filter.hidden
                      ? Icons.visibility_off_outlined
                      : Icons.sell_outlined,
                  title: _filter == _Filter.hidden
                      ? tr('Aucun produit masqué')
                      : tr('Aucun prix personnalisé'),
                  message: _filter == _Filter.hidden
                      ? tr(
                          'Tous les produits sont en vente dans votre boutique.')
                      : tr(
                          "Vous n'avez encore ajouté de marge sur aucun produit."),
                ),
          itemBuilder: (_, product) => _ProductTile(product, catalog),
        ),
      ],
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile(this.product, this.catalog);
  final ShopProduct product;

  /// `null` while it loads: the buttons that need it wait.
  final ShopCatalog? catalog;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final c = context.colors;
    final shared = catalog?.share;
    return SpaceCard(
      padding: const EdgeInsets.all(14),
      child: SpaceStack(gap: 10, [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SpaceImage(p.ref.image, size: 64),
          const SizedBox(width: 12),
          Expanded(
            child: SpaceStack(gap: 3, [
              Text(p.ref.name,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(Fmt.ariary(p.storePrice),
                  style:
                      TextStyle(fontWeight: FontWeight.w800, color: c.primary)),
              if (p.markup > 0)
                Text(Fmt.ariary(p.officialPrice),
                    semanticsLabel:
                        tr('Prix officiel {0}', [Fmt.ariary(p.officialPrice)]),
                    style: TextStyle(
                        fontSize: 12,
                        color: c.muted,
                        decoration: TextDecoration.lineThrough)),
              if (p.hasVariants) Muted(tr('Plusieurs variantes'), size: 12),
            ]),
          ),
        ]),
        Column(children: [
          InfoRow(tr('Marge'), p.markup > 0 ? '+${Fmt.ariary(p.markup)}' : '—'),
          InfoRow(tr('Récompense'), Fmt.arCoin(p.baseReward)),
          InfoRow(tr('Gain total'), Fmt.coins(p.totalEarnings), strong: true),
        ]),
        Row(children: [
          Expanded(
            child: Text(p.visible
                ? tr('En vente dans ma boutique')
                : tr('Masqué dans ma boutique')),
          ),
          VisibilitySwitch(p),
        ]),
        Wrap(spacing: 8, runSpacing: 8, children: [
          PriceButton(p, catalog),
          if (shared?.storefrontUrl != null)
            OutlinedButton.icon(
              onPressed: p.visible
                  ? () => unawaited(showShareSheet(
                      context,
                      ShareContent.product(
                          p.ref.name, shared!.productUrl(p.ref.id, p.slug))))
                  : null,
              icon: const Icon(Icons.share_outlined, size: 18),
              label: Text(tr('Partager')),
            ),
        ]),
        if (!p.visible && shared?.storefrontUrl != null)
          Muted(tr('Affichez ce produit dans votre boutique pour le partager.'),
              size: 12),
      ]),
    );
  }
}

/// Shows or hides a product in the shop. Moves at once, comes back if refused.
class VisibilitySwitch extends ConsumerStatefulWidget {
  const VisibilitySwitch(this.product, {super.key});
  final ShopProduct product;

  @override
  ConsumerState<VisibilitySwitch> createState() => _VisibilitySwitchState();
}

class _VisibilitySwitchState extends ConsumerState<VisibilitySwitch>
    with Submitting {
  bool? _choice;

  @override
  void didUpdateWidget(VisibilitySwitch old) {
    super.didUpdateWidget(old);
    // The list was read again: the server's word replaces the local choice.
    if (old.product != widget.product) _choice = null;
  }

  Future<void> _set(bool visible) async {
    setState(() => _choice = visible);
    final ok =
        await submit((api) => api.setVisible(widget.product.ref.id, visible));
    if (!mounted) return;
    if (ok) return refreshSpace();
    setState(() => _choice = null);
    context.toast(error ?? tr('Modification impossible.'));
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: tr('En vente dans ma boutique : {0}', [widget.product.ref.name]),
        child: Switch(
          value: _choice ?? widget.product.visible,
          onChanged: busy ? null : (v) => unawaited(_set(v)),
        ),
      );
}

class PriceButton extends StatelessWidget {
  const PriceButton(this.product, this.catalog, {super.key});
  final ShopProduct product;
  final ShopCatalog? catalog;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: catalog?.canCustomizePrices ?? false
            ? () => unawaited(showSpaceSheet<void>(
                  context,
                  title: product.ref.name,
                  builder: (_) => PriceForm(product, catalog!.arcoin),
                ))
            : null,
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: Text(tr('Modifier le prix')),
      );
}

class PriceForm extends ConsumerStatefulWidget {
  const PriceForm(this.product, this.arcoin, {super.key});
  final ShopProduct product;
  final ArCoinSettings arcoin;

  @override
  ConsumerState<PriceForm> createState() => _PriceFormState();
}

class _PriceFormState extends ConsumerState<PriceForm> with Submitting {
  late final _price =
      TextEditingController(text: Fmt.number(widget.product.storePrice));

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final p = widget.product;
    final price = parseAmount(_price.text);
    if (price == null || price < p.officialPrice) {
      return refuse(tr(
          'Votre prix ne peut pas être inférieur au prix officiel ({0}).',
          [Fmt.ariary(p.officialPrice)]));
    }
    final ok = await submit((api) => api.setPrice(p.ref.id, price));
    if (!ok || !mounted) return;
    refreshSpace();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final price = parseAmount(_price.text) ?? 0;
    // A preview only: the server computes the real gain.
    final margin = price > p.officialPrice ? price - p.officialPrice : 0.0;
    final marginCoins = widget.arcoin.fromAriary(margin);
    final reward = p.totalEarnings - p.markupReward;
    return SpaceStack(gap: 12, [
      InfoRow(tr('Prix officiel'), Fmt.ariary(p.officialPrice)),
      LabeledField(
        label: tr('Votre prix de vente (Ar)'),
        helper: p.hasVariants
            ? tr(
                "Ce prix s'applique à la variante la moins chère ; la marge est ajoutée à toutes les variantes.")
            : tr('Le prix officiel de la plateforme reste inchangé.'),
        controller: _price,
        keyboard: TextInputType.number,
        action: TextInputAction.done,
        maxLength: 20,
        onChanged: (_) => setState(() => error = null),
        onSubmitted: () => unawaited(_save()),
      ),
      Column(children: [
        InfoRow(tr('Marge'), '+${Fmt.ariary(margin)}'),
        InfoRow(tr('Marge en ArCoin'), '+${Fmt.coins(marginCoins)}'),
        InfoRow(tr('Récompense normale'), '+${Fmt.coins(reward)}'),
        InfoRow(tr('Gain total par vente'), Fmt.coins(reward + marginCoins),
            strong: true),
      ]),
      Muted(tr(
          "Modifier votre prix ne remplace pas la récompense normale : elle s'y ajoute.")),
      if (error != null) Notice(error!),
      BusyButton(
        label: tr('Enregistrer'),
        busy: busy,
        onPressed: () => unawaited(_save()),
      ),
    ]);
  }
}
