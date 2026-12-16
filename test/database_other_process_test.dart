// A run the zml-lab command saves while the app is open: the app's streams
// emit it, though it was written on another connection.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/database/database.dart';
import 'package:zml_lab/repositories/perf_report_repository.dart';

import 'fixtures/saved_runs.dart';

void main() {
  test('what another connection saves shows up', () async {
    final tmp = Directory.systemTemp.createTempSync('two-connections');
    final file = File('${tmp.path}/zml_lab.sqlite');
    // Two on one file is the point here.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final app = AppDatabase(NativeDatabase(file));
    final command = AppDatabase(NativeDatabase(file));
    final emitted = StreamController<List<String>>();
    final sub = DriftPerfReportRepository(app)
        .watchReports()
        .listen((reports) => emitted.add([for (final r in reports) r.name]));
    final watch = app.watchOtherProcesses(
      every: const Duration(milliseconds: 20),
    );
    try {
      final names = StreamIterator(emitted.stream);
      await names.moveNext();
      expect(names.current, isEmpty);
      // Long enough for a look at how things are.
      await Future<void>.delayed(const Duration(milliseconds: 100));

      await DriftPerfReportRepository(command).save(perfReport('from a shell'));
      await names.moveNext().timeout(const Duration(seconds: 5));
      expect(names.current, ['from a shell']);
    } finally {
      watch.cancel();
      await sub.cancel();
      await app.close();
      await command.close();
      tmp.deleteSync(recursive: true);
    }
  });
}
