import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/space_data.dart';
import '../../data/api/endpoints.dart';
import '../../data/models/account.dart';
import '../../data/models/sales.dart';
import '../../domain/formats.dart';
import '../../domain/share_content.dart';
import 'share_sheet.dart';
import 'states.dart';
import 'trend_chart.dart';
import 'widgets.dart';
import '../../l10n/space_text.dart';

// ── Level ────────────────────────────────────────────────────────────────────

class LevelCard extends ConsumerWidget {
  const LevelCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // For information only: the page stays usable without this card.
    final data = ref.watch(levelProvider).value;
    if (data == null) return const SizedBox.shrink();
    final c = context.colors;
    final next = data.next;
    return SpaceCard(
      child: SpaceStack(gap: 12, [
        Row(children: [
          Icon(Icons.military_tech_outlined,
              size: 34, color: c.level(data.level)),
          const SizedBox(width: 10),
          Expanded(
            child: SpaceStack(gap: 0, [
              Muted(tr('Mon niveau')),
              Text(trServer(data.label),
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: c.level(data.level))),
            ]),
          ),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(_paid(data.paidSales),
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Muted(Fmt.ariary(data.salesRevenue)),
              ],
            ),
          ),
        ]),
        if (next == null)
          Muted(tr('Vous avez atteint le plus haut niveau.'))
        else ...[
          LinearProgressIndicator(
            value: next.percent / 100,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            color: c.primary,
            backgroundColor: c.soft,
            semanticsLabel:
                tr('Progression vers le niveau {0}', [trServer(next.label)]),
          ),
          BoldText(next.missingRevenue == null
              ? tr('Encore {0} pour passer **{1}**.',
                  [_paid(next.missingSales), trServer(next.label)])
              : tr('Encore {0} ou {1} de ventes pour passer **{2}**.', [
                  _paid(next.missingSales),
                  Fmt.ariary(next.missingRevenue!),
                  trServer(next.label)
                ])),
        ],
        if (data.bonuses.isNotEmpty) ...[
          const Divider(),
          Heading(tr('Bonus de niveau')),
          for (final b in data.bonuses)
            Row(children: [
              Icon(Icons.military_tech_outlined,
                  size: 20, color: c.level(b.level)),
              const SizedBox(width: 8),
              Expanded(
                child: SpaceStack(gap: 0, [
                  Text(trServer(b.label)),
                  if (b.received)
                    Text(tr('Reçu'),
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.success))
                  else if (data.reached(b.level))
                    Muted(tr('À votre prochaine vente payée'), size: 12),
                ]),
              ),
              const SizedBox(width: 8),
              Text('+${Fmt.arCoin(b.amount)}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
        ],
      ]),
    );
  }

  static String _paid(int n) => trn(n, '{0} vente payée', '{0} ventes payées');
}

// ── Promo code ───────────────────────────────────────────────────────────────

class PromoCodeCard extends ConsumerWidget {
  const PromoCodeCard({this.shareBase, super.key});

  /// Address the shared link starts from; the reseller's own by default.
  final String? shareBase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(profileProvider).value?.account;
    if (account == null || account.referralCode.isEmpty) {
      return const SizedBox.shrink();
    }
    final code = account.referralCode;
    return SpaceCard(
      title: tr('Mon code promo'),
      icon: Icons.confirmation_number_outlined,
      child: SpaceStack(gap: 10, [
        SelectableText(code,
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
                color: context.colors.primary)),
        if (!account.referralActive)
          Muted(tr("Ce code est désactivé : il n'attribue plus de ventes.")),
        Wrap(spacing: 8, runSpacing: 8, children: [
          CopyButton(text: code),
          if (account.referralActive)
            OutlinedButton.icon(
              onPressed: () => unawaited(showShareSheet(
                  context,
                  ShareContent.promoCode(
                      code, shareBase ?? account.referralUrl))),
              icon: const Icon(Icons.share_outlined, size: 18),
              label: Text(tr('Partager')),
            ),
          TextButton.icon(
            onPressed: () => unawaited(editPromoCode(context, code)),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(tr('Modifier')),
          ),
        ]),
      ]),
    );
  }
}

Future<void> editPromoCode(BuildContext context, String code) async {
  final changed = await showSpaceSheet<bool>(
    context,
    title: tr('Modifier mon code promo'),
    builder: (_) => _PromoCodeForm(code),
  );
  if ((changed ?? false) && context.mounted) {
    context.toast(tr('Code mis à jour. Vos anciens liens restent valables.'));
  }
}

