import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'palette.dart';
import 'settings_blocks.dart';

/// Header the app's own clients send so the server's API statistics can tell
/// web and native use apart from API calls.
const String neoClientHeader = 'X-NeoLabs-Client';

/// The value of [neoClientHeader] for this build.
String neoClientKind() => kIsWeb ? 'web' : 'native';

/// The platform name the telemetry manifests use for client events.
String neoClientPlatform() {
  if (kIsWeb) return 'web';
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    TargetPlatform.macOS => 'macos',
    TargetPlatform.windows => 'windows',
    TargetPlatform.linux => 'linux',
    TargetPlatform.fuchsia => 'linux',
  };
}

/// Counts client events and hands them to the app's own server, which checks
/// them against the app's manifest and forwards the sums to NeoAnalytics. Nothing
/// goes anywhere else, and the server drops events its manifest does not mark
/// as client events.
///
/// On the web the server's page script already counts views, load times,
/// errors and active minutes, so [start] only sets up flushing there.
class NeoTelemetry {
  NeoTelemetry({
    required this.serverUrl,
    http.Client? client,
    this.flushEvery = const Duration(minutes: 5),
  }) : _client = client ?? http.Client();

  /// Base URL of the app's server, e.g. "https://cloud.example.com".
  final String serverUrl;
  final Duration flushEvery;
  final http.Client _client;

  final Map<String, ({String name, Map<String, String> props, int count})> _queue = {};
  Timer? _flushTimer;
  Timer? _activeTimer;
  bool _visible = true;

  /// Adds [n] to a client counter event declared in the app's manifest.
  void count(String name, Map<String, String> props, [int n = 1]) {
    if (n <= 0) return;
    final keys = props.keys.toList()..sort();
    final key = '$name|${keys.map((k) => '$k=${props[k]}').join(',')}';
    final current = _queue[key];
    final next = ((current?.count ?? 0) + n).clamp(0, 1000);
    _queue[key] = (name: name, props: Map.unmodifiable(props), count: next);
  }

  /// Counts one uncaught client error (no message is recorded).
  void error() => count('client_errors', {'client': neoClientPlatform()});

  /// Tells the client whether the app is in the foreground; only foreground
  /// minutes count as active.
  void setVisible(bool visible) {
    _visible = visible;
    if (!visible) unawaited(flush());
  }

  /// Starts the flush timer and, on native platforms, the active-minute count.
  void start() {
    _flushTimer ??= Timer.periodic(flushEvery, (_) => unawaited(flush()));
    if (!kIsWeb) {
      _activeTimer ??= Timer.periodic(const Duration(minutes: 1), (_) {
        if (_visible) count('client_active', {'client': neoClientPlatform()});
      });
    }
  }

  /// Sends what has been counted. Failures are dropped: statistics never get
  /// in the way of the app.
  Future<void> flush() async {
    if (_queue.isEmpty) return;
    final events = [
      for (final e in _queue.values) {'name': e.name, 'props': e.props, 'count': e.count},
    ];
    _queue.clear();
    try {
      await _client.post(
        Uri.parse('${serverUrl.replaceAll(RegExp(r'/+$'), '')}/_neolabs/telemetry'),
        headers: {'Content-Type': 'application/json', neoClientHeader: neoClientKind()},
        body: jsonEncode({'events': events}),
      );
    } catch (_) {}
  }

  /// Number of distinct pending counters (tests).
  @visibleForTesting
  int get pending => _queue.length;

  void dispose() {
    _flushTimer?.cancel();
    _activeTimer?.cancel();
    _flushTimer = null;
    _activeTimer = null;
  }
}

/// Wording of [NeoTelemetrySettings]; English defaults.
class NeoTelemetryStrings {
  const NeoTelemetryStrings({
    this.title = 'Usage statistics',
    this.description =
        'This server sends coarse, anonymous statistics to NeoLabs so we can see how the app is used. '
        'Every value it may send is listed in the app\'s neoanalytics.yaml. Turn it off with ANALYTICS_ENABLED=false.',
    this.status = 'Status',
    this.on = 'On',
    this.off = 'Off',
    this.installId = 'Installation id',
    this.installIdHelp = 'A random id, not tied to any account. Resetting it makes this server count as a new installation.',
    this.lastSent = 'Last sent',
    this.never = 'Not yet',
    this.lastError = 'Last attempt failed',
    this.showPayload = 'Show what was sent last',
    this.reset = 'Reset id',
    this.resetTitle = 'Reset the installation id?',
    this.resetBody = 'This server gets a new random id. Statistics already sent stay with the old id.',
    this.cancel = 'Cancel',
    this.copied = 'Copied.',
  });

