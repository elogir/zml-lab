import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show HardwareKeyboard;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/util/format.dart';
import '../../../core/widgets/widgets.dart';
import '../../../models/settings.dart' show SavedView;
import '../../perf/domain/run_recorder_types.dart' show unsavedKept;
import '../../perf/presentation/perf_report_detail.dart';
import '../application/saved_benchmarks_providers.dart';
import '../domain/saved_entry.dart';
import 'compare_view.dart';
import 'export_runs_button.dart';
import 'save_unsaved_run.dart';
import 'saved_benchmark_detail.dart';
import 'saved_table.dart';

/// Opens a run's detail popup.
void openSavedEntry(BuildContext context, SavedEntry entry) => switch (entry) {
  PerfEntry(:final report, :final unsaved) => showPerfReportDetail(
    context,
    report,
    unsaved: unsaved,
  ),
  ChatEntry(:final benchmark) => showSavedBenchmarkDetail(context, benchmark),
};

/// A run's tap: while runs are being picked it picks this one too (see
/// [pickSavedEntry]), otherwise it opens the run.
void tapSavedEntry(BuildContext context, WidgetRef ref, SavedEntry entry) {
  if (ref.read(savedBrowserProvider).selected.isEmpty) {
    openSavedEntry(context, entry);
  } else {
    pickSavedEntry(ref, entry);
  }
}

/// A run's checkbox: flips it, or with Shift held picks (or unpicks) every
/// run shown from the last one clicked to it ([SavedBrowser.pick]).
void pickSavedEntry(WidgetRef ref, SavedEntry entry) {
  final browse = ref.read(savedBrowserProvider);
  ref
      .read(savedBrowserProvider.notifier)
      .pick(
        entry.id,
        order: [
          for (final e in browse.layout(ref.read(browsedEntriesProvider))) e.id,
        ],
        extend: HardwareKeyboard.instance.isShiftPressed,
      );
}

class SavedBenchmarksScreen extends ConsumerStatefulWidget {
  const SavedBenchmarksScreen({super.key});

  @override
  ConsumerState<SavedBenchmarksScreen> createState() =>
      _SavedBenchmarksScreenState();
}

class _SavedBenchmarksScreenState extends ConsumerState<SavedBenchmarksScreen> {
  bool _importing = false;

  /// Import's click: picks the files to import.
  Future<void> _pickFiles() async {
    final files = await openFiles(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Saved runs', extensions: ['gz', 'json', 'zip']),
      ],
      confirmButtonText: 'Import',
    );
    if (files.isEmpty || !mounted) return;
    await _import([for (final f in files) f.path]);
  }

  /// Imports the saved runs in [files], then says how it went: perf run
  /// files (`.jsonl.gz`, from ZML-Lab's Export, the website or another
  /// benchmarker), chat benchmarks exported as `.json`, and zips of those
  /// from Export.
  Future<void> _import(List<String> files) async {
    setState(() => _importing = true);
    final result = await ref
        .read(savedBrowserProvider.notifier)
        .importRuns(files);
    if (!mounted) return;
    setState(() => _importing = false);
    await showAppDialog<void>(context, (context) => _ImportSummary(result));
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(browsedEntriesProvider);
    final browse = ref.watch(savedBrowserProvider);
    final unsaved = browse.place == SavedPlace.unsaved;
    final waiting = ref.watch(unsavedFilesProvider).length;
    final shown = browse.layout(all);
    final reports = [
      for (final e in shown)
        if (e is PerfEntry) e,
    ];
    final benchmarks = [
      for (final e in shown)
        if (e is ChatEntry) e,
    ];
    // Group labels only earn their place when both kinds are present.
    final labelled = reports.isNotEmpty && benchmarks.isNotEmpty;
    final table = browse.view == SavedView.table;

    Widget group(SavedKind kind, List<SavedEntry> entries) => table
        ? SavedTable(kind: kind, entries: entries)
        : _CardGrid(entries: entries);

    final screen = Padding(
      padding: AppSpacing.screen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            title: 'Saved benchmarks',
            subtitle: unsaved
                ? 'The last $unsavedKept perf runs you didn\'t save, from the '
                      'Perf tab and zml-lab perf.'
                : 'Named snapshots of past runs — chat benchmarks and perf '
                      'reports.',
            trailing: kIsWeb
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // What's shown: every run, or those the filters let
                      // through.
                      ExportRunsButton(
                        entries: shown,
                        label: browse.filtered ? 'Export shown' : 'Export all',
                      ),
                      // It adds to the saved runs.
                      if (!unsaved) ...[
                        const SizedBox(width: AppSpacing.sm),
                        AppButton(
                          label: _importing ? 'Importing' : 'Import',
                          icon: AppIcons.upload,
                          onPressed: _importing ? null : _pickFiles,
                        ),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _FilterBar(all: all, shown: shown.length, waiting: waiting),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: shown.isEmpty
                      // Nothing yet, while the unsaved runs are read.
                      ? unsaved && all.isEmpty && waiting > 0
                            ? const SizedBox.shrink()
                            : _EmptyState(
                                place: browse.place,
                                filtered: all.isNotEmpty && browse.filtered,
                              )
                      : SingleChildScrollView(
                          // Room to scroll the last row clear of the
                          // selection bar.
                          padding: EdgeInsets.only(
                            bottom: browse.selected.isEmpty ? 0 : 72,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (reports.isNotEmpty) ...[
                                if (labelled) ...[
                                  const SectionLabel('PERF REPORTS'),
                                  const SizedBox(height: AppSpacing.md),
                                ],
                                group(SavedKind.perf, reports),
                              ],
                              if (labelled)
                                const SizedBox(height: AppSpacing.xl),
                              if (benchmarks.isNotEmpty) ...[
                                if (labelled) ...[
                                  const SectionLabel('CHAT BENCHMARKS'),
                                  const SizedBox(height: AppSpacing.md),
                                ],
                                group(SavedKind.chat, benchmarks),
                              ],
                            ],
                          ),
                        ),
                ),
                if (browse.selected.isNotEmpty)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Center(child: _SelectionBar(all: all)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    return FileDropTarget(
      label: 'Drop to import',
      detail:
          'Perf runs (.jsonl.gz), chat benchmarks (.json) or a .zip of them',
      enabled: !_importing && !unsaved,
      onDrop: _import,
      child: screen,
    );
  }
}