class _PromoCodeForm extends ConsumerStatefulWidget {
  const _PromoCodeForm(this.current);
  final String current;

  @override
  ConsumerState<_PromoCodeForm> createState() => _PromoCodeFormState();
}

class _PromoCodeFormState extends ConsumerState<_PromoCodeForm>
    with Submitting {
  late final _code = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final code = _code.text;
    final problem = promoCodeError(code);
    if (problem != null) return refuse(problem);
    if (code == widget.current) return Navigator.pop(context);
    final ok = await submit((api) => api.changePromoCode(code));
    if (!ok || !mounted) return;
    refreshSpace();
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => SpaceStack(gap: 12, [
        LabeledField(
          label: tr('Nouveau code promo'),
          helper: tr('4 à 20 lettres ou chiffres, au moins une lettre.'),
          controller: _code,
          autofocus: true,
          maxLength: 20,
          capitalization: TextCapitalization.characters,
          formatters: [
            // What is shown is exactly the code that will be saved.
            TextInputFormatter.withFunction((_, value) {
              final text =
                  value.text.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
              final caret = value.selection.end.clamp(0, text.length);
              return TextEditingValue(
                  text: text,
                  selection: TextSelection.collapsed(offset: caret));
            }),
          ],
          action: TextInputAction.done,
          onChanged: (_) => setState(() => error = null),
          onSubmitted: () => unawaited(_save()),
        ),
        BoldText(tr(
            'Votre ancien code **{0}** continuera de fonctionner : les liens déjà partagés vous rapportent toujours.',
            [widget.current])),
        if (error != null) Notice(error!),
        BusyButton(
          label: tr('Enregistrer'),
          busy: busy,
          onPressed: () => unawaited(_save()),
        ),
      ]);
}

// ── Trends ───────────────────────────────────────────────────────────────────

/// Title and period above a chart; the period is kept while the page is open.
class _TrendCard extends StatefulWidget {
  const _TrendCard(
      {required this.title, required this.subtitle, required this.builder});
  final String title;
  final String subtitle;
  final Widget Function(int days) builder;

  @override
  State<_TrendCard> createState() => _TrendCardState();
}

class _TrendCardState extends State<_TrendCard> {
  int _days = 30;

  @override
  Widget build(BuildContext context) => SpaceCard(
        title: widget.title,
        trailing: TrendPeriod(
            value: _days, onChanged: (v) => setState(() => _days = v)),
        child: SpaceStack(
            gap: 12, [Muted(widget.subtitle), widget.builder(_days)]),
      );
}

class EarningsTrendCard extends StatelessWidget {
  const EarningsTrendCard({super.key});

  @override
  Widget build(BuildContext context) => _TrendCard(
        title: tr('Commissions'),
        subtitle: tr('Cumul sur la période, en ArCoin'),
        builder: (days) => Loaded<Trend>(
          earningsTrendProvider(days),
          skeleton: const Skeleton(height: 220),
          builder: (context, trend) {
            final cumulative = trend.series['cumulative']!;
            return TrendChart(
              dates: trend.dates,
              series: [
                TrendSeries(tr('Cumul'), context.colors.primary, cumulative)
              ],
              summary: tr('Commissions cumulées : {0}',
                  [Fmt.coins(cumulative.lastOrNull ?? 0)]),
              emptyText: tr(
                  'Aucune commission sur cette période. La courbe se dessinera dès la prochaine vente.'),
              details: (i) => [
                (tr('Cumul'), Fmt.coins(cumulative[i])),
                (tr('Ce jour'), '+${Fmt.coins(trend.series['amount']![i])}'),
              ],
            );
          },
        ),
      );
}

