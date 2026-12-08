import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../palette.dart';
import '../theme.dart';
import 'assistant_model.dart';
import 'assistant_parts.dart';

/// One label/value line (a setting on an approval card, a created object).
@immutable
class NeoAssistantFact {
  const NeoAssistantFact(this.label, this.value);

  factory NeoAssistantFact.fromJson(Map<String, dynamic> json) =>
      NeoAssistantFact('${json['label'] ?? ''}', '${json['value'] ?? ''}');

  final String label;
  final String value;
}

/// A piece of chat UI a tool returned. The types are a closed catalog shared
/// with neolabs-go/agent's Element; anything else is ignored.
@immutable
class NeoAssistantElement {
  const NeoAssistantElement({
    required this.type,
    this.id = '',
    this.title = '',
    this.note = '',
    this.stats = const <NeoAssistantFact>[],
    this.statHints = const <String>[],
    this.columns = const <String>[],
    this.rows = const <List<String>>[],
    this.chart = 'bar',
    this.labels = const <String>[],
    this.series = const <NeoAssistantSeries>[],
    this.unit = '',
    this.options = const <NeoAssistantOption>[],
    this.multi = false,
    this.fields = const <NeoAssistantField>[],
    this.submit = '',
    this.value = '',
    this.target = '',
    this.facts = const <NeoAssistantFact>[],
  });

  factory NeoAssistantElement.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> objects(String key) =>
        (json[key] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .toList();
    List<String> texts(dynamic list) => (list as List<dynamic>? ?? const [])
        .map((dynamic v) => '${v ?? ''}')
        .toList();
    final stats = objects('stats');
    return NeoAssistantElement(
      type: '${json['type'] ?? ''}',
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      note: '${json['note'] ?? ''}',
      stats: stats.map(NeoAssistantFact.fromJson).toList(),
      statHints: stats.map((s) => '${s['hint'] ?? ''}').toList(),
      columns: texts(json['columns']),
      rows: (json['rows'] as List<dynamic>? ?? const <dynamic>[])
          .map(texts)
          .toList(),
      chart: '${json['chart'] ?? 'bar'}',
      labels: texts(json['labels']),
      series: objects('series').map(NeoAssistantSeries.fromJson).toList(),
      unit: '${json['unit'] ?? ''}',
      options: objects('options').map(NeoAssistantOption.fromJson).toList(),
      multi: json['multi'] == true,
      fields: objects('fields').map(NeoAssistantField.fromJson).toList(),
      submit: '${json['submit'] ?? ''}',
      value: '${json['value'] ?? ''}',
      target: '${json['target'] ?? ''}',
      facts: objects('facts').map(NeoAssistantFact.fromJson).toList(),
    );
  }

  static const Set<String> known = <String>{
    'stats',
    'table',
    'chart',
    'choices',
    'form',
    'secret',
    'link',
    'facts',
  };

  final String type;
  final String id;
  final String title;
  final String note;
  final List<NeoAssistantFact> stats;
  final List<String> statHints;
  final List<String> columns;
  final List<List<String>> rows;
  final String chart;
  final List<String> labels;
  final List<NeoAssistantSeries> series;
  final String unit;
  final List<NeoAssistantOption> options;
  final bool multi;
  final List<NeoAssistantField> fields;
  final String submit;
  final String value;
  final String target;
  final List<NeoAssistantFact> facts;
}

@immutable
class NeoAssistantSeries {
  const NeoAssistantSeries(this.name, this.values);

  factory NeoAssistantSeries.fromJson(Map<String, dynamic> json) =>
      NeoAssistantSeries(
        '${json['name'] ?? ''}',
        (json['values'] as List<dynamic>? ?? const <dynamic>[])
            .map((dynamic v) => v is num ? v.toDouble() : 0.0)
            .toList(),
      );

  final String name;
  final List<double> values;
}

@immutable
class NeoAssistantOption {
  const NeoAssistantOption(this.value, this.label, [this.hint = '']);

  factory NeoAssistantOption.fromJson(Map<String, dynamic> json) =>
      NeoAssistantOption(
        '${json['value'] ?? ''}',
        '${json['label'] ?? json['value'] ?? ''}',
        '${json['hint'] ?? ''}',
      );

  final String value;
  final String label;
  final String hint;
}

