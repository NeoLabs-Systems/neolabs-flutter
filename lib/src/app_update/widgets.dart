import 'package:flutter/material.dart';

import '../palette.dart';
import 'installer.dart';
import 'updater.dart';

/// The app's words for its update surfaces.
class NeoAppUpdateStrings {
  const NeoAppUpdateStrings({
    required this.available,
    required this.upToDate,
    required this.updateNow,
    required this.notNow,
    required this.retry,
    required this.checkNow,
    required this.downloading,
    required this.verifying,
    required this.installing,
    required this.status,
    required this.neverChecked,
    required this.checkedAt,
    required this.stable,
    required this.beta,
    required this.checkAutomatically,
    required this.checkFailed,
    required this.notSigned,
    required this.verificationFailed,
    required this.downloadFailed,
    required this.installFailed,
    required this.allowUnknownApps,
  });

  final String Function(String version) available;
  final String upToDate;
  final String updateNow;
  final String notNow;
  final String retry;
  final String checkNow;
  final String downloading;
  final String verifying;
  final String installing;

  /// The line under the status: installed version and last check.
  final String Function(String installed, String checked) status;
  final String neverChecked;
  final String Function(DateTime checkedAt) checkedAt;
  final String stable;
  final String beta;
  final String checkAutomatically;
  final String Function(int? status, String? detail) checkFailed;
  final String notSigned;
  final String verificationFailed;
  final String Function(int status) downloadFailed;
  final String Function(String? detail) installFailed;
  final String allowUnknownApps;

  String progress(NeoAppUpdateProgress? progress) => switch (progress?.phase) {
    NeoAppUpdatePhase.verifying => verifying,
    NeoAppUpdatePhase.installing => installing,
    _ => downloading,
  };

  String failure(NeoAppUpdateException error) => switch (error.failure) {
    NeoAppUpdateFailure.checkFailed => checkFailed(error.status, error.detail),
    NeoAppUpdateFailure.notSigned => notSigned,
    NeoAppUpdateFailure.verificationFailed => verificationFailed,
    NeoAppUpdateFailure.downloadFailed => downloadFailed(error.status ?? 0),
    NeoAppUpdateFailure.installFailed => installFailed(error.detail),
    NeoAppUpdateFailure.androidPermission => allowUnknownApps,
  };
}

/// A floating notice that a newer build is ready: a message, the one action
/// that gets it, and progress while it runs. Apps use it for their own
/// reload-to-update notices too, so every update looks the same.
class NeoUpdateNotice extends StatelessWidget {
  const NeoUpdateNotice({
    super.key,
    required this.palette,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.dismissLabel,
    this.onDismiss,
    this.busy = false,
    this.progress,
    this.failed = false,
  });

  final NeoLabsPalette palette;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final String? dismissLabel;
  final VoidCallback? onDismiss;
  final bool busy;
  final double? progress;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final tint = failed ? palette.danger : palette.accent;
    final buttons = <Widget>[
      if (onDismiss != null && dismissLabel != null && !busy)
        TextButton(onPressed: onDismiss, child: Text(dismissLabel!)),
      if (!busy) FilledButton(onPressed: onAction, child: Text(actionLabel)),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        final lead = <Widget>[
          Icon(
            failed ? Icons.error_outline : Icons.system_update_alt,
            color: tint,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: palette.textPrimary, height: 1.35),
            ),
          ),
        ];
        return Material(
          color: Colors.transparent,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tint.withValues(alpha: 0.3)),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (compact) ...<Widget>[
                  Row(children: lead),
                  if (buttons.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      children: buttons,
                    ),
                  ],
                ] else
                  Row(
                    children: <Widget>[
                      ...lead,
                      for (final button in buttons) ...<Widget>[
                        const SizedBox(width: 8),
                        button,
                      ],
                    ],
                  ),
                if (busy) ...<Widget>[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 3,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Offers a newer app release over every screen and follows its install.
/// Takes no space while there is nothing to offer.
class NeoAppUpdateBanner extends StatelessWidget {
  const NeoAppUpdateBanner({
    super.key,
    required this.palette,
    required this.updater,
    required this.strings,
  });

  final NeoLabsPalette palette;
  final NeoAppUpdater updater;
  final NeoAppUpdateStrings strings;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: updater,
    builder: (context, _) {
      final release = updater.available;
      if (!updater.showBanner || release == null) {
        return const SizedBox.shrink();
      }
      final installing = updater.installing;
      final error = installing ? null : updater.error;
      return NeoUpdateNotice(
        palette: palette,
        message: installing
            ? strings.progress(updater.progress)
            : error != null
            ? strings.failure(error)
            : strings.available(release.version),
        actionLabel: error == null ? strings.updateNow : strings.retry,
        onAction: updater.install,
        dismissLabel: strings.notNow,
        onDismiss: updater.dismiss,
        busy: installing,
        progress: updater.progress?.fraction,
        failed: error != null,
      );
    },
  );
}

