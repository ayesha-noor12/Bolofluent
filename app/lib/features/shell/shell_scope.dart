import 'package:flutter/widgets.dart';

/// Lets any screen inside a tab switch tabs (e.g. Home's "Continue" opens Learn)
/// without passing callbacks through every widget.
class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required this.openTab, required super.child});

  final ValueChanged<int> openTab;

  static const int home = 0;
  static const int learn = 1;
  static const int practice = 2;
  static const int peers = 3;
  static const int progress = 4;

  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope oldWidget) => false;
}
