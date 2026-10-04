import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/features/workout/rest_timer.dart';
import 'package:gym_way/features/workout/session_effects.dart';

class _CountingEffects implements SessionEffects {
  int alerts = 0;

  @override
  Future<void> keepScreenOn(bool on) async {}

  @override
  Future<void> alertRestFinished() async => alerts++;
}

void main() {
  final start = DateTime(2026, 10, 4, 18);
  late _CountingEffects effects;

  setUp(() => effects = _CountingEffects());

  /// The wall clock follows the fake time plus [sleep], the time the phone
  /// slept while the [Timer] clock stood still.
  RestTimer timerOn(FakeAsync async, {Duration Function()? sleep}) => RestTimer(
    effects,
    now: () => start.add(async.elapsed + (sleep?.call() ?? Duration.zero)),
  );

  void startChestPress(RestTimer timer, {int seconds = 60}) => timer.start(
    sessionId: 1,
    sessionExerciseId: 10,
    exerciseName: 'Chest press',
    seconds: seconds,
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

  test('a rest that runs to the end alerts once and ends', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);

      async.elapse(const Duration(seconds: 120));

      expect(effects.alerts, 1);
      expect(timer.rest, isNull);
      expect(timer.left, Duration.zero);
    });
  });

  test('a skipped rest ends without an alert', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);

      async.elapse(const Duration(seconds: 10));
      timer.skip();
      async.elapse(const Duration(seconds: 60));

      expect(effects.alerts, 0);
      expect(timer.rest, isNull);
    });
  });

  test('a new rest replaces the running rest', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);
      async.elapse(const Duration(seconds: 30));

      timer.start(
        sessionId: 1,
        sessionExerciseId: 11,
        exerciseName: 'Shoulder press',
        seconds: 90,
      );
      async.elapse(const Duration(seconds: 60));

      expect(effects.alerts, 0);
      expect(timer.rest!.sessionExerciseId, 11);
      async.elapse(const Duration(seconds: 30));
      expect(effects.alerts, 1);
    });
  });

  test('clearing a session stops only the rest of that session', () {
    fakeAsync((async) {
      final timer = timerOn(async);
      startChestPress(timer);

      timer.clearSession(2);
      expect(timer.rest, isNotNull);
      timer.clearSession(1);
      async.elapse(const Duration(seconds: 60));

      expect(timer.rest, isNull);
      expect(effects.alerts, 0);
    });
  });

  test('after a resume a rest that ended during sleep alerts at once', () {
    fakeAsync((async) {
      var slept = Duration.zero;
      final timer = timerOn(async, sleep: () => slept);
      startChestPress(timer);
      async.elapse(const Duration(seconds: 10));

      slept = const Duration(seconds: 55);
      timer.resync();
      async.elapse(Duration.zero);

      expect(effects.alerts, 1);
      expect(timer.rest, isNull);
    });
  });
}
