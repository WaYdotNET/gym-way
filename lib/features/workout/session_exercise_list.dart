import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../exercises/description_editor.dart';
import '../exercises/exercise_actions_sheet.dart';
import '../exercises/exercise_thumbnail.dart';
import 'session_exercise_parts.dart';

/// List layout of the active workout: one expandable row per exercise. One
/// row at a time is expanded, and the set panel is its last child.
class SessionExerciseList extends StatefulWidget {
  const SessionExerciseList({
    super.key,
    required this.exercises,
    required this.expandedId,
    required this.onExpandedChanged,
    required this.buildPanel,
  });

  final List<SessionExerciseWithSets> exercises;

  /// The session exercise of the expanded row, or `null` when all rows are
  /// collapsed.
  final int? expandedId;

  /// Called with the session exercise id of the row that expands, or `null`
  /// when the expanded row collapses.
  final ValueChanged<int?> onExpandedChanged;

  /// The set panel of an exercise.
  final Widget Function(BuildContext context, SessionExerciseWithSets item)
  buildPanel;

  @override
  State<SessionExerciseList> createState() => _SessionExerciseListState();
}

class _SessionExerciseListState extends State<SessionExerciseList> {
  final _panelKey = GlobalKey();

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
    return ListView.builder(
      itemCount: exercises.length,
      itemBuilder: (context, index) => _exerciseTile(context, exercises[index]),
    );
  }

  /// The trailing count of a collapsed row moves to the panel when the row
  /// expands, so the row shows it once.
  Widget _exerciseTile(BuildContext context, SessionExerciseWithSets item) {
    final description = item.exercise.description ?? '';
    final id = item.target.id;
    final expanded = id == widget.expandedId;
    return ExpansionTile(
      // A new key when the expanded row changes collapses the previous row.
      key: ValueKey((id, expanded)),
      initiallyExpanded: expanded,
      onExpansionChanged: (open) => _onExpansionChanged(id, open),
      leading: GestureDetector(
        onLongPress: () => showExerciseActionsSheet(context, item.exercise),
        child: ExerciseThumbnail(item.exercise),
      ),
      title: Text(item.exercise.name),
      subtitle: Text(exerciseTargetText(context, item.target)),
      trailing: expanded ? null : ExerciseProgressBadge(item),
      children: [
        if (description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 4),
            child: ExerciseDescriptionRow(item.exercise),
          ),
        for (final set in item.sets) SetLogTile(set),
        if (expanded)
          KeyedSubtree(key: _panelKey, child: widget.buildPanel(context, item)),
      ],
    );
  }

  void _onExpansionChanged(int id, bool open) {
    widget.onExpandedChanged(open ? id : null);
    if (open) _revealPanelAfterLayout();
  }

  /// Scrolls the list so that `Fatto` of the expanded row is on screen.
  void _revealPanelAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final panel = _panelKey.currentContext;
      if (panel == null || !panel.mounted) return;
      Scrollable.ensureVisible(
        panel,
        duration: kThemeAnimationDuration,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }
}