/// One input of a form element: text, number, toggle, select or multiselect.
@immutable
class NeoAssistantField {
  const NeoAssistantField({
    required this.name,
    required this.label,
    required this.kind,
    this.value,
    this.options = const <NeoAssistantOption>[],
    this.hint = '',
    this.required = false,
  });

  factory NeoAssistantField.fromJson(Map<String, dynamic> json) =>
      NeoAssistantField(
        name: '${json['name'] ?? ''}',
        label: '${json['label'] ?? json['name'] ?? ''}',
        kind: '${json['kind'] ?? 'text'}',
        value: json['value'],
        options: (json['options'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(NeoAssistantOption.fromJson)
            .toList(),
        hint: '${json['hint'] ?? ''}',
        required: json['required'] == true,
      );

  final String name;
  final String label;
  final String kind;
  final Object? value;
  final List<NeoAssistantOption> options;
  final String hint;
  final bool required;
}

/// Renders one [NeoAssistantElement] inside an assistant message.
class NeoAssistantElementView extends StatelessWidget {
  const NeoAssistantElementView({
    super.key,
    required this.element,
    required this.copyLabel,
    required this.copiedLabel,
    required this.shownOnceLabel,
    required this.sendLabel,
    this.onChoose,
    this.onLink,
  });

  final NeoAssistantElement element;
  final String copyLabel;
  final String copiedLabel;

  /// Shown instead of a secret that was already delivered.
  final String shownOnceLabel;

  /// Submit label of choices (multi) and forms without their own.
  final String sendLabel;

  /// Answers a choices or form element; null shows it read-only.
  final ValueChanged<String>? onChoose;
  final ValueChanged<String>? onLink;

  @override
  Widget build(BuildContext context) {
    final e = element;
    return switch (e.type) {
      'stats' => _Titled(
        title: e.title,
        child: _Stats(element: e),
      ),
      'table' => _Titled(
        title: e.title,
        child: _Table(element: e),
      ),
      'chart' => _Titled(
        title: e.title,
        child: _Chart(element: e),
      ),
      'facts' => _Titled(
        title: e.title,
        child: _Facts(facts: e.facts),
      ),
      'choices' => _Titled(
        title: e.title,
        child: _Choices(element: e, onChoose: onChoose, sendLabel: sendLabel),
      ),
      'form' => _Titled(
        title: e.title,
        child: _Form(element: e, onSubmit: onChoose, sendLabel: sendLabel),
      ),
      'secret' => _Titled(
        title: e.title,
        note: e.note,
        child: e.value.isEmpty
            ? Text(
                shownOnceLabel,
                style: TextStyle(
                  fontSize: 12.5,
                  color: paletteOf(context).textMuted,
                ),
              )
            : NeoSecretField(
                value: e.value,
                copyLabel: copyLabel,
                copiedLabel: copiedLabel,
              ),
      ),
      'link' => Align(
        alignment: Alignment.centerLeft,
        child: NeoAssistantActionButton(
          action: NeoAssistantAction(
            label: e.title,
            icon: Icons.arrow_outward_rounded,
            onPressed: () => onLink?.call(e.target),
          ),
        ),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _Titled extends StatelessWidget {
  const _Titled({required this.title, required this.child, this.note = ''});

  final String title;
  final String note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: p.textSecondary,
              ),
            ),
          ),
        child,
        if (note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              note,
              style: TextStyle(fontSize: 12, height: 1.4, color: p.textMuted),
            ),
          ),
      ],
    );
  }
}

BoxDecoration _card(NeoLabsPalette p) => BoxDecoration(
  color: p.bgPrimary,
  borderRadius: BorderRadius.circular(NeoRadius.control),
  border: Border.all(color: p.borderLight),
);

class _Stats extends StatelessWidget {
  const _Stats({required this.element});

  final NeoAssistantElement element;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final perRow = box.maxWidth > 420 ? 3 : 2;
        final width = (box.maxWidth - 8 * (perRow - 1)) / perRow;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (var i = 0; i < element.stats.length; i++)
              Container(
                width: width,
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                decoration: _card(p),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      element.stats[i].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: p.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      element.stats[i].value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    if (element.statHints[i].isNotEmpty)
                      Text(
                        element.statHints[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: p.textMuted),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.element});

