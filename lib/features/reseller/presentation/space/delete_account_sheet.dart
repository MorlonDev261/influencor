import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/session.dart';
import '../../data/api/endpoints.dart';
import '../../data/reseller_config.dart';
import '../../l10n/space_text.dart';
import 'share_sheet.dart';
import 'states.dart';
import 'widgets.dart';

/// Deletes the whole Pôma Original account. Google Play and the App Store ask
/// for it in any app where an account can be created.
Future<void> showDeleteAccount(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final session = ref.read(sessionProvider.notifier);
  final deleted = await showSpaceSheet<bool>(
    context,
    title: tr('Supprimer mon compte ?'),
    builder: (_) => const _DeleteAccount(),
  );
  if (deleted != true) return;
  await session.accountDeleted();
  messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(tr('Votre compte a été supprimé.'))));
}

class _DeleteAccount extends ConsumerStatefulWidget {
  const _DeleteAccount();

  @override
  ConsumerState<_DeleteAccount> createState() => _DeleteAccountState();
}

class _DeleteAccountState extends ConsumerState<_DeleteAccount>
    with Submitting {
  Future<void> _delete() async {
    final ok = await submit((api) => api.deleteAccount());
    if (!mounted) return;
    if (ok) return Navigator.pop(context, true);
    // The session is over: the page behind already shows the sign-in.
    if (refusal?.status == 401) Navigator.pop(context, false);
  }

  @override
  Widget build(BuildContext context) => SpaceStack(gap: 12, [
        Text(tr(
            'Votre compte Pôma Original sera supprimé, sur le site et dans toutes ses applications : nom, e-mail, téléphone, adresses, avis et boutique.')),
        Muted(tr(
            'Vos commandes, commissions et retraits sont conservés pour la comptabilité.')),
        BoldText(tr('**Cette action est irréversible.**')),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () =>
                unawaited(openOutside(ResellerConfig.accountDeletionUri)),
            child: Text(tr('En savoir plus')),
          ),
        ),
        if (error != null) Notice(error!),
        BusyButton(
          key: const ValueKey('delete-account-confirm'),
          label: busy ? tr('Suppression…') : tr('Supprimer définitivement'),
          busy: busy,
          danger: true,
          onPressed: () => unawaited(_delete()),
        ),
        OutlinedButton(
          onPressed: busy ? null : () => Navigator.pop(context, false),
          child: Text(tr('Garder mon compte')),
        ),
      ]);
}