  final String title, description, status, on, off, installId, installIdHelp;
  final String lastSent, never, lastError, showPayload, reset, resetTitle, resetBody, cancel, copied;
}

/// The admin settings block that shows exactly what the server reports: the
/// installation id, when it last sent, and the last payload, with a way to
/// reset the id. The app supplies [load] and [reset] for its own admin route
/// (`GET`/`POST …/admin/telemetry`), so its authentication applies.
class NeoTelemetrySettings extends StatefulWidget {
  const NeoTelemetrySettings({
    super.key,
    required this.palette,
    required this.load,
    required this.reset,
    this.strings = const NeoTelemetryStrings(),
  });

  final NeoLabsPalette palette;
  final Future<Map<String, dynamic>> Function() load;
  final Future<Map<String, dynamic>> Function() reset;
  final NeoTelemetryStrings strings;

  @override
  State<NeoTelemetrySettings> createState() => _NeoTelemetrySettingsState();
}

class _NeoTelemetrySettingsState extends State<NeoTelemetrySettings> {
  Map<String, dynamic>? _status;
  Object? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final s = await widget.load();
      if (mounted) setState(() => (_status = s, _error = null));
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _reset() async {
    final s = widget.strings;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.resetTitle),
        content: Text(s.resetBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(s.reset)),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final next = await widget.reset();
      if (mounted) setState(() => _status = next);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _when(String? iso) {
    final t = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    if (t == null) return widget.strings.never;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final s = widget.strings;
    final st = _status;
    final mono = TextStyle(fontFamily: 'monospace', fontSize: 12.5, color: p.textPrimary);
    final rows = <Widget>[];
    if (st == null) {
      rows.add(Padding(
        padding: const EdgeInsets.all(18),
        child: Text(_error?.toString() ?? '…', style: TextStyle(color: p.textMuted, fontSize: 13)),
      ));
    } else {
      final enabled = st['enabled'] == true;
      rows.add(NeoSettingsRow(
        palette: p,
        label: s.status,
        control: Text(enabled ? s.on : s.off, style: TextStyle(color: p.textSecondary, fontSize: 13)),
      ));
      if (enabled) {
        final id = (st['install_id'] as String?) ?? '';
        rows.add(NeoSettingsRow(
          palette: p,
          label: s.installId,
          description: s.installIdHelp,
          control: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SelectableText(id, style: mono),
              IconButton(
                tooltip: s.copied,
                icon: Icon(Icons.copy_rounded, size: 16, color: p.textMuted),
                onPressed: () => Clipboard.setData(ClipboardData(text: id)),
              ),
              OutlinedButton(onPressed: _busy ? null : _reset, child: Text(s.reset)),
            ],
          ),
        ));
        final lastError = (st['last_error'] as String?) ?? '';
        rows.add(NeoSettingsRow(
          palette: p,
          label: s.lastSent,
          description: lastError.isEmpty ? null : '${s.lastError}: $lastError',
          control: Text(_when(st['last_sent_at'] as String?), style: TextStyle(color: p.textSecondary, fontSize: 13)),
        ));
        final payload = st['last_payload'];
        if (payload != null) {
          rows.add(Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              title: Text(s.showPayload, style: TextStyle(fontSize: 14, color: p.textSecondary)),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 360),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.bgPrimary,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.border),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(const JsonEncoder.withIndent('  ').convert(payload), style: mono.copyWith(fontSize: 11.5, color: p.textSecondary)),
                  ),
                ),
              ],
            ),
          ));
        }
      }
    }
    return NeoSettingsGroup(
      palette: p,
      title: s.title,
      description: s.description,
      children: rows,
    );
  }
}
