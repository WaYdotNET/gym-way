import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app_scope.dart';
import '../../data/app_settings.dart';
import '../../data/catalog.dart';
import '../../data/database.dart';
import '../../domain/format.dart';
import '../../domain/models.dart';
import '../../domain/weight_trend.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/muscle_badge.dart';
import '../../theme/muscle_colors.dart';
import '../exercises/description_editor.dart';
import '../exercises/exercise_thumbnail.dart';
import '../exercises/labels.dart';
import 'alternatives_sheet.dart';
import 'exercise_trend_tab.dart';
import 'last_performance_summary.dart';
import 'session_exercise_parts.dart';
import 'set_details_sheet.dart';
import 'set_edit_sheet.dart';

/// Cards layout of the active workout, one exercise at a time. A swipe
/// moves to the previous or next exercise; the tabs of each page switch
/// between the sets, the muscle map, the description and the weight trend.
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

  /// The set panel of an exercise, anchored at the bottom of its Serie tab.
  final Widget Function(BuildContext context, SessionExerciseWithSets item)
  buildPanel;

  /// Shown below the set panel of the last page, or nothing when `null`.
  final Widget? footer;

  @override
  State<ExerciseFocusView> createState() => _ExerciseFocusViewState();
}

class _ExerciseFocusViewState extends State<ExerciseFocusView> {
  late final _pages = PageController(initialPage: widget.initialIndex);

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

  Widget _page(BuildContext context, int index) {
    final item = widget.exercises[index];
    return ExerciseFocusPage(
      key: ValueKey(item.target.id),
      item: item,
      position: '${index + 1}/${widget.exercises.length}',
      panel: widget.buildPanel(context, item),
      footer: index == widget.exercises.length - 1 ? widget.footer : null,
    );
  }
}

/// One exercise: the position in the workout, the four tabs, and their
/// content. The tabs change only by tap, so the horizontal swipe stays with
/// the page view of the exercises.
class ExerciseFocusPage extends StatelessWidget {
  const ExerciseFocusPage({
    super.key,
    required this.item,
    required this.position,
    required this.panel,
    this.footer,
  });

  final SessionExerciseWithSets item;
  final String position;
  final Widget panel;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              position,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
          TabBar(
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            tabAlignment: TabAlignment.fill,
            labelStyle: Theme.of(context).textTheme.labelMedium,
            tabs: [
              _focusTab(Icons.format_list_numbered, l10n.exerciseTabSets),
              _focusTab(Icons.accessibility_new, l10n.exerciseTabMuscles),
              _focusTab(
                Icons.description_outlined,
                l10n.exerciseTabDescription,
              ),
              _focusTab(Icons.insights, l10n.exerciseTabTrend),
            ],
          ),
          Expanded(
            child: TabBarView(
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _SetsTab(item: item, panel: panel, footer: footer),
                _MusclesTab(item.exercise),
                _DescriptionTab(item),
                ExerciseTrendTab(item.target),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One tab of the focus view. The label ellipsizes on a large text scale,
/// where four labels do not fit side by side. A [Tab] and not a wrapper
/// widget, because the [TabBar] takes its height from the [Tab] size.
Tab _focusTab(IconData icon, String label) {
  return Tab(
    icon: Icon(icon),
    child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
  );
}

/// The header, the set list, and the set panel anchored at the bottom, so
/// `Fatto` and the rest bar are always on screen and never cover the list.
class _SetsTab extends StatefulWidget {
  const _SetsTab({required this.item, required this.panel, this.footer});

  final SessionExerciseWithSets item;
  final Widget panel;
  final Widget? footer;

  @override
  State<_SetsTab> createState() => _SetsTabState();
}

/// Kept alive so the typed weight and reps survive a visit to another tab.
class _SetsTabState extends State<_SetsTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            children: [
              _ExerciseHeader(widget.item),
              const SizedBox(height: 12),
              // A swap keeps the row, so the key reloads the history of
              // the new exercise.
              _SetList(
                widget.item,
                key: ValueKey(widget.item.target.exerciseId),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        widget.panel,
        ?widget.footer,
      ],
    );
  }
}

/// Name, muscle badge, target and last performance beside a small
/// thumbnail. A tap on the thumbnail opens the full-screen images. Before
/// the first set, the swap icon at the top right opens the alternatives.
class _ExerciseHeader extends StatelessWidget {
  const _ExerciseHeader(this.item);

