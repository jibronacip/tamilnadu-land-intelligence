import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import 'auth_providers.dart';

Future<void> showSupabaseAuthDialog(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (_) => _SupabaseAuthDialog(ref: ref),
  );
}

class _SupabaseAuthDialog extends StatefulWidget {
  const _SupabaseAuthDialog({required this.ref});

  final WidgetRef ref;

  @override
  State<_SupabaseAuthDialog> createState() => _SupabaseAuthDialogState();
}

class _SupabaseAuthDialogState extends State<_SupabaseAuthDialog> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirmation = TextEditingController();
  bool _creatingAccount = false;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordConfirmation.dispose();
    super.dispose();
  }

  Future<void> _sendPasswordReset() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _message = AppLocalizations.of(context).authInputInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.ref
          .read(authSessionProvider.notifier)
          .sendPasswordResetEmail(email);
      if (mounted) {
        setState(() {
          _busy = false;
          _message = AppLocalizations.of(context).authResetEmailSent;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = AppLocalizations.of(context).authRequestFailed;
        });
      }
    }
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || !email.contains('@') || password.length < 8) {
      setState(() => _message = AppLocalizations.of(context).authInputInvalid);
      return;
    }
    if (_creatingAccount && password != _passwordConfirmation.text) {
      setState(
        () => _message = AppLocalizations.of(context).authPasswordMismatch,
      );
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (_creatingAccount) {
        final signedIn = await widget.ref
            .read(authSessionProvider.notifier)
            .signUp(email: email, password: password);
        if (!mounted) return;
        if (signedIn) {
          Navigator.of(context).pop();
        } else {
          setState(() {
            _busy = false;
            _message = AppLocalizations.of(context).authConfirmEmail;
          });
        }
      } else {
        await widget.ref
            .read(authSessionProvider.notifier)
            .signIn(email: email, password: password);
        if (mounted) Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = AppLocalizations.of(context).authRequestFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(_creatingAccount ? l10n.authCreateAccount : l10n.signIn),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(labelText: l10n.authEmail),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              autofillHints: _creatingAccount
                  ? const [AutofillHints.newPassword]
                  : const [AutofillHints.password],
              decoration: InputDecoration(labelText: l10n.authPassword),
            ),
            if (_creatingAccount) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _passwordConfirmation,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: l10n.authConfirmNewPassword,
                ),
              ),
            ],
            if (_message != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _message!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy
              ? null
              : () => setState(() {
                  _creatingAccount = !_creatingAccount;
                  _message = null;
                }),
          child: Text(
            _creatingAccount ? l10n.authHaveAccount : l10n.authNeedAccount,
          ),
        ),
        if (!_creatingAccount)
          TextButton(
            onPressed: _busy ? null : _sendPasswordReset,
            child: Text(l10n.authForgotPassword),
          ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_creatingAccount ? l10n.authCreateAccount : l10n.signIn),
        ),
      ],
    );
  }
}

Future<void> showPasswordRecoveryDialog(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PasswordRecoveryDialog(ref: ref),
  );
}

class _PasswordRecoveryDialog extends StatefulWidget {
  const _PasswordRecoveryDialog({required this.ref});

  final WidgetRef ref;

  @override
  State<_PasswordRecoveryDialog> createState() =>
      _PasswordRecoveryDialogState();
}

class _PasswordRecoveryDialogState extends State<_PasswordRecoveryDialog> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final password = _password.text;
    if (password.length < 8) {
      setState(() => _message = AppLocalizations.of(context).authInputInvalid);
      return;
    }
    if (password != _confirmation.text) {
      setState(
        () => _message = AppLocalizations.of(context).authPasswordMismatch,
      );
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.ref
          .read(authSessionProvider.notifier)
          .updatePassword(password);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = AppLocalizations.of(context).authRequestFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.authSetNewPassword),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.authNewPassword),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmation,
              obscureText: true,
              decoration: InputDecoration(
                labelText: l10n.authConfirmNewPassword,
              ),
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _message!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.authSetNewPassword),
        ),
      ],
    );
  }
}
