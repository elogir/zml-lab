import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/util/format.dart';
import '../../../core/widgets/widgets.dart';
import '../../../models/perf_report.dart';
import '../../../models/run_meta.dart';
import '../../../repositories/perf_report_repository.dart';
import '../../saved_benchmarks/application/saved_benchmarks_providers.dart'
    show perfReportsStreamProvider;
import '../../saved_benchmarks/domain/saved_entry.dart' show PerfEntry;
import '../../saved_benchmarks/domain/saved_files.dart' show perfShownMeta;
import '../../saved_benchmarks/presentation/edit_run_dialog.dart';
import '../../saved_benchmarks/presentation/run_details_summary.dart';
import '../../saved_benchmarks/presentation/save_unsaved_run.dart';
import '../domain/bench_runner.dart';
import '../domain/report_text.dart';
import '../domain/run_recorder.dart';
import 'export_run_dialog.dart';
import 'perf_report_view.dart';

/// Opens a saved perf report, or one still [unsaved], as a popup over the
/// current screen (same pattern as the saved chat-benchmark detail).
void showPerfReportDetail(
  BuildContext context,
  PerfReport report, {
  bool unsaved = false,
}) {
  Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: const Color(0xCC000000),
      barrierDismissible: true,
      barrierLabel: 'Close',
      transitionDuration: AppDurations.normal,
      pageBuilder: (context, _, _) =>
          _DetailView(report: report, unsaved: unsaved),
      transitionsBuilder: (context, anim, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: child,
      ),
    ),
  );
}

class _DetailView extends ConsumerStatefulWidget {
  const _DetailView({required this.report, required this.unsaved});

  final PerfReport report;
  final bool unsaved;

  @override
  ConsumerState<_DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends ConsumerState<_DetailView> {
  late PerfReport _report = widget.report;

  /// Until it's saved, from here or elsewhere.
  late bool _unsaved = widget.unsaved;
  String? _exportedTo;

  /// The run's recording, for reports recorded since runs are kept (older
  /// ones only have their CSV).
  late String? _runFile = runRecording(_report.id);

  /// The name and model as ZML-Lab shows them, which go over the run file's
  /// (a fresh file still has its automatic label).
  Map<String, String> get _shown => perfShownMeta(_report);

  /// Edits the details in the run file's meta.json (the report's own, for
  /// runs without a file), then keeps both in step.
  Future<void> _editDetails() async {
    final repo = ref.read(perfReportRepositoryProvider);
    final file = _runFile;
    final Map<String, Object?> meta;
    try {
      meta = file == null
          ? _report.details.toMeta()
          : withRunMetaFields(await readRunMeta(file) ?? {}, _shown);
    } catch (e) {
      if (mounted) setState(() => _exportedTo = 'could not read the run: $e');
      return;
    }
    if (!mounted) return;
    final edited = await showEditRunDialog(
      context,
      meta: meta,
      sentModel: _report.params.model,
    );
    if (edited == null || !mounted) return;
    final updated = _report.withDetails(RunDetails.fromMeta(edited));
    setState(() => _report = updated);
    if (!_unsaved) await repo.save(updated);
    if (file == null) return;
    try {
      await rewriteRunMeta(file, edited);
    } catch (e) {
      if (mounted) setState(() => _exportedTo = 'run file not updated: $e');
    }
  }

  Future<void> _save() async {
    await saveUnsavedRun(context, ref, _report);
    if (mounted) setState(() => _runFile = runRecording(_report.id));
  }

  Future<void> _exportRun() async {
    final dest = await showExportRunDialog(
      context,
      runFile: _runFile!,
      overrides: _shown,
    );
    if (dest == null) return;
    await showInFolder(dest);
    if (mounted) setState(() => _exportedTo = dest);
  }

  Future<void> _export() async {
    try {
      final dest = await exportTextFile(
        content: perfReportCsv(_report),
        name: _report.name,
      );
      await showInFolder(dest);
      if (mounted) setState(() => _exportedTo = dest);
    } catch (e) {
      if (mounted) setState(() => _exportedTo = 'export failed: $e');
    }
  }

  List<Widget> _actions() => [
    if (_unsaved)
      AppButton(
        label: 'Save report',
        icon: AppIcons.save,
        variant: AppButtonVariant.primary,
        dense: true,
        onPressed: _save,
      ),
    CopyButton(text: perfReportTable(_report), label: 'Copy results'),
    AppButton(
      label: _runFile != null ? 'Export run' : 'Export CSV',
      icon: AppIcons.download,
      dense: true,
      onPressed: _runFile != null ? _exportRun : _export,
    ),
  ];

  /// The run's name, where and when it ran, and its details.
  Widget _title(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 28,
          child: Row(
            children: [
              Flexible(
                child: Text(
                  _report.name,
                  style: context.text.bodyStrong,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppIconButton(
                icon: AppIcons.edit,
                size: 13,
                onPressed: _editDetails,
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Icon(AppIcons.machines, size: 12, color: c.textFaint),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '${_report.machineName} ${_report.portLabel}',
                style: context.text.monoSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(formatAgo(_report.createdAt), style: context.text.smallMuted),
            if (_exportedTo != null) ...[
              const SizedBox(width: AppSpacing.md),
              Flexible(
                child: Text(
                  _exportedTo!,
                  style: context.text.monoSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
        RunDetailsSummary(
          details: _report.details,
          hardware: PerfEntry(_report).hardwareLabel,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // The run may be saved, or edited elsewhere (zml-lab edit), while it's
    // open.
    ref.listen(perfReportsStreamProvider, (_, saved) {
      final now = saved.value?.firstWhereOrNull((r) => r.id == _report.id);
      if (now == null) return;
      setState(() {
        _report = now;
        _unsaved = false;
        // Saving moves it.
        _runFile = runRecording(now.id);
      });
    });
    final c = context.colors;
    final size = MediaQuery.sizeOf(context);
    final width = (size.width * 0.68).clamp(520.0, 1160.0);
    final height = (size.height * 0.8).clamp(420.0, 960.0);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width, maxHeight: height),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: AppPanel(
            color: c.surface,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final title = _title(context);
                    final close = AppIconButton(
                      icon: AppIcons.close,
                      onPressed: () => Navigator.of(context).pop(),
                    );
                    // The buttons get a line of their own rather than squeeze
                    // the run's name out.
                    if (constraints.maxWidth < 640) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.md,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: title),
                              const SizedBox(width: AppSpacing.sm),
                              close,
                            ],
                          ),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: _actions(),
                          ),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.sm,
                      children: [
                        Expanded(child: title),
                        ..._actions(),
                        close,
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                Expanded(child: PerfReportView(report: _report)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