  final SessionExerciseWithSets item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final exercise = item.exercise;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _thumbnail(context, exercise),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(exercise.name, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  MuscleBadge(muscle: exercise.primaryMuscle),
                  const SizedBox(height: 4),
                  DefaultTextStyle.merge(
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.target.replacesExerciseId != null)
                          ReplacedExerciseLine(item.target),
                        Text(exerciseTargetLine(context, item.target)),
                        // A swap keeps the row, so the key reloads the
                        // last performance of the new exercise.
                        LastPerformanceSummary(
                          item.target,
                          key: ValueKey(item.target.exerciseId),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_showsMachineBusy) _machineBusyButton(context),
          ],
        ),
      ),
    );
  }

  bool get _showsMachineBusy =>
      item.sets.isEmpty && offersAlternatives(item.exercise);

  /// An icon and not a labelled button, to keep the header short. The
  /// tooltip gives the name on a long press and to screen readers.
  Widget _machineBusyButton(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.swap_horiz),
      tooltip: context.l10n.workoutMachineBusy,
      onPressed: () => showAlternativesSheet(context, item),
    );
  }

  Widget _thumbnail(BuildContext context, Exercise exercise) {
    final label = context.l10n.exerciseOpenImages;
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openImages(context, exercise),
          child: ExerciseThumbnail(exercise, size: 64),
        ),
      ),
    );
  }

  void _openImages(BuildContext context, Exercise exercise) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => _ExerciseImagesScreen(exercise)),
    );
  }
}

enum _SetRowState { done, current, pending }

/// The numbered rows of the set list: the logged sets with a check, the
/// next set highlighted, and the sets still to do up to the target. The
/// rows still to do show the weight that the set panel proposes.
class _SetList extends StatefulWidget {
  const _SetList(this.item, {super.key});

  final SessionExerciseWithSets item;

  @override
  State<_SetList> createState() => _SetListState();
}

class _SetListState extends State<_SetList> {
  late final Future<RecentHistory> _history = _loadHistory();

  /// The sets of the last finished session with this exercise, and the top
  /// set weight of the session before it.
  Future<RecentHistory> _loadHistory() {
    final target = widget.item.target;
    return AppScope.of(context).sessions.recentHistory(
      exerciseId: target.exerciseId,
      currentSessionId: target.sessionId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<RecentHistory>(
      future: _history,
      builder: (context, snapshot) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _SetRows.of(
          context,
          widget.item,
          _proposedKg(snapshot.data ?? emptyHistory),
        ),
      ),
    );
  }

  /// The weight of the next set by the [nextSetWeight] rule.
  double? _proposedKg(RecentHistory history) {
    final sets = widget.item.sets;
    final previous = sets.isEmpty
        ? null
        : sets.reduce((a, b) => b.setNumber > a.setNumber ? b : a);
    return nextSetWeight(
      widget.item.target,
      history: history.lastSets,
      previous: previous,
      weightStep: AppScope.of(context).settings.weightStep.value,
      previousTopKg: history.previousTopKg,
    );
  }
}

/// The rows of [_SetList].
class _SetRows {
  const _SetRows._();

  static List<Widget> of(
    BuildContext context,
    SessionExerciseWithSets item,
    double? proposedKg,
  ) {
    final done = item.sets.length;
    final rowCount = _rowCount(item);
    final text = _targetText(context.l10n, item.target, proposedKg);
    return [
      for (final set in item.sets) _LoggedSetRow(set),
      for (var number = done + 1; number <= rowCount; number++)
        _SetRow(
          number: number,
          text: text,
          state: number == done + 1
              ? _SetRowState.current
              : _SetRowState.pending,
        ),
    ];
  }

  /// A complete exercise shows only its logged sets; an open one shows a
  /// current row and the remaining target rows.
  static int _rowCount(SessionExerciseWithSets item) {
    final done = item.sets.length;
    if (isExerciseComplete(item)) return done;
    return item.target.targetSets ?? done + 1;
  }

  static String _targetText(
    AppLocalizations l10n,
    SessionExercise target,
    double? proposedKg,
  ) {
    final duration = target.targetDurationSeconds;
    if (duration != null) return l10n.workoutSetMinutes(duration ~/ 60);
    return _weightRepsText(l10n, proposedKg, target.targetReps);
  }
}

/// `30 kg × 10`, or `—` when neither value is known.
String _weightRepsText(AppLocalizations l10n, double? weightKg, int? reps) {
  if (weightKg == null && reps == null) return '—';
  return l10n.workoutSetWeightReps(
    formatWeight(weightKg),
    reps?.toString() ?? '—',
  );
}

/// A logged set, with its RPE and its note when present. A tap opens the
/// edit and delete actions.
class _LoggedSetRow extends StatelessWidget {
  const _LoggedSetRow(this.set);