  final NeoAssistantElement element;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final header = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: p.textMuted,
    );
    final cell = TextStyle(fontSize: 12.5, color: p.textPrimary);
    Widget row(List<String> values, TextStyle style, {bool last = false}) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            border: last
                ? null
                : Border(bottom: BorderSide(color: p.borderLight)),
          ),
          child: Row(
            children: <Widget>[
              for (var i = 0; i < element.columns.length; i++)
                SizedBox(
                  width: i == 0 ? 150 : 110,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      i < values.length ? values[i] : '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                ),
            ],
          ),
        );
    return Container(
      decoration: _card(p),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              color: p.bgSecondary,
              child: row(element.columns, header),
            ),
            for (var i = 0; i < element.rows.length; i++)
              row(element.rows[i], cell, last: i == element.rows.length - 1),
          ],
        ),
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.facts});

  final List<NeoAssistantFact> facts;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: _card(p),
      child: Column(
        children: <Widget>[
          for (final fact in facts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: Text(
                      fact.label,
                      style: TextStyle(fontSize: 12.5, color: p.textMuted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: Text(
                      fact.value,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Bar or line chart over labels; the first series uses the accent.
class _Chart extends StatelessWidget {
  const _Chart({required this.element});

  final NeoAssistantElement element;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final colors = <Color>[p.accent, p.textSecondary, p.info, p.warning];
    final labels = element.labels;
    final peak = element.series
        .expand((s) => s.values)
        .fold<double>(0, math.max);
    final muted = TextStyle(fontSize: 11, color: p.textMuted);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      decoration: _card(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            '${_short(peak)}${element.unit.isEmpty ? '' : ' ${element.unit}'}',
            style: muted,
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 110,
            child: CustomPaint(
              painter: _ChartPainter(
                series: element.series,
                line: element.chart == 'line',
                colors: colors,
                grid: p.borderLight,
              ),
            ),
          ),
          if (labels.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Row(
              children: <Widget>[
                Text(labels.first, style: muted),
                const Spacer(),
                if (labels.length > 1) Text(labels.last, style: muted),
              ],
            ),
          ],
          if (element.series.length > 1) ...<Widget>[
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: <Widget>[
                for (var i = 0; i < element.series.length; i++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: colors[i % colors.length],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(element.series[i].name, style: muted),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _short(double v) {
    if (v >= 1e6) return '${(v / 1e6).toStringAsFixed(1)}M';
    if (v >= 1e4) return '${(v / 1e3).toStringAsFixed(1)}k';
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toStringAsFixed(v < 1 ? 3 : 2);
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.series,
    required this.line,
    required this.colors,
    required this.grid,
  });

  final List<NeoAssistantSeries> series;
  final bool line;
  final List<Color> colors;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final peak = series.expand((s) => s.values).fold<double>(0, math.max);
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final f in <double>[0, 0.5, 1]) {
      final y = size.height * f;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    if (peak <= 0) return;
    final count = series.fold<int>(0, (n, s) => math.max(n, s.values.length));
    if (count == 0) return;
    double y(double v) => size.height - size.height * (v / peak);
    if (line) {
      for (var s = 0; s < series.length; s++) {
        final values = series[s].values;
        final path = Path();
        for (var i = 0; i < values.length; i++) {
          final x = count == 1 ? size.width / 2 : size.width * i / (count - 1);
          i == 0 ? path.moveTo(x, y(values[i])) : path.lineTo(x, y(values[i]));
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = colors[s % colors.length]
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeJoin = StrokeJoin.round,
        );
      }
      return;
    }
    final slot = size.width / count;
    final groups = math.max(series.length, 1);
    final bar = math.max(1.5, (slot * 0.7) / groups);
    for (var s = 0; s < series.length; s++) {
      final paint = Paint()..color = colors[s % colors.length];
      final values = series[s].values;
      for (var i = 0; i < values.length; i++) {
        final left = slot * i + (slot - bar * groups) / 2 + bar * s;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTRB(left, y(values[i]), left + bar * 0.9, size.height),
            topLeft: const Radius.circular(2),
            topRight: const Radius.circular(2),
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.series != series || old.line != line || old.colors != colors;
}

class _Choices extends StatefulWidget {
  const _Choices({
    required this.element,
    required this.onChoose,
    required this.sendLabel,
  });

  final NeoAssistantElement element;
  final ValueChanged<String>? onChoose;
  final String sendLabel;

  @override
  State<_Choices> createState() => _ChoicesState();
}

class _ChoicesState extends State<_Choices> {
  final Set<String> _picked = <String>{};

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final onChoose = widget.onChoose;
    final multi = widget.element.multi;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final option in widget.element.options)
          Tooltip(
            message: option.hint,
            child: multi
                ? FilterChip(
                    label: Text(option.label),
                    selected: _picked.contains(option.label),
                    onSelected: onChoose == null
                        ? null
                        : (on) => setState(
                            () => on
                                ? _picked.add(option.label)
                                : _picked.remove(option.label),
                          ),
                  )
                : OutlinedButton(
                    onPressed: onChoose == null
                        ? null
                        : () => onChoose(option.label),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.textPrimary,
                      side: BorderSide(color: p.borderLight),
                      minimumSize: const Size(0, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(NeoRadius.control),
                      ),
                    ),
                    child: Text(option.label),
                  ),
          ),
        if (multi && onChoose != null)
          FilledButton(
            onPressed: _picked.isEmpty
                ? null
                : () => onChoose(_picked.join(', ')),
            style: FilledButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: p.onAccent,
              minimumSize: const Size(0, 36),
            ),
            child: Text(widget.sendLabel),
          ),
      ],
    );
  }
}

/// A small form; its answer goes back as one message ("Label: value").
class _Form extends StatefulWidget {
  const _Form({
    required this.element,
    required this.onSubmit,
    required this.sendLabel,
  });

  final NeoAssistantElement element;
  final ValueChanged<String>? onSubmit;
  final String sendLabel;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final Map<String, Object?> _values = <String, Object?>{
    for (final f in widget.element.fields) f.name: f.value,
  };

  bool get _complete => widget.element.fields.every(
    (f) => !f.required || '${_values[f.name] ?? ''}'.trim().isNotEmpty,
  );

  String _answer() => widget.element.fields
      .map((f) {
        final value = _values[f.name];
        final text = switch (value) {
          bool v => v ? 'on' : 'off',
          List<dynamic> v => v.join(', '),
          null => '',
          _ => '$value',
        };
        return '${f.label}: $text';
      })
      .join('\n');

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final enabled = widget.onSubmit != null;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: _card(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final field in widget.element.fields) ...<Widget>[
            _input(field, enabled),
            const SizedBox(height: 8),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: enabled && _complete
                  ? () => widget.onSubmit!(_answer())
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.onAccent,
              ),
              child: Text(
                widget.element.submit.isEmpty
                    ? widget.sendLabel
                    : widget.element.submit,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _input(NeoAssistantField field, bool enabled) {
    final decoration = InputDecoration(
      labelText: field.label,
      helperText: field.hint.isEmpty ? null : field.hint,
      isDense: true,
    );
    switch (field.kind) {
      case 'toggle':
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(field.label, style: const TextStyle(fontSize: 13.5)),
          subtitle: field.hint.isEmpty ? null : Text(field.hint),
          value: _values[field.name] == true,
          onChanged: enabled
              ? (v) => setState(() => _values[field.name] = v)
              : null,
        );
      case 'select':
        final current = '${_values[field.name] ?? ''}';
        return DropdownButtonFormField<String>(
          initialValue: field.options.any((o) => o.value == current)
              ? current
              : null,
          decoration: decoration,
          items: <DropdownMenuItem<String>>[
            for (final o in field.options)
              DropdownMenuItem<String>(value: o.value, child: Text(o.label)),
          ],
          onChanged: enabled
              ? (v) => setState(() => _values[field.name] = v)
              : null,
        );
      case 'multiselect':
        final picked = ((_values[field.name] as List<dynamic>?) ?? const [])
            .map((dynamic v) => '$v')
            .toSet();
        return InputDecorator(
          decoration: decoration,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final o in field.options)
                FilterChip(
                  label: Text(o.label),
                  selected: picked.contains(o.value),
                  onSelected: enabled
                      ? (on) => setState(() {
                          on ? picked.add(o.value) : picked.remove(o.value);
                          _values[field.name] = picked.toList();
                        })
                      : null,
                ),
            ],
          ),
        );
      default:
        return TextFormField(
          initialValue: _values[field.name] == null
              ? ''
              : '${_values[field.name]}',
          enabled: enabled,
          decoration: decoration,
          keyboardType: field.kind == 'number'
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          onChanged: (v) => setState(() => _values[field.name] = v),
        );
    }
  }
}