/// What an import did: the runs saved, those already saved, the files that
/// couldn't be read and why.
class _ImportSummary extends StatelessWidget {
  const _ImportSummary(this.result);

  final RunImport result;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final n = result.imported.length;
    Widget line(String text, {TextStyle? style}) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Text(
        text,
        style: style ?? context.text.body,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
    final sections = [
      if (n > 0) [const SectionLabel('Imported'), ...result.imported.map(line)],
      if (result.duplicates.isNotEmpty)
        [
          const SectionLabel('Already saved, skipped'),
          ...result.duplicates.map(line),
        ],
      if (result.failed.isNotEmpty)
        [
          const SectionLabel('Couldn\'t import'),
          for (final (file, reason) in result.failed) ...[
            line(file, style: context.text.monoSmall),
            Text(
              reason,
              style: context.text.small.copyWith(color: c.statusFailed),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
    ];
    return AppDialogFrame(
      icon: AppIcons.upload,
      title: n == 0
          ? 'Nothing imported'
          : 'Imported $n ${n == 1 ? 'run' : 'runs'}',
      maxWidth: 520,
      body: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 360),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, s) in sections.indexed) ...[
                if (i > 0) const SizedBox(height: AppSpacing.lg),
                ...s,
              ],
            ],
          ),
        ),
      ),
      actions: [
        AppButton(
          label: 'OK',
          variant: AppButtonVariant.primary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// Saved or unsaved, search, the filters, the result count, sort and view.
class _FilterBar extends ConsumerWidget {
  const _FilterBar({
    required this.all,
    required this.shown,
    required this.waiting,
  });

  final List<SavedEntry> all;
  final int shown;

  /// How many unsaved runs there are.
  final int waiting;

  static const _sorts = [
    (SavedSortKey.date, true, 'Newest first'),
    (SavedSortKey.date, false, 'Oldest first'),
    (SavedSortKey.throughput, true, 'Fastest first'),
    (SavedSortKey.ttft, false, 'Lowest TTFT first'),
    (SavedSortKey.name, false, 'Name'),
    (SavedSortKey.hardware, false, 'Hardware'),
    (SavedSortKey.model, false, 'Model'),
    (SavedSortKey.concurrency, false, 'Concurrency'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final browse = ref.watch(savedBrowserProvider);
    final browser = ref.read(savedBrowserProvider.notifier);
    // A filter offers what the other kind-narrowed runs have.
    final ofKind = browse.kind == null
        ? all
        : [
            for (final e in all)
              if (e.kind == browse.kind) e,
          ];
    final hardware = facet(ofKind, (e) => e.hardware ?? '');
    final models = facet(ofKind, (e) => e.model);
    final sort = (browse.sortKey, browse.descending);
    final sortLabel =
        _sorts.where((s) => (s.$1, s.$2) == sort).firstOrNull?.$3 ??
        '${sortColumnLabel(browse.sortKey)} ${browse.descending ? '↓' : '↑'}';

    final filters = Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // The unsaved ones are all perf runs.
        if (browse.place == SavedPlace.saved)
          PillTabs<SavedKind?>(
            options: [
              const SegmentOption(value: null, label: 'All'),
              for (final k in SavedKind.values)
                SegmentOption(value: k, label: k.label),
            ],
            value: browse.kind,
            onChanged: browser.setKind,
          ),
        _FacetMenu(
          noun: 'hardware',
          icon: AppIcons.gpu,
          values: hardware,
          value: browse.hardware,
          onSelected: browser.setHardware,
        ),
        _FacetMenu(
          noun: 'model',
          icon: AppIcons.model,
          values: models,
          value: browse.model,
          label: modelLabel,
          onSelected: browser.setModel,
        ),
        if (browse.narrowed)
          AppButton(
            label: 'Clear filters',
            icon: AppIcons.clearFilters,
            variant: AppButtonVariant.ghost,
            dense: true,
            onPressed: browser.clearFilters,
          ),
      ],
    );
    final count = Text(
      browse.filtered && shown != all.length
          ? '$shown of ${all.length}'
          : '${all.length} ${all.length == 1 ? 'run' : 'runs'}',
      style: context.text.smallMuted,
    );
    final sorter = AppMenuButton<(SavedSortKey, bool)>(
      icon: AppIcons.sort,
      label: sortLabel,
      value: sort,
      items: [
        for (final (key, descending, label) in _sorts)
          AppMenuItem(value: (key, descending), label: label),
      ],
      onSelected: (s) => browser.sort(s.$1, descending: s.$2),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (!kIsWeb) ...[
              SegmentedControl<SavedPlace>(
                options: [
                  const SegmentOption(value: SavedPlace.saved, label: 'Saved'),
                  SegmentOption(
                    value: SavedPlace.unsaved,
                    label: waiting == 0 ? 'Unsaved' : 'Unsaved  $waiting',
                  ),
                ],
                value: browse.place,
                onChanged: browser.setPlace,
              ),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: AppSearchField(
                key: ValueKey(browse.place),
                hintText: 'Search names, hardware, models, tags, notes',
                initialValue: browse.query,
                onChanged: browser.setQuery,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            _ViewToggle(value: browse.view, onChanged: browser.setView),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        // The count and sort sit at the right of the filters, or (narrow)
        // on a line of their own under them.
        LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth < 640
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    filters,
                    const SizedBox(height: AppSpacing.sm),
                    Row(children: [count, const Spacer(), sorter]),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: filters),
                    const SizedBox(width: AppSpacing.md),
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: count,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    sorter,
                  ],
                ),
        ),
      ],
    );
  }
}

