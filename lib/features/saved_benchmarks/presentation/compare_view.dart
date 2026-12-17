import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/util/format.dart';
import '../../../core/util/image_clipboard.dart';
import '../../../core/util/snapshot.dart';
import '../../../core/widgets/widgets.dart';
import '../../../models/perf_report.dart';
import '../domain/saved_entry.dart';
import 'compare_charts.dart';

/// Opens [entries] (one kind, a few of them) side by side: their charts
/// overlaid, and a table of their setup and their results against a
/// baseline. Oldest first, so the baseline starts as the earliest run and
/// the changes read as what came after it.
void showCompare(BuildContext context, List<SavedEntry> entries) {
  final ordered = entries.sortedBy((e) => e.createdAt);
  Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: const Color(0xCC000000),
      barrierDismissible: true,
      barrierLabel: 'Close',
      transitionDuration: AppDurations.normal,
      pageBuilder: (context, _, _) => _CompareView(entries: ordered),
      transitionsBuilder: (context, anim, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: child,
      ),
    ),
  );
}

/// The runs' colors, in order — a categorical palette checked for color
/// blindness, stepped for each theme. Green and red come last: they're
/// also the deltas' better / worse.
const _seriesLight = [
  Color(0xFF2A78D6),
  Color(0xFFEB6834),
  Color(0xFF1BAF7A),
  Color(0xFFEDA100),
  Color(0xFFE87BA4),
  Color(0xFF6250D6),
];
const _seriesDark = [
  Color(0xFF3987E5),
  Color(0xFFD95926),
  Color(0xFF199E70),
  Color(0xFFC98500),
  Color(0xFFD55181),
  Color(0xFF9085E9),
];

/// How many runs Compare takes at once.
const maxCompared = 6;

/// A color for each of [runs] runs, for the theme.
List<Color> _runColors(BuildContext context, int runs) {
  final palette = context.colors.brightness == Brightness.dark
      ? _seriesDark
      : _seriesLight;
  return [for (var i = 0; i < runs; i++) palette[i % palette.length]];
}

enum Better { higher, lower }

/// A setup row: the same for every run, or not.
class CompareFact {
  const CompareFact(this.label, this.text);

  final String label;
  final String Function(SavedEntry) text;
}

/// A result row: a number per run, and — when there's a [better] direction
/// — each run's change against the baseline.
class CompareMeasure {
  const CompareMeasure(
    this.label,
    this.value, {
    this.unit = '',
    this.better,
    this.digits = 0,
  });

  final String label;
  final double? Function(SavedEntry) value;
  final String unit;
  final Better? better;
  final int digits;

  String format(double v) {
    final n = v.toStringAsFixed(digits);
    return unit.isEmpty ? n : '$n $unit';
  }

  /// [e]'s change from [base] in percent; null where it isn't measured: the
  /// baseline itself ([isBase]), no direction, or no number to go by.
  double? change(SavedEntry e, SavedEntry base, {required bool isBase}) {
    final v = value(e), from = value(base);
    return isBase || better == null || v == null || from == null || from == 0
        ? null
        : (v - from) / from * 100;
  }

  /// Whether a [change] is for the better; null when it's none to speak of.
  bool? improves(double change) =>
      change.abs() < 0.05 ? null : (change > 0) == (better == Better.higher);
}

String _yesNo(bool b) => b ? 'yes' : 'no';

