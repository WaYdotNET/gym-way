import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/app_scope.dart';
import 'package:gym_way/data/app_settings.dart';
import 'package:gym_way/data/backup_service.dart';
import 'package:gym_way/data/database.dart';
import 'package:gym_way/data/exercise_photo_store.dart';
import 'package:gym_way/data/plan_repository.dart';
import 'package:gym_way/data/session_repository.dart';
import 'package:gym_way/domain/models.dart';
import 'package:gym_way/features/workout/exercise_focus_view.dart';
import 'package:gym_way/features/workout/rest_timer.dart';
import 'package:gym_way/features/workout/session_effects.dart';
import 'package:gym_way/features/workout/workout_place.dart';
import 'package:gym_way/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'recording_rest_alarm.dart';

class _NoEffects implements SessionEffects {
  @override
  Future<void> keepScreenOn(bool on) async {}
}

/// A squat with the catalog secondaries of `Barbell_Squat`, or with
/// [secondaryMuscles] when given.
SessionExerciseWithSets _squat({
  String? secondaryMuscles = 'calves,glutes,hamstrings,lower back',
}) {
  return SessionExerciseWithSets(
    target: const SessionExercise(
      id: 1,
      sessionId: 1,
      exerciseId: 1,
      position: 0,
      notes: '',
    ),
    exercise: Exercise(
      id: 1,
      name: 'Squat',
      catalogId: 'Barbell_Squat',
      primaryMuscle: 'quadriceps',
      secondaryMuscles: secondaryMuscles,
    ),
    sets: const [],
  );
}

/// The asset names of the SVG layers, bottom first.
List<String> _svgAssets(WidgetTester tester) => [
  for (final svg in tester.widgetList<SvgPicture>(find.byType(SvgPicture)))
    (svg.bytesLoader as SvgAssetLoader).assetName,
];

void main() {
  late AppDatabase db;
  late AppSettings settings;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    settings = await AppSettings.load(SharedPreferencesAsync());
  });

  tearDown(() => db.close());

  Future<void> showMusclesTab(
    WidgetTester tester,
    SessionExerciseWithSets item,
  ) async {
    final photos = ExercisePhotoStore(Directory.systemTemp.createTempSync());
    await tester.pumpWidget(
      AppScope(
        db: db,
        plans: PlanRepository(db),
        sessions: SessionRepository(db),
        backup: BackupService(db, photos: photos),
        effects: _NoEffects(),
        photos: photos,
        settings: settings,
        restTimer: RestTimer(RecordingRestAlarm()),
        workoutPlace: WorkoutPlace(),
        child: MaterialApp(
          locale: const Locale('it'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: ExerciseFocusView(
              exercises: [item],
              initialIndex: 0,
              onPageChanged: (_) {},
              buildPanel: (_, _) => const SizedBox(),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Muscoli'));
    await tester.pumpAndSettle();
  }

  testWidgets('the map draws the body, the secondaries, then the primary', (
    tester,
  ) async {
    await showMusclesTab(tester, _squat());

    expect(_svgAssets(tester), [
      'assets/muscles/muscle_body.svg',
      'assets/muscles/muscle_calves.svg',
      'assets/muscles/muscle_glutes.svg',
      'assets/muscles/muscle_hamstrings.svg',
      'assets/muscles/muscle_lower_back.svg',
      'assets/muscles/muscle_quadriceps.svg',
    ]);
  });

  testWidgets('the female figure uses the female body and overlays', (
    tester,
  ) async {
    await tester.runAsync(() => settings.setBodyFigure(BodyFigure.female));

    await showMusclesTab(tester, _squat(secondaryMuscles: 'glutes'));

    expect(_svgAssets(tester), [
      'assets/muscles/muscle_body_female.svg',
      'assets/muscles/muscle_glutes_female.svg',
      'assets/muscles/muscle_quadriceps_female.svg',
    ]);
  });

  testWidgets('the legend names the secondary muscles in words', (
    tester,
  ) async {
    await showMusclesTab(tester, _squat());

    expect(find.text('Secondari'), findsOneWidget);
    expect(find.text('Polpacci'), findsOneWidget);
    expect(find.text('Lombari'), findsOneWidget);
  });

  testWidgets('the legend hides Secondari when there are none', (tester) async {
    await showMusclesTab(tester, _squat(secondaryMuscles: null));

    expect(find.text('Principale'), findsOneWidget);
    expect(find.text('Secondari'), findsNothing);
  });
}
