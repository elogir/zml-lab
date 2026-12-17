#ifndef RUNNER_FILE_DROP_H_
#define RUNNER_FILE_DROP_H_

#include <flutter_linux/flutter_linux.h>

// Files dragged onto |view|, to and from Flutter's FileDropTarget
// (lib/core/widgets/file_drop_target.dart). To be called once: it lasts as
// long as the app.
void file_drop_init(FlView* view);

#endif  // RUNNER_FILE_DROP_H_