List<CompareFact> _facts(SavedKind kind) => switch (kind) {
  SavedKind.perf => [
    CompareFact('Machine', (e) => e.machine),
    CompareFact('Endpoint', (e) => (e as PerfEntry).report.endpoint),
    CompareFact('Model', (e) => e.model.isEmpty ? '—' : e.model),
    CompareFact('Hardware', (e) => e.hardware ?? 'unknown'),
    CompareFact('Concurrency', (e) => '${e.concurrency}'),
    CompareFact(
      'Duration',
      (e) => '${(e as PerfEntry).report.params.durationSeconds} s',
    ),
    CompareFact('Prompts', (e) => (e as PerfEntry).report.params.sequenceType),
    CompareFact(
      'Turns',
      (e) =>
          (e as PerfEntry).report.params.mode == 'first' ? 'first only' : 'all',
    ),
    CompareFact(
      'Max tokens',
      (e) =>
          '${(e as PerfEntry).report.params.maxCompletionTokens ?? 'no cap'}',
    ),
    CompareFact(
      'Ignore EOS',
      (e) => _yesNo((e as PerfEntry).report.params.ignoreEos),
    ),
    CompareFact(
      'Reasoning effort',
      (e) => switch ((e as PerfEntry).report.params.reasoningEffort) {
        '' => 'default',
        final effort => effort,
      },
    ),
    CompareFact('Warm-up', (e) => _yesNo((e as PerfEntry).report.params.warmup)),
    CompareFact(
      'Run',
      (e) => (e as PerfEntry).report.cancelled ? 'stopped early' : 'complete',
    ),
  ],
  SavedKind.chat => [
    CompareFact('Machine', (e) => e.machine),
    CompareFact('Endpoint', (e) => (e as ChatEntry).benchmark.endpoint),
    CompareFact('Model', (e) => e.model.isEmpty ? '—' : e.model),
    CompareFact('Hardware', (e) => e.hardware ?? '—'),
    CompareFact('Batch', (e) => '${e.concurrency}'),
    CompareFact(
      'Max tokens',
      (e) => '${(e as ChatEntry).benchmark.maxTokens ?? 'unlimited'}',
    ),
    CompareFact(
      'Temperature',
      (e) => '${(e as ChatEntry).benchmark.temperature ?? 'server default'}',
    ),
    CompareFact('Ignore EOS', (e) => _yesNo((e as ChatEntry).benchmark.ignoreEos)),
    CompareFact(
      'Reasoning effort',
      (e) => switch ((e as ChatEntry).benchmark.reasoningEffort) {
        '' => 'default',
        final effort => effort,
      },
    ),
    CompareFact('Prompt', (e) => (e as ChatEntry).benchmark.prompt),
  ],
};

List<CompareMeasure> _measures(SavedKind kind) {
  switch (kind) {
    case SavedKind.perf:
      double? p(SavedEntry e, String label, double Function(PerfStatRow) pick) {
        final row = (e as PerfEntry).report.stat(label);
        return row == null ? null : pick(row);
      }
      CompareMeasure stat(
        String name,
        String label,
        String which,
        double Function(PerfStatRow) pick, {
        int digits = 0,
      }) => CompareMeasure(
        '$name $which',
        (e) => p(e, label, pick),
        unit: 'ms',
        better: Better.lower,
        digits: digits,
      );
      PerfEntry r(SavedEntry e) => e as PerfEntry;
      return [
        CompareMeasure(
          'Throughput',
          (e) => e.throughput,
          unit: 'tok/s',
          better: Better.higher,
          digits: 1,
        ),
        CompareMeasure(
          'Requests/s',
          (e) => r(e).report.requestsPerSecond,
          better: Better.higher,
          digits: 2,
        ),
        CompareMeasure('Requests', (e) => r(e).report.totalRequests.toDouble()),
        CompareMeasure('Errors', (e) => r(e).report.errorCount.toDouble()),
        stat('TTFT', 'Time to first token', 'p50', (s) => s.p50),
        stat('TTFT', 'Time to first token', 'p90', (s) => s.p90),
        stat('TTFT', 'Time to first token', 'p99', (s) => s.p99),
        stat('ITL', 'Inter-token latency', 'p50', (s) => s.p50, digits: 1),
        stat('ITL', 'Inter-token latency', 'p90', (s) => s.p90, digits: 1),
        stat('ITL', 'Inter-token latency', 'p99', (s) => s.p99, digits: 1),
        stat('Latency', 'Request latency', 'p50', (s) => s.p50),
        stat('Latency', 'Request latency', 'p99', (s) => s.p99),
        CompareMeasure(
          'Output length avg',
          (e) => p(e, 'Output sequence length', (s) => s.avg),
          unit: 'tok',
        ),
        CompareMeasure(
          'Energy',
          (e) => r(e).report.joulesPerToken,
          unit: 'J/tok',
          better: Better.lower,
          digits: 3,
        ),
      ];
    case SavedKind.chat:
      ChatEntry b(SavedEntry e) => e as ChatEntry;
      return [
        CompareMeasure(
          'Aggregate',
          (e) => e.throughput,
          unit: 'tok/s',
          better: Better.higher,
          digits: 1,
        ),
        CompareMeasure(
          'Per request',
          (e) => b(e).benchmark.averageTokensPerSecond,
          unit: 'tok/s',
          better: Better.higher,
          digits: 1,
        ),
        CompareMeasure(
          'TTFT median',
          (e) => e.ttftMs,
          unit: 'ms',
          better: Better.lower,
        ),
        CompareMeasure(
          'Elapsed',
          (e) => e.seconds,
          unit: 's',
          better: Better.lower,
          digits: 1,
        ),
        CompareMeasure('Completed', (e) => b(e).benchmark.completed.toDouble()),
      ];
  }
}