/// A filter's drop-down: any, or one of [values] (with their counts).
class _FacetMenu extends StatelessWidget {
  const _FacetMenu({
    required this.noun,
    required this.icon,
    required this.values,
    required this.value,
    required this.onSelected,
    this.label = _same,
  });

  final String noun;
  final IconData icon;
  final List<(String, int)> values;
  final String? value;
  final ValueChanged<String?> onSelected;
  final String Function(String) label;

  static String _same(String s) => s;

  @override
  Widget build(BuildContext context) {
    final v = value;
    return AppMenuButton<String?>(
      icon: icon,
      label: v == null ? 'Any $noun' : label(v),
      active: v != null,
      value: v,
      menuWidth: 320,
      items: [
        AppMenuItem(value: null, label: 'Any $noun'),
        for (final (name, count) in values)
          AppMenuItem(value: name, label: label(name), detail: '$count'),
        // A filter set on runs since deleted (or now of the other kind)
        // still shows, so it can be cleared.
        if (v != null && !values.any((e) => e.$1 == v))
          AppMenuItem(value: v, label: label(v), detail: '0'),
      ],
      onSelected: onSelected,
    );
  }
}

/// Cards or a table.
class _ViewToggle extends StatelessWidget {
  const _ViewToggle({required this.value, required this.onChanged});

