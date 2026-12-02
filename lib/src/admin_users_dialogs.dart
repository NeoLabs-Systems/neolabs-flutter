import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'palette.dart';

/// Collected input from [showNeoCreateUserDialog].
class NeoCreateUserDraft {
  const NeoCreateUserDraft({
    required this.username,
    required this.email,
    required this.displayName,
    required this.isAdmin,
    this.password,
    this.extra = const <String, dynamic>{},
  });

  final String username;
  final String email;
  final String displayName;
  final bool isAdmin;
  final String? password;
  final Map<String, dynamic> extra;
}

/// Collected input from [showNeoResetPasswordDialog].
class NeoResetPasswordDraft {
  const NeoResetPasswordDraft({
    this.password,
    required this.mustChangePassword,
  });

  final String? password;
  final bool mustChangePassword;
}

/// Shared modal for creating a user from the Admin console.
///
/// Apps with extra per-user options (such as NeoRouter's direct team
/// attachment) pass [extraBuilder] and [extraPayload] without coupling
/// `neolabs-flutter` to app-specific features.
///
/// [onSubmit] performs the API call and returns an error string to display, or
/// null when creation succeeded (closing the dialog with `true`).
Future<bool> showNeoCreateUserDialog(
  BuildContext context, {
  required Future<String?> Function(NeoCreateUserDraft draft) onSubmit,
  bool requireEmail = false,
  String title = 'Create user',
  String submitLabel = 'Create user',
  String cancelLabel = 'Cancel',
  String usernameLabel = 'Username',
  String emailLabel = 'Email',
  String displayNameLabel = 'Display name',
  String passwordLabel = 'Password (optional)',
  String passwordHint = 'Leave blank to generate a one-time temporary password',
  String adminLabel = 'Administrator',
  String adminSubtitle = 'Full access to server administration',
  Widget Function(BuildContext context, StateSetter setState)? extraBuilder,
  Map<String, dynamic> Function()? extraPayload,
}) async {
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _NeoCreateUserDialog(
          onSubmit: onSubmit,
          requireEmail: requireEmail,
          title: title,
          submitLabel: submitLabel,
          cancelLabel: cancelLabel,
          usernameLabel: usernameLabel,
          emailLabel: emailLabel,
          displayNameLabel: displayNameLabel,
          passwordLabel: passwordLabel,
          passwordHint: passwordHint,
          adminLabel: adminLabel,
          adminSubtitle: adminSubtitle,
          extraBuilder: extraBuilder,
          extraPayload: extraPayload,
        ),
      ) ??
      false;
}

class _NeoCreateUserDialog extends StatefulWidget {
  const _NeoCreateUserDialog({
    required this.onSubmit,
    required this.requireEmail,
    required this.title,
    required this.submitLabel,
    required this.cancelLabel,
    required this.usernameLabel,
    required this.emailLabel,
    required this.displayNameLabel,
    required this.passwordLabel,
    required this.passwordHint,
    required this.adminLabel,
    required this.adminSubtitle,
    this.extraBuilder,
    this.extraPayload,
  });

  final Future<String?> Function(NeoCreateUserDraft draft) onSubmit;
  final bool requireEmail;
  final String title,
      submitLabel,
      cancelLabel,
      usernameLabel,
      emailLabel,
      displayNameLabel,
      passwordLabel,
      passwordHint,
      adminLabel,
      adminSubtitle;
  final Widget Function(BuildContext context, StateSetter setState)?
  extraBuilder;
  final Map<String, dynamic> Function()? extraPayload;

  @override
  State<_NeoCreateUserDialog> createState() => _NeoCreateUserDialogState();
}

class _NeoCreateUserDialogState extends State<_NeoCreateUserDialog> {
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _displayName = TextEditingController();
  final _password = TextEditingController();
  bool _isAdmin = false;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final c in <TextEditingController>[_username, _email]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _displayName.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _ready {
    if (_username.text.trim().length < 3) return false;
    if (widget.requireEmail && _email.text.trim().isEmpty) return false;
    return true;
  }

