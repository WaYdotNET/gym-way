import 'package:flutter/foundation.dart';

/// Where the user was in the open workout. It lives above every screen, so a
/// reopened workout shows the same exercise.
///
/// It notifies its listeners only when a swap moves the place to another
/// row, because the focus view must then jump to that row.
class WorkoutPlace extends ChangeNotifier {
  int? _sessionId;

  /// The session exercise of the focus view in the cards layout; `null`
  /// shows the grid.
  int? focusedId;

  /// The expanded row of the list layout, once the user expands or
  /// collapses a row or logs a set. Before that, the next exercise to do is
  /// expanded.
  int? expandedId;
  bool expansionChosen = false;

  /// Forgets the place of another session.
  void openSession(int sessionId) {
    if (_sessionId == sessionId) return;
    _sessionId = sessionId;
    focusedId = null;
    expandedId = null;
    expansionChosen = false;
  }

  /// Shows [sessionExerciseId] in both layouts.
  void show(int sessionExerciseId) {
    focusedId = sessionExerciseId;
    expandedId = sessionExerciseId;
    expansionChosen = true;
  }

  /// Moves the place from the row [from] to the row [to] in the layout that
  /// shows [from]. Nothing changes when no layout shows [from].
  void moveTo({required int from, required int to}) {
    if (from == to) return;
    final focused = focusedId == from;
    final expanded = expandedId == from;
    if (!focused && !expanded) return;
    if (focused) focusedId = to;
    if (expanded) expandedId = to;
    notifyListeners();
  }
}
