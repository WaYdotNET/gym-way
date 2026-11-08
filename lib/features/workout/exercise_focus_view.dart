import 'package:flutter/material.dart';
import '../../data/catalog.dart';
import '../../data/database.dart';
import '../../domain/models.dart';
import '../exercises/description_editor.dart';
import '../exercises/exercise_thumbnail.dart';
import '../exercises/labels.dart';
import 'session_exercise_parts.dart';


/// Cards layout of the active workout, one exercise at a time. A swipe
/// moves to the previous or next exercise.
class ExerciseFocusView extends StatefulWidget {
  const ExerciseFocusView({
    super.key,
    required this.exercises,
    required this.initialIndex,
    required this.onPageChanged,
    required this.buildPanel,
    this.footer,
  });

  final List<SessionExerciseWithSets> exercises;
  final int initialIndex;
  final ValueChanged<int> onPageChanged;

  /// The set panel of an exercise, the footer of its card.
  final Widget Function(BuildContext context, SessionExerciseWithSets item)
  buildPanel;

  /// Shown below the set panel of the last card, or nothing when `null`.
  final Widget? footer;

  @override
  State<ExerciseFocusView> createState() => _ExerciseFocusViewState();
}

class _ExerciseFocusViewState extends State<ExerciseFocusView> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  bool _showMuscleMap = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// A set that completes the shown exercise moves on to the next exercise
  /// to do. Without one, the page stays.
  @override
  void didUpdateWidget(ExerciseFocusView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = _pages.hasClients ? _pages.page?.round() : null;
    if (index == null || index >= widget.exercises.length) return;
    final shown = widget.exercises[index];
    if (!_justCompleted(oldWidget.exercises, shown)) return;
    final next = _nextOpenIndex(index);
    if (next == null) return;
    _pages.animateToPage(
      next,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  static bool _justCompleted(
    List<SessionExerciseWithSets> before,
    SessionExerciseWithSets now,
  ) {
    if (!isExerciseComplete(now)) return false;
    final old = before.where((e) => e.target.id == now.target.id);
    return old.isNotEmpty && !isExerciseComplete(old.first);
  }

  /// The first exercise to do after [from], wrapping to the start.
  int? _nextOpenIndex(int from) {
    final exercises = widget.exercises;
    for (var step = 1; step < exercises.length; step++) {
      final index = (from + step) % exercises.length;
      if (!isExerciseComplete(exercises[index])) return index;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final exercises = widget.exercises;
    return PageView.builder(
      controller: _pages,
      itemCount: exercises.length,
      onPageChanged: widget.onPageChanged,
      itemBuilder: (context, index) => _page(context, index),
    );
  }

  /// The card fills the page, so its height does not depend on the content.
  Widget _page(BuildContext context, int index) {
    final item = widget.exercises[index];
    return Column(
      key: ValueKey(item.target.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            '${index + 1}/${widget.exercises.length}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: _card(context, item),
          ),
        ),
      ],
    );
  }

  /// The content scrolls and the set panel stays at the bottom of the card,
  /// so `Fatto` is always on screen.
  Widget _card(BuildContext context, SessionExerciseWithSets item) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (item.exercise.primaryMuscle != null)
                    _imageToggle(context),
                  if (_showMuscleMap)
                    _MuscleMapFull(item.exercise)
                  else
                    _ExerciseImages(item.exercise),
                  _header(context, item),
                  for (final set in item.sets) SetLogTile(set),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          widget.buildPanel(context, item),
          if (widget.footer case final footer?
              when item == widget.exercises.last)
            footer,
        ],
      ),
    );
  }

  /// The set count lives in the panel, so the header does not repeat it.
  Widget _header(BuildContext context, SessionExerciseWithSets item) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.exercise.name, style: textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(exerciseTargetText(context, item.target)),
          LastPerformanceLine(item.target),
          ExerciseDescriptionRow(item.exercise),
        ],
      ),
    );
  }

  Widget _imageToggle(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ChoiceChip(
            label: const Text('Foto'),
            selected: !_showMuscleMap,
            onSelected: (_) => setState(() => _showMuscleMap = false),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Muscoli'),
            selected: _showMuscleMap,
            onSelected: (_) => setState(() => _showMuscleMap = true),
          ),
        ],
      ),
    );
  }
}

class _MuscleMapFull extends StatelessWidget {
  const _MuscleMapFull(this.exercise);

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final muscle = exercise.primaryMuscle;
    if (muscle == null) return const SizedBox.shrink();
    return AspectRatio(
      aspectRatio: 1,
      child: Image.asset(
        'assets/muscles/muscle_$muscle.png',
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) => const SizedBox.shrink(),
      ),
    );
  }
}

/// Start and end position of the movement side by side. The user's photo
/// replaces the start image. Not every catalog exercise has an end image,
/// so a missing one hides itself and the start image takes the full width.
class _ExerciseImages extends StatefulWidget {
  const _ExerciseImages(this.exercise);

  final Exercise exercise;

  @override
  State<_ExerciseImages> createState() => _ExerciseImagesState();
}

class _ExerciseImagesState extends State<_ExerciseImages> {
  bool _endMissing = false;

  @override
  Widget build(BuildContext context) {
    final catalogId = widget.exercise.catalogId;
    final showEnd = catalogId != null && !_endMissing;
    return AspectRatio(
      aspectRatio: showEnd ? 2 : 4 / 3,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: ExerciseThumbnail.fill(widget.exercise)),
          if (showEnd)
            Expanded(
              child: Image.asset(
                catalogEndImageAsset(catalogId),
                fit: BoxFit.cover,
                errorBuilder: _onEndMissing,
              ),
            ),
        ],
      ),
    );
  }

  /// The error arrives during a build, so the layout change waits for the
  /// next frame.
  Widget _onEndMissing(BuildContext context, Object error, StackTrace? stack) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _endMissing = true);
    });
    return const SizedBox.shrink();
  }
}
