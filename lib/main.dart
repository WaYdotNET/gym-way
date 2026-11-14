import 'dart:io';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'app_scope.dart';
import 'data/app_settings.dart';
import 'data/auto_backup.dart';
import 'data/backup_service.dart';
import 'data/catalog.dart';
import 'data/database.dart';
import 'data/exercise_photo_store.dart';
import 'data/plan_repository.dart';
import 'data/seed.dart';
import 'data/session_repository.dart';
import 'features/settings/device_jobs.dart';
import 'features/workout/rest_alarm.dart';
import 'features/workout/rest_store.dart';
import 'features/workout/rest_timer.dart';
import 'features/workout/session_effects.dart';
import 'features/workout/workout_place.dart';
import 'features/workout/workout_reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initializeDateFormatting('it_IT');
  Intl.defaultLocale = 'it_IT';
  await initLocalTimeZone();

  var freshInstall = false;
  final db = AppDatabase(
    driftDatabase(name: 'gym_way'),
    onFirstCreate: (db) {
      freshInstall = true;
      return _populate(db);
    },
  );
  final documents = await getApplicationDocumentsDirectory();
  final photos = ExercisePhotoStore(
    Directory('${documents.path}/exercise_photos'),
  );
  final prefs = SharedPreferencesAsync();
  final settings = await AppSettings.load(prefs);
  // This query opens the database, so `onFirstCreate` has run before the
  // value of `freshInstall` goes to AppScope.
  await fillMissingDescriptions(
    db,
    loadCatalog: () => rootBundle.loadString(catalogAsset),
  );
  await fillMissingSecondaryMuscles(
    db,
    loadCatalog: () => rootBundle.loadString(catalogAsset),
  );
  final restAlarm = await DeviceRestAlarm.create();
  final restTimer = RestTimer(restAlarm, store: RestStore(prefs));
  await restTimer.restore(isLive: (rest) => restSessionIsOpen(db, rest));
  final plans = PlanRepository(db);
  final sessions = SessionRepository(db);
  final backup = BackupService(db, photos: photos);
  runApp(
    AppScope(
      db: db,
      plans: plans,
      sessions: sessions,
      backup: backup,
      effects: const DeviceSessionEffects(),
      photos: photos,
      settings: settings,
      restTimer: restTimer,
      workoutPlace: WorkoutPlace(),
      freshInstall: freshInstall,
      child: DeviceJobs(
        autoBackup: AutoBackup(
          settings: settings,
          exportJson: backup.exportJson,
          store: DirectoryBackupStore(sharedBackupDirectory),
        ),
        reminders: WorkoutReminders(
          settings: settings,
          scheduler: DeviceReminderScheduler(await androidNotifications()),
          nextDay: () => nextPlannedDay(plans, sessions),
        ),
        child: const GymWayApp(),
      ),
    ),
  );
}

/// The seed plan goes in first, so its exercises keep their Italian names
/// and the catalog rows with the same catalog id are skipped.
Future<void> _populate(AppDatabase db) async {
  await insertSeedPlan(db);
  await insertCatalog(db, await rootBundle.loadString(catalogAsset));
}
