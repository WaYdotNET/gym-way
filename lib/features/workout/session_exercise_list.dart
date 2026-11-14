import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../../shared/widgets/exercise_summary_tile.dart';
import '../exercises/description_editor.dart';
import '../exercises/exercise_actions_sheet.dart';
import 'alternatives_sheet.dart';
import 'last_performance_summary.dart';
import 'session_exercise_parts.dart';

/// List layout of the active workout: a progress header, then one
/// expandable card per exercise. One card at a time is expanded, and the
/// set panel is its last child. The card of the next exercise to do is
/// highlighted.
class SessionExerciseList extends StatefulWidget {
  const SessionExerciseList({
    super.key,
    required this.exercises,
    required this.expandedId,
    required this.onExpandedChanged,
    required this.buildPanel,
    this.footer,
  });

  final List<SessionExerciseWithSets> exercises;

  /// The session exercise of the expanded card, or `null` when all cards
  /// are collapsed.
  final int? expandedId;

  /// Called with the session exercise id of the card that expands, or
  /// `null` when the expanded card collapses.
  final ValueChanged<int?> onExpandedChanged;

  /// The set panel of an exercise.
  final Widget Function(BuildContext context, SessionExerciseWithSets item)
  buildPanel;

  /// Shown after the last card, or nothing when `null`.
  final Widget? footer;

  @override
  State<SessionExerciseList> createState() => _SessionExerciseListState();
}

class _SessionExerciseListState extends State<SessionExerciseList> {
  final _panelKey = GlobalKey();
  final _expandedCardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _revealPanelAfterLayout();
  }

  /// A new set row pushes the panel down, so the list follows it.
  @override
  void didUpdateWidget(SessionExerciseList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final sets = _expandedSetCount(widget);
    if (sets != null && sets != _expandedSetCount(oldWidget)) {
      _revealPanelAfterLayout();
    }
  }

  static int? _expandedSetCount(SessionExerciseList list) {
    final expanded = list.exercises.where(
      (e) => e.target.id == list.expandedId,
    );
    return expanded.isEmpty ? null : expanded.first.sets.length;
  }

  @override
  Widget build(BuildContext context) {
    final exercises = widget.exercises;
    final footer = widget.footer;
    final activeIndex = firstOpenExercise(exercises);
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: exercises.length + 1 + (footer == null ? 0 : 1),
      itemBuilder: (context, index) {
        if (index == 0) return SessionProgressHeader(exercises);
        final i = index - 1;
        if (i >= exercises.length) return footer!;
        return _exerciseCard(context, exercises[i], active: i == activeIndex);
      },
    );
  }

  Widget _exerciseCard(
    BuildContext context,
    SessionExerciseWithSets item, {
    required bool active,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      key: item.target.id == widget.expandedId
          ? _expandedCardKey
          : ValueKey((item.target.id, item.target.exerciseId)),
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      clipBehavior: Clip.antiAlias,
      color: active ? colors.primaryContainer : null,
      shape: active
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colors.primary, width: 1.5),
            )
          : null,
      child: _exerciseTile(context, item),
    );
  }

  /// The trailing progress of a collapsed card moves to the panel when the
  /// card expands, so the card shows it once.
  Widget _exerciseTile(BuildContext context, SessionExerciseWithSets item) {
    final description = item.exercise.description ?? '';
    final id = item.target.id;
    final expanded = id == widget.expandedId;
    return ExpansionTile(
      // A new key when the expanded card changes collapses the previous one.
      // A swap keeps the row id, so the key also holds the exercise: the
      // last performance and the advice then load for the new exercise.
      key: ValueKey((id, expanded, item.target.exerciseId)),
      initiallyExpanded: expanded,
      onExpansionChanged: (open) => _onExpansionChanged(id, open),
      showTrailingIcon: false,
      tilePadding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      shape: const RoundedRectangleBorder(),
      collapsedShape: const RoundedRectangleBorder(),
      title: _summary(context, item, expanded: expanded),
      children: [
        if (description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 4),
            child: ExerciseDescriptionRow(item.exercise),
          ),
        for (final set in item.sets) SetLogTile(set),
        if (expanded && item.sets.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: WeightAdviceBanner(item.target),
          ),
        if (expanded)
          KeyedSubtree(key: _panelKey, child: widget.buildPanel(context, item)),
      ],
    );
  }

  /// The expanded card adds the sets of the last time under the target.
  Widget _summary(
    BuildContext context,
    SessionExerciseWithSets item, {
    required bool expanded,
  }) {
    return ExerciseSummaryTile(
      exercise: item.exercise,
      targetLine: exerciseTargetText(context, item.target),
      trailing: expanded
          ? const Icon(Icons.expand_less)
          : exerciseProgress(item),
      details: _details(item, expanded: expanded),
      onThumbnailLongPress: () => showExerciseActionsSheet(
        context,
        item.exercise,
        onReplace: replaceActionFor(context, item),
      ),
    );
  }

  /// `Al posto di …` on a swapped row, and the last performance once the
  /// card is expanded.
  Widget? _details(SessionExerciseWithSets item, {required bool expanded}) {
    final replaced = item.target.replacesExerciseId != null;
    if (!expanded && !replaced) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (replaced) ReplacedExerciseLine(item.target),
        if (expanded) LastPerformanceSummary(item.target),
      ],
    );
  }

  void _onExpansionChanged(int id, bool open) {
    widget.onExpandedChanged(open ? id : null);
    if (open) _revealPanelAfterLayout();
  }

  /// Scrolls the list so that the expanded card and its `Fatto` are on
  /// screen. When the expanded card above collapses, the content moves up,
  /// so the new card can end above the top edge as well as below the bottom.
  void _revealPanelAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _ensureVisible(
        _expandedCardKey,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
      await _ensureVisible(
        _panelKey,
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  Future<void> _ensureVisible(
    GlobalKey key,
    ScrollPositionAlignmentPolicy policy,
  ) async {
    final target = key.currentContext;
    if (target == null || !target.mounted) return;
    await Scrollable.ensureVisible(
      target,
      duration: kThemeAnimationDuration,
      alignmentPolicy: policy,
    );
  }
}