  final SavedView value;
  final ValueChanged<SavedView> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget option(SavedView view, IconData icon) => HoverRegion(
      onTap: () => onChanged(view),
      builder: (context, hovered) {
        final selected = view == value;
        return Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: selected ? c.surfaceSelected : null,
            borderRadius: AppRadius.smAll,
          ),
          child: Icon(
            icon,
            size: 15,
            color: selected || hovered ? c.textPrimary : c.textMuted,
          ),
        );
      },
    );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          option(SavedView.cards, AppIcons.cards),
          option(SavedView.table, AppIcons.table),
        ],
      ),
    );
  }
}

/// What's picked, and what can be done with it.
class _SelectionBar extends ConsumerWidget {
  const _SelectionBar({required this.all});

  final List<SavedEntry> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final ids = ref.watch(savedBrowserProvider.select((b) => b.selected));
    final place = ref.watch(savedBrowserProvider.select((b) => b.place));
    final browser = ref.read(savedBrowserProvider.notifier);
    final picked = [
      for (final e in all)
        if (ids.contains(e.id)) e,
    ];
    final kinds = {for (final e in picked) e.kind};
    final why = switch (picked.length) {
      < 2 => 'pick another to compare',
      > maxCompared => 'compare up to $maxCompared',
      _ when kinds.length > 1 => 'compare one kind at a time',
      _ => null,
    };

    Future<void> delete() async {
      final n = picked.length;
      final ok = await showConfirmDialog(
        context,
        title:
            'Delete $n ${place.name} '
            '${n == 1 ? 'run' : 'runs'}?',
        message: kinds.contains(SavedKind.perf)
            ? 'Perf runs go with their recordings. You can undo this for a '
                  'few seconds.'
            : 'You can undo this for a few seconds.',
        confirmLabel: 'Delete',
        icon: AppIcons.delete,
      );
      if (ok) await browser.delete(picked);
    }

    return AppPanel(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      border: Border.all(color: c.borderStrong),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${picked.length} selected', style: context.text.bodyStrong),
          if (why != null) ...[
            const SizedBox(width: AppSpacing.md),
            Text(why, style: context.text.smallMuted),
          ],
          const SizedBox(width: AppSpacing.lg),
          AppButton(
            label: 'Compare',
            icon: AppIcons.compare,
            variant: AppButtonVariant.primary,
            dense: true,
            onPressed: why == null ? () => showCompare(context, picked) : null,
          ),
          const SizedBox(width: AppSpacing.sm),
          if (!kIsWeb) ...[
            ExportRunsButton(entries: picked, dense: true),
            const SizedBox(width: AppSpacing.sm),
          ],
          AppButton(
            label: 'Delete',
            icon: AppIcons.delete,
            dense: true,
            onPressed: delete,
          ),
          const SizedBox(width: AppSpacing.xs),
          AppIconButton(
            icon: AppIcons.close,
            size: 14,
            onPressed: browser.clearSelection,
          ),
        ],
      ),
    );
  }
}

class _CardGrid extends ConsumerWidget {
  const _CardGrid({required this.entries});

  final List<SavedEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(savedBrowserProvider.select((b) => b.selected));
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.lg;
        // One column when two would squeeze the cards' metrics.
        final width = constraints.maxWidth < 760
            ? constraints.maxWidth
            : (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final e in entries)
              SizedBox(
                width: width,
                child: switch (e) {
                  PerfEntry() => _PerfReportCard(
                    entry: e,
                    selected: selected.contains(e.id),
                  ),
                  ChatEntry() => _BenchmarkCard(
                    entry: e,
                    selected: selected.contains(e.id),
                  ),
                },
              ),
          ],
        );
      },
    );
  }
}

class _PerfReportCard extends ConsumerWidget {
  const _PerfReportCard({required this.entry, required this.selected});

  final PerfEntry entry;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final r = entry.report;
    final browser = ref.read(savedBrowserProvider.notifier);
    final ttft = entry.ttftMs;

