import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';

/// `done/target` work sets of an exercise, with a small ring that fills up,
/// and a check icon once the exercise is complete. Without a target set
/// count the first set completes the exercise, like the session logic.
class SetProgressIndicator extends StatelessWidget {
  const SetProgressIndicator({
    super.key,
    required this.done,
    this.target,
    this.compact = false,
  });

  /// Logged work sets.
  final int done;

  /// Target work sets, or `null` when the exercise has none.
  final int? target;

  /// Smaller ring and icon, for grid cards.
  final bool compact;

  bool get _complete => done >= (target ?? 1);

  double get _ringSize => compact ? 18 : 22;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = Text(
      target == null ? '$done' : '$done/$target',
      style: Theme.of(context).textTheme.labelLarge,
    );
    return Semantics(
      label: _complete ? l10n.workoutExerciseComplete : _progressLabel(l10n),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _complete ? _check(context) : _ring(context),
          const SizedBox(width: 6),
          label,
        ],
      ),
    );
  }

  String _progressLabel(AppLocalizations l10n) {
    final target = this.target;
    if (target == null) return l10n.workoutSetsDone(done);
    return l10n.workoutSetsProgress(done, target);
  }

  Widget _check(BuildContext context) => Icon(
    Icons.check_circle,
    size: _ringSize,
    color: Theme.of(context).colorScheme.primary,
  );

  Widget _ring(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final target = this.target;
    return SizedBox.square(
      dimension: _ringSize,
      child: CircularProgressIndicator(
        value: target == null ? 0 : done / target,
        strokeWidth: compact ? 2 : 2.5,
        backgroundColor: colors.surfaceContainerHighest,
      ),
    );
  }
}
