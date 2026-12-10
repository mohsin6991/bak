import 'package:bak/focus/book.dart';
import 'package:bak/home/meadow_navigation.dart';
import 'package:bak/main.dart';
import 'package:bak/rules/opening_rule.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> tapVisible(WidgetTester tester, String value) async {
  final finder = find.text(value);
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.42);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void noAnimation(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets('Focus sets only chosen apps and clears on pause and timeout', (
    tester,
  ) async {
    noAnimation(tester);
    var now = 1000;
    final calls = <Map<Object?, Object?>>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(OpeningRule.channel, (call) async {
      switch (call.method) {
        case 'takePrompt':
          return null;
        case 'apps':
          return {'video.app': 'Video app', 'games.app': 'Games app'};
        case 'syncFocus':
          final args = call.arguments as Map<Object?, Object?>;
          calls.add(args);
          return args['remainingMs'] == 0 ? 'off' : 'on';
      }
      throw StateError(call.method);
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(OpeningRule.channel, null),
    );
    final book = FocusBook((_) {}, now: () => now)..write({'welcome': true});
    await tester.pumpWidget(BakApp(book: book));
    await tester.pumpAndSettle();
    await tapVisible(tester, 'Start focus');
    await tapVisible(tester, 'Choose apps to block');
    await tapVisible(tester, 'Video app');
    await tapVisible(tester, 'Cancel');
    expect(calls, isEmpty);
    expect(
      find.text('Timer only. Your saved block rules still apply.'),
      findsOneWidget,
    );

    await tapVisible(tester, 'Choose apps to block');
    expect(
      tester
          .widget<CheckboxListTile>(
            find.widgetWithText(CheckboxListTile, 'Video app'),
          )
          .value,
      false,
    );
    await tapVisible(tester, 'Video app');
    await tapVisible(tester, 'Use selected apps');
    expect(find.text('1 app selected for this session.'), findsOneWidget);
    expect(calls, isEmpty);
    await tapVisible(tester, 'Start focus');
    expect(calls.single, {
      'session': 1000,
      'targets': ['video.app'],
      'remainingMs': 1500000,
    });
    expect(find.text('Focus blocking is on for 1 app.'), findsOneWidget);

    now += 30000;
    await tapVisible(tester, 'Pause');
    expect(calls.last, {'targets': [], 'remainingMs': 0});
    expect(
      find.text('Focus blocking is paused. Your other rules still apply.'),
      findsOneWidget,
    );
    now += 3600000;
    await tapVisible(tester, 'Resume');
    expect(calls.last, {
      'session': 1000,
      'targets': ['video.app'],
      'remainingMs': 1470000,
    });

    now += 1500000;
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(calls.last, {'targets': [], 'remainingMs': 0});
    expect(book.history.single.containsKey('apps'), isFalse);
    expect(book.focusApps, ['video.app']);
  });

  testWidgets(
    'Restored Focus shows when permission is missing and ends cleanly',
    (tester) async {
      noAnimation(tester);
      final calls = <Map<Object?, Object?>>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(OpeningRule.channel, (call) async {
        switch (call.method) {
          case 'takePrompt':
            return null;
          case 'status':
            return {'connected': false, 'targets': <String>[]};
          case 'syncFocus':
            final args = call.arguments as Map<Object?, Object?>;
            calls.add(args);
            return args['remainingMs'] == 0 ? 'off' : 'permission';
        }
        throw StateError(call.method);
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(OpeningRule.channel, null),
      );
      final book = FocusBook((_) {}, now: () => 1000)
        ..write({'welcome': true})
        ..start(1, '', apps: ['video.app']);
      await tester.pumpWidget(BakApp(book: book));
      await tester.pumpAndSettle();
      expect(calls.single, {
        'session': 1000,
        'targets': ['video.app'],
        'remainingMs': 60000,
      });
      await tester.tap(
        find.descendant(
          of: find.byType(MeadowNavigation),
          matching: find.text('Focus'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'The timer is running, but app blocking needs Android Accessibility.',
        ),
        findsOneWidget,
      );
      await tapVisible(tester, 'End session');
      await tester.tap(find.widgetWithText(FilledButton, 'End session'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(book.active, isNull);
      expect(calls.last, {'targets': [], 'remainingMs': 0});
    },
  );
}
