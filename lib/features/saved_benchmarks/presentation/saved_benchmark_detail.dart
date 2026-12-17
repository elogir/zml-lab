import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/util/format.dart';
import '../../../core/util/snapshot.dart';
import '../../../core/widgets/widgets.dart';
import '../../../models/benchmark.dart';
import '../../../models/run_meta.dart';
import '../../../models/saved_benchmark.dart';
import '../../../repositories/saved_benchmark_repository.dart';
import '../../benchmark/domain/result_template.dart';
import '../../benchmark/presentation/benchmark_charts.dart';
import '../../benchmark/presentation/benchmark_request_card.dart';
import '../../benchmark/presentation/reasoning_view.dart';
import '../../settings/application/settings_controller.dart';
import '../application/saved_benchmarks_providers.dart'
    show savedBenchmarksStreamProvider;
import '../domain/saved_entry.dart';
import 'edit_run_dialog.dart';
import 'export_runs_button.dart';
import 'run_details_summary.dart';
import 'run_notes.dart';

/// Opens a saved benchmark: its headline stats, the prompt, and every saved
/// response.
Future<void> showSavedBenchmarkDetail(
  BuildContext context,
  SavedBenchmark benchmark,
) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: const Color(0xCC000000),
      barrierDismissible: true,
      barrierLabel: 'Close',
      transitionDuration: AppDurations.normal,
      pageBuilder: (context, _, _) => _DetailView(benchmark: benchmark),
      transitionsBuilder: (context, anim, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: child,
      ),
    ),
  );
}

class _DetailView extends ConsumerStatefulWidget {
  const _DetailView({required this.benchmark});

  final SavedBenchmark benchmark;

  @override
  ConsumerState<_DetailView> createState() => _DetailViewState();
}

enum _DetailTab { responses, charts }

class _DetailViewState extends ConsumerState<_DetailView> {
  late SavedBenchmark _b = widget.benchmark;
  _DetailTab _tab = _DetailTab.responses;

  /// Around the charts, for Copy graphs' picture of them.
  final _chartsKey = GlobalKey(debugLabel: 'saved benchmark charts');

