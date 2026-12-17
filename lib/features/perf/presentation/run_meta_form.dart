import 'package:flutter/widgets.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../models/run_meta.dart';

/// The run-details form ([runMetaFields]) that Export run and Edit details
/// share, with the website's labels and order, so a run reads the same
/// wherever it's edited.
class RunMetaForm extends StatelessWidget {
  const RunMetaForm({super.key, required this.fields});

  /// One controller per [runMetaFields] path (see [controllers]).
  final Map<String, TextEditingController> fields;

  /// How wide the dialogs with a [NotesField] are: commands are long.
  static const dialogWidth = 760.0;

  /// Controllers for [runMetaFields], prefilled from [meta].
  static Map<String, TextEditingController> controllers(
    Map<String, Object?> meta,
  ) => {
    for (final path in runMetaFields)
      path: TextEditingController(text: runMetaField(meta, path)),
  };

  /// The controllers' texts, by path.
  static Map<String, String> texts(Map<String, TextEditingController> fields) =>
      {for (final MapEntry(:key, :value) in fields.entries) key: value.text};

  @override
  Widget build(BuildContext context) {
    Widget field(
      String label,
      String path, {
      String? placeholder,
      bool mono = false,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldLabel(label),
          AppTextField(
            controller: fields[path],
            mono: mono,
            placeholder: placeholder,
          ),
        ],
      ),
    );
    Widget row(List<(int, Widget)> fields) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, (flex, field)) in fields.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.md),
          Expanded(flex: flex, child: field),
        ],
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row([
          (1, field('Name', 'label', placeholder: 'how it reads in charts')),
          (1, field('Model', 'model.name', mono: true)),
        ]),
        row([
          // Prefilled from the target machine, or what zml-smi saw.
          (
            2,
            field(
              'Hardware',
              'hardware.description',
              placeholder: '1× RTX 4090, 64 GB',
            ),
          ),
          (1, field('Server version', 'server.version', mono: true)),
          (
            1,
            field(
              'Server commit',
              'server.commit',
              mono: true,
              placeholder: 'a1b2c3d',
            ),
          ),
        ]),
        field('Tags', 'tags', placeholder: 'comma-separated'),
        const FieldLabel('Notes'),
        Flexible(child: NotesField(controller: fields['notes']!)),
      ],
    );
  }
}

/// Where a run's notes are typed, or its server's launch command pasted: it
/// grows with them as far as its dialog can, then scrolls.
class NotesField extends StatelessWidget {
  const NotesField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: controller,
    mono: true,
    placeholder: "the server's launch command, say",
    minLines: 8,
    maxLines: 30,
  );
}
