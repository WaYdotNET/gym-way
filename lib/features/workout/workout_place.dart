/// Where the user was in the open workout. It lives above every screen, so a
/// reopened workout shows the same exercise.
class WorkoutPlace {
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
}