  /// What's shown and the switch between the two, with the Charts view's
  /// Copy graphs.
  Widget _tabs(SavedBenchmark b) {
    final c = context.colors;
    return Row(
      children: [
        SectionLabel(_tab == _DetailTab.charts ? 'Charts' : 'Responses'),
        if (_tab == _DetailTab.responses) ...[
          const SizedBox(width: AppSpacing.sm),
          Text('${b.requests.length}', style: context.text.smallMuted),
        ],
        const Spacer(),
        // Only offer the charts tab when there's a time-series to plot
        // (older saved runs predate sampling).
        if (b.samples.length >= 2) ...[
          if (_tab == _DetailTab.charts) ...[
            CopyImageButton(
              label: 'Copy graphs',
              pngBuilder: () =>
                  snapshotPng([_chartsKey], background: c.surface),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          SegmentedControl<_DetailTab>(
            value: _tab,
            onChanged: (v) => setState(() => _tab = v),
            options: const [
              SegmentOption(
                value: _DetailTab.responses,
                label: 'Responses',
                icon: AppIcons.grid,
              ),
              SegmentOption(
                value: _DetailTab.charts,
                label: 'Charts',
                icon: AppIcons.chart,
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _editDetails() async {
    final b = _b;
    final repo = ref.read(savedBenchmarkRepositoryProvider);
    final edited = await showEditRunDialog(
      context,
      meta: b.details.toMeta(),
      sentModel: b.model ?? '',
    );
    if (edited == null || !mounted) return;
    final updated = b.withDetails(RunDetails.fromMeta(edited));
    setState(() => _b = updated);
    await repo.save(updated);
  }

  @override
  Widget build(BuildContext context) {
    // The run may be edited elsewhere while it's open (zml-lab edit).
    ref.listen(savedBenchmarksStreamProvider, (_, saved) {
      final now = saved.value?.firstWhereOrNull((b) => b.id == _b.id);
      if (now != null) setState(() => _b = now);
    });
    final c = context.colors;
    final b = _b;

    // As large as a saved perf report's popup.
    final size = MediaQuery.sizeOf(context);
    final width = (size.width * 0.68).clamp(520.0, 1160.0);
    final height = (size.height * 0.8).clamp(420.0, 960.0);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width, maxHeight: height),
          child: AppPanel(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: 28,
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    b.name,
                                    style: context.text.bodyStrong,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                AppIconButton(
                                  icon: AppIcons.edit,
                                  size: 13,
                                  onPressed: _editDetails,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(AppIcons.gpu, size: 12, color: c.textFaint),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  ChatEntry(b).hardwareLabel,
                                  style: context.text.monoSmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Text(
                                formatAgo(b.createdAt),
                                style: context.text.smallMuted,
                              ),
                            ],
                          ),
                          RunDetailsSummary(details: b.details),
                        ],
                      ),
                    ),
                    if (!kIsWeb) ...[
                      ExportRunsButton(entries: [ChatEntry(b)], dense: true),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    AppIconButton(
                      icon: AppIcons.close,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                // Everything under the title scrolls as one: the numbers and
                // a long prompt make way for the responses or the charts,
                // whose switch stays in reach at the top.
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Stats(
                              benchmark: b,
                              copyText: renderResult(
                                ref.watch(
                                  settingsControllerProvider.select(
                                    (s) => s.benchCopyTemplate,
                                  ),
                                ),
                                BenchmarkResult.fromSaved(b),
                              ),
                            ),
                            if (b.notes.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.lg),
                              RunNotes(b.notes),
                            ],
                            const SizedBox(height: AppSpacing.lg),
                            _Prompt(b.prompt),
                            const SizedBox(height: AppSpacing.lg),
                          ],
                        ),
                      ),
                      PinnedHeaderSliver(
                        // Opaque: the content scrolls under it.
                        child: ColoredBox(
                          color: c.surface,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: _tabs(b),
                          ),
                        ),
                      ),
                      if (_tab == _DetailTab.charts)
                        SliverToBoxAdapter(
                          child: BenchmarkCharts(
                            samples: b.samples,
                            scrolls: false,
                            snapshotKey: _chartsKey,
                          ),
                        )
                      else if (b.requests.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Text(
                              'No responses saved',
                              style: context.text.smallMuted,
                            ),
                          ),
                        )
                      else
                        // Previews aren't selectable — click one to expand
                        // it; selection lives in the popup with the full
                        // text.
                        SliverList.separated(
                          itemCount: b.requests.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (context, i) =>
                              _Response(request: b.requests[i]),
                        ),
                    ],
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

/// The prompt the batch was sent, whole and selectable.
class _Prompt extends StatelessWidget {
  const _Prompt(this.prompt);

  final String prompt;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppPanel(
      color: c.surfaceMuted,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: AppSelectionArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '>',
              style: context.text.monoSmall.copyWith(color: c.statusRunning),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                prompt,
                style: context.text.mono.copyWith(
                  color: c.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.benchmark, required this.copyText});

  final SavedBenchmark benchmark;

  /// The run rendered through the user's copy template.
  final String copyText;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final b = benchmark;
    return AppPanel(
      color: c.surfaceMuted,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            // Wraps into aligned columns rather than clipping on a narrow
            // window (the popup shrinks with it).
            child: StatGrid(
              children: [
                _Stat(
                  label: 'AGGREGATE',
                  value: b.aggregateTokensPerSecond.toStringAsFixed(1),
                  unit: 'tok/s',
                ),
                _Stat(
                  label: 'AVG / REQ',
                  value: b.averageTokensPerSecond.toStringAsFixed(1),
                  unit: 'tok/s',
                ),
                _Stat(label: 'BATCH', value: '${b.batchSize}', unit: ''),
                _Stat(
                  label: 'COMPLETED',
                  value: '${b.completed}',
                  unit: '/${b.batchSize}',
                ),
                _Stat(
                  label: 'MEDIAN TTFT',
                  value: '${b.medianTtftMs}',
                  unit: 'ms',
                ),
                _Stat(
                  label: 'ELAPSED',
                  value: (b.elapsedMs / 1000).toStringAsFixed(1),
                  unit: 's',
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          CopyButton(text: copyText, label: 'Copy results'),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.unit});

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.columnHeader),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: context.text.mono.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(unit, style: context.text.monoSmall),
            ],
          ],
        ),
      ],
    );
  }
}

class _Response extends StatelessWidget {
  const _Response({required this.request});

