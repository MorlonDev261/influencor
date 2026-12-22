import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/session.dart';
import '../space/space_theme.dart';
import '../space/states.dart';
import '../space/widgets.dart';
import 'auth_frame.dart';
import '../../l10n/space_text.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({this.inSpace = false, this.notice, super.key});

  /// Shown in place of a page of the space: once signed in, that page appears
  /// by itself.
  final bool inSpace;

  /// Good news to show above the form (password changed).
  final String? notice;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with Submitting {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();

  /// The account asks for a code from the authenticator application.
  var _needsCode = false;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final identifier = _identifier.text.trim();
    if (identifier.isEmpty || _password.text.isEmpty) {
      return refuse(
          tr('Saisissez votre e-mail ou téléphone et votre mot de passe.'));
    }
    if (_needsCode && _code.text.trim().isEmpty) {
      return refuse(
          tr("Saisissez le code de votre application d'authentification."));
    }
    final router = GoRouter.of(context);
    final ok = await submit((_) => ref.read(sessionProvider.notifier).signIn(
          identifier: identifier,
          password: _password.text,
          twoFactorCode: _needsCode ? _code.text.trim() : null,
        ));
    if (ok) {
      TextInput.finishAutofillContext();
      if (!widget.inSpace) router.go('/space');
      return;
    }
    if (!mounted) return;
    if (refusal?.code == 'TWO_FACTOR_REQUIRED') {
      // Not an error: the password was right, one more step is expected.
      setState(() {
        _needsCode = true;
        error = null;
      });
    } else if (refusal?.code == 'INVALID_CREDENTIALS' && _needsCode) {
      setState(() => _needsCode = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expired = ref.read(sessionProvider.notifier).expired;
    return AuthFrame(
      title: tr('Connexion'),
      root: widget.inSpace,
      children: [
        Text(tr('Espace revendeur'),
            style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: Theme.of(context).colorScheme.primary)),
        Muted(tr('Connectez-vous avec votre compte Pôma Original.')),
        if (widget.notice != null)
          Notice(widget.notice!, tone: Tone.success)
        else if (expired && error == null)
          Notice(tr('Votre session est terminée. Reconnectez-vous.'),
              tone: Tone.warning),
        AutofillGroup(
          child: SpaceStack([
            LabeledField(
              label: tr('E-mail ou téléphone'),
              controller: _identifier,
              keyboard: TextInputType.emailAddress,
              autofill: const [AutofillHints.username],
              maxLength: 200,
            ),
            PasswordField(
              label: tr('Mot de passe'),
              controller: _password,
              onSubmitted: _needsCode ? null : () => unawaited(_signIn()),
            ),
            if (_needsCode)
              LabeledField(
                label: tr('Code de vérification'),
                helper: tr(
                    "Code à 6 chiffres de votre application d'authentification, ou un code de secours."),
                controller: _code,
                autofocus: true,
                autofill: const [AutofillHints.oneTimeCode],
                maxLength: 20,
                action: TextInputAction.done,
                onSubmitted: () => unawaited(_signIn()),
              ),
          ]),
        ),
        if (error != null) Notice(error!),
        BusyButton(
          label: tr('Se connecter'),
          busy: busy,
          onPressed: () => unawaited(_signIn()),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              onPressed: () => unawaited(context.push('/pro/forgot')),
              child: Text(tr('Mot de passe oublié ?')),
            ),
            if (widget.inSpace)
              TextButton(
                onPressed: () => unawaited(context.push('/pro')),
                child: Text(tr('Découvrir le programme')),
              ),
          ],
        ),
      ],
    );
  }
}
