import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/session.dart';
import '../../application/space_data.dart';
import '../../data/api/endpoints.dart';
import '../../data/api/reseller_api.dart';
import '../../data/file_export.dart';
import '../../data/models/account.dart';
import '../../data/models/sales.dart';
import '../../data/models/shop.dart';
import '../../domain/formats.dart';
import 'space_theme.dart';
import 'states.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

// ── Withdrawal request ───────────────────────────────────────────────────────

class WithdrawButton extends ConsumerWidget {
  const WithdrawButton({required this.balance, super.key});
  final double balance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final minimum = (ref.watch(arcoinProvider).value ?? const ArCoinSettings())
        .minWithdrawal;
    // One request at a time, and the open one is always the latest.
    final open =
        ref.watch(latestWithdrawalsProvider).value?.items.firstOrNull?.open ??
            false;
    final enough = balance > 0 && balance >= minimum;
    return FilledButton.icon(
      key: const ValueKey('withdraw'),
      onPressed: open || !enough
          ? null
          : () => unawaited(showSpaceSheet<void>(
                context,
                title: tr('Demander un retrait'),
                builder: (_) => _WithdrawFlow(balance: balance),
              )),
      icon: Icon(open ? Icons.schedule : Icons.payments_outlined, size: 18),
      label: Text(open
          ? tr('Retrait en cours')
          : enough
              ? tr('Demander un retrait')
              : tr('Retrait dès {0}', [Fmt.arCoin(minimum < 1 ? 1 : minimum)])),
    );
  }
}

class _WithdrawFlow extends ConsumerStatefulWidget {
  const _WithdrawFlow({required this.balance});
  final double balance;

  @override
  ConsumerState<_WithdrawFlow> createState() => _WithdrawFlowState();
}

class _WithdrawFlowState extends ConsumerState<_WithdrawFlow> with Submitting {
  late final _full = Fmt.number(widget.balance);
  late final _amount = TextEditingController(text: _full);
  final _bankName = TextEditingController();
  final _rib = TextEditingController();
  var _bank = false;
  var _remember = true;
  MobileMoney? _typed;
  double? _sent;

  @override
  void dispose() {
    _amount.dispose();
    _bankName.dispose();
    _rib.dispose();
    super.dispose();
  }

  /// The untouched field means « everything », decimals included.
  double? get _value =>
      _amount.text == _full ? widget.balance : parseAmount(_amount.text);

  Future<void> _submit(ArCoinSettings arcoin, MobileMoney account) async {
    // A second tap before the screen changes must not ask twice.
    if (busy || _sent != null) return;
    final amount = _value;
    final problem =
        withdrawalError(amount, widget.balance, arcoin.minWithdrawal) ??
            (_bank ? _bankError() : mobileMoneyError(account));
    if (problem != null) return refuse(problem);
    double? sent;
    final ok = await submit((api) async {
      final request = await api.withdraw(
        amount: amount!,
        mobileMoney: _bank ? null : account,
        bank: _bank ? (name: _bankName.text, rib: _rib.text) : null,
        remember: _remember,
      );
      sent = request.amount;
    });
    if (!mounted) return;
    if (ok) setState(() => _sent = sent);
    // Also after a lost connection: the request may have reached the server,
    // and the button must then say « Retrait en cours ».
    refreshSpace();
  }

  String? _bankError() {
    if (_bankName.text.trim().length < 2) {
      return tr('Saisissez le titulaire du compte.');
    }
    final rib = _rib.text.trim().length;
    return rib < 8 || rib > 64 ? tr('Saisissez un RIB valide.') : null;
  }

