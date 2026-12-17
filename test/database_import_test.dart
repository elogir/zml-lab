import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/database/database.dart';
import 'package:zml_lab/models/machine.dart';
import 'package:zml_lab/models/saved_benchmark.dart';
import 'package:zml_lab/repositories/machine_repository.dart';
import 'package:zml_lab/repositories/saved_benchmark_repository.dart';

SavedBenchmark _run(String id, String name) => SavedBenchmark(
  id: id,
  name: name,
  endpoint: 'local:8000',
  prompt: 'hi',
  batchSize: 4,
  aggregateTokensPerSecond: 100,
  completed: 4,
  medianTtftMs: 100,
  elapsedMs: 2000,
  createdAt: DateTime(2026, 10, 1),
);

void main() {
  test('importing an older database adds what this one lacks', () async {
    final dir = Directory.systemTemp.createTempSync('db_import_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final oldPath = '${dir.path}/zml_lab.sqlite';

    // An older install's file: two runs, a machine and a setting, from
    // before saved runs had notes and before endpoints existed.
    final old = AppDatabase(NativeDatabase(File(oldPath)));
    final oldRuns = DriftSavedBenchmarkRepository(old);
    await oldRuns.save(_run('b-1', 'old run'));
    await oldRuns.save(_run('b-2', 'old name'));
    await DriftMachineRepository(old).upsertMachine(
      const Machine(id: 'gb300', name: 'GB300-1', address: '10.0.0.5'),
    );
    await old.customStatement(
      "INSERT INTO settings (key, value) VALUES ('themeMode', 'light')",
    );
    await old.customStatement('ALTER TABLE saved_benchmarks DROP COLUMN notes');
    await old.customStatement('DROP TABLE api_endpoints');
    await old.close();

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final runs = DriftSavedBenchmarkRepository(db);
    await runs.save(_run('b-2', 'renamed here'));

    final gained = await db.importFrom(oldPath);
    expect(gained['saved_benchmarks'], 1);
    expect(gained['machines'], 1);
    expect(gained['settings'], 1);
    expect(gained.containsKey('api_endpoints'), isFalse);
    // What was here already stays as it is.
    expect(
      {for (final b in await runs.watchBenchmarks().first) b.id: b.name},
      {'b-1': 'old run', 'b-2': 'renamed here'},
    );
    expect(
      [for (final m in await DriftMachineRepository(db).allMachines()) m.name],
      ['GB300-1'],
    );

    // Importing the same file again adds nothing.
    expect((await db.importFrom(oldPath)).values.toSet(), {0});
  });

  test('the local machine older builds made up goes, an edited one '
      'stays', () async {
    const madeUp = Machine(
      id: 'local',
      name: 'local',
      address: 'localhost',
      gpus: 'Apple Silicon (Metal)',
    );
    const added = Machine(
      id: 'm-1',
      name: 'mac',
      address: '127.0.0.1',
      gpus: 'Apple Silicon (Metal)',
    );
    final dir = Directory.systemTemp.createTempSync('db_local_test');
    addTearDown(() => dir.deleteSync(recursive: true));

    Future<List<Machine>> upgraded(String name, Machine local) async {
      final file = File('${dir.path}/$name.sqlite');
      final old = AppDatabase(NativeDatabase(file));
      await DriftMachineRepository(old).upsertMachine(local);
      await DriftMachineRepository(old).upsertMachine(added);
      await old.customStatement('PRAGMA user_version = 19');
      await old.close();
      final db = AppDatabase(NativeDatabase(file));
      final machines = await DriftMachineRepository(db).allMachines();
      await db.close();
      return machines;
    }

    expect(await upgraded('made-up', madeUp), [added]);
    final edited = madeUp.copyWith(gpus: 'M4 Max');
    expect(await upgraded('edited', edited), unorderedEquals([edited, added]));

    // Nor does it come back with an old file.
    final old = AppDatabase(NativeDatabase(File('${dir.path}/old.sqlite')));
    await DriftMachineRepository(old).upsertMachine(madeUp);
    await old.close();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect((await db.importFrom('${dir.path}/old.sqlite'))['machines'], 0);
    expect(await DriftMachineRepository(db).allMachines(), isEmpty);
  });
}
