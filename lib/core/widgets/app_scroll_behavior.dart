import 'package:flutter/widgets.dart';

/// How everything in the app scrolls: it stops at a list's ends.
///
/// Flutter's default on macOS lets a trackpad pull a list past its end and
/// springs it back. The trackpad's momentum keeps arriving while it springs,
/// so it rolls back in jerks — and a scroll that was already at the end
/// stretches for nothing.
class AppScrollBehavior extends ScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();
}