/// The setup rows [entries] have something for (no row of only dashes).
List<CompareFact> compareFacts(List<SavedEntry> entries) => [
  for (final f in _facts(entries.first.kind))
    if (entries.any((e) => f.text(e) != '—')) f,
];

/// The result rows [entries] have a number for.
List<CompareMeasure> compareMeasures(List<SavedEntry> entries) => [
  for (final m in _measures(entries.first.kind))
    if (entries.any((e) => m.value(e) != null)) m,
];

/// The comparison as a Markdown table, for Copy: a column per run, its
/// cells padded so it also reads as plain text.
String compareMarkdown(List<SavedEntry> entries, int baseline) {
  // A cell is one line, and a `|` in it mustn't end it.
  String cell(String s) =>
      s.replaceAll(RegExp(r'\s*[\r\n]+\s*'), ' ').replaceAll('|', r'\|');
  final rows = <List<String>>[
    ['', for (final e in entries) cell(e.name)],
    for (final f in compareFacts(entries))
      [f.label, for (final e in entries) cell(f.text(e))],
    for (final m in compareMeasures(entries))
      [
        m.label,
        for (final (i, e) in entries.indexed)
          switch (m.value(e)) {
            null => '—',
            final v => switch (m.change(
              e,
              entries[baseline],
              isBase: i == baseline,
            )) {
              null => m.format(v),
              final d => '${m.format(v)} (${signedPercent(d)})',
            },
          },
      ],
  ];
  // At least the three dashes of a separator cell.
  final widths = [
    for (var col = 0; col < rows.first.length; col++)
      rows.map((r) => r[col].length).fold(3, math.max),
  ];
  String line(List<String> cells) => [
    '|',
    for (final (col, c) in cells.indexed) ' ${c.padRight(widths[col])} |',
  ].join();
  return [
    line(rows.first),
    line([for (final w in widths) '-' * w]),
    for (final r in rows.skip(1)) line(r),
  ].join('\n');
}

/// A change as shown: `+12.3%`, `−4.0%`, `±0%`.
String signedPercent(double pct) {
  final s = pct.abs().toStringAsFixed(1);
  if (s == '0.0') return '±0%';
  return '${pct > 0 ? '+' : '−'}$s%';
}

class _CompareView extends StatefulWidget {
  const _CompareView({required this.entries});

  final List<SavedEntry> entries;

  @override
  State<_CompareView> createState() => _CompareViewState();
}

enum _CompareTab { charts, table }

