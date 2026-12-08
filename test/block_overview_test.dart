import 'package:bak/focus/book.dart';
import 'package:bak/main.dart';
import 'package:bak/rules/opening_rule.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> tapVisible(WidgetTester tester, String label) =>
    tapTarget(tester, find.text(label));

Future<void> tapTarget(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.4);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Block tab: Bedtime and Daily Limit can use different apps and coexist',
    (tester) async {
      final status = <String, dynamic>{
        'connected': true,
        'hasUsageAccess': true,
        'targets': <String>[],
      };
      final presets = <String, Map<String, dynamic>>{};
      status['presets'] = presets;
      final saves = <Map<Object?, Object?>>[];
      final breaks = <Map<Object?, Object?>>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(OpeningRule.channel, (call) async {
        switch (call.method) {
          case 'takePrompt':
            return null;
          case 'status':
            return status;
          case 'apps':
            return {'app.a': 'Video', 'app.b': 'Games'};
          case 'appUsage':
            return <String, int>{};
          case 'schedule':
            final args = call.arguments as Map<Object?, Object?>;
            saves.add(args);
            final targets = args['targets'] as List;
            presets[args['slot'] as String] = Map<String, dynamic>.from(args)
              ..['label'] = targets.contains('app.a') ? 'Video' : 'Games';
            return null;
          case 'break':
            final args = call.arguments as Map<Object?, Object?>;
            breaks.add(args);
            presets[args['slot']]!['allow'] =
                DateTime.now().millisecondsSinceEpoch + 600000;
            return null;
          case 'end':
            presets.remove(call.arguments['slot']);
            return null;
        }
        throw StateError(call.method);
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(OpeningRule.channel, null),
      );
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final book = FocusBook((_) {}, now: () => 0)..write({'welcome': true});
      await tester.pumpWidget(BakApp(book: book));
      await tester.pumpAndSettle();
      await tapVisible(tester, 'Block');
      expect(find.text('Saved rules'), findsOneWidget);
      await tapVisible(tester, 'Bedtime');
      expect(saves, isEmpty);
      final save = find.widgetWithText(FilledButton, 'Save rule');
      await tester.scrollUntilVisible(
        save,
        180,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.scrollUntilVisible(
        find.text('Video'),
        -180,
        scrollable: find.byType(Scrollable).last,
      );
      await tapVisible(tester, 'Video');
      await tester.scrollUntilVisible(
        save,
        180,
        scrollable: find.byType(Scrollable).last,
      );
      await tapVisible(tester, 'Save rule');
      expect(saves.single, {
        'targets': ['app.a'],
        'slot': 'bedtime',
        'sched': true,
        'days': 0,
        'from': 22 * 60,
        'to': 7 * 60,
        'limit': 0,
        'opens': 0,
      });
      final bedtimeCard = find.byKey(const ValueKey('rule-bedtime'));
      final dailyCard = find.byKey(const ValueKey('rule-daily'));
      expect(
        find.descendant(of: bedtimeCard, matching: find.text('Video')),
        findsOneWidget,
      );

      // Launch the preset, not the identically titled saved-rule card.
      await tapVisible(tester, 'Daily Limit');
      expect(
        tester
            .widget<CheckboxListTile>(
              find.widgetWithText(CheckboxListTile, 'Video'),
            )
            .value,
        isFalse,
      );
      await tapVisible(tester, 'Games');
      await tester.scrollUntilVisible(
        save,
        180,
        scrollable: find.byType(Scrollable).last,
      );
      await tapVisible(tester, 'Save rule');
      expect(saves, hasLength(2));
      expect(saves.last['slot'], 'daily');
      expect(saves.last['targets'], ['app.b']);
      expect(saves.last['limit'], 30);
      expect(saves.last['sched'], false);
      expect(
        find.descendant(of: dailyCard, matching: find.text('Games')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bedtimeCard, matching: find.text('Video')),
        findsOneWidget,
      );

      final breakButton = find.descendant(
        of: bedtimeCard,
        matching: find.text('Take a timed break'),
      );
      await tapTarget(tester, breakButton);
      await tapVisible(tester, 'Consider a break');
      await tapVisible(tester, '10 minutes');
      expect(breaks.single, {'slot': 'bedtime', 'minutes': 10});
      expect(presets['daily']?['allow'], isNull);

      await tapTarget(tester, find.widgetWithText(ListTile, 'Edit Daily Limit'));
      await tester.scrollUntilVisible(
        save,
        180,
        scrollable: find.byType(Scrollable).last,
      );
      await tapVisible(tester, 'Save rule');
      expect(find.text('Replace this rule?'), findsOneWidget);
      await tapVisible(tester, 'Cancel');
      expect(saves, hasLength(2));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapTarget(
        tester,
        find.descendant(
          of: bedtimeCard,
          matching: find.text('End restriction'),
        ),
      );
      expect(bedtimeCard, findsNothing);
      expect(dailyCard, findsOneWidget);
    },
  );

  testWidgets('Daily Limit setup requires usage permission', (tester) async {
    final status = <String, dynamic>{
      'connected': true,
      'hasUsageAccess': false,
      'targets': <String>[],
    };
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(OpeningRule.channel, (call) async {
      switch (call.method) {
        case 'takePrompt':
          return null;
        case 'status':
          return status;
        case 'apps':
          return {'app.a': 'Video'};
        case 'appUsage':
          return null;
        case 'usageSettings':
          status['hasUsageAccess'] = true;
          return null;
      }
      throw StateError(call.method);
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(OpeningRule.channel, null),
    );
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final book = FocusBook((_) {}, now: () => 0)..write({'welcome': true});
    await tester.pumpWidget(BakApp(book: book));
    await tester.pumpAndSettle();
    await tapVisible(tester, 'Block');
    await tapVisible(tester, 'Daily Limit');
    await tapVisible(tester, 'Video');
    final save = find.widgetWithText(FilledButton, 'Save rule');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tapVisible(tester, 'Open usage access settings');
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    expect(
      find.text('Daily time limits need Android usage access.'),
      findsNothing,
    );
  });
}