class ActivityCard extends StatelessWidget {
  const ActivityCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget total(String label, int value, [Color? color]) => MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                if (color != null) ...[
                  Icon(Icons.circle, size: 10, color: color),
                  const SizedBox(width: 6),
                ],
                Flexible(child: Muted(label, size: 12)),
              ]),
              Text(Fmt.number(value),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w900)),
            ],
          ),
        );
    return _TrendCard(
      title: tr('Activité de ma boutique'),
      subtitle: tr('Personnes par jour, avec ou sans achat'),
      builder: (days) => Loaded<Trend>(
        activityProvider(days),
        skeleton: const Skeleton(height: 260),
        builder: (context, trend) {
          final visits = trend.totals['visits'] ?? 0;
          final codes = trend.totals['codeUses'] ?? 0;
          return SpaceStack(gap: 12, [
            Wrap(spacing: 20, runSpacing: 10, children: [
              total(tr('Visiteurs'), visits, c.chart1),
              total(tr('Code promo utilisé'), codes, c.chart2),
              total(tr('Commandes'), trend.totals['orders'] ?? 0),
            ]),
            TrendChart(
              integer: true,
              dates: trend.dates,
              series: [
                TrendSeries(tr('Visiteurs'), c.chart1, trend.series['visits']!),
                TrendSeries(
                    tr('Code promo'), c.chart2, trend.series['codeUses']!),
              ],
              summary: tr('{0} visiteurs et {1} utilisations du code promo',
                  [visits, codes]),
              emptyText: tr(
                  'Aucune visite sur cette période. Partagez votre lien ou votre code promo : la courbe se dessinera dès le premier visiteur.'),
              details: (i) => [
                (tr('Visiteurs'), Fmt.number(trend.series['visits']![i])),
                (tr('Code promo'), Fmt.number(trend.series['codeUses']![i])),
              ],
            ),
            TextButton(
              onPressed: () => context.go('/space/stats'),
              child: Text(tr('Voir toutes les statistiques')),
            ),
          ]);
        },
      ),
    );
  }
}

// ── Alerts and support ───────────────────────────────────────────────────────

class AlertSettingsCard extends ConsumerStatefulWidget {
  const AlertSettingsCard({super.key});

  @override
  ConsumerState<AlertSettingsCard> createState() => _AlertSettingsCardState();
}

class _AlertSettingsCardState extends ConsumerState<AlertSettingsCard>
    with Submitting {
  /// Choice being saved, shown at once.
  ({bool? push, bool? email}) _pending = (push: null, email: null);

  Future<void> _save({bool? push, bool? email}) async {
    if (busy) return;
    setState(() => _pending = (push: push, email: email));
    final ok = await submit((api) async {
      await api.saveAlerts(push: push, email: email);
      ref.invalidate(alertsProvider);
      await ref.read(alertsProvider.future);
    });
    if (!mounted) return;
    setState(() {
      _pending = (push: null, email: null);
      if (!ok) error = tr('Réglage non enregistré. Réessayez.');
    });
  }

  @override
  Widget build(BuildContext context) => Loaded<AlertPreferences>(
        alertsProvider,
        skeleton: const Skeleton(height: 140),
        builder: (context, alerts) => SpaceCard(
          title: tr('Mes alertes'),
          child: SpaceStack(gap: 4, [
            Muted(tr(
                "Soyez prévenu dès qu'une commande passe par votre boutique ou votre code promo.")),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.notifications_active_outlined),
              title: Text(tr('Notifications push')),
              subtitle: Muted(tr('Sur les appareils que vous avez autorisés.')),
              value: _pending.push ?? alerts.push,
              onChanged: busy ? null : (v) => unawaited(_save(push: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.mail_outline),
              title: Text(tr('E-mail')),
              subtitle: Muted(alerts.emailAddress ??
                  tr('Aucune adresse e-mail sur votre compte : ajoutez-en une dans votre profil sur poma-original.com.')),
              value: _pending.email ?? alerts.email,
              onChanged: busy ? null : (v) => unawaited(_save(email: v)),
            ),
            if (error != null) Notice(error!),
          ]),
        ),
      );
}

class SupportCard extends StatelessWidget {
  const SupportCard({super.key});

  @override
  Widget build(BuildContext context) => Loaded<SupportContact>(
        supportProvider,
        skeleton: const Skeleton(),
        builder: (context, s) => SpaceCard(
          title: tr("Besoin d'aide ?"),
          icon: Icons.support_agent,
          child: SpaceStack(gap: 12, [
            Muted(tr('Le support vous répond. {0}', [trServer(s.hours)])),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (label, icon, url) in [
                (tr('WhatsApp'), Icons.chat_outlined, s.whatsapp),
                (tr('Appeler'), Icons.phone_outlined, s.phone),
                (
                  tr('Écrire'),
                  Icons.mail_outline,
                  s.email == null ? null : 'mailto:${s.email}'
                ),
              ])
                if (url != null && Uri.tryParse(url) != null)
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await openOutside(Uri.parse(url));
                      if (!ok && context.mounted) {
                        context.toast(tr(
                            "{0} ne s'ouvre pas sur cet appareil.", [label]));
                      }
                    },
                    icon: Icon(icon, size: 18),
                    label: Text(label),
                  ),
            ]),
          ]),
        ),
      );
}
