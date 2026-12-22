import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/enums/enums.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../application/reseller_providers.dart';
import '../space/space_shell.dart';
import '../space/space_theme.dart';
import '../space/widgets.dart';
import '../../l10n/space_text.dart';

/// Page without navigation (presentation, sign-in, help): title, back button
/// and centred content, in the colours of the space.
class AuthFrame extends ConsumerWidget {
  const AuthFrame({
    required this.title,
    required this.children,
    this.maxWidth = 460,
    this.root = false,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final double maxWidth;

  /// First page of the space (signed out in reseller mode): « back » returns to
  /// the clipboard instead of closing the app.
  final bool root;

  void _back(BuildContext context, WidgetRef ref) {
    if (context.canPop()) return context.pop();
    if (root) {
      unawaited(backToClipboard(ref));
    } else if (ref.read(appModeProvider) == AppMode.reseller) {
      context.go('/space');
    } else {
      context.go('/about');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopScope<Object?>(
        canPop: context.canPop(),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back(context, ref);
        },
        child: Theme(
          data: spaceTheme(Theme.of(context)),
          child: Scaffold(
            appBar: AppBar(
              title: Text(title),
              leading: IconButton(
                tooltip: root ? tr('Retour au presse-papiers') : tr('Retour'),
                icon: Icon(root ? Icons.close : Icons.arrow_back),
                onPressed: () => _back(context, ref),
              ),
              actions: [
                IconButton(
                  key: const ValueKey('space-language'),
                  tooltip: ref.watch(appStringsProvider).language,
                  icon: const Icon(Icons.language),
                  onPressed: () => unawaited(chooseLanguage(context, ref)),
                ),
              ],
            ),
            body: SafeArea(
              top: false,
              child: SpaceBody(
                maxWidth: maxWidth,
                refreshable: false,
                blocks: children,
              ),
            ),
          ),
        ),
      );
}

/// Password field with its « show » button.
class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.label,
    required this.controller,
    this.autofill = AutofillHints.password,
    this.helper,
    this.error,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String autofill;
  final String? helper;
  final String? error;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  var _hidden = true;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: TextField(
          controller: widget.controller,
          obscureText: _hidden,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.visiblePassword,
          autofillHints: [widget.autofill],
          textInputAction: widget.onSubmitted == null
              ? TextInputAction.next
              : TextInputAction.done,
          inputFormatters: [LengthLimitingTextInputFormatter(200)],
          onSubmitted:
              widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
          decoration: InputDecoration(
            labelText: widget.label,
            helperText: widget.helper,
            errorText: widget.error,
            suffixIcon: IconButton(
              tooltip: _hidden
                  ? tr('Afficher le mot de passe')
                  : tr('Masquer le mot de passe'),
              icon: Icon(_hidden
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _hidden = !_hidden),
            ),
          ),
        ),
      );
}
