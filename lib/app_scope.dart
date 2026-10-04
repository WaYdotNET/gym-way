import 'package:flutter/widgets.dart';

import 'data/app_settings.dart';
import 'data/backup_service.dart';
import 'data/database.dart';
import 'data/exercise_photo_store.dart';
import 'data/plan_repository.dart';
import 'data/session_repository.dart';
import 'features/workout/rest_timer.dart';
import 'features/workout/session_effects.dart';
import 'features/workout/workout_place.dart';

/// Hands the app-wide services to every widget below it.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.db,
    required this.plans,
    required this.sessions,
    required this.backup,
    required this.effects,
    required this.photos,
    required this.settings,
    required this.restTimer,
    required this.workoutPlace,
    this.freshInstall = true,
    required super.child,
  });

  final AppDatabase db;
  final PlanRepository plans;
  final SessionRepository sessions;
  final BackupService backup;
  final SessionEffects effects;
  final ExercisePhotoStore photos;
  final AppSettings settings;
  final RestTimer restTimer;
  final WorkoutPlace workoutPlace;

  /// True when this launch created the database. The update notes then do
  /// not show. The default is true, so a host that does not know the value
  /// never shows them.
  final bool freshInstall;

  static AppScope of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this context');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}
