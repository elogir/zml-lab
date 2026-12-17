import 'package:flutter/widgets.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../perf/presentation/run_meta_form.dart';

/// Asks what to call a run and for its notes, to save it. Null if cancelled.
Future<({String name, String notes})?> showSaveRunDialog(
  BuildContext context, {
  required String title,
  required String defaultName,
  String defaultNotes = '',
}) => showAppDialog(
  context,
  (context) => _SaveRunDialog(
    title: title,
    defaultName: defaultName,
    defaultNotes: defaultNotes,
  ),
);

class _SaveRunDialog extends StatefulWidget {
  const _SaveRunDialog({
    required this.title,
    required this.defaultName,
    required this.defaultNotes,
  });

  final String title;
  final String defaultName;
  final String defaultNotes;

  @override
  State<_SaveRunDialog> createState() => _SaveRunDialogState();
}

class _SaveRunDialogState extends State<_SaveRunDialog> {
  late final _name = TextEditingController(text: widget.defaultName);
  late final _notes = TextEditingController(text: widget.defaultNotes);

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop((name: name, notes: _notes.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogFrame(
      icon: AppIcons.save,
      title: widget.title,
      maxWidth: RunMetaForm.dialogWidth,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldLabel('Name'),
          AppTextField(
            controller: _name,
            autofocus: true,
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: AppSpacing.md),
          const FieldLabel('Notes'),
          Flexible(child: NotesField(controller: _notes)),
        ],
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton(
          label: 'Save',
          icon: AppIcons.save,
          variant: AppButtonVariant.primary,
          onPressed: _save,
        ),
      ],
    );
  }
}
