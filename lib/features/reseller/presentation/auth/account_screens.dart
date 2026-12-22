import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/settings_providers.dart';
import '../../../../shared/enums/enums.dart';
import '../../application/session.dart';
import '../../data/api/endpoints.dart';
import '../space/space_theme.dart';
import '../space/states.dart';
import '../space/widgets.dart';
import 'auth_frame.dart';
import '../../l10n/space_text.dart';

/// « Accès professionnel »: what the programme is, then sign in. Accounts are
/// created on the website only, never in the app.
class ProScreen extends ConsumerWidget {
  const ProScreen({super.key});

  static List<(IconData, String, String)> get _benefits => [
        (
          Icons.storefront_outlined,
          tr('Votre boutique'),
          tr('Une identité et un lien personnalisés pour votre communauté.')
        ),
        (
          Icons.monetization_on_outlined,
          tr('Vos gains'),
          tr('Recevez vos récompenses et vos marges dans votre portefeuille ArCoin.')
        ),
        (
          Icons.link,
          tr('Partagez simplement'),
          tr('Diffusez votre lien et votre code auprès de vos clients.')
        ),
      ];

  Future<void> _openSpace(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    await ref
        .read(settingsControllerProvider.notifier)
        .setAppMode(AppMode.reseller);
    router.go('/space');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(sessionProvider).value != null;
    return AuthFrame(
      title: tr('Accès professionnel'),
      maxWidth: 620,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Pill(tr('Programme revendeur Pôma'),
              tone: Tone.accent, icon: Icons.verified_outlined),
        ),
        Text(tr('Transformez votre communauté en opportunité.'),
            style: TextStyle(
                fontSize: 28, height: 1.15, fontWeight: FontWeight.w900)),
        Muted(
            tr('Créez votre boutique, partagez les produits Pôma Original et suivez vos gains depuis un espace conçu pour les revendeurs.'),
            size: 15),
        if (signedIn)
          FilledButton(
            onPressed: () => unawaited(_openSpace(context, ref)),
            child: Text(tr('Ouvrir mon espace')),
          )
        else
          FilledButton(
            key: const ValueKey('pro-login'),
            onPressed: () => unawaited(context.push('/pro/login')),
            child: Text(tr('Se connecter')),
          ),
        for (final (icon, title, text) in _benefits)
          SpaceCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTile(icon),
                const SizedBox(width: 14),
                Expanded(
                    child: SpaceStack(
                        gap: 4, [Heading(title), Muted(text, size: 14)])),
              ],
            ),
          ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              onPressed: () => unawaited(context.push('/pro/help')),
              child: Text(tr('Comment ça marche')),
            ),
            TextButton(
              onPressed: () => unawaited(context.push('/pro/terms')),
              child: Text(tr('Conditions revendeur')),
            ),
          ],
        ),
      ],
    );
  }
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen>
    with Submitting {
  final _identifier = TextEditingController();
  String? _sent;

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_identifier.text.trim().isEmpty) {
      return refuse(tr('Saisissez votre e-mail ou votre téléphone.'));
    }
    await submit((api) async {
      _sent = await api.forgotPassword(_identifier.text.trim());
    });
  }

  @override
  Widget build(BuildContext context) => AuthFrame(
        title: tr('Mot de passe oublié'),
        children: [
          Muted(tr(
              "Nous envoyons un lien à l'adresse e-mail de votre compte. Vous avez créé votre compte avec Google ? Ce lien vous permet aussi de choisir un mot de passe pour cette application.")),
          LabeledField(
            label: tr('E-mail ou téléphone'),
            controller: _identifier,
            keyboard: TextInputType.emailAddress,
            autofill: const [AutofillHints.username],
            maxLength: 200,
            action: TextInputAction.done,
            onSubmitted: () => unawaited(_send()),
          ),
          if (error != null)
            Notice(error!)
          else if (_sent != null)
            Notice(_sent!, tone: Tone.success),
          BusyButton(
            label:
                _sent == null ? tr('Recevoir le lien') : tr('Renvoyer le lien'),
            busy: busy,
            onPressed: () => unawaited(_send()),
          ),
        ],
      );
}

/// Opened by the link of the « mot de passe oublié » e-mail.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({required this.token, super.key});
  final String token;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen>
    with Submitting {
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_password.text.length < 6) {
      return refuse(tr('Le mot de passe doit contenir au moins 6 caractères.'));
    }
    if (_password.text != _confirm.text) {
      return refuse(tr('Les mots de passe ne correspondent pas.'));
    }
    final router = GoRouter.of(context);
    final ok =
        await submit((api) => api.resetPassword(widget.token, _password.text));
    if (ok) {
      router.go('/pro/login',
          extra: tr('Mot de passe changé. Vous pouvez vous connecter.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.token.isEmpty) {
      return AuthFrame(title: tr('Nouveau mot de passe'), children: [
        StatePanel(
          icon: Icons.link_off,
          tone: Tone.warning,
          title: tr('Lien incomplet'),
          message: tr(
              'Ouvrez le lien depuis le dernier e-mail reçu, ou demandez un nouveau lien.'),
          action: FilledButton(
            onPressed: () => context.go('/pro/forgot'),
            child: Text(tr('Demander un lien')),
          ),
        ),
      ]);
    }
    return AuthFrame(
      title: tr('Nouveau mot de passe'),
      children: [
        Muted(tr(
            'Choisissez un nouveau mot de passe. Vos autres appareils seront déconnectés de cette application.')),
        PasswordField(
          label: tr('Nouveau mot de passe'),
          helper: tr('Au moins 6 caractères.'),
          controller: _password,
          autofill: AutofillHints.newPassword,
        ),
        PasswordField(
          label: tr('Confirmer le mot de passe'),
          controller: _confirm,
          autofill: AutofillHints.newPassword,
          onSubmitted: () => unawaited(_save()),
        ),
        if (error != null) Notice(error!),
        BusyButton(
          label: tr('Enregistrer'),
          busy: busy,
          onPressed: () => unawaited(_save()),
        ),
      ],
    );
  }
}