  @override
  Widget build(BuildContext context) {
    final sent = _sent;
    if (sent != null) return _success(context, sent);

    final saved = ref.watch(payoutProvider);
    if (saved.isLoading && !saved.hasValue) {
      return const Skeleton(rows: 3);
    }
    final arcoin = ref.watch(arcoinProvider).value ?? const ArCoinSettings();
    // Saved account unreadable: the form still works, simply empty.
    final account = _typed ?? saved.value ?? const MobileMoney();
    final amount = _value;
    return SpaceStack(gap: 12, [
      LabeledField(
        label: tr('Montant à retirer (ArCoin)'),
        controller: _amount,
        keyboard: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() => error = null),
        suffix: TextButton(
          onPressed: () => setState(() => _amount.text = _full),
          child: Text(tr('Tout retirer')),
        ),
      ),
      Column(children: [
        InfoRow(
          tr('Vous recevez, sans frais'),
          amount != null && amount > 0
              ? Fmt.ariary(arcoin.toAriary(amount).floor())
              : '—',
          strong: true,
        ),
        InfoRow(tr('Solde disponible'), Fmt.arCoin(widget.balance)),
        InfoRow(tr('Minimum'), Fmt.arCoin(arcoin.minWithdrawal)),
        InfoRow(tr('Valeur'), Fmt.parity(arcoin)),
      ]),
      ChoiceRow<bool>(
        options: {false: tr('Mobile Money'), true: tr('Virement bancaire')},
        value: _bank,
        onChanged: (v) => setState(() {
          _bank = v;
          error = null;
        }),
      ),
      if (_bank) ...[
        LabeledField(
          label: tr('Titulaire du compte'),
          hint: tr('Nom complet'),
          controller: _bankName,
          capitalization: TextCapitalization.words,
          maxLength: 120,
        ),
        LabeledField(
          label: tr('RIB ou IBAN'),
          hint: tr('Numéro de compte'),
          controller: _rib,
          maxLength: 64,
          action: TextInputAction.done,
        ),
      ] else ...[
        MobileMoneyFields(
          initial: account,
          onChanged: (v) => setState(() {
            _typed = v;
            error = null;
          }),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(tr('Garder ce compte pour mes prochains retraits')),
          value: _remember,
          onChanged: (v) => setState(() => _remember = v ?? true),
        ),
      ],
      if (error != null) Notice(error!),
      BusyButton(
        label: busy ? tr('Envoi…') : tr('Confirmer le retrait'),
        busy: busy,
        onPressed: () => unawaited(_submit(arcoin, account)),
      ),
    ]);
  }

  Widget _success(BuildContext context, double amount) => SpaceStack(gap: 12, [
        const Center(
            child: IconTile(Icons.check_circle_outline,
                tone: Tone.success, size: 56)),
        Text(tr('Demande envoyée'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        BoldText(
          tr('Vous avez demandé **{0}**. Notre équipe traite les demandes sous 24 à 48 h et vous prévient dans vos notifications.',
              [Fmt.arCoin(amount)]),
          align: TextAlign.center,
        ),
        Muted(
          tr("Tant que la demande est en attente, vous pouvez l'annuler depuis l'historique de vos retraits."),
          align: TextAlign.center,
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('Fermer')),
        ),
      ]);
}

// ── Mobile Money account ─────────────────────────────────────────────────────

class MobileMoneyFields extends StatefulWidget {
  const MobileMoneyFields(
      {required this.initial, required this.onChanged, super.key});
  final MobileMoney initial;
  final ValueChanged<MobileMoney> onChanged;

  @override
  State<MobileMoneyFields> createState() => _MobileMoneyFieldsState();
}

class _MobileMoneyFieldsState extends State<MobileMoneyFields> {
  late var _value = widget.initial;
  late final _number = TextEditingController(text: Fmt.phone(_value.number));
  late final _name = TextEditingController(text: _value.name);

  @override
  void dispose() {
    _number.dispose();
    _name.dispose();
    super.dispose();
  }