class _CompareViewState extends State<_CompareView>
    with SingleTickerProviderStateMixin {
  /// The run the others are measured against.
  int _baseline = 0;

  /// Empty when the runs saved nothing to plot: then there's only the table.
  late final List<CompareChart> _charts = compareCharts(widget.entries);
  late _CompareTab _tab = _charts.isEmpty
      ? _CompareTab.table
      : _CompareTab.charts;

  /// The chart (an index into [_charts]) that fills the window — or is on
  /// its way there, or back to its place among the others. Null = all of
  /// them, in their grid.
  int? _alone;

  /// 0 with the charts in their grid, 1 with [_alone] filling the window:
  /// the view grows to the window as the chart grows out of its place.
  late final AnimationController _grow;
  late final Animation<double> _growth;

  /// Each chart's card in the grid: where [_alone] grows from, and back to.
  late final _cardKeys = [for (final _ in _charts) GlobalKey()];
  final _gridKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _grow =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 280),
        )..addStatusListener((status) {
          // Back in its place: the grid has it again.
          if (status == AnimationStatus.dismissed && _alone != null) {
            setState(() => _alone = null);
          }
        });
    _growth = CurvedAnimation(parent: _grow, curve: Curves.easeInOutCubic);
  }

  @override
  void dispose() {
    _grow.dispose();
    super.dispose();
  }

  /// Whether a chart fills the window, or is growing to.
  bool get _isAlone =>
      _alone != null &&
      (_grow.status == AnimationStatus.forward ||
          _grow.status == AnimationStatus.completed);

  /// [chart] alone, or (null) all of them back.
  void _showAlone(int? chart) {
    if (chart == null) {
      _grow.reverse();
      // The copy button and Escape follow at once, not when it's back.
      setState(() {});
    } else {
      _grow.forward();
      setState(() => _alone = chart);
    }
  }

  /// The runs (by index) left out of the charts: a click on a run's name
  /// over them takes it out, or puts it back. Never all of them.
  final _hidden = <int>{};

  void _toggleHidden(int run) => setState(() {
    if (!_hidden.remove(run) && _hidden.length < widget.entries.length - 1) {
      _hidden.add(run);
    }
  });

  /// What a copied picture is made of: the runs' names, and under them the
  /// view's whole content (not only what's scrolled into sight) — or, when
  /// one fills the window, that chart.
  final _namesKey = GlobalKey(debugLabel: 'compare names');
  final _contentKey = GlobalKey(debugLabel: 'compare content');
  final _aloneKey = GlobalKey(debugLabel: 'compare chart alone');

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    final colors = _runColors(context, entries.length);
    final names = [for (final e in entries) e.name];
    // Built here, not on every frame of the growing: the charts are the
    // same ones throughout, only the one alone is laid out again.
    final grid = _tab == _CompareTab.charts
        ? CompareCharts(
            charts: _charts,
            names: names,
            colors: colors,
            hidden: _hidden,
            onExpand: _showAlone,
            cardKeys: _cardKeys,
          )
        : null;
    final alone = switch (_alone) {
      final i? when grid != null => CompareChartCard(
        chart: _charts[i],
        names: names,
        colors: colors,
        hidden: _hidden,
        alone: true,
        onExpand: () => _showAlone(null),
      ),
      _ => null,
    };
    return PopScope(
      // Escape (or a click outside) first brings the other charts back.
      canPop: !_isAlone,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showAlone(null);
      },
      child: AnimatedBuilder(
        animation: _growth,
        builder: (context, _) =>
            _view(context, colors: colors, grid: grid, alone: alone),
      ),
    );
  }

  Widget _view(
    BuildContext context, {
    required List<Color> colors,
    required Widget? grid,
    required Widget? alone,
  }) {
    final c = context.colors;
    final entries = widget.entries;
    final kind = entries.first.kind;
    final window = MediaQuery.sizeOf(context);
    // Among the others the view is a panel in the window; one chart alone
    // takes all of it.
    final rest = Size(
      math.min((window.width * 0.8).clamp(560.0, 1280.0), window.width),
      math.min((window.height * 0.85).clamp(420.0, 980.0), window.height),
    );
    final size = Size.lerp(rest, window, alone == null ? 0 : _growth.value)!;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: size.width,
          maxHeight: size.height,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: AppPanel(
            color: c.surface,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(AppIcons.compare, size: 15, color: c.textSecondary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Comparing ${entries.length} '
                        '${kind == SavedKind.perf ? 'perf reports' : 'chat benchmarks'}',
                        style: context.text.bodyStrong,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    // What each view copies comes first, the switch after
                    // it: the views have different buttons, and this way
                    // the switch doesn't move from under the pointer.
                    // The view as a picture, to paste where a table of
                    // text won't do.
                    if (canCopyImages) ...[
                      CopyImageButton(
                        label: _tab == _CompareTab.table
                            ? 'Copy image'
                            : _isAlone
                            ? 'Copy graph'
                            : 'Copy graphs',
                        // The chart that fills the window, and not the
                        // others behind it.
                        pngBuilder: () => snapshotPng(
                          [_namesKey, _isAlone ? _aloneKey : _contentKey],
                          background: c.surface,
                          gap: _isAlone ? AppSpacing.lg : 0,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    if (_tab == _CompareTab.table || !canCopyImages) ...[
                      CopyButton(
                        text: compareMarkdown(entries, _baseline),
                        label: 'Copy table',
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    if (_charts.isNotEmpty) ...[
                      SegmentedControl<_CompareTab>(
                        value: _tab,
                        onChanged: (v) => setState(() {
                          _tab = v;
                          // The table has no chart to fill the window.
                          _alone = null;
                          _grow.value = 0;
                        }),
                        options: const [
                          SegmentOption(
                            value: _CompareTab.charts,
                            label: 'Charts',
                            icon: AppIcons.chart,
                          ),
                          SegmentOption(
                            value: _CompareTab.table,
                            label: 'Table',
                            icon: AppIcons.table,
                          ),
                        ],
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    AppIconButton(
                      icon: AppIcons.close,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Expanded(
                  child: _CompareBody(
                    entries: entries,
                    colors: colors,
                    baseline: _baseline,
                    onBaseline: (i) => setState(() => _baseline = i),
                    hidden: _hidden,
                    onHide: _toggleHidden,
                    namesKey: _namesKey,
                    contentKey: _contentKey,
                    charts: grid,
                    gridKey: _gridKey,
                    alone: alone,
                    aloneKey: _aloneKey,
                    aloneFrom: switch (_alone) {
                      final i? => _cardKeys[i],
                      null => null,
                    },
                    growth: alone == null ? 0 : _growth.value,
                    grown: Size(
                      size.width - rest.width,
                      size.height - rest.height,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The runs' [charts], or (null) the table of their setup and results,
/// scrolling under the runs' names: pinned at the top, they're the charts'
/// legend and the table's column heads.
class _CompareBody extends StatelessWidget {
  const _CompareBody({
    required this.entries,
    required this.colors,
    required this.baseline,
    required this.onBaseline,
    required this.hidden,
    required this.onHide,
    required this.namesKey,
    required this.contentKey,
    required this.gridKey,
    required this.aloneKey,
    this.charts,
    this.alone,
    this.aloneFrom,
    this.growth = 0,
    this.grown = Size.zero,
  });

  final List<SavedEntry> entries;
  final List<Color> colors;
  final int baseline;
  final ValueChanged<int> onBaseline;

  /// The runs left out of the charts, and what a click on a run's name over
  /// them asks: that run out, or back in.
  final Set<int> hidden;
  final ValueChanged<int> onHide;

  /// The [RepaintBoundary]s a copied picture is taken from: the runs'
  /// names, and the charts or the table.
  final GlobalKey namesKey;
  final GlobalKey contentKey;
  final Widget? charts;

  /// The chart taken out of [charts] to fill the view, its picture's
  /// [RepaintBoundary] ([aloneKey]), and the card it comes from among them
  /// ([aloneFrom]).
  final Widget? alone;
  final GlobalKey aloneKey;
  final GlobalKey? aloneFrom;

  /// How far [alone] is from its place among the others (0) to filling the
  /// view (1), and how much bigger than at 0 the view is by now: [charts]
  /// stay as they were laid out at 0 ([gridKey]'s box), in the middle.
  final double growth;
  final Size grown;
  final GlobalKey gridKey;

  static const _labelWidth = 150.0;
  static const _minColumn = 150.0;
  static const _headerHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    // Over the charts the names are only a legend: no column of row labels
    // to clear, no baseline to pick.
    final table = charts == null;
    final labelWidth = table ? _labelWidth : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final column = math.max(
          _minColumn,
          (constraints.maxWidth - labelWidth) / entries.length,
        );
        final total = labelWidth + column * entries.length;

        final header = SizedBox(
          height: _headerHeight,
          child: _CompareRow(
            labelWidth: labelWidth,
            column: column,
            marked: table ? baseline : null,
            minHeight: 52,
            cells: [
              for (final (i, e) in entries.indexed)
                // A click on a name: over the table it makes that run the
                // baseline, over the charts it takes the run out or puts it
                // back — one always stays.
                if (table)
                  _RunHeader(
                    entry: e,
                    color: colors[i],
                    baseline: i == baseline,
                    action: 'make baseline',
                    onTap: () => onBaseline(i),
                  )
                else
                  _RunHeader(
                    entry: e,
                    color: colors[i],
                    hidden: hidden.contains(i),
                    action: hidden.contains(i) ? 'show' : 'hide',
                    onTap:
                        hidden.contains(i) || hidden.length < entries.length - 1
                        ? () => onHide(i)
                        : null,
                  ),
            ],
          ),
        );
        Widget body = charts != null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RepaintBoundary(key: namesKey, child: header),
                  Expanded(
                    child: _ChartStage(
                      // Its own layer, so a picture of it has all of it:
                      // what's scrolled out of sight too.
                      grid: SingleChildScrollView(
                        child: RepaintBoundary(
                          key: contentKey,
                          child: Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.lg),
                            child: charts,
                          ),
                        ),
                      ),
                      gridKey: gridKey,
                      alone: alone,
                      aloneKey: aloneKey,
                      aloneFrom: aloneFrom,
                      growth: growth,
                      grown: grown,
                    ),
                  ),
                ],
              )
            : CustomScrollView(
                // Each view starts at its top.
                key: ValueKey(charts != null),
                slivers: [
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _PinnedHeader(
                      height: _headerHeight,
                      color: c.surface,
                      child: RepaintBoundary(key: namesKey, child: header),
                    ),
                  ),
                  SliverToBoxAdapter(
                    // Its own layer, so a picture of it has all of it: what's
                    // scrolled out of sight too.
                    child: RepaintBoundary(
                      key: contentKey,
                      child: _CompareTable(
                        entries: entries,
                        baseline: baseline,
                        labelWidth: labelWidth,
                        column: column,
                      ),
                    ),
                  ),
                ],
              );
        // Too many runs for the width: the whole view scrolls sideways
        // too, the header along with its columns.
        if (total > constraints.maxWidth) {
          body = SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(width: total, child: body),
          );
        }
        return body;
      },
    );
  }
}

/// The runs' setup and results, a row each, against the [baseline].
class _CompareTable extends StatelessWidget {
  const _CompareTable({
    required this.entries,
    required this.baseline,
    required this.labelWidth,
    required this.column,
  });

  final List<SavedEntry> entries;
  final int baseline;
  final double labelWidth;
  final double column;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    Widget row(Widget label, List<Widget> cells) => _CompareRow(
      labelWidth: labelWidth,
      column: column,
      marked: baseline,
      label: label,
      cells: cells,
    );

    Widget factRow(CompareFact f) {
      final texts = [for (final e in entries) f.text(e)];
      // What differs between the runs stands out; what they share recedes.
      final color = texts.toSet().length > 1 ? c.textPrimary : c.textMuted;
      return row(
        Text(f.label, style: context.text.small.copyWith(color: color)),
        [
          for (final t in texts)
            Text(
              t,
              style: context.text.monoSmall.copyWith(color: color),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      );
    }

    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xs),
      child: SectionLabel(title),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section('SETUP'),
        for (final f in compareFacts(entries)) factRow(f),
        section('RESULTS'),
        for (final m in compareMeasures(entries))
          row(Text(m.label, style: context.text.small), [
            for (final (i, e) in entries.indexed)
              _MeasureCell(
                measure: m,
                value: m.value(e),
                change: m.change(e, entries[baseline], isBase: i == baseline),
              ),
          ]),
      ],
    );
  }
}

/// A line across the runs' columns: the table's, or the names over it.
class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.labelWidth,
    required this.column,
    required this.cells,
    this.label,
    this.marked,
    this.minHeight = 30,
  });

  final double labelWidth;
  final double column;
  final Widget? label;
  final List<Widget> cells;

  /// The cell with a background: the baseline's.
  final int? marked;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderMuted)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: labelWidth,
              child: Align(alignment: Alignment.centerLeft, child: label),
            ),
            for (final (i, cell) in cells.indexed)
              Container(
                width: column,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 6,
                ),
                alignment: Alignment.centerLeft,
                color: i == marked ? c.surfaceMuted : null,
                child: cell,
              ),
          ],
        ),
      ),
    );
  }
}

