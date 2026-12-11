import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/features/saved_benchmarks/domain/saved_entry.dart';
import 'package:zml_lab/features/saved_benchmarks/presentation/compare_charts.dart';
import 'package:zml_lab/models/benchmark.dart';
import 'package:zml_lab/models/perf_report.dart';

import 'fixtures/saved_runs.dart';

void main() {
  test('perf runs: the charts they have data for, a series per run', () {
    final charts = compareCharts([
      PerfEntry(perfReport('a', tps: 1000, ttftP50: 400)),
      // No TTFT row.
      PerfEntry(perfReport('b', tps: 500)),
    ]);
    // No ITL or latency rows, empty histograms, nothing waiting: left out.
    expect(
      [for (final c in charts) c.title],
      ['Throughput', 'Requests in flight', 'TTFT percentiles'],
    );

    final throughput = charts[0];
    expect(throughput.series, hasLength(2));
    expect(throughput.series[0].first, (0.0, 1000.0));
    expect(throughput.series[1].last, (30.0, 500.0));
    expect(throughput.drawn, [0, 1]);

    final ttft = charts[2];
    expect(ttft.categories, ['p50', 'p75', 'p90', 'p95', 'p99', 'p99.9']);
    expect(ttft.series[0], [for (var i = 0; i < 6; i++) (i.toDouble(), 400.0)]);
    // The run without the row draws nothing, and keeps its place (its color).
    expect(ttft.series[1], isEmpty);
    expect(ttft.drawn, [0]);
  });

  test('a histogram reads as a cumulative share, its overflow bucket out', () {
    const h = PerfHistogram(binWidthMs: 10, binStartMs: 100, counts: [1, 2, 1]);
    expect(cumulativeShare(h), [(100.0, 0.0), (110.0, 25.0), (120.0, 75.0)]);
    expect(
      cumulativeShare(
        const PerfHistogram(binWidthMs: 1, binStartMs: 0, counts: []),
      ),
      isEmpty,
    );
  });

  test('chat runs: over time, and by request across the batch', () {
    BenchmarkRequest request(int i, double tps, int? ttft) => BenchmarkRequest(
      index: i,
      status: BenchmarkRequestStatus.done,
      tokens: 100,
      tokensPerSecond: tps,
      ttftMs: ttft,
      latencyMs: ttft == null ? null : ttft * 10,
    );
    final sampled = chatBenchmark('sampled').copyWith(
      samples: const [
        BenchmarkSample(elapsedMs: 0, tps: 0, avgTps: 0, tokens: 0),
        BenchmarkSample(elapsedMs: 1000, tps: 80, avgTps: 40, tokens: 80),
        BenchmarkSample(elapsedMs: 2000, tps: 90, avgTps: 45, tokens: 170),
      ],
      requests: [
        request(0, 50, 300),
        request(1, 30, 100),
        // Failed before a first token: no speed, no TTFT.
        request(2, 0, null),
        request(3, 40, 200),
      ],
    );
    // Saved before sampling; one request.
    final single = chatBenchmark(
      'single',
    ).copyWith(requests: [request(0, 60, 150)]);

    final charts = compareCharts([ChatEntry(sampled), ChatEntry(single)]);
    expect(
      [for (final c in charts) c.title],
      [
        'Aggregate throughput',
        'Average per request',
        'Tokens generated',
        'Speed by request',
        'TTFT by request',
        'Latency by request',
      ],
    );
    expect(charts[2].series[0].last, (2.0, 170.0));
    expect(charts[0].drawn, [0]);

    // Sorted, spread over the batch; a lone request sits mid-axis.
    final speed = charts[3];
    expect(speed.series[0], [(0.0, 30.0), (50.0, 40.0), (100.0, 50.0)]);
    expect(speed.series[1], [(50.0, 60.0)]);
    expect(speed.markers, isTrue);
    expect(speed.drawn, [0, 1]);
    expect(charts[4].series[0], [(0.0, 100.0), (50.0, 200.0), (100.0, 300.0)]);
  });

  test('runs that saved nothing to plot have no charts', () {
    expect(
      compareCharts([
        ChatEntry(chatBenchmark('a')),
        ChatEntry(chatBenchmark('b')),
      ]),
      isEmpty,
    );
  });
}
