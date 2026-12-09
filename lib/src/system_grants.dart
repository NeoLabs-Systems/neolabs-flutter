import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A macOS privacy permission a NeoLabs app depends on.
enum NeoSystemGrant { screenRecording, accessibility }

enum NeoSystemGrantStatus {
  granted,
  missing,

  /// System Settings still lists the app as allowed, but the switch belongs
  /// to a previous build: macOS ties the permission to the code signature,
  /// which changes with every update of an ad-hoc signed app.
  stale,

  /// Not macOS, so there is nothing to check.
  unsupported,
}

/// Checks and repairs macOS privacy permissions (the `neolabs/system_grants`
/// plugin). Everywhere else every permission is [NeoSystemGrantStatus.unsupported].
class NeoSystemGrants {
  const NeoSystemGrants._();

  static const _channel = MethodChannel('neolabs/system_grants');

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  static Future<NeoSystemGrantStatus> status(NeoSystemGrant grant) async {
    if (!isSupported) return NeoSystemGrantStatus.unsupported;
    final value = await _channel.invokeMethod<String>('status', _args(grant));
    return NeoSystemGrantStatus.values.asNameMap()[value] ??
        NeoSystemGrantStatus.missing;
  }

  /// Removes the app's entry for [grant] and registers it again, switched
  /// off, with the system prompt that leads to System Settings.
  static Future<void> reset(NeoSystemGrant grant) =>
      _channel.invokeMethod<void>('reset', _args(grant));

  static Future<void> openSettings(NeoSystemGrant grant) =>
      _channel.invokeMethod<void>('openSettings', _args(grant));

  static Map<String, Object?> _args(NeoSystemGrant grant) => <String, Object?>{
    'grant': grant.name,
  };
}

/// Wording of [NeoSystemGrantNotice]. `{app}` and `{permission}` are filled
/// in. [NeoSystemGrantStrings.forLocale] picks English or German.
class NeoSystemGrantStrings {
  const NeoSystemGrantStrings({
    this.screenRecording = 'Screen Recording',
    this.accessibility = 'Accessibility',
    this.missing =
        '{app} needs {permission}. Turn {app} on under System Settings › '
        'Privacy & Security › {permission}, then reopen {app}.',
    this.alreadyOn =
        'Already on? After an update macOS can keep the switch of the '
        'previous version. Repair removes it.',
    this.stale =
        'macOS still shows {app} as allowed under {permission}, but that '
        'switch belongs to the previous version. This can happen after an '
        'update. Repair removes the old entry so you can turn {app} on again.',
    this.repaired =
        'Old entry removed. Turn {app} on in System Settings, then reopen '
        '{app} when macOS asks.',
    this.failed = 'Could not reset the permission: {error}',
    this.repair = 'Repair permission',
    this.openSettings = 'Open System Settings',
  });

  static const english = NeoSystemGrantStrings();
  static const german = NeoSystemGrantStrings(
    screenRecording: 'Bildschirmaufnahme',
    accessibility: 'Bedienungshilfen',
    missing:
        '{app} benötigt {permission}. Aktivieren Sie {app} unter '
        'Systemeinstellungen › Datenschutz & Sicherheit › {permission} und '
        'öffnen Sie {app} danach erneut.',
    alreadyOn:
        'Schon aktiviert? Nach einem Update behält macOS manchmal den Schalter '
        'der vorherigen Version. „Reparieren“ entfernt ihn.',
    stale:
        'macOS zeigt {app} unter {permission} noch als erlaubt an, der '
        'Schalter gehört aber zur vorherigen Version. Das kann nach einem '
        'Update passieren. „Reparieren“ entfernt den alten Eintrag, danach '
        'können Sie {app} wieder aktivieren.',
    repaired:
        'Alter Eintrag entfernt. Aktivieren Sie {app} in den '
        'Systemeinstellungen und öffnen Sie {app} erneut, wenn macOS fragt.',
    failed: 'Die Berechtigung konnte nicht zurückgesetzt werden: {error}',
    repair: 'Reparieren',
    openSettings: 'Systemeinstellungen öffnen',
  );

