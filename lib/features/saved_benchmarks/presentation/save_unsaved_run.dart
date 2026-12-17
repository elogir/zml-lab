import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/perf_report.dart';
import '../application/saved_benchmarks_providers.dart';
import 'save_run_dialog.dart';

/// Asks what to call the unsaved run [report] and for its notes, then moves
/// it among the saved ones.
Future<void> saveUnsavedRun(
  BuildContext context,
  WidgetRef ref,
  PerfReport report,
) async {
  final browser = ref.read(savedBrowserProvider.notifier);
  final saved = await showSaveRunDialog(
    context,
    title: 'Save perf report',
    defaultName: report.name,
    defaultNotes: report.notes,
  );
  if (saved == null) return;
  await browser.saveUnsaved(report, name: saved.name, notes: saved.notes);
}
