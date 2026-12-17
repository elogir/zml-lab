import 'package:flutter/widgets.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';

/// A run's notes, its server's launch command most often: monospace, wrapped
/// and selectable, with a button that copies them as typed. It opens on their
/// first [_folded] lines, fading out, the rest a click away: what's below
/// them then shows, and that there's more to scroll to.
class RunNotes extends StatefulWidget {
  const RunNotes(this.notes, {super.key, this.picture = false});

  final String notes;

  /// For a picture: all of them, and no buttons.
  final bool picture;

  static const _folded = 4;

  @override
  State<RunNotes> createState() => _RunNotesState();
}

class _RunNotesState extends State<RunNotes> {
  bool _whole = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = context.text.mono.copyWith(
      color: c.textSecondary,
      height: 1.5,
    );
    return AppPanel(
      color: c.surfaceMuted,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final lines = TextPainter(
            text: TextSpan(text: widget.notes, style: style),
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(context),
          )..layout(maxWidth: constraints.maxWidth);
          final count = lines.computeLineMetrics().length;
          lines.dispose();
          final long = !widget.picture && count > RunNotes._folded;
          final folded = long && !_whole;
          final text = Text(
            widget.notes,
            style: style,
            maxLines: folded ? RunNotes._folded : null,
            overflow: folded ? TextOverflow.clip : null,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const SectionLabel('Notes'),
                  const Spacer(),
                  if (long) ...[
                    AppButton(
                      label: _whole ? 'Show less' : 'Show all $count lines',
                      variant: AppButtonVariant.ghost,
                      dense: true,
                      onPressed: () => setState(() => _whole = !_whole),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  if (!widget.picture) CopyButton(text: widget.notes),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              AppSelectionArea(
                child: folded
                    ? ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF000000), Color(0x00000000)],
                          stops: [0.35, 1],
                        ).createShader,
                        child: text,
                      )
                    : text,
              ),
            ],
          );
        },
      ),
    );
  }
}