  final SetLog set;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final duration = set.durationSeconds;
    final text = duration == null
        ? _weightRepsText(l10n, set.weightKg, set.reps)
        : l10n.workoutSetMinutes(duration ~/ 60);
    return _SetRow(
      number: set.setNumber,
      text: withRpe(l10n, text, set),
      note: set.note,
      state: _SetRowState.done,
      onTap: () => showSetEditSheet(context, set),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({
    required this.number,
    required this.text,
    required this.state,
    this.note,
    this.onTap,
  });

  final int number;
  final String text;

  /// A second, smaller line under [text], cut to one line.
  final String? note;
  final _SetRowState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final current = state == _SetRowState.current;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: current
            ? colors.primaryContainer.withValues(alpha: 0.5)
            : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                _numberBadge(colors),
                const SizedBox(width: 16),
                Expanded(child: _label(theme)),
                _trailingIcon(colors),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(ThemeData theme) {
    final pending = state == _SetRowState.pending;
    final colors = theme.colorScheme;
    final title = Text(
      text,
      style: theme.textTheme.titleMedium?.copyWith(
        color: pending ? colors.onSurfaceVariant : colors.onSurface,
        fontWeight: pending ? FontWeight.normal : FontWeight.w600,
      ),
    );
    final note = this.note;
    if (note == null) return title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        Text(
          note,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _numberBadge(ColorScheme colors) {
    final current = state == _SetRowState.current;
    return CircleAvatar(
      radius: 16,
      backgroundColor: current
          ? colors.primary
          : colors.surfaceContainerHighest,
      foregroundColor: current ? colors.onPrimary : colors.onSurfaceVariant,
      child: Text(
        '$number',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _trailingIcon(ColorScheme colors) {
    return switch (state) {
      _SetRowState.done => Icon(Icons.check_circle, color: colors.primary),
      _SetRowState.current => Icon(
        Icons.radio_button_unchecked,
        color: colors.primary,
      ),
      _SetRowState.pending => Icon(
        Icons.circle_outlined,
        color: colors.outlineVariant,
      ),
    };
  }
}

/// The start and end images of the exercise, zoomable, on a dark surface.
class _ExerciseImagesScreen extends StatelessWidget {
  const _ExerciseImagesScreen(this.exercise);

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(exercise.name),
      ),
      body: SafeArea(
        child: Center(
          child: InteractiveViewer(
            maxScale: 4,
            child: _ExerciseImages(exercise),
          ),
        ),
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

/// Opacity of the secondary muscles on the map and of their legend dots, so
/// the primary muscle stands out.
const _secondaryMuscleOpacity = 0.45;

/// The body map with the primary muscle in full color and the secondary
/// muscles faded, at its own aspect ratio, with a textual legend below, so
/// the color never carries the meaning alone.
class _MusclesTab extends StatelessWidget {
  const _MusclesTab(this.exercise);

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final muscle = exercise.primaryMuscle;
    if (muscle == null) return const _MuscleMapMissing();
    // The user can change the primary muscle to one of the catalog
    // secondaries, and a muscle shows in one role only.
    final secondary = [
      for (final key in exercise.secondaryMuscleKeys)
        if (key != muscle) key,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ValueListenableBuilder<BodyFigure>(
              valueListenable: AppScope.of(context).settings.bodyFigure,
              builder: (context, figure, _) => _MuscleMap(
                figure: figure,
                primary: muscle,
                secondary: secondary,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: _MuscleLegendCard(primary: muscle, secondary: secondary),
        ),
      ],
    );
  }
}

/// The grey body, the faded [secondary] overlays and the [primary] overlay
/// on top. Every layer has the same viewBox, so the layers align.
class _MuscleMap extends StatelessWidget {
  const _MuscleMap({
    required this.figure,
    required this.primary,
    required this.secondary,
  });

  final BodyFigure figure;
  final String primary;
  final List<String> secondary;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        SvgPicture.asset(
          muscleBodyAsset(figure),
          fit: BoxFit.contain,
          errorBuilder: (context, error, stack) => const _MuscleMapMissing(),
        ),
        for (final muscle in secondary)
          Opacity(opacity: _secondaryMuscleOpacity, child: _overlay(muscle)),
        _overlay(primary),
      ],
    );
  }

  /// A muscle key without a map draws nothing, so the body stays visible.
  Widget _overlay(String muscle) => SvgPicture.asset(
    muscleMapAsset(muscle, figure),
    fit: BoxFit.contain,
    errorBuilder: (context, error, stack) => const SizedBox.shrink(),
  );
}

class _MuscleMapMissing extends StatelessWidget {
  const _MuscleMapMissing();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.accessibility_new,
            size: 48,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.exerciseMuscleMapMissing,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// `Principale · Petto` with the color dot of the muscle, plus a
/// `Secondari` row when the exercise has secondary muscles.
class _MuscleLegendCard extends StatelessWidget {
  const _MuscleLegendCard({required this.primary, required this.secondary});

  final String primary;
  final List<String> secondary;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _primaryRow(context),
            if (secondary.isNotEmpty) ...[
              const SizedBox(height: 12),
              _secondaryRow(context),
            ],
          ],
        ),
      ),
    );
  }

  Widget _primaryRow(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        _MuscleDot(MuscleColors.getMuscleColor(primary), size: 14),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _rowLabel(context, context.l10n.exerciseMusclePrimary),
            Text(
              muscleLabel(context.l10n, primary),
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
      ],
    );
  }

  Widget _secondaryRow(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _rowLabel(context, context.l10n.exerciseMuscleSecondary),
        const SizedBox(height: 4),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            for (final muscle in secondary) _secondaryEntry(context, muscle),
          ],
        ),
      ],
    );
  }

  Widget _secondaryEntry(BuildContext context, String muscle) {
    final color = MuscleColors.getMuscleColor(muscle);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _MuscleDot(color.withValues(alpha: _secondaryMuscleOpacity), size: 10),
        const SizedBox(width: 6),
        Text(
          muscleLabel(context.l10n, muscle),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }

  Widget _rowLabel(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _MuscleDot extends StatelessWidget {
  const _MuscleDot(this.color, {required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: SizedBox.square(dimension: size),
    );
  }
}

/// Esecuzione, Consigli, Errori comuni and Note. The description is one
/// text, so it goes under Esecuzione unless it carries those headings on
/// their own lines; the target notes fill Note. Empty sections are hidden.
class _DescriptionTab extends StatelessWidget {
  const _DescriptionTab(this.item);

  final SessionExerciseWithSets item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sections = _DescriptionSections.parse(l10n, item);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _images(context),
        const SizedBox(height: 16),
        _sectionTitle(
          context,
          l10n.exerciseSectionExecution,
          trailing: IconButton(
            icon: const Icon(Icons.edit_note),
            tooltip: l10n.exerciseDescriptionEdit,
            onPressed: () => editExerciseDescription(context, item.exercise),
          ),
        ),
        _executionBody(context, sections.execution),
        for (final (title, body) in sections.extras) ...[
          const SizedBox(height: 20),
          _sectionTitle(context, title),
          Text(body, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ],
    );
  }

  /// Start and end position, full width. A tap opens them zoomable.
  Widget _images(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _ExerciseImagesScreen(item.exercise),
          ),
        ),
        child: _ExerciseImages(item.exercise),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title, {Widget? trailing}) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  Widget _executionBody(BuildContext context, String text) {
    final theme = Theme.of(context);
    if (text.isNotEmpty) return Text(text, style: theme.textTheme.bodyLarge);
    return Text(
      context.l10n.exerciseDescriptionAdd,
      style: theme.textTheme.bodyLarge?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontStyle: FontStyle.italic,
      ),
    );
  }
}

