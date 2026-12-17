import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show DefaultMaterialLocalizations;
import 'package:zml_lab/core/theme/app_theme.dart';
import 'package:zml_lab/features/perf/application/perf_controller.dart';
import 'package:zml_lab/features/perf/presentation/perf_view.dart';
import 'package:zml_lab/features/saved_benchmarks/application/saved_benchmarks_providers.dart';
import 'package:zml_lab/models/perf_report.dart';
import 'package:zml_lab/repositories/settings_repository.dart';

import 'fixtures/memory_settings.dart';
import 'fixtures/saved_runs.dart';

/// A finished run, not saved.
class _Done extends PerfController {
  @override
  PerfRun build(String jobId) =>
      PerfRun(phase: PerfPhase.done, report: perfReport('p-1'));
}

void main() {
  testWidgets('a run saved from elsewhere isn\'t offered to be saved', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final saved = StreamController<List<PerfReport>>();
    addTearDown(saved.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          perfControllerProvider('j').overrideWith(_Done.new),
          perfReportsStreamProvider.overrideWith((ref) => saved.stream),
          settingsRepositoryProvider.overrideWithValue(MemorySettings()),
        ],
        child: WidgetsApp(
          color: const Color(0xFF000000),
          localizationsDelegates: const [
            DefaultMaterialLocalizations.delegate,
            DefaultWidgetsLocalizations.delegate,
          ],
          pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, _, _) => builder(context),
          ),
          builder: (context, child) =>
              AppTheme(colors: AppColors.dark, child: child!),
          home: const PerfView(
            jobId: 'j',
            host: '127.0.0.1',
            port: 8000,
            jobName: 'job',
            jobDescription: '',
            machineName: 'local',
          ),
        ),
      ),
    );
    saved.add([perfReport('another')]);
    await tester.pump();
    await tester.pump();
    expect(find.text('Save report'), findsOneWidget);

    // `zml-lab save`, or the unsaved runs in Saved benchmarks.
    saved.add([perfReport('another'), perfReport('p-1')]);
    await tester.pump();
    await tester.pump();
    expect(find.text('Save report'), findsNothing);
    expect(find.text('saved'), findsOneWidget);
  });
}
