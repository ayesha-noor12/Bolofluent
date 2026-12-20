import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/exercises.dart';

/// Tap a word, then its meaning. Matched pairs fade; tap a matched word again to undo.
/// The answer is ready once every word has a partner.
class MatchPairsView extends StatefulWidget {
  const MatchPairsView({super.key, required this.exercise, required this.onChanged, required this.checked});

  final MatchPairsExercise exercise;
  final ValueChanged<Object?> onChanged;
  final bool checked;

  @override
  State<MatchPairsView> createState() => _MatchPairsViewState();
}

class _MatchPairsViewState extends State<MatchPairsView> {
  final Map<int, int> _pairs = {};
  int? _leftPicked;

  void _tapLeft(int i) {
    setState(() {
      if (_pairs.containsKey(i)) {
        _pairs.remove(i);                     // undo
        _leftPicked = null;
      } else {
        _leftPicked = i;
      }
    });
    _report();
  }

  void _tapRight(int j) {
    final left = _leftPicked;
    if (left == null) return;
    setState(() {
      _pairs.removeWhere((_, value) => value == j);
      _pairs[left] = j;
      _leftPicked = null;
    });
    _report();
  }

  void _report() =>
      widget.onChanged(_pairs.length == widget.exercise.left.length ? Map<int, int>.of(_pairs) : null);

  BfOptionState _leftState(int i) {
    if (widget.checked) {
      return widget.exercise.pairs[i] == _pairs[i] ? BfOptionState.correct : BfOptionState.wrong;
    }
    return _leftPicked == i || _pairs.containsKey(i) ? BfOptionState.selected : BfOptionState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exercise;
    final usedRight = _pairs.values.toSet();
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < e.left.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            BfOptionPill(
              label: _pairs.containsKey(i) && !widget.checked ? '${e.left[i]}  ·  ${_pairs[i]! + 1}' : e.left[i],
              state: _leftState(i),
              onTap: widget.checked ? null : () => _tapLeft(i),
            ),
          ],
        ]),
      ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var j = 0; j < e.right.length; j++) ...[
            if (j > 0) const SizedBox(height: AppSpacing.sm),
            Opacity(
              opacity: usedRight.contains(j) && !widget.checked ? 0.55 : 1,
              child: BfOptionPill(
                label: '${j + 1}. ${e.right[j]}',
                state: BfOptionState.idle,
                onTap: widget.checked || _leftPicked == null ? null : () => _tapRight(j),
              ),
            ),
          ],
        ]),
      ),
    ]);
  }
}