/// A comparison all at once, for where there's nothing to click (the zml-lab
/// command's picture): the runs' names, the table against the first of
/// them, and the charts.
class ComparePicture extends StatelessWidget {
  const ComparePicture({super.key, required this.entries});

  final List<SavedEntry> entries;

  /// The narrowest it fits in.
  static double widthFor(int runs) =>
      _CompareBody._labelWidth + _CompareBody._minColumn * runs;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final colors = _runColors(context, entries.length);
      final charts = compareCharts(entries);
      const labelWidth = _CompareBody._labelWidth;
      final column = (constraints.maxWidth - labelWidth) / entries.length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _CompareRow(
            labelWidth: labelWidth,
            column: column,
            marked: 0,
            minHeight: 52,
            cells: [
              for (final (i, e) in entries.indexed)
                _RunHeader(
                  entry: e,
                  color: colors[i],
                  baseline: i == 0,
                  action: '',
                  onTap: null,
                ),
            ],
          ),
          _CompareTable(
            entries: entries,
            baseline: 0,
            labelWidth: labelWidth,
            column: column,
          ),
          if (charts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            CompareCharts(
              charts: charts,
              names: [for (final e in entries) e.name],
              colors: colors,
            ),
          ],
        ],
      );
    },
  );
}

/// The charts under the runs' names: their [grid], and over it the chart
/// taken out of it ([alone]) on its way to filling the view — from its card
/// in the grid ([aloneFrom]) at [growth] 0, to everything under the names
/// at 1 — while the grid fades behind it.
///
/// The view grows around this (by [grown] so far) as the chart does. The
/// grid doesn't: it keeps the size it had before, in the middle — where it
/// already was, the view growing evenly around its center — so its charts
/// aren't laid out again, it stays scrolled where it was, and the chart
/// goes back to exactly where it came from.
class _ChartStage extends StatelessWidget {
  const _ChartStage({
    required this.grid,
    required this.gridKey,
    required this.alone,
    required this.aloneKey,
    required this.aloneFrom,
    required this.growth,
    required this.grown,
  });

