import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../perf/domain/bench_runner.dart' show revealInFinder;
import '../../perf/domain/run_recorder.dart' show runFileExtension;
import '../application/saved_benchmarks_providers.dart';
import '../domain/saved_entry.dart';
import '../domain/saved_files.dart';

/// Exports saved runs to take to another ZML-Lab: one as its own file (a
/// perf run's `.jsonl.gz`, a chat benchmark's `.json`), several as one
/// `.zip`. Asks where, then shows the file in Finder. Import on the Saved
/// benchmarks tab reads all three back.
class ExportRunsButton extends StatefulWidget {
  const ExportRunsButton({
    super.key,
    required this.entries,
    this.label = 'Export',
    this.dense = false,
  });

  /// The runs to export; none disables the button.
  final List<SavedEntry> entries;
  final String label;
  final bool dense;

  @override
  State<ExportRunsButton> createState() => _ExportRunsButtonState();
}

class _ExportRunsButtonState extends State<ExportRunsButton> {
  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final files = await savedRunFiles(widget.entries);
      final single = files.length == 1 ? files.single : null;
      final now = DateTime.now();
      final date =
          '${now.year}-${'${now.month}'.padLeft(2, '0')}-'
          '${'${now.day}'.padLeft(2, '0')}';
      final name = single?.name ?? 'saved-benchmarks-$date.zip';
      final extension = _extensionOf(name);
      final location = await getSaveLocation(
        suggestedName: name,
        acceptedTypeGroups: [
          XTypeGroup(
            label: switch (extension) {
              '.zip' => 'Saved runs',
              '.json' => 'Saved run',
              _ => 'Perf run',
            },
            extensions: [extension.split('.').last],
          ),
        ],
        confirmButtonText: 'Export',
      );
      if (location == null) return;
      var out = location.path;
      if (!out.toLowerCase().endsWith(extension)) {
        // The save panel may keep only the last part of `.jsonl.gz`.
        out =
            '${out.replaceFirst(RegExp(r'(\.jsonl)?(\.gz)?$'), '')}'
            '$extension';
      }
      final bytes = single?.bytes ?? zipSavedFiles(files);
      await XFile.fromData(Uint8List.fromList(bytes)).saveTo(out);
      await revealInFinder(out);
    } catch (e) {
      if (mounted) await _showFailed(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppButton(
    label: _busy ? 'Exporting' : widget.label,
    icon: AppIcons.download,
    dense: widget.dense,
    onPressed: _busy || widget.entries.isEmpty ? null : _export,
  );
}

String _extensionOf(String name) => name.endsWith(runFileExtension)
    ? runFileExtension
    : name.substring(name.lastIndexOf('.'));

Future<void> _showFailed(BuildContext context, Object error) =>
    showAppDialog<void>(
      context,
      (context) => AppDialogFrame(
        icon: AppIcons.warning,
        title: 'Export failed',
        body: Text(
          '$error'.replaceFirst(RegExp(r'^\w*(Exception|Error): '), ''),
          style: context.text.small.copyWith(
            color: context.colors.statusFailed,
          ),
        ),
        actions: [
          AppButton(
            label: 'OK',
            variant: AppButtonVariant.primary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