  Future<void> _submit() async {
    if (_busy || !_ready) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final draft = NeoCreateUserDraft(
      username: _username.text.trim(),
      email: _email.text.trim(),
      displayName: _displayName.text.trim(),
      isAdmin: _isAdmin,
      password: _password.text.isEmpty ? null : _password.text,
      extra: widget.extraPayload?.call() ?? const <String, dynamic>{},
    );
    final err = await widget.onSubmit(draft);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = paletteOf(context);
    return AlertDialog(
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: _username,
                autofocus: true,
                enabled: !_busy,
                decoration: InputDecoration(
                  labelText: widget.usernameLabel,
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _email,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: widget.emailLabel,
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _displayName,
                enabled: !_busy,
                decoration: InputDecoration(
                  labelText: widget.displayNameLabel,
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                enabled: !_busy,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: widget.passwordLabel,
                  helperText: widget.passwordHint,
                  helperMaxLines: 2,
                  isDense: true,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _isAdmin,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _isAdmin = value),
                title: Text(widget.adminLabel),
                subtitle: Text(
                  widget.adminSubtitle,
                  style: TextStyle(color: palette.textSecondary, fontSize: 12.5),
                ),
              ),
              if (widget.extraBuilder != null) ...<Widget>[
                const Divider(height: 20),
                widget.extraBuilder!(context, setState),
              ],
              if (_error != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: palette.danger, fontSize: 13),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: _busy || !_ready ? null : _submit,
          child: _busy
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.submitLabel),
        ),
      ],
    );
  }
}

/// Shared modal for resetting another user's password from Admin.
Future<bool> showNeoResetPasswordDialog(
  BuildContext context, {
  required String username,
  required Future<String?> Function(NeoResetPasswordDraft draft) onSubmit,
  String title = 'Reset password',
  String submitLabel = 'Reset password',
  String cancelLabel = 'Cancel',
  String passwordLabel = 'New password (optional)',
  String passwordHint =
      'Leave blank to generate a one-time temporary password. Active sessions will be revoked.',
  String mustChangeLabel = 'Require password change on next sign-in',
}) async {
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _NeoResetPasswordDialog(
          username: username,
          onSubmit: onSubmit,
          title: title,
          submitLabel: submitLabel,
          cancelLabel: cancelLabel,
          passwordLabel: passwordLabel,
          passwordHint: passwordHint,
          mustChangeLabel: mustChangeLabel,
        ),
      ) ??
      false;
}

class _NeoResetPasswordDialog extends StatefulWidget {
  const _NeoResetPasswordDialog({
    required this.username,
    required this.onSubmit,
    required this.title,
    required this.submitLabel,
    required this.cancelLabel,
    required this.passwordLabel,
    required this.passwordHint,
    required this.mustChangeLabel,
  });

  final String username,
      title,
      submitLabel,
      cancelLabel,
      passwordLabel,
      passwordHint,
      mustChangeLabel;
  final Future<String?> Function(NeoResetPasswordDraft draft) onSubmit;

  @override
  State<_NeoResetPasswordDialog> createState() =>
      _NeoResetPasswordDialogState();
}

class _NeoResetPasswordDialogState extends State<_NeoResetPasswordDialog> {
  final _password = TextEditingController();
  bool _mustChange = true;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await widget.onSubmit(
      NeoResetPasswordDraft(
        password: _password.text.isEmpty ? null : _password.text,
        mustChangePassword: _mustChange,
      ),
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = paletteOf(context);
    return AlertDialog(
      title: Text('${widget.title} — ${widget.username}'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              controller: _password,
              enabled: !_busy,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: widget.passwordLabel,
                helperText: widget.passwordHint,
                helperMaxLines: 3,
                isDense: true,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _mustChange,
              onChanged: _busy
                  ? null
                  : (v) => setState(() => _mustChange = v),
              title: Text(widget.mustChangeLabel),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: palette.danger, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.submitLabel),
        ),
      ],
    );
  }
}

/// Displays a one-time secret (generated temporary password or single-use
/// login link) with a copy button and a clear "shown only once" notice.
Future<void> showNeoCredentialHandoffDialog(
  BuildContext context, {
  required String title,
  required String secret,
  String? subtitle,
  String notice = 'This credential is shown only once. Copy it now and share it securely.',
  String copyLabel = 'Copy',
  String copiedLabel = 'Copied',
  String closeLabel = 'Done',
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final palette = paletteOf(ctx);
      var copied = false;
      return StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(title),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (subtitle != null && subtitle.isNotEmpty) ...<Widget>[
                  Text(
                    subtitle,
                    style: TextStyle(color: palette.textSecondary, fontSize: 13.5),
                  ),
                  const SizedBox(height: 12),
                ],
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.bgSecondary,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: palette.borderLight),
                  ),
                  child: SelectableText(
                    secret,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13.5,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  notice,
                  style: TextStyle(color: palette.warning, fontSize: 12.5),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: secret));
                setState(() => copied = true);
              },
              icon: Icon(
                copied ? Icons.check : Icons.copy_outlined,
                size: 16,
              ),
              label: Text(copied ? copiedLabel : copyLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(closeLabel),
            ),
          ],
        ),
      );
    },
  );
}
