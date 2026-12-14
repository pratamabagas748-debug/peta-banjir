import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../auth_providers.dart';

/// Dialog untuk menautkan akun anonim ke email atau masuk dengan akun yang ada.
class AccountAuthDialog extends ConsumerStatefulWidget {
  const AccountAuthDialog({super.key, required this.isLinking});

  final bool isLinking;

  static Future<void> show(BuildContext context, {required bool isLinking}) {
    return showDialog<void>(
      context: context,
      builder: (_) => AccountAuthDialog(isLinking: isLinking),
    );
  }

  @override
  ConsumerState<AccountAuthDialog> createState() => _AccountAuthDialogState();
}

class _AccountAuthDialogState extends ConsumerState<AccountAuthDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isLoginMode = false;
  bool _isBusy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _isLoginMode = !widget.isLinking;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isBusy = true;
      _error = null;
    });

    final notifier = ref.read(authControllerProvider.notifier);
    if (_isLoginMode) {
      await notifier.signInWithEmail(_emailCtrl.text, _passwordCtrl.text);
    } else if (widget.isLinking) {
      await notifier.linkEmailAccount(_emailCtrl.text, _passwordCtrl.text);
    } else {
      await notifier.registerWithEmail(_emailCtrl.text, _passwordCtrl.text);
    }

    if (!mounted) return;
    final state = ref.read(authControllerProvider);
    if (state.hasError) {
      setState(() {
        _isBusy = false;
        _error = mapToAppFailure(state.error!).message;
      });
    } else {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Akun email berhasil terhubung.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _isLoginMode ? 'Masuk dengan Email' : 'Simpan Akun dengan Email',
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null) ...[
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 8),
            ],
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (v) {
                final text = v?.trim() ?? '';
                if (!text.contains('@')) return 'Masukkan email yang valid.';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Kata Sandi'),
              validator: (v) {
                if ((v?.length ?? 0) < 6) {
                  return 'Kata sandi minimal 6 karakter.';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _isBusy
                  ? null
                  : () => setState(() => _isLoginMode = !_isLoginMode),
              child: Text(
                _isLoginMode
                    ? 'Belum punya akun? Tautkan akun baru'
                    : 'Sudah punya akun? Masuk di sini',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isBusy ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isBusy ? null : _submit,
          child: _isBusy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isLoginMode ? 'Masuk' : 'Simpan'),
        ),
      ],
    );
  }
}
