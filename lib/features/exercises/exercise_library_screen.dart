import 'package:flutter/material.dart';
import 'package:grouped_list/grouped_list.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import 'exercise_actions_sheet.dart';
import 'exercise_thumbnail.dart';
import 'labels.dart';

/// Opens the library in pick mode. Returns `null` when the user goes back.
Future<Exercise?> pickExercise(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute<Exercise>(
      builder: (routeContext) => ExerciseLibraryScreen(
        onPicked: (exercise) => Navigator.of(routeContext).pop(exercise),
      ),
    ),
  );
}

/// Exercise catalog grouped by muscle, with search and a muscle filter.
///
/// With [onPicked] a tap picks the exercise (and a missing one can be
/// created); without it a tap opens the photo and muscle actions.
class ExerciseLibraryScreen extends StatefulWidget {
  const ExerciseLibraryScreen({super.key, this.onPicked});

  final ValueChanged<Exercise>? onPicked;

  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen> {
  String _query = '';
  String? _muscle;
  late final Stream<List<String>> _muscles;
  late Stream<List<Exercise>> _exercises;

  bool get _isPicking => widget.onPicked != null;

  @override
  void initState() {
    super.initState();
    final plans = AppScope.of(context).plans;
    _muscles = plans.watchMuscles();
    _exercises = plans.watchExercises();
  }

  void _setFilter({required String query, required String? muscle}) {
    setState(() {
      _query = query;
      _muscle = muscle;
      _exercises = AppScope.of(
        context,
      ).plans.watchExercises(query: query.trim(), muscle: muscle);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: _isPicking,
          decoration: InputDecoration(
            hintText: context.l10n.exercisesSearchHint,
            border: InputBorder.none,
          ),
          onChanged: (text) => _setFilter(query: text, muscle: _muscle),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: _muscleChips(),
        ),
      ),
      body: StreamBuilder<List<Exercise>>(
        stream: _exercises,
        builder: (context, snapshot) => _body(snapshot.data),
      ),
    );
  }

  Widget _muscleChips() {
    return StreamBuilder<List<String>>(
      stream: _muscles,
      builder: (context, snapshot) {
        final muscles = snapshot.data ?? const <String>[];
        return SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            children: [for (final muscle in muscles) _muscleChip(muscle)],
          ),
        );
      },
    );
  }

  Widget _muscleChip(String muscle) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(muscleLabel(context.l10n, muscle)),
        selected: _muscle == muscle,
        onSelected: (selected) =>
            _setFilter(query: _query, muscle: selected ? muscle : null),
      ),
    );
  }

  Widget _body(List<Exercise>? exercises) {
    if (exercises == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final l10n = context.l10n;
    return Column(
      children: [
        if (_canCreate(exercises))
          ListTile(
            leading: const Icon(Icons.add),
            title: Text(l10n.exercisesCreate(_query.trim())),
            onTap: _create,
          ),
        Expanded(
          child: exercises.isEmpty
              ? Center(child: Text(l10n.exercisesEmpty))
              : GroupedListView<Exercise, String>(
                  elements: exercises,
                  groupBy: (exercise) =>
                      muscleLabel(l10n, exercise.primaryMuscle),
                  itemComparator: (a, b) =>
                      a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                  groupSeparatorBuilder: _groupHeader,
                  itemBuilder: _exerciseTile,
                ),
        ),
      ],
    );
  }

  bool _canCreate(List<Exercise> exercises) {
    final name = _query.trim().toLowerCase();
    if (!_isPicking || name.isEmpty) return false;
    return !exercises.any((e) => e.name.toLowerCase() == name);
  }

  Widget _groupHeader(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  Widget _exerciseTile(BuildContext context, Exercise exercise) {
    final equipment = exercise.equipment;
    return ListTile(
      leading: ExerciseThumbnail(exercise),
      title: Text(exercise.name),
      subtitle: equipment == null
          ? null
          : Text(equipmentLabel(context.l10n, equipment)),
      onTap: () => _isPicking
          ? widget.onPicked!(exercise)
          : showExerciseActionsSheet(context, exercise),
    );
  }

  Future<void> _create() async {
    final muscle = await showMuscleSheet(context);
    if (muscle == null || !mounted) return;
    final exercise = await AppScope.of(context).plans.createExercise(
      name: _query,
      muscle: muscle == noMuscle ? null : muscle,
    );
    if (mounted) widget.onPicked!(exercise);
  }
}