  final Widget grid;
  final GlobalKey gridKey;
  final Widget? alone;
  final GlobalKey aloneKey;
  final GlobalKey? aloneFrom;
  final double growth;
  final Size grown;

  /// [aloneFrom]'s card in the grid's box, as last laid out.
  Rect? _cardInGrid() {
    final grid = gridKey.currentContext?.findRenderObject();
    final card = aloneFrom?.currentContext?.findRenderObject();
    if (grid is! RenderBox || card is! RenderBox) return null;
    if (!card.attached || !card.hasSize) return null;
    return card.localToGlobal(Offset.zero, ancestor: grid) & card.size;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stage = constraints.biggest;
      final gridAt = Offset(grown.width / 2, grown.height / 2);
      // Under the names, with the gap the grid leaves there.
      final whole = Rect.fromLTRB(0, AppSpacing.lg, stage.width, stage.height);
      final from = _cardInGrid()?.shift(gridAt);
      return Stack(
        children: [
          Positioned(
            left: gridAt.dx,
            top: gridAt.dy,
            width: stage.width - grown.width,
            height: stage.height - grown.height,
            // Gone once the chart covers it; never clicked through it.
            child: Offstage(
              offstage: alone != null && growth >= 1,
              child: IgnorePointer(
                ignoring: alone != null,
                child: Opacity(
                  opacity: alone == null ? 1 : 1 - growth,
                  child: KeyedSubtree(key: gridKey, child: grid),
                ),
              ),
            ),
          ),
          if (alone case final alone?)
            Positioned.fromRect(
              rect: Rect.lerp(from ?? whole, whole, growth)!,
              // Its own layer: the picture of the chart alone.
              child: RepaintBoundary(key: aloneKey, child: alone),
            ),
        ],
      );
    },
  );
}

