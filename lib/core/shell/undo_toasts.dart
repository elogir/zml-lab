import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/undo_queue.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

/// The deletes that can still be undone ([UndoQueue]), one toast each in
/// the screen's bottom right corner — clear of the Saved tab's selection
/// bar, which sits bottom centre.
class UndoToasts extends ConsumerWidget {
  const UndoToasts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(undoQueueProvider);
    // Not over the Benchmark tab: a layer painted over an embedded web tab
    // freezes it, and nothing is deleted from there.
    if (pending.isEmpty || GoRouterState.of(context).uri.path == '/') {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, p) in pending.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _UndoToast(key: ValueKey(p.id), pending: p),
          ],
        ],
      ),
    );
  }
}

class _UndoToast extends ConsumerWidget {
  const _UndoToast({super.key, required this.pending});

  final PendingUndo pending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final queue = ref.read(undoQueueProvider.notifier);
    final p = pending;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppDurations.normal,
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - t)),
          child: child,
        ),
      ),
      // The window stays open while the pointer is on the toast: it can't
      // close under a click on Undo.
      child: MouseRegion(
        onEnter: (_) => queue.hold(p.id),
        onExit: (_) => queue.release(p.id),
        child: AppPanel(
          border: Border.all(color: c.borderStrong),
          radius: AppRadius.mdAll,
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.sm,
                    AppSpacing.sm - 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.delete, size: 13, color: c.textMuted),
                      const SizedBox(width: AppSpacing.sm),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: Text(
                          p.label,
                          style: context.text.body,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      AppButton(
                        label: 'Undo',
                        icon: AppIcons.undo,
                        variant: AppButtonVariant.primary,
                        dense: true,
                        onPressed: () => queue.undo(p.id),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      AppIconButton(
                        icon: AppIcons.close,
                        size: 14,
                        onPressed: () => queue.dismiss(p.id),
                      ),
                    ],
                  ),
                ),
                _Countdown(expiresAt: p.expiresAt, color: c.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The time left to undo, as a line running out; full while held.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.expiresAt, required this.color});

  final DateTime? expiresAt;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget line(double fraction) => Align(
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: fraction.clamp(0.0, 1.0),
        child: Container(height: 2, color: color),
      ),
    );
    final at = expiresAt;
    if (at == null) return line(1);
    final left = at.difference(DateTime.now());
    if (left <= Duration.zero) return line(0);
    return TweenAnimationBuilder<double>(
      // A new window (after a hold) runs from the start.
      key: ValueKey(at),
      tween: Tween(
        begin: left.inMilliseconds / undoWindow.inMilliseconds,
        end: 0,
      ),
      duration: left,
      builder: (context, f, _) => line(f),
    );
  }
}
