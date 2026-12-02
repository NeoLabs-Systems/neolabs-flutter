import 'package:flutter/material.dart';

import 'palette.dart';

/// Full-screen gate shown when a signed-in account has
/// `mustChangePassword == true`. The host supplies [onSubmit] (which calls the
/// app's change-password endpoint and returns an error message or null on
/// success) and [onSignOut].
class NeoForcePasswordChangeScreen extends StatefulWidget {
  const NeoForcePasswordChangeScreen({
    super.key,
    required this.onSubmit,
    required this.onSignOut,
    this.username,
    this.title = 'Set a new password',
    this.subtitle =
        'Your administrator requires you to choose a new password before continuing.',
    this.currentPasswordLabel = 'Temporary / current password',
    this.newPasswordLabel = 'New password',
    this.confirmPasswordLabel = 'Confirm new password',
    this.submitLabel = 'Update password',
    this.signOutLabel = 'Sign out',
    this.mismatchError = 'Passwords do not match.',
    this.minLength = 12,
  });

  final Future<String?> Function(String currentPassword, String newPassword)
  onSubmit;
  final VoidCallback onSignOut;
  final String? username;
  final String title,
      subtitle,
      currentPasswordLabel,
      newPasswordLabel,
      confirmPasswordLabel,
      submitLabel,
      signOutLabel,
      mismatchError;
  final int minLength;

  @override
  State<NeoForcePasswordChangeScreen> createState() =>
      _NeoForcePasswordChangeScreenState();
}

class _NeoForcePasswordChangeScreenState
    extends State<NeoForcePasswordChangeScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final c in <TextEditingController>[_current, _next, _confirm]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _ready =>
      _current.text.isNotEmpty &&
      _next.text.length >= widget.minLength &&
      _confirm.text.isNotEmpty;

  Future<void> _submit() async {
    if (_busy || !_ready) return;
    if (_next.text != _confirm.text) {
      setState(() => _error = widget.mismatchError);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await widget.onSubmit(_current.text, _next.text);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = paletteOf(context);
    return Scaffold(
      backgroundColor: palette.bgPrimary,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              color: palette.bgCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: palette.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.username != null && widget.username!.isNotEmpty
                          ? '${widget.username}: ${widget.subtitle}'
                          : widget.subtitle,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _current,
                      enabled: !_busy,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: widget.currentPasswordLabel,
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _next,
                      enabled: !_busy,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: widget.newPasswordLabel,
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _confirm,
                      enabled: !_busy,
                      obscureText: true,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: widget.confirmPasswordLabel,
                        isDense: true,
                      ),
                    ),
                    if (_error != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: TextStyle(color: palette.danger, fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy || !_ready ? null : _submit,
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(widget.submitLabel),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _busy ? null : widget.onSignOut,
                      child: Text(widget.signOutLabel),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
