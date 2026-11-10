import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/data/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesAsync prefs;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
  });

  test('the text scale is normal when nothing is stored', () async {
    final settings = await AppSettings.load(prefs);

    expect(settings.textScale.value, 1.0);
  });

  test('a chosen text scale is kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setTextScale(1.2);
    final reloaded = await AppSettings.load(prefs);

    expect(settings.textScale.value, 1.2);
    expect(reloaded.textScale.value, 1.2);
  });

  test('an unknown stored text scale loads as normal', () async {
    await prefs.setDouble('textScale', 3.0);

    final settings = await AppSettings.load(prefs);

    expect(settings.textScale.value, 1.0);
  });

  test('setting an unknown text scale stores the normal size', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setTextScale(2.0);
    final reloaded = await AppSettings.load(prefs);

    expect(settings.textScale.value, 1.0);
    expect(reloaded.textScale.value, 1.0);
  });

  test('the last seen version is null when nothing is stored', () async {
    final settings = await AppSettings.load(prefs);

    expect(settings.lastSeenVersion, isNull);
  });

  test('a stored last seen version is kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setLastSeenVersion('0.9.0');
    final reloaded = await AppSettings.load(prefs);

    expect(settings.lastSeenVersion, '0.9.0');
    expect(reloaded.lastSeenVersion, '0.9.0');
  });

  test('the muscle maps show the male body when nothing is stored', () async {
    final settings = await AppSettings.load(prefs);

    expect(settings.bodyFigure.value, BodyFigure.male);
  });

  test('a chosen body figure is kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setBodyFigure(BodyFigure.female);
    final reloaded = await AppSettings.load(prefs);

    expect(settings.bodyFigure.value, BodyFigure.female);
    expect(reloaded.bodyFigure.value, BodyFigure.female);
  });

  test('the weight step is 2.5 kg when nothing is stored', () async {
    final settings = await AppSettings.load(prefs);

    expect(settings.weightStep.value, 2.5);
  });

  test('a chosen weight step is kept after a new load', () async {
    final settings = await AppSettings.load(prefs);

    await settings.setWeightStep(1.25);
    final reloaded = await AppSettings.load(prefs);

    expect(settings.weightStep.value, 1.25);
    expect(reloaded.weightStep.value, 1.25);
  });

  test('setting an unknown weight step stores 2.5 kg', () async {
    final settings = await AppSettings.load(prefs);
    await settings.setWeightStep(5);

    await settings.setWeightStep(3);
    final reloaded = await AppSettings.load(prefs);

    expect(settings.weightStep.value, 2.5);
    expect(reloaded.weightStep.value, 2.5);
  });

  test('an unknown stored weight step loads as 2.5 kg', () async {
    await prefs.setDouble('weightStep', 7.5);

    final settings = await AppSettings.load(prefs);

    expect(settings.weightStep.value, 2.5);
  });
}
