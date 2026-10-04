import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../data/database.dart';
import '../../domain/models.dart';
import '../exercises/description_editor.dart';
import '../exercises/exercise_thumbnail.dart';
import 'session_exercise_parts.dart';
import 'set_entry_form.dart';

/// Cards layout of the active workout, one exercise at a time. A swipe
/// moves to the previous or next exercise.
class ExerciseFocusView extends StatefulWidget {
  const ExerciseFocusView({
    super.key,
    required this.exercises,
    required this.initialIndex,
    required this.onPageChanged,
    required this.onSetLogged,
  });

  final List<SessionExerciseWithSets> exercises;
  final int initialIndex;
  final ValueChanged<int> onPageChanged;
  final SetLoggedCallback onSetLogged;

  @override
  State<ExerciseFocusView> createState() => _ExerciseFocusViewState();
}

class _ExerciseFocusViewState extends State<ExerciseFocusView> {
  late final _pages = PageController(initialPage: widget.initialIndex);

  static const _pagePadding = 8.0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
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
  /// Longer content scrolls inside the page.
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
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(_pagePadding),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 2 * _pagePadding,
                ),
                child: _card(context, item),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context, SessionExerciseWithSets item) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ExerciseImages(item.exercise),
          _header(context, item),
          for (final set in item.sets) SetLogTile(set),
          SetEntryForm(
            key: ValueKey(item.sets.length),
            exercise: item,
            onLogged: widget.onSetLogged,
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, SessionExerciseWithSets item) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(item.exercise.name, style: textTheme.titleLarge),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ExerciseProgressBadge(item),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(exerciseTargetText(context, item.target)),
          ExerciseDescriptionRow(item.exercise),
        ],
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
