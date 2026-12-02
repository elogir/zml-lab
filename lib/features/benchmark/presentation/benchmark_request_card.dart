import 'package:flutter/widgets.dart';

import '../../../core/execution/benchmark_audio.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/util/markdown_tail.dart';
import '../../../core/widgets/widgets.dart';
import '../../../models/benchmark.dart';
import 'reasoning_view.dart';

Color benchmarkStatusColor(BenchmarkRequestStatus status, AppColors c) =>
    switch (status) {
      BenchmarkRequestStatus.queued => c.textMuted,
      BenchmarkRequestStatus.streaming => c.statusStarting,
      BenchmarkRequestStatus.done => c.statusRunning,
      BenchmarkRequestStatus.failed => c.statusFailed,
    };

class BenchmarkResponseText extends StatelessWidget {
  const BenchmarkResponseText(
    this.text, {
    super.key,
    required this.mode,
    required this.style,
  });

  final String text;
  final BenchmarkMode mode;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => mode.usesAudio
      ? Text(text, style: style)
      : AppMarkdown(text, style: style);
}

/// One streaming request in the benchmark grid.
class BenchmarkRequestCard extends StatelessWidget {
  const BenchmarkRequestCard({
    super.key,
    required this.request,
    this.mode = BenchmarkMode.text,
    this.onExpand,
  });

  final BenchmarkRequest request;
  final BenchmarkMode mode;
  final VoidCallback? onExpand;

  /// How much of the reply the card renders — comfortably more than fits.
  static const _previewChars = 800;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dot = benchmarkStatusColor(request.status, c);

    // The whole card is the affordance: it highlights on hover and opens the
    // fullscreen focus view on tap (no separate expand button).
    return AppCard(
      onTap: onExpand,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                request.index.toString().padLeft(2, '0'),
                style: context.text.monoSmall.copyWith(color: c.textSecondary),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                !mode.streamsText &&
                        request.status == BenchmarkRequestStatus.streaming
                    ? 'running'
                    : request.status.label,
                style: context.text.small.copyWith(color: dot),
              ),
              if (request.truncated) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '· truncated',
                  style: context.text.small.copyWith(color: c.statusStarting),
                ),
              ],
              if (mode.streamsText || request.tokensPerSecond > 0) ...[
                const Spacer(),
                Text(
                  request.tokensPerSecond > 0
                      ? request.tokensPerSecond.toStringAsFixed(1)
                      : '—',
                  style: context.text.mono.copyWith(
                    fontWeight: FontWeight.w600,
                    color: c.statusRunning,
                  ),
                ),
                const SizedBox(width: 3),
                Text('t/s', style: context.text.monoSmall),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: ClipRect(
              child: request.status == BenchmarkRequestStatus.failed
                  // A failed request shows why, not its (usually empty) text.
                  ? SingleChildScrollView(
                      child: Text(
                        request.error ?? 'request failed',
                        style: context.text.monoSmall.copyWith(
                          color: c.statusFailed,
                          height: 1.5,
                        ),
                      ),
                    )
                  : request.text.isEmpty && request.reasoning.isEmpty
                  ? Text(
                      '…',
                      style: context.text.monoSmall.copyWith(
                        color: c.textSecondary,
                        height: 1.5,
                      ),
                    )
                  // Rendered markdown, cropped to the card. The scroll view is
                  // reversed and pinned (never user-scrollable), so overflowing
                  // content slides up and the newest streamed text stays in
                  // view; the min-height box keeps a short reply top-aligned
                  // (a reversed viewport would otherwise bottom-align it).
                  // Only the tail is rendered — the card shows a few lines,
                  // and parsing whole long replies every frame across a big
                  // batch froze the app. The full text is in the focus view.
                  : LayoutBuilder(
                      builder: (context, cons) => SingleChildScrollView(
                        reverse: true,
                        physics: const NeverScrollableScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: cons.maxHeight,
                          ),
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Thinking sits above the answer, so once the
                                // answer fills the card it's out of view.
                                if (request.reasoning.isNotEmpty &&
                                    request.text.length < _previewChars)
                                  ReasoningView(
                                    markdownTail(
                                      request.reasoning,
                                      maxChars: _previewChars,
                                    ),
                                    dense: true,
                                  ),
                                BenchmarkResponseText(
                                  markdownTail(
                                    request.text,
                                    maxChars: _previewChars,
                                  ),
                                  mode: mode,
                                  style: context.text.small.copyWith(
                                    color: c.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              if (mode.streamsText) ...[
                _Metric(label: 'ttft', value: _ms(request.ttftMs)),
                const SizedBox(width: AppSpacing.lg),
                _Metric(label: 'tok', value: '${request.tokens}'),
                const SizedBox(width: AppSpacing.lg),
              ],
              _Metric(label: 'lat', value: _ms(request.latencyMs)),
            ],
          ),
        ],
      ),
    );
  }

  String _ms(int? v) => v == null ? '—' : '${v}ms';
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Text(label, style: context.text.monoSmall.copyWith(color: c.textFaint)),
        const SizedBox(width: 5),
        Text(value, style: context.text.monoSmall),
      ],
    );
  }
}