/// The runs' names, kept at the top while the table scrolls under them.
class _PinnedHeader extends SliverPersistentHeaderDelegate {
  _PinnedHeader({
    required this.height,
    required this.color,
    required this.child,
  });

  final double height;

  /// Opaque, so the rows scrolling under it don't show through.
  final Color color;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      ColoredBox(color: color, child: child);

  @override
  bool shouldRebuild(_PinnedHeader old) => true;
}

/// A run's column head: its color (the charts' line and bars), name and
/// when it ran. With [onTap] it's a button, and says under the pointer what
/// a click does ([action]).
class _RunHeader extends StatelessWidget {
  const _RunHeader({
    required this.entry,
    required this.color,
    required this.action,
    required this.onTap,
    this.baseline = false,
    this.hidden = false,
  });

  final SavedEntry entry;
  final Color color;
  final String action;
  final VoidCallback? onTap;

  /// The run the table measures the others against.
  final bool baseline;

  /// Left out of the charts: its color is only an outline, its name faded.
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return HoverRegion(
      onTap: onTap,
      cursor: onTap == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      builder: (context, over) {
        final hovered = over && onTap != null;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: hidden ? null : color,
                    border: hidden
                        ? Border.all(color: c.textFaint, width: 1.5)
                        : null,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  // Cut short in a narrow column: whole under the pointer.
                  child: OneLineText(
                    entry.name,
                    style: context.text.bodyStrong.copyWith(
                      color: hidden ? c.textMuted : null,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              baseline
                  ? 'baseline'
                  : hovered
                  ? action
                  : hidden
                  ? 'hidden'
                  : formatWhen(entry.createdAt),
              style: context.text.smallMuted.copyWith(
                color: baseline || hovered ? c.accent : null,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MeasureCell extends StatelessWidget {
  const _MeasureCell({
    required this.measure,
    required this.value,
    required this.change,
  });

  final CompareMeasure measure;
  final double? value;

  /// Percent change against the baseline, when it's measured.
  final double? change;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final v = value;
    if (v == null) {
      return Text(
        '—',
        style: context.text.monoSmall.copyWith(color: c.textFaint),
      );
    }
    final d = change;
    final tint = switch (d == null ? null : measure.improves(d)) {
      true => c.statusRunning,
      false => c.statusFailed,
      null => null,
    };
    return Row(
      children: [
        Text(measure.format(v), style: context.text.mono),
        if (d != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Text(
            signedPercent(d),
            style: context.text.monoSmall.copyWith(color: tint ?? c.textFaint),
          ),
        ],
      ],
    );
  }
}