  void _set(MobileMoney value) {
    setState(() => _value = value);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) => SpaceStack(gap: 12, [
        ChoiceRow<String>(
          options: MobileMoney.labels,
          value: _value.provider,
          onChanged: (p) => _set(_value.copyWith(provider: p)),
        ),
        LabeledField(
          label: tr('Numéro Mobile Money'),
          hint: '034 12 345 67',
          controller: _number,
          keyboard: TextInputType.phone,
          autofill: const [AutofillHints.telephoneNumber],
          maxLength: 30,
          onChanged: (v) => _set(_value.copyWith(number: v)),
        ),
        LabeledField(
          label: tr('Nom du titulaire'),
          hint: tr("Nom enregistré chez l'opérateur"),
          controller: _name,
          capitalization: TextCapitalization.words,
          autofill: const [AutofillHints.name],
          maxLength: 120,
          action: TextInputAction.done,
          onChanged: (v) => _set(_value.copyWith(name: v)),
        ),
      ]);
}

/// Where the money goes, with its edit form.
class PayoutCard extends StatelessWidget {
  const PayoutCard({super.key});

  @override
  Widget build(BuildContext context) => Loaded<MobileMoney?>(
        payoutProvider,
        skeleton: const Skeleton(),
        builder: (context, account) => SpaceCard(
          child: Row(
            children: [
              const IconTile(Icons.smartphone),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Heading(account?.label ?? tr('Mobile Money')),
                    Muted(account == null
                        ? tr(
                            'Enregistrez votre numéro pour remplir vos retraits plus vite.')
                        : '${Fmt.phone(account.number)}\n${account.name}'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => unawaited(showSpaceSheet<void>(
                  context,
                  title: tr('Mon compte Mobile Money'),
                  builder: (_) =>
                      _PayoutForm(initial: account ?? const MobileMoney()),
                )),
                child: Text(account == null ? tr('Ajouter') : tr('Modifier')),
              ),
            ],
          ),
        ),
      );
}

class _PayoutForm extends ConsumerStatefulWidget {
  const _PayoutForm({required this.initial});
  final MobileMoney initial;

  @override
  ConsumerState<_PayoutForm> createState() => _PayoutFormState();
}

class _PayoutFormState extends ConsumerState<_PayoutForm> with Submitting {
  late var _value = widget.initial;

  Future<void> _save() async {
    final problem = mobileMoneyError(_value);
    if (problem != null) return refuse(problem);
    final ok = await submit((api) => api.savePayout(_value));
    if (!ok || !mounted) return;
    refreshSpace();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => SpaceStack(gap: 12, [
        MobileMoneyFields(
            initial: widget.initial, onChanged: (v) => _value = v),
        Muted(tr(
            'Les demandes déjà envoyées gardent le compte choisi à ce moment-là.')),
        if (error != null) Notice(error!),
        BusyButton(
          label: busy ? tr('Enregistrement…') : tr('Enregistrer'),
          busy: busy,
          onPressed: () => unawaited(_save()),
        ),
      ]);
}

// ── Histories ────────────────────────────────────────────────────────────────

class WithdrawalsSliver extends StatelessWidget {
  const WithdrawalsSliver({super.key});

  @override
  Widget build(BuildContext context) => PagedSliver<Withdrawal>(
        load: (api, page) => api.withdrawals(page),
        empty: StatePanel(
          icon: Icons.account_balance_wallet_outlined,
          title: tr('Aucun retrait effectué'),
          message: tr(
              'Vos demandes de retrait apparaîtront ici après leur soumission.'),
        ),
        itemBuilder: (_, w) => _WithdrawalTile(w),
      );
}

class _WithdrawalTile extends StatelessWidget {
  const _WithdrawalTile(this.w);
  final Withdrawal w;

