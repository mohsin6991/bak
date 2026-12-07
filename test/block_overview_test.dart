import 'package:bak/focus/book.dart';
import 'package:bak/main.dart';
import 'package:bak/rules/opening_rule.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> tapVisible(WidgetTester tester, String label) async {
  final target = find.text(label);
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.4);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Block tab: Bedtime saves only selected apps and confirms replacement',
    (tester) async {
      final status = <String, dynamic>{
        'connected': true,
        'hasUsageAccess': true,
        'targets': <String>[],
      };
      final saves = <Map<Object?, Object?>>[];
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
            status.addAll(Map<String, dynamic>.from(args));
            status['label'] = 'Video';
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
      expect(find.text('Current rule'), findsOneWidget);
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
        'sched': true,
        'days': 0,
        'from': 22 * 60,
        'to': 7 * 60,
        'limit': 0,
        'opens': 0,
      });
      expect(find.textContaining('Video · Scheduled block'), findsOneWidget);

      await tapVisible(tester, 'Daily Limit');
      await tester.scrollUntilVisible(
        save,
        180,
        scrollable: find.byType(Scrollable).last,
      );
      await tapVisible(tester, 'Save rule');
      expect(find.text('Replace the current rule?'), findsOneWidget);
      await tapVisible(tester, 'Cancel');
      expect(saves, hasLength(1));
      await tapVisible(tester, 'Save rule');
      await tapVisible(tester, 'Replace rule');
      expect(saves.last['limit'], 30);
      expect(saves.last['sched'], false);
      expect(find.textContaining('Video · Daily limit active'), findsOneWidget);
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
