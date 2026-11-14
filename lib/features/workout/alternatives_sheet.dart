import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/alternatives_repository.dart';
import '../../data/database.dart';
import '../../data/substitution_repository.dart';
import '../../domain/models.dart';
import '../../l10n/l10n.dart';
import '../exercises/exercise_library_screen.dart';
import '../exercises/exercise_thumbnail.dart';
import '../exercises/labels.dart';
import 'last_performance_summary.dart';
import 'workout_place.dart';

/// False for an exercise that needs no machine, such as a floor crunch:
/// it is never busy.
bool offersAlternatives(Exercise exercise) => exercise.equipment != 'body only';

/// The `Sostituisci esercizio` action of the long-press sheet of [item], or
/// null when [item] needs no machine.
Future<void> Function()? replaceActionFor(
  BuildContext context,
  SessionExerciseWithSets item,
) {
  if (!offersAlternatives(item.exercise)) return null;
  return () => showAlternativesSheet(context, item);
}

/// What the user picks in the alternatives sheet.
sealed class _Choice {
  const _Choice();
}

class _DoLater extends _Choice {
  const _DoLater();
}

class _FromCatalog extends _Choice {
  const _FromCatalog();
}

class _Swap extends _Choice {
  const _Swap(this.exercise);

  final Exercise exercise;
}

/// The exercises that the sheet offers for one session row.
class _Options {
  const _Options({required this.lastChoice, required this.alternatives});

  /// The most recent substitute of the planned exercise, or null.
  final Exercise? lastChoice;
  final List<Exercise> alternatives;
}

/// The services that a swap uses, read from the scope before any await.
class _SwapContext {
  _SwapContext(BuildContext context)
    : _scope = AppScope.of(context),
      messenger = ScaffoldMessenger.of(context),
      l10n = context.l10n;

  final AppScope _scope;
  final ScaffoldMessengerState messenger;
  final AppLocalizations l10n;

  AppDatabase get db => _scope.db;
  WorkoutPlace get place => _scope.workoutPlace;
  late final substitutions = SubstitutionRepository(db);
}

/// Offers what to do when the machine of [item] is busy: do it later, the
/// last substitute, up to 3 alternatives, or any exercise of the catalog.
/// It applies the choice to this session only, with an undo in a snack bar.
Future<void> showAlternativesSheet(
  BuildContext context,
  SessionExerciseWithSets item,
) async {
  final swap = _SwapContext(context);
  final options = await _loadOptions(swap, item);
  if (!context.mounted) return;
  final choice = await showModalBottomSheet<_Choice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AlternativesSheet(item: item, options: options),
  );
  if (choice == null || !context.mounted) return;
  await switch (choice) {
    _DoLater() => _moveToEnd(swap, item),
    _Swap(:final exercise) => _replace(swap, item, exercise),
    _FromCatalog() => _replaceFromCatalog(context, swap, item),
  };
}

/// The swaps are for the planned exercise, so a row that is already a
/// substitute still gets the swaps of the busy machine.
Future<_Options> _loadOptions(
  _SwapContext swap,
  SessionExerciseWithSets item,
) async {
  final substitutions = swap.substitutions;
  final plannedId = item.target.replacesExerciseId ?? item.exercise.id;
  final planned = await substitutions.exerciseById(plannedId);
  final inSession = await substitutions.exerciseIdsInSession(
    item.target.sessionId,
  );
  final lastChoice = await _lastChoice(substitutions, plannedId, inSession);
  final alternatives = await AlternativesRepository.of(swap.db)
      .alternativesFor(planned, excludeIds: {...inSession, ?lastChoice?.id});
  final plannedBack = inSession.contains(plannedId) ? null : planned;
  return _Options(
    lastChoice: lastChoice,
    alternatives: [?plannedBack, ...alternatives].take(3).toList(),
  );
}

Future<Exercise?> _lastChoice(
  SubstitutionRepository substitutions,
  int plannedId,
  Set<int> inSession,
) async {
  final id = await substitutions.lastSubstituteFor(plannedId);
  if (id == null || inSession.contains(id)) return null;
  return substitutions.exerciseById(id);
}

Future<void> _moveToEnd(_SwapContext swap, SessionExerciseWithSets item) async {
  final id = item.target.id;
  final before = await swap.substitutions.moveSessionExerciseToEnd(id);
  final next = _rowAfter(before, id);
  if (next != null) swap.place.moveTo(from: id, to: next);
  _showUndo(
    swap,
    swap.l10n.workoutMovedToEnd(item.exercise.name),
    onUndo: () async {
      await swap.substitutions.undo(before);
      if (next != null) swap.place.moveTo(from: next, to: id);
    },
  );
}

/// The row that followed [id] before the move, or null when [id] was last.
int? _rowAfter(SessionSnapshot before, int id) {
  final rows = [...before.rows]
    ..sort((a, b) {
      final byPosition = a.position.compareTo(b.position);
      return byPosition != 0 ? byPosition : a.id.compareTo(b.id);
    });
  final index = rows.indexWhere((r) => r.id == id);
  return index + 1 < rows.length ? rows[index + 1].id : null;
}