  static String _account(Withdrawal w) => [
        if (w.isBank) ...[
          w.bankAccountName,
          w.bankRib
        ] else ...[
          w.mobileMoney.label,
          Fmt.phone(w.mobileMoney.number),
          w.mobileMoney.name,
        ],
      ].whereType<String>().where((s) => s.isNotEmpty).join(', ');

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = switch (w.status) {
      'COMPLETED' => (Icons.check_circle_outline, Tone.success),
      'CANCELLED' => (Icons.cancel_outlined, Tone.muted),
      'REJECTED' => (Icons.cancel_outlined, Tone.danger),
      _ => (Icons.schedule, Tone.warning),
    };
    return SpaceCard(
      child: SpaceStack(gap: 10, [
        Row(
          children: [
            IconTile(icon, tone: tone),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Heading(Fmt.arCoin(w.amount)),
                  Muted(Fmt.shortDate(w.createdAt)),
                ],
              ),
            ),
            Flexible(child: Pill.withdrawal(w.status)),
          ],
        ),
        Muted([
          _account(w),
          if (w.reference != null) tr('Réf. {0}', [w.reference]),
          if (w.status == 'CANCELLED' && w.cancelledAt != null)
            tr('Annulé le {0}', [Fmt.shortDate(w.cancelledAt)]),
        ].join('\n')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => unawaited(context
                  .push('/space/withdrawals/${Uri.encodeComponent(w.id)}')),
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              label: Text(tr('Voir le reçu')),
            ),
            if (w.status == 'PENDING')
              TextButton(
                onPressed: () => unawaited(showSpaceSheet<void>(
                  context,
                  title: tr('Annuler ce retrait ?'),
                  builder: (_) => _CancelConfirm(w),
                )),
                child: Text(tr('Annuler la demande'),
                    style: TextStyle(color: context.colors.danger)),
              ),
          ],
        ),
      ]),
    );
  }
}

class _CancelConfirm extends ConsumerStatefulWidget {
  const _CancelConfirm(this.withdrawal);
  final Withdrawal withdrawal;

  @override
  ConsumerState<_CancelConfirm> createState() => _CancelConfirmState();
}

class _CancelConfirmState extends ConsumerState<_CancelConfirm>
    with Submitting {
  Future<void> _cancel() async {
    final ok =
        await submit((api) => api.cancelWithdrawal(widget.withdrawal.id));
    if (!mounted) return;
    // Refused: the request was probably handled meanwhile. Show its real state.
    refreshSpace();
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => SpaceStack(gap: 12, [
        BoldText(tr(
            "**{0}** reviendront dans votre solde. La demande restera dans l'historique avec le statut « Annulé ».",
            [Fmt.arCoin(widget.withdrawal.amount)])),
        if (error != null) Notice(error!),
        BusyButton(
          label: busy ? tr('Annulation…') : tr('Annuler le retrait'),
          busy: busy,
          danger: true,
          onPressed: () => unawaited(_cancel()),
        ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('Garder')),
        ),
      ]);
}

class CommissionsSliver extends StatelessWidget {
  const CommissionsSliver({super.key});

  static String _order(String? id) {
    if (id == null) return '—';
    final end = id.length > 6 ? id.substring(id.length - 6) : id;
    return 'CMD-${end.toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) => PagedSliver<Commission>(
        load: (api, page) => api.commissions(page),
        empty: StatePanel(
          icon: Icons.monetization_on_outlined,
          title: tr('Aucune commission'),
          message: tr(
              "Vos commissions apparaîtront ici dès qu'une personne commandera avec votre lien."),
        ),
        itemBuilder: (_, c) => SpaceCard(
          child: Row(
            children: [
              const IconTile(Icons.shopping_bag_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: SpaceStack(gap: 4, [
                  Heading(tr('Commission {0}', [_order(c.orderId)])),
                  Muted('${c.product} · ${Fmt.shortDate(c.createdAt)}'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('+${Fmt.arCoin(c.amount)}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Pill.commission(c.status),
                    ],
                  ),
                ]),
              ),
            ],
          ),
        ),
      );
}

// ── Exports ──────────────────────────────────────────────────────────────────

