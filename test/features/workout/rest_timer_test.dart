import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/features/workout/rest_timer.dart';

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
}