Future<void> _replace(
  _SwapContext swap,
  SessionExerciseWithSets item,
  Exercise exercise,
) async {
  final from = item.target.id;
  final result = await swap.substitutions.replaceSessionExercise(
    sessionExerciseId: from,
    exerciseId: exercise.id,
  );
  swap.place.moveTo(from: from, to: result.sessionExerciseId);
  _showUndo(
    swap,
    swap.l10n.workoutReplacedWith(exercise.name),
    onUndo: () async {
      await swap.substitutions.undo(result.before);
      swap.place.moveTo(from: result.sessionExerciseId, to: from);
    },
  );
}

Future<void> _replaceFromCatalog(
  BuildContext context,
  _SwapContext swap,
  SessionExerciseWithSets item,
) async {
  final exercise = await pickExercise(context);
  if (exercise == null || exercise.id == item.exercise.id) return;
  await _replace(swap, item, exercise);
}

/// How long the undo banner of a swap stays on screen.
const _undoBannerTime = Duration(seconds: 5);

/// The undo of a swap shows at the top of the screen, because a snack bar
/// at the bottom would cover the weight field and `Fatto` of the set panel.
/// The banner hides itself after [_undoBannerTime].
void _showUndo(
  _SwapContext swap,
  String message, {
  required Future<void> Function() onUndo,
}) {
  final messenger = swap.messenger..hideCurrentMaterialBanner();
  final banner = MaterialBanner(
    content: Text(message),
    leading: const Icon(Icons.swap_horiz),
    actions: [
      TextButton(
        onPressed: () {
          messenger.hideCurrentMaterialBanner();
          onUndo();
        },
        child: Text(swap.l10n.workoutUndo),
      ),
    ],
  );
  final controller = messenger.showMaterialBanner(banner);
  final timer = Timer(_undoBannerTime, controller.close);
  controller.closed.then((_) => timer.cancel());
}

class _AlternativesSheet extends StatelessWidget {
  const _AlternativesSheet({required this.item, required this.options});

  final SessionExerciseWithSets item;
  final _Options options;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lastChoice = options.lastChoice;
    final alternatives = options.alternatives;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          _title(context),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: Text(l10n.workoutDoLater),
            subtitle: Text(l10n.workoutDoLaterHint),
            onTap: () => Navigator.of(context).pop(const _DoLater()),
          ),
          if (lastChoice != null) ...[
            _sectionLabel(context, l10n.workoutLastChoice),
            _AlternativeTile(item: item, exercise: lastChoice),
          ],
          if (alternatives.isNotEmpty) const Divider(),
          for (final exercise in alternatives)
            _AlternativeTile(item: item, exercise: exercise),
          if (lastChoice == null && alternatives.isEmpty)
            _sectionLabel(context, l10n.workoutNoAlternatives),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.search),
            title: Text(l10n.workoutPickFromCatalog),
            onTap: () => Navigator.of(context).pop(const _FromCatalog()),
          ),
        ],
      ),
    );
  }

  Widget _title(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Text(
        context.l10n.workoutAlternativesTitle(item.exercise.name),
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// One swap: thumbnail, name, equipment, and its own last performance.
class _AlternativeTile extends StatelessWidget {
  const _AlternativeTile({required this.item, required this.exercise});

  final SessionExerciseWithSets item;
  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final asSubstitute = item.target.copyWith(exerciseId: exercise.id);
    return ListTile(
      leading: ExerciseThumbnail(exercise),
      title: Text(exercise.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(equipmentLabel(context.l10n, exercise.equipment)),
          LastPerformanceSummary(asSubstitute),
        ],
      ),
      onTap: () => Navigator.of(context).pop(_Swap(exercise)),
    );
  }
}

/// `Al posto di Leg Press` for a row that stands in for a planned
/// exercise, else nothing.
class ReplacedExerciseLine extends StatefulWidget {
  const ReplacedExerciseLine(this.target, {super.key});

  final SessionExercise target;

  @override
  State<ReplacedExerciseLine> createState() => _ReplacedExerciseLineState();
}

class _ReplacedExerciseLineState extends State<ReplacedExerciseLine> {
  Future<Exercise>? _replaced;

  @override
  void initState() {
    super.initState();
    _replaced = _load();
  }

  @override
  void didUpdateWidget(ReplacedExerciseLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        widget.target.replacesExerciseId != oldWidget.target.replacesExerciseId;
    if (changed) _replaced = _load();
  }

  Future<Exercise>? _load() {
    final id = widget.target.replacesExerciseId;
    if (id == null) return null;
    return SubstitutionRepository(AppScope.of(context).db).exerciseById(id);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Exercise>(
      future: _replaced,
      builder: (context, snapshot) {
        final replaced = snapshot.data;
        if (_replaced == null || replaced == null) {
          return const SizedBox.shrink();
        }
        return Text(context.l10n.workoutReplaces(replaced.name));
      },
    );
  }
}