class ExportButton extends StatelessWidget {
  const ExportButton({this.full = true, super.key});

  /// A « Revendeur simple » has neither orders nor customers to export.
  final bool full;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: () => unawaited(showSpaceSheet<void>(
          context,
          title: tr('Exporter mes données'),
          builder: (_) => _ExportList(full: full),
        )),
        icon: const Icon(Icons.download, size: 18),
        label: Text(tr('Exporter')),
      );
}

class _ExportList extends ConsumerStatefulWidget {
  const _ExportList({required this.full});
  final bool full;

  @override
  ConsumerState<_ExportList> createState() => _ExportListState();
}

class _ExportListState extends ConsumerState<_ExportList> with Submitting {
  static List<(String, String, String, bool)> get _files => [
        (
          'orders',
          tr('Commandes'),
          tr('Client, produits, montant et gain'),
          true
        ),
        ('customers', tr('Clients'), tr('Prénom, téléphone et achats'), true),
        (
          'earnings',
          tr('Revenus'),
          tr('Récompense et marge, vente par vente'),
          false
        ),
        (
          'withdrawals',
          tr('Retraits'),
          tr('Montants, comptes crédités et statuts'),
          false
        ),
      ];
  String? _running;
  var _done = false;

  Future<void> _export(String kind) async {
    setState(() {
      _running = kind;
      _done = false;
    });
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    late Uint8List bytes;
    final ok = await submit((api) async => bytes = await api.export(kind));
    final outcome = ok
        ? await const FileExport().export(bytes, 'influencor-$kind.csv',
            mimeType: 'text/csv', origin: origin)
        : null;
    if (!mounted) return;
    setState(() {
      _running = null;
      _done = outcome == ExportOutcome.done;
      if (outcome == ExportOutcome.failed) {
        error = tr("Le fichier n'a pas pu être enregistré. Réessayez.");
      }
    });
  }

  @override
  Widget build(BuildContext context) => SpaceStack(gap: 10, [
        Muted(tr(
            "Chaque fichier contient tout votre historique, et s'ouvre dans Excel.")),
        for (final (kind, label, hint, fullOnly) in _files)
          if (widget.full || !fullOnly)
            SpaceCard(
              onTap: _running == null ? () => unawaited(_export(kind)) : null,
              child: Row(
                children: [
                  Expanded(
                      child: SpaceStack(gap: 2, [Heading(label), Muted(hint)])),
                  if (_running == kind)
                    const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2))
                  else
                    Icon(Icons.download, color: context.colors.primary),
                ],
              ),
            ),
        if (error != null)
          Notice(error!)
        else if (_done)
          Notice(tr('Fichier prêt.'), tone: Tone.success),
      ]);
}

/// Dark blue card of the available balance.
class BalanceHero extends StatelessWidget {
  const BalanceHero({
    required this.amount,
    this.title,
    this.hidden = false,
    this.trailing,
    super.key,
  });

  final double amount;
  final String? title;
  final bool hidden;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: SpaceColors.hero,
          borderRadius: BorderRadius.circular(18),
        ),
        child: SpaceStack(gap: 10, [
          Row(
            children: [
              const Icon(Icons.account_balance_wallet_outlined,
                  size: 18, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title ?? tr('Solde disponible'),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700)),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          Text(
            hidden ? '*** ArCoin' : Fmt.coins(amount),
            semanticsLabel: hidden ? tr('Solde masqué') : null,
            style: const TextStyle(
                color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
          ),
          Theme(
            data: Theme.of(context).copyWith(
              filledButtonTheme: FilledButtonThemeData(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF173A7D),
                  disabledBackgroundColor: Colors.white24,
                  disabledForegroundColor: Colors.white,
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            child: WithdrawButton(balance: amount),
          ),
        ]),
      );
}

/// Reads one page of the API outside a provider.
extension SpaceRead on WidgetRef {
  ResellerApi get api => read(resellerApiProvider);
}