  final BenchmarkRequest request;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final r = request;
    return AppCard(
      onTap: () => _showResponsePopup(context, r),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ResponseHeader(request: r),
          const SizedBox(height: AppSpacing.sm),
          if (r.status == BenchmarkRequestStatus.failed && r.error != null)
            Text(
              r.error!,
              style: context.text.monoSmall.copyWith(
                color: c.statusFailed,
                height: 1.5,
              ),
            )
          else if (r.text.isEmpty && r.reasoning.isEmpty)
            Text(
              '—',
              style: context.text.monoSmall.copyWith(
                color: c.textSecondary,
                height: 1.5,
              ),
            )
          else
            // Capped preview — a long response crops here; clicking the card
            // opens the full text in a popup stacked over this one.
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: ClipRect(
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (r.reasoning.isNotEmpty)
                        ReasoningView(r.reasoning, dense: true),
                      if (r.text.isNotEmpty)
                        AppMarkdown(
                          r.text,
                          style: context.text.small.copyWith(
                            color: c.textSecondary,
                            height: 1.5,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          _ResponseMetrics(request: r),
        ],
      ),
    );
  }
}

/// Status dot + index on the left, tok/s reading on the right.
class _ResponseHeader extends StatelessWidget {
  const _ResponseHeader({required this.request});

  final BenchmarkRequest request;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final r = request;
    final dot = benchmarkStatusColor(r.status, c);
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          r.index.toString().padLeft(2, '0'),
          style: context.text.monoSmall.copyWith(color: c.textSecondary),
        ),
        if (r.truncated) ...[
          const SizedBox(width: AppSpacing.sm),
          Text(
            '· truncated',
            style: context.text.small.copyWith(color: c.statusStarting),
          ),
        ],
        const Spacer(),
        Text(
          r.tokensPerSecond.toStringAsFixed(1),
          style: context.text.mono.copyWith(
            fontWeight: FontWeight.w600,
            color: c.statusRunning,
          ),
        ),
        const SizedBox(width: 3),
        Text('t/s', style: context.text.monoSmall),
      ],
    );
  }
}

class _ResponseMetrics extends StatelessWidget {
  const _ResponseMetrics({required this.request});

  final BenchmarkRequest request;

  String _ms(int? v) => v == null ? '—' : '${v}ms';

  @override
  Widget build(BuildContext context) {
    final r = request;
    return Row(
      children: [
        _metric(context, 'ttft', _ms(r.ttftMs)),
        const SizedBox(width: AppSpacing.lg),
        _metric(context, 'tok', '${r.tokens}'),
        const SizedBox(width: AppSpacing.lg),
        _metric(context, 'lat', _ms(r.latencyMs)),
      ],
    );
  }

  Widget _metric(BuildContext context, String label, String value) {
    final c = context.colors;
    return Row(
      children: [
        Text(label, style: context.text.monoSmall.copyWith(color: c.textFaint)),
        const SizedBox(width: 5),
        Text(value, style: context.text.monoSmall),
      ],
    );
  }
}

/// The full response, stacked in its own popup over the detail view.
void _showResponsePopup(BuildContext context, BenchmarkRequest request) {
  Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: const Color(0x99000000),
      barrierLabel: 'Close',
      transitionDuration: AppDurations.normal,
      pageBuilder: (context, _, _) => _ResponsePopup(request: request),
      transitionsBuilder: (context, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween(begin: 0.97, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

class _ResponsePopup extends StatelessWidget {
  const _ResponsePopup({required this.request});

  final BenchmarkRequest request;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final r = request;
    final size = MediaQuery.sizeOf(context);
    final height = (size.height * 0.7).clamp(360.0, 860.0);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 720, maxHeight: height),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: AppPanel(
            color: c.surface,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: _ResponseHeader(request: r)),
                    const SizedBox(width: AppSpacing.md),
                    CopyButton(text: r.text),
                    const SizedBox(width: AppSpacing.sm),
                    AppIconButton(
                      icon: AppIcons.close,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Flexible(
                  child: AppPanel(
                    color: c.surfaceMuted,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: AppSelectionArea(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (r.reasoning.isNotEmpty)
                              ReasoningView(r.reasoning),
                            AppMarkdown(
                              r.text.isEmpty && r.reasoning.isEmpty
                                  ? '—'
                                  : r.text,
                              style: context.text.small.copyWith(
                                color: c.textSecondary,
                                height: 1.55,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _ResponseMetrics(request: r),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
