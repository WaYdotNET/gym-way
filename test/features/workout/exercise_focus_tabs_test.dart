import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_way/features/workout/exercise_focus_view.dart';
import 'package:intl/intl.dart';

import 'chest_press_history.dart';

const _labels = ['Serie', 'Muscoli', 'Descrizione', 'Andamento'];

/// Loads Roboto from the Flutter SDK. The default test font draws every
/// glyph one em wide, so it cannot tell if a label fits on a phone.
Future<void> _loadRoboto() async {
  final fonts =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final file in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']) {
    final bytes = File('$fonts/$file').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  late ChestPressHistory history;

  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    Intl.defaultLocale = 'it_IT';
    await _loadRoboto();
  });

  setUp(() async => history = await ChestPressHistory.create());

  tearDown(() => history.db.close());

  /// Pumps the focus page of chest press on a 411 dp wide phone with
  /// [textScale].
  Future<void> pumpFocusPage(WidgetTester tester, double textScale) async {
    tester.view.physicalSize = const Size(411, 914);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final item = await tester.runAsync(() async {
      final target = await history.startChestPress(14);
      final items = await history.sessions
          .watchSessionExercises(target.sessionId)
          .first;
      return items.first;
    });
    await history.pump(
      tester,
      ExerciseFocusPage(item: item!, position: '1/9', panel: const SizedBox()),
    );
  }

  RenderParagraph labelParagraph(WidgetTester tester, String label) =>
      tester.renderObject<RenderParagraph>(
        find.descendant(of: find.byType(Tab), matching: find.text(label)),
      );

  testWidgets('the four tab labels fit at normal text size', (tester) async {
    await pumpFocusPage(tester, 1);

    final truncated = _labels.map(
      (label) => (label, labelParagraph(tester, label).didExceedMaxLines),
    );
    expect(truncated, [
      ('Serie', false),
      ('Muscoli', false),
      ('Descrizione', false),
      ('Andamento', false),
    ]);
  });

  testWidgets('the tab labels do not overflow at a large text size', (
    tester,
  ) async {
    await pumpFocusPage(tester, 1.4);

    expect(tester.takeException(), isNull);
    expect(find.byType(Tab), findsNWidgets(4));
  });
}
