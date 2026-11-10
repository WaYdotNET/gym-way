import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/features/workout/rest_store.dart';
import 'package:gym_way/features/workout/rest_timer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'recording_rest_alarm.dart';

void main() {
  final start = DateTime(2026, 10, 4, 18);
  const chestPressText = (
    channel: 'Fine recupero',
    title: 'Recupero finito',
    body: 'Chest press · serie successiva',
  );
  late RecordingRestAlarm alarm;

  setUp(() => alarm = RecordingRestAlarm());

  /// The wall clock follows the fake time plus [sleep], the time the phone
  /// slept while the [Timer] clock stood still.
  RestTimer timerOn(FakeAsync async, {Duration Function()? sleep}) => RestTimer(
    alarm,
    now: () => start.add(async.elapsed + (sleep?.call() ?? Duration.zero)),
  );

  void startChestPress(RestTimer timer, {int seconds = 60}) => timer.start(
    sessionId: 1,
    sessionExerciseId: 10,
    exerciseName: 'Chest press',
    seconds: seconds,
    alarm: chestPressText,
    sound: true,
    vibration: true,
  );

  test('the time left follows the wall clock', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);

      async.elapse(const Duration(seconds: 15));

      expect(timer.left, const Duration(seconds: 45));
      expect(timer.rest!.exerciseName, 'Chest press');
      timer.dispose();
    });
  });

  test('a started rest schedules the alarm at its end', () {
    fakeAsync((async) {
      final timer = timerOn(async);

      startChestPress(timer);

      expect(alarm.scheduled?.at, DateTime(2026, 10, 4, 18, 1));
      expect(alarm.scheduled?.text, chestPressText);
    });
  });

  test('a rest that runs to the end ends and keeps its alarm', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);

      async.elapse(const Duration(seconds: 120));

      expect(timer.rest, isNull);
      expect(timer.left, Duration.zero);
      expect(alarm.calls, ['schedule']);
    });
  });

  test('a skipped rest removes the alarm', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);

      async.elapse(const Duration(seconds: 10));
      timer.skip();

      expect(alarm.calls, ['schedule', 'cancel']);
      expect(alarm.scheduled, isNull);
      expect(timer.rest, isNull);
    });
  });

  test('skip without a rest does not touch the alarm', () {
    fakeAsync((async) {
      final timer = timerOn(async);

      timer.skip();

      expect(alarm.calls, isEmpty);
    });
  });

  test('a paused rest keeps its time left as time passes', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);
      async.elapse(const Duration(seconds: 15));

      timer.pause();
      async.elapse(const Duration(seconds: 100));

      expect(timer.left, const Duration(seconds: 45));
      expect(timer.rest!.isPaused, isTrue);
    });
  });

  test('a paused rest removes the alarm', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);
      async.elapse(const Duration(seconds: 15));

      timer.pause();

      expect(alarm.calls, ['schedule', 'cancel']);
      expect(alarm.scheduled, isNull);
    });
  });

  test('a resumed rest runs on from its time left', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);
      async.elapse(const Duration(seconds: 15));
      timer.pause();
      async.elapse(const Duration(seconds: 30));

      timer.resume();
      async.elapse(const Duration(seconds: 5));

      expect(timer.left, const Duration(seconds: 40));
      expect(timer.rest!.isPaused, isFalse);
    });
  });

  test('a resumed rest ends when its time left runs out', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);
      async.elapse(const Duration(seconds: 15));
      timer.pause();
      async.elapse(const Duration(seconds: 30));
      timer.resume();

      async.elapse(const Duration(seconds: 45));

      expect(timer.rest, isNull);
    });
  });

  test('a resumed rest schedules the alarm at its new end', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);
      async.elapse(const Duration(seconds: 15));
      timer.pause();
      async.elapse(const Duration(seconds: 30));

      timer.resume();

      expect(alarm.calls, ['schedule', 'cancel', 'schedule']);
      expect(alarm.scheduled?.at, DateTime(2026, 10, 4, 18, 1, 30));
      expect(alarm.scheduled?.text, chestPressText);
    });
  });

  test('a skipped paused rest is cleared', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);
      timer.pause();

      timer.skip();

      expect(timer.rest, isNull);
      expect(timer.left, Duration.zero);
      expect(alarm.scheduled, isNull);
    });
  });

  test('after an app resume a paused rest stays paused', () {
    fakeAsync((async) {
      var slept = Duration.zero;
      final timer = timerOn(async, sleep: () => slept);
      startChestPress(timer);
      async.elapse(const Duration(seconds: 15));
      timer.pause();

      slept = const Duration(minutes: 10);
      timer.resync();
      async.elapse(Duration.zero);

      expect(timer.left, const Duration(seconds: 45));
      expect(alarm.calls, ['schedule', 'cancel']);
    });
  });

  test('a new rest moves the alarm to its own end', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);
      async.elapse(const Duration(seconds: 30));

      timer.start(
        sessionId: 1,
        sessionExerciseId: 11,
        exerciseName: 'Shoulder press',
        seconds: 90,
        alarm: chestPressText,
        sound: true,
        vibration: true,
      );

      expect(alarm.scheduled?.at, DateTime(2026, 10, 4, 18, 2));
      expect(timer.rest!.sessionExerciseId, 11);
    });
  });

  test('clearing a session removes only the alarm of that session', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);

      timer.clearSession(2);
      expect(alarm.scheduled, isNotNull);
      timer.clearSession(1);

      expect(alarm.scheduled, isNull);
      expect(timer.rest, isNull);
    });
  });

  test('after a resume a rest that ended during sleep ends at once', () {
    fakeAsync((async) {
      var slept = Duration.zero;
      final timer = timerOn(async, sleep: () => slept);
      startChestPress(timer);
      async.elapse(const Duration(seconds: 10));

      slept = const Duration(seconds: 55);
      timer.resync();
      async.elapse(Duration.zero);

      expect(timer.rest, isNull);
      expect(alarm.calls, ['schedule']);
    });
  });

  test('a refused permission is reported at the first check only', () async {
    alarm = RecordingRestAlarm(permitted: false);
    final timer = RestTimer(alarm, now: () => start);

    final first = await timer.alarmBlockedFirstTime();
    final second = await timer.alarmBlockedFirstTime();

    expect([first, second], [true, false]);
    expect(alarm.permissionRequests, 1);
  });

  test('a granted permission is not reported', () async {
    final timer = RestTimer(alarm, now: () => start);

    expect(await timer.alarmBlockedFirstTime(), isFalse);
  });

  group('a stored rest', () {
    late RecordingRestAlarm nextRunAlarm;

    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      nextRunAlarm = RecordingRestAlarm();
    });

    RestTimer storingTimer(FakeAsync async, RecordingRestAlarm alarm) =>
        RestTimer(
          alarm,
          now: () => start.add(async.elapsed),
          store: RestStore(SharedPreferencesAsync()),
        );

    /// The timer of the next app run, after it read the stored rest.
    RestTimer restoredTimer(FakeAsync async, {bool live = true}) {
      final timer = storingTimer(async, nextRunAlarm);
      timer.restore(isLive: (_) async => live);
      async.flushMicrotasks();
      return timer;
    }

    /// The rest in the storage, read by a store of a new app run.
    SavedRest? storedRest(FakeAsync async) {
      late final SavedRest? saved;
      RestStore(SharedPreferencesAsync()).load().then((s) => saved = s);
      async.flushMicrotasks();
      return saved;
    }

    test('a restored running rest counts down from its stored end', () {
      fakeAsync((async) {
        final before = storingTimer(async, alarm);
        startChestPress(before);
        async.elapse(const Duration(seconds: 20));
        before.dispose();

        final after = restoredTimer(async);

        expect(after.left, const Duration(seconds: 40));
        expect(after.rest!.isPaused, isFalse);
        expect(after.rest!.exerciseName, 'Chest press');
      });
    });

    test('a restored running rest replaces its alarm at the same end', () {
      fakeAsync((async) {
        final before = storingTimer(async, alarm);
        startChestPress(before);
        async.elapse(const Duration(seconds: 20));
        before.dispose();

        restoredTimer(async);

        expect(nextRunAlarm.calls, ['schedule']);
        expect(nextRunAlarm.scheduled?.at, DateTime(2026, 10, 4, 18, 1));
        expect(nextRunAlarm.scheduled?.text, chestPressText);
      });
    });

    test('a restored running rest ends at its stored end', () {
      fakeAsync((async) {
        final before = storingTimer(async, alarm);
        startChestPress(before);
        async.elapse(const Duration(seconds: 20));
        before.dispose();
        final after = restoredTimer(async);

        async.elapse(const Duration(seconds: 40));

        expect(after.rest, isNull);
        expect(storedRest(async), isNull);
      });
    });

    test('a rest that ended while the app was closed is cleared', () {
      fakeAsync((async) {
        final before = storingTimer(async, alarm);
        startChestPress(before);
        before.dispose();
        async.elapse(const Duration(seconds: 90));

        final after = restoredTimer(async);

        expect(after.rest, isNull);
        expect(nextRunAlarm.calls, isEmpty);
        expect(storedRest(async), isNull);
      });
    });

    test('a restored paused rest stays paused with its time left', () {
      fakeAsync((async) {
        final before = storingTimer(async, alarm);
        startChestPress(before);
        async.elapse(const Duration(seconds: 15));
        before.pause();
        before.dispose();
        async.elapse(const Duration(minutes: 10));

        final after = restoredTimer(async);

        expect(after.rest!.isPaused, isTrue);
        expect(after.left, const Duration(seconds: 45));
        expect(nextRunAlarm.calls, isEmpty);
      });
    });

    test('a restored paused rest resumes with its stored alarm', () {
      fakeAsync((async) {
        final before = storingTimer(async, alarm);
        startChestPress(before);
        async.elapse(const Duration(seconds: 15));
        before.pause();
        before.dispose();
        async.elapse(const Duration(minutes: 10));
        final after = restoredTimer(async);

        after.resume();

        expect(nextRunAlarm.scheduled?.at, DateTime(2026, 10, 4, 18, 11));
        expect(nextRunAlarm.scheduled?.text, chestPressText);
      });
    });

    test('a skipped rest is removed from the storage', () {
      fakeAsync((async) {
        final before = storingTimer(async, alarm);
        startChestPress(before);
        async.elapse(const Duration(seconds: 10));

        before.skip();
        async.flushMicrotasks();

        expect(storedRest(async), isNull);
        expect(restoredTimer(async).rest, isNull);
      });
    });

    test('a rest of a closed session is cleared with its alarm', () {
      fakeAsync((async) {
        final before = storingTimer(async, alarm);
        startChestPress(before);
        async.elapse(const Duration(seconds: 10));
        before.dispose();

        final after = restoredTimer(async, live: false);

        expect(after.rest, isNull);
        expect(nextRunAlarm.calls, ['cancel']);
        expect(storedRest(async), isNull);
      });
    });

    test('a paused rest of a closed session is cleared without alarm', () {
      fakeAsync((async) {
        final before = storingTimer(async, alarm);
        startChestPress(before);
        before.pause();
        before.dispose();

        final after = restoredTimer(async, live: false);

        expect(after.rest, isNull);
        expect(nextRunAlarm.calls, isEmpty);
      });
    });
  });
}