/// The app's own updates in settings: where this install stands, the one
/// action that matters right now, the channel and automatic checks.
class NeoAppUpdatePanel extends StatelessWidget {
  const NeoAppUpdatePanel({
    super.key,
    required this.palette,
    required this.updater,
    required this.strings,
    required this.channel,
    required this.onChannelChanged,
    required this.checkAutomatically,
    required this.onCheckAutomaticallyChanged,
  });

  final NeoLabsPalette palette;
  final NeoAppUpdater updater;
  final NeoAppUpdateStrings strings;
  final String channel;
  final ValueChanged<String> onChannelChanged;
  final bool checkAutomatically;
  final ValueChanged<bool> onCheckAutomaticallyChanged;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: updater,
    builder: (context, _) {
      final release = updater.available;
      final installing = updater.installing;
      final checking = updater.checking;
      final checkedAt = updater.lastCheckedAt;
      final error = installing ? null : updater.error;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                release == null
                    ? Icons.check_circle_outline
                    : Icons.system_update_alt,
                color: release == null ? palette.success : palette.accent,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  installing
                      ? strings.progress(updater.progress)
                      : release == null
                      ? strings.upToDate
                      : strings.available(release.version),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            strings.status(
              updater.installedVersion.isEmpty
                  ? '—'
                  : updater.installedVersion,
              checkedAt == null
                  ? strings.neverChecked
                  : strings.checkedAt(checkedAt),
            ),
            style: TextStyle(color: palette.textSecondary, fontSize: 13),
          ),
          if (installing) ...<Widget>[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: updater.progress?.fraction,
              minHeight: 4,
              borderRadius: BorderRadius.circular(999),
            ),
          ],
          if (error != null) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.error_outline, size: 18, color: palette.danger),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    strings.failure(error),
                    style: TextStyle(color: palette.danger, height: 1.4),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              if (release != null)
                FilledButton.icon(
                  onPressed: installing ? null : updater.install,
                  icon: const Icon(Icons.system_update_alt_rounded),
                  label: Text(strings.updateNow),
                ),
              OutlinedButton.icon(
                onPressed: checking || installing
                    ? null
                    : () => updater.check(channel: channel),
                icon: checking
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded),
                label: Text(strings.checkNow),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SegmentedButton<String>(
            segments: <ButtonSegment<String>>[
              ButtonSegment<String>(
                value: 'stable',
                label: Text(strings.stable),
              ),
              ButtonSegment<String>(value: 'beta', label: Text(strings.beta)),
            ],
            selected: <String>{channel == 'beta' ? 'beta' : 'stable'},
            onSelectionChanged: installing
                ? null
                : (selection) => onChannelChanged(selection.first),
          ),
          SwitchListTile.adaptive(
            value: checkAutomatically,
            contentPadding: EdgeInsets.zero,
            title: Text(strings.checkAutomatically),
            onChanged: onCheckAutomaticallyChanged,
          ),
        ],
      );
    },
  );
}