/// The description split into its sections.
class _DescriptionSections {
  const _DescriptionSections(this.execution, this.extras);

  final String execution;

  /// `(title, body)` of each non-empty section after Esecuzione, in order.
  final List<(String, String)> extras;

  static _DescriptionSections parse(
    AppLocalizations l10n,
    SessionExerciseWithSets item,
  ) {
    final titles = [
      l10n.exerciseSectionExecution,
      l10n.exerciseSectionTips,
      l10n.exerciseSectionMistakes,
      l10n.exerciseSectionNotes,
    ];
    final bodies = _splitByHeadings(item.exercise.description ?? '', titles);
    final notes = [
      bodies[l10n.exerciseSectionNotes],
      item.target.notes,
    ].where((text) => text != null && text.isNotEmpty).join('\n');
    bodies[l10n.exerciseSectionNotes] = notes;
    return _DescriptionSections(bodies[titles.first] ?? '', [
      for (final title in titles.skip(1))
        if (bodies[title] case final body? when body.isNotEmpty) (title, body),
    ]);
  }

  /// A line that is only a title, with an optional colon, starts that
  /// section; the text before the first title is Esecuzione.
  static Map<String, String> _splitByHeadings(
    String text,
    List<String> titles,
  ) {
    final buffers = {for (final title in titles) title: StringBuffer()};
    final lookup = {for (final title in titles) title.toLowerCase(): title};
    var current = titles.first;
    for (final line in text.split('\n')) {
      final heading = lookup[_headingKey(line)];
      if (heading != null) {
        current = heading;
        continue;
      }
      buffers[current]!.writeln(line);
    }
    return buffers.map(
      (title, buffer) => MapEntry(title, buffer.toString().trim()),
    );
  }

  static String _headingKey(String line) {
    final trimmed = line.trim();
    final withoutColon = trimmed.endsWith(':')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
    return withoutColon.trim().toLowerCase();
  }
}