    return AppCard(
      selected: selected,
      onTap: () => tapSavedEntry(context, ref, entry),
      onSelect: () => pickSavedEntry(ref, entry),
      onSave: entry.unsaved ? () => saveUnsavedRun(context, ref, r) : null,
      onDelete: () => browser.delete([entry]),
      topRight: Text(formatWhen(r.createdAt), style: context.text.smallMuted),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            // Room for the hover buttons.
            padding: EdgeInsets.only(right: entry.unsaved ? 92 : 72),
            child: Row(
              children: [
                Icon(AppIcons.perf, size: 12, color: c.textFaint),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    r.name,
                    style: context.text.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _Where(
            hardware: entry.hardwareLabel,
            model: entry.model,
            trailing: 'c ${r.params.concurrency}',
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                r.tokensPerSecond.toStringAsFixed(1),
                style: context.text.mono.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: c.statusRunning,
                ),
              ),
              const SizedBox(width: 4),
              Text('tok/s', style: context.text.monoSmall),
              const SizedBox(width: AppSpacing.lg),
              _Metrics([
                _Metric(
                  label: 'req/s',
                  value: r.requestsPerSecond.toStringAsFixed(2),
                ),
                if (ttft != null)
                  _Metric(label: 'ttft p50', value: '${ttft.round()}ms'),
                _Metric(
                  label: 'dur',
                  value: '${r.totalSeconds.toStringAsFixed(0)}s',
                ),
              ]),
            ],
          ),
        ],
      ),
    );
  }
}

class _BenchmarkCard extends ConsumerWidget {
  const _BenchmarkCard({required this.entry, required this.selected});

  final ChatEntry entry;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final b = entry.benchmark;
    final browser = ref.read(savedBrowserProvider.notifier);

    return AppCard(
      selected: selected,
      onTap: () => tapSavedEntry(context, ref, entry),
      onSelect: () => pickSavedEntry(ref, entry),
      onDelete: () => browser.delete([entry]),
      topRight: Text(formatWhen(b.createdAt), style: context.text.smallMuted),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Leave room on the right for the top-right timestamp, which the
          // hover buttons replace.
          Padding(
            padding: const EdgeInsets.only(right: 72),
            child: Text(
              b.name,
              style: context.text.body.copyWith(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _Where(
            hardware: entry.hardwareLabel,
            model: entry.model,
            trailing: 'batch ${b.batchSize}',
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                b.aggregateTokensPerSecond.toStringAsFixed(1),
                style: context.text.mono.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: c.statusRunning,
                ),
              ),
              const SizedBox(width: 4),
              Text('tok/s agg', style: context.text.monoSmall),
              const SizedBox(width: AppSpacing.lg),
              _Metrics([
                _Metric(
                  label: 'avg',
                  value: '${b.averageTokensPerSecond.toStringAsFixed(1)} t/s',
                ),
                _Metric(label: 'ttft', value: '${b.medianTtftMs}ms'),
                _Metric(
                  label: 'elapsed',
                  value: '${(b.elapsedMs / 1000).toStringAsFixed(1)}s',
                ),
              ]),
            ],
          ),
        ],
      ),
    );
  }
}

/// A card's second line: what it ran on, the model (when known), and the
/// load ([trailing]).
class _Where extends StatelessWidget {
  const _Where({
    required this.hardware,
    required this.model,
    required this.trailing,
  });

  final String hardware;
  final String model;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Icon(AppIcons.gpu, size: 12, color: c.textFaint),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            hardware,
            style: context.text.monoSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (model.isNotEmpty) ...[
          const SizedBox(width: AppSpacing.md),
          Icon(AppIcons.model, size: 12, color: c.textFaint),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              modelLabel(model),
              style: context.text.monoSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
        const SizedBox(width: AppSpacing.md),
        Text(trailing, style: context.text.smallMuted),
      ],
    );
  }
}

/// A card's secondary metrics, right-aligned after the headline number;
/// they wrap under each other rather than overflow a narrow card.
class _Metrics extends StatelessWidget {
  const _Metrics(this.metrics);

  final List<_Metric> metrics;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.xs,
        children: metrics,
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: context.text.monoSmall.copyWith(color: c.textFaint)),
        const SizedBox(width: 5),
        Text(value, style: context.text.monoSmall),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.place, this.filtered = false});

  final SavedPlace place;
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.savedBenchmarks, size: 26, color: c.textFaint),
          const SizedBox(height: AppSpacing.md),
          Text(
            filtered
                ? 'No matching benchmarks'
                : place == SavedPlace.unsaved
                ? 'No unsaved runs'
                : 'No saved benchmarks',
            style: context.text.bodySecondary,
          ),
          const SizedBox(height: 4),
          Text(
            filtered
                ? 'Try a different search or filter.'
                : place == SavedPlace.unsaved
                ? 'A perf run you don\'t save can still be, from here.'
                : 'Run a benchmark, then Save it to keep it here — or Import '
                      '${FileDropTarget.works ? '(or drop here) ' : ''}runs '
                      'exported from ZML-Lab or a perf run file.',
            style: context.text.smallMuted,
          ),
        ],
      ),
    );
  }
}
