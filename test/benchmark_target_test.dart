import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/features/perf/application/benchmark_target.dart';
import 'package:zml_lab/models/machine.dart';

void main() {
  const local = Machine(
    id: 'local',
    name: 'local',
    address: 'localhost',
    gpus: 'Apple Silicon (Metal)',
  );
  const box = Machine(id: 'g', name: 'GB300', address: 'gb300', gpus: 'GB300');
  Map<String, Machine> saved(List<Machine> all) => {
    for (final m in all) m.id: m,
  };

  test('a typed address is the saved machine that has it', () {
    Machine? at(String host) =>
        BenchmarkTarget(hostText: host).machineIn(saved(const [box, local]));
    for (final host in [
      '127.0.0.1',
      '0.0.0.0',
      'localhost',
      'http://0.0.0.0:8000/v1',
    ]) {
      expect(at(host), local, reason: host);
    }
    expect(at('GB300'), box);
    expect(at('10.0.0.9'), isNull);
  });

  test('and nothing when no saved machine has it', () {
    for (final host in ['127.0.0.1', '0.0.0.0']) {
      final target = BenchmarkTarget(hostText: host);
      expect(target.machineIn(saved(const [box])), isNull, reason: host);
    }
  });

  test('a picked machine wins over the address', () {
    const twin = Machine(id: 't', name: 'twin', address: '127.0.0.1');
    const target = BenchmarkTarget(machineId: 't');
    expect(target.machineIn(saved(const [local, twin])), twin);
  });
}
