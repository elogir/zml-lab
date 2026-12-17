import 'package:flutter/widgets.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/run_meta.dart';

/// Under a saved run's title and hardware, the other details typed for it:
/// server version and commit, tags. Nothing when there are none. Its notes
/// are with its numbers (`RunNotes`).
class RunDetailsSummary extends StatelessWidget {
  const RunDetailsSummary({super.key, required this.details});

  final RunDetails details;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = details;
    final server = [
      if (d.serverVersion.isNotEmpty) d.serverVersion,
      if (d.serverCommit.isNotEmpty) '@ ${d.serverCommit}',
    ].join(' ');
    final line = [
      if (server.isNotEmpty) server,
      if (d.tags.isNotEmpty) d.tags.map((t) => '#$t').join(' '),
    ].join('  ·  ');
    if (line.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        line,
        style: context.text.monoSmall.copyWith(color: c.textMuted),
      ),
    );
  }
}
