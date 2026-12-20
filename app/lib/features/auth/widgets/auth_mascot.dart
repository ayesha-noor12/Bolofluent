import 'package:flutter/material.dart';

import '../../../core/widgets/widgets.dart';

/// The mascot peeking at Log in / Sign up, reacting to the form (UI_SPEC §4):
/// - looks at the field (and follows the text) while a name/email field is focused,
/// - covers its eyes while a password field is focused,
/// - is sad after a failed attempt or a form error (until the learner focuses a field again),
/// - is happy once the request succeeded ([success]),
/// - is idle otherwise.
class AuthMascot extends StatefulWidget {
  const AuthMascot({
    super.key,
    this.lookFields = const [],
    this.passwordFields = const [],
    this.failures = 0,
    this.success = false,
    this.size = 120,
  });

  final bool success;

  /// Fields the mascot looks at: their focus node + controller (for the text length).
  final List<(FocusNode, TextEditingController)> lookFields;
  final List<FocusNode> passwordFields;

  /// Increase by 1 after each failed attempt → the mascot looks sad.
  final int failures;
  final double size;

  /// Text length at which the eyes reach the far right.
  static const int _lookRange = 30;

  @override
  State<AuthMascot> createState() => _AuthMascotState();
}

class _AuthMascotState extends State<AuthMascot> {
  bool _sad = false;

  Iterable<FocusNode> get _allFocus =>
      [...widget.lookFields.map((field) => field.$1), ...widget.passwordFields];

  @override
  void initState() {
    super.initState();
    for (final node in _allFocus) {
      node.addListener(_onFocusChange);
    }
    for (final (_, controller) in widget.lookFields) {
      controller.addListener(_rebuild);
    }
  }

  @override
  void didUpdateWidget(AuthMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.failures > oldWidget.failures) _sad = true;
  }

  @override
  void dispose() {
    for (final node in _allFocus) {
      node.removeListener(_onFocusChange);
    }
    for (final (_, controller) in widget.lookFields) {
      controller.removeListener(_rebuild);
    }
    super.dispose();
  }

  void _onFocusChange() {
    if (!mounted) return;
    setState(() {
      if (_allFocus.any((node) => node.hasFocus)) _sad = false;   // trying again → not sad
    });
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    var mood = _sad ? MascotMood.sad : MascotMood.idle;
    var lookX = 0.0;

    if (widget.success) {
      mood = MascotMood.happy;
    } else if (widget.passwordFields.any((node) => node.hasFocus)) {
      mood = MascotMood.coverEyes;
    } else {
      for (final (node, controller) in widget.lookFields) {
        if (node.hasFocus) {
          mood = MascotMood.lookAtField;
          // Short text → look left, long text → look right (like following the cursor)
          final t = (controller.text.length / AuthMascot._lookRange).clamp(0.0, 1.0);
          lookX = t * 1.6 - 0.8;
        }
      }
    }

    return BfImageMascot(
      // A new key for each failure replays the sad shake even if the mood was already sad.
      key: mood == MascotMood.sad ? ValueKey('sad-${widget.failures}') : null,
      mood: mood,
      lookX: lookX,
      size: widget.size,
      dropIn: widget.failures == 0,
    );
  }
}
