import 'package:material_ui/material_ui.dart';

import '../models/profile.dart';

/// Exposes the active learner's writing hand ([Hand.left] or [Hand.right])
/// to exercise views so side-by-side layouts place the model where the
/// learner's hand does not cover it.
class WritingHandScope extends InheritedWidget {
  const WritingHandScope({super.key, required this.hand, required super.child});

  final Hand hand;

  /// Returns the writing hand for [context], defaulting to [Hand.right]
  /// when no scope is mounted (e.g. isolated widget tests).
  static Hand of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WritingHandScope>()?.hand ??
      Hand.right;

  @override
  bool updateShouldNotify(WritingHandScope oldWidget) => oldWidget.hand != hand;
}
