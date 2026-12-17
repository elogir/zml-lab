import 'run_recorder_types.dart';

/// A run as its file has it, request by request: what an analysis reads,
/// where a report only needs the events in order. Times are in µs since the
/// run's first request was sent.
class RunTrace {
  const RunTrace({
    required this.meta,
    required this.requests,
    required this.chips,
  });

  /// A trace of a run file's lines (docs/perf-run-format.md), [meta] apart.
  factory RunTrace.fromLines(
    Map<String, Object?> meta,
    Iterable<Map<String, Object?>> lines,
  ) {
    int at(Object? us) => (us! as num).toInt();
    List<int> ints(Object? list) => [
      for (final v in list as List? ?? const []) (v as num).toInt(),
    ];
    final requests = <Map<String, Object?>>[];
    final chips = <Map<String, Object?>>[];
    for (final line in lines) {
      switch (line['type']) {
        case 'request':
          requests.add(line);
        case 'chip':
          chips.add(line);
      }
    }
    if (requests.isEmpty) {
      return RunTrace(meta: meta, requests: const [], chips: const []);
    }
    final start = requests
        .map((r) => at(r['sent_us']))
        .reduce((a, b) => a < b ? a : b);
    var end = start;
    for (final r in requests) {
      for (final t in [
        r['sent_us'],
        r['end_us'],
        (r['chunk_us'] as List?)?.lastOrNull,
      ]) {
        if (t != null && at(t) > end) end = at(t);
      }
    }
    return RunTrace(
      meta: meta,
      requests: [
        for (final r in requests)
          () {
            final chunks = ints(r['chunk_us']);
            final answer = ints(r['answer_chars']);
            final reasoning = ints(r['reasoning_chars']);
            if (answer.length != chunks.length ||
                reasoning.length != chunks.length) {
              throw FormatException(
                'request ${r['id']}: its chunk lists differ in length',
              );
            }
            final sent = at(r['sent_us']) - start;
            return TraceRequest(
              id: '${r['id']}',
              conversation: '${r['conversation'] ?? r['id']}',
              turn: (r['turn'] as num?)?.toInt() ?? 0,
              sent: sent,
              tokens: [
                for (final (i, c) in chunks.indexed)
                  if (answer[i] + reasoning[i] > 0) c - start,
              ],
              over: [
                sent,
                if (chunks.isNotEmpty) chunks.last - start,
                if (r['end_us'] != null) at(r['end_us']) - start,
                // Nothing of it came: it was waiting to the end.
                if (chunks.isEmpty && r['end_us'] == null) end - start,
              ].reduce((a, b) => a > b ? a : b),
              ended: r['end_us'] != null,
              promptTokens: switch (r['input_tokens']) {
                final num n when n > 0 => n.toInt(),
                _ => null,
              },
              answerChars: answer.fold(0, (a, b) => a + b),
              reasoningChars: reasoning.fold(0, (a, b) => a + b),
              error: r['error'] as String?,
            );
          }(),
      ]..sort((a, b) => a.sent.compareTo(b.sent)),
      chips: [
        for (final c in chips)
          (at: at(c['t_us']) - start, reading: ChipReading.fromRunLine(c)),
      ],
    );
  }

  final Map<String, Object?> meta;

  /// In the order they were sent.
  final List<TraceRequest> requests;
  final List<({int at, ChipReading reading})> chips;
}

/// One request of a [RunTrace].
class TraceRequest {
  const TraceRequest({
    required this.id,
    required this.conversation,
    required this.turn,
    required this.sent,
    required this.tokens,
    required this.over,
    required this.ended,
    this.promptTokens,
    this.answerChars = 0,
    this.reasoningChars = 0,
    this.error,
  });

  final String id;
  final String conversation;
  final int turn;
  final int sent;

  /// When each chunk with text arrived, answer or reasoning: a token, as the
  /// run's statistics count them.
  final List<int> tokens;

  /// Its end; when the run was over first, its last chunk, or the run's end
  /// if it was still waiting for one.
  final int over;

  /// Whether its response ended, rather than being cut off by the run's end.
  final bool ended;

  /// The server's count, which comes with a response's end; null without.
  final int? promptTokens;
  final int answerChars;
  final int reasoningChars;
  final String? error;

  int? get first => tokens.isEmpty ? null : tokens.first;
  int? get last => tokens.isEmpty ? null : tokens.last;

  /// When it stopped waiting for a first token, with one or without.
  int get waited => first ?? over;

  bool get failed => error != null && error!.isNotEmpty;
}