  /// German for a `de` locale, English otherwise.
  static NeoSystemGrantStrings forLocale(Locale? locale) =>
      locale?.languageCode == 'de' ? german : english;

  final String screenRecording, accessibility;
  final String missing, alreadyOn, stale, repaired, failed;
  final String repair, openSettings;

  String permission(NeoSystemGrant grant) => switch (grant) {
    NeoSystemGrant.screenRecording => screenRecording,
    NeoSystemGrant.accessibility => accessibility,
  };
}

/// Explains a missing macOS permission and offers the fix: open System
/// Settings, or repair a switch left over from a previous version. Shows
/// nothing while the permission is granted or off macOS. Checks again when
/// the app returns to the foreground, for example from System Settings.
class NeoSystemGrantNotice extends StatefulWidget {
  const NeoSystemGrantNotice({
    super.key,
    required this.grant,
    required this.appName,
    this.strings,
    this.onStatusChanged,
  });

  final NeoSystemGrant grant;
  final String appName;

  /// Wording; by default English or German after the app's locale.
  final NeoSystemGrantStrings? strings;

  final ValueChanged<NeoSystemGrantStatus>? onStatusChanged;

  @override
  State<NeoSystemGrantNotice> createState() => _NeoSystemGrantNoticeState();
}

class _NeoSystemGrantNoticeState extends State<NeoSystemGrantNotice> {
  late final AppLifecycleListener _lifecycle;
  NeoSystemGrantStatus _status = NeoSystemGrantStatus.unsupported;
  bool _busy = false;
  bool _repaired = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _refresh();
  }

  @override
  void didUpdateWidget(NeoSystemGrantNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.grant != widget.grant) {
      _repaired = false;
      _refresh();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final NeoSystemGrantStatus status;
    try {
      status = await NeoSystemGrants.status(widget.grant);
    } catch (_) {
      return;
    }
    if (!mounted || status == _status) return;
    setState(() => _status = status);
    widget.onStatusChanged?.call(status);
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool repair = false,
  }) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (repair) _repaired = true;
    } catch (error) {
      _error = error is PlatformException ? error.message : '$error';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (_status == NeoSystemGrantStatus.granted ||
        _status == NeoSystemGrantStatus.unsupported) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final strings =
        widget.strings ??
        NeoSystemGrantStrings.forLocale(Localizations.maybeLocaleOf(context));
    String fill(String text) => text
        .replaceAll('{app}', widget.appName)
        .replaceAll('{permission}', strings.permission(widget.grant))
        .replaceAll('{error}', _error ?? '');
    final stale = _status == NeoSystemGrantStatus.stale;
    final message = stale
        ? strings.stale
        : _repaired
        ? strings.repaired
        : strings.missing;
    final VoidCallback? onRepair = _busy
        ? null
        : () => _run(() => NeoSystemGrants.reset(widget.grant), repair: true);
    const repairIcon = Icon(Icons.build_rounded, size: 18);
    final detailStyle = theme.textTheme.bodySmall?.copyWith(height: 1.4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          fill(message),
          style: detailStyle?.copyWith(
            color: _repaired && !stale
                ? theme.colorScheme.onSurface
                : theme.colorScheme.error,
          ),
        ),
        if (!stale && !_repaired) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            strings.alreadyOn,
            style: detailStyle?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (_error != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            fill(strings.failed),
            style: detailStyle?.copyWith(color: theme.colorScheme.error),
          ),
        ],
        const SizedBox(height: 4),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: <Widget>[
            if (stale)
              FilledButton.tonalIcon(
                onPressed: onRepair,
                icon: repairIcon,
                label: Text(strings.repair),
              )
            else
              TextButton.icon(
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => NeoSystemGrants.openSettings(widget.grant),
                      ),
                icon: const Icon(Icons.settings_rounded, size: 18),
                label: Text(strings.openSettings),
              ),
            if (!stale && !_repaired)
              TextButton.icon(
                onPressed: onRepair,
                icon: repairIcon,
                label: Text(strings.repair),
              ),
          ],
        ),
      ],
    );
  }
}
