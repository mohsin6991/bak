import 'package:bak/focus/book.dart';
import 'package:bak/main.dart';
import 'package:bak/rules/opening_rule.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Pomodoro catches up after restart and logs work without breaks', () {
    var now = 1000;
    String? saved;
    FocusBook restore() =>
        FocusBook((value) => saved = value, now: () => now, stored: saved);
    var book = restore()..start(1, '', rounds: 3, breakMinutes: 1);
    expect(book.active!['plan'], 300000);
    now += 70000;
    book = restore();
    expect(book.pomodoro!.phaseAt(book.elapsed), (
      round: 1,
      resting: true,
      elapsed: 10000,
      duration: 60000,
    ));
    expect(book.pomodoro!.remainingWorkWindows(book.elapsed), [
      [50000, 110000],
      [170000, 230000],
    ]);
    book.togglePause();
    now += 900000;
    book = restore();
    expect(book.elapsed, 70000);
    book.togglePause();
    now += 235000;
    book = restore();
    expect(book.active, isNull);
    expect(book.history.single['actual'], 180000);
    expect(book.history.single['plan'], 180000);
    expect(book.history.single['complete'], true);
    expect(book.history.single['end'], now - 5000);
    expect(restore().history.length, 1);
  });

  test('Ending partway through a break adds no break minutes', () {
    var now = 0;
    final book = FocusBook((_) {}, now: () => now)
      ..start(1, '', rounds: 2, breakMinutes: 1);
    now = 90000;
    book.end();
    expect(book.history.single['actual'], 60000);
    expect(book.history.single['complete'], false);
  });

  testWidgets('Focus screens transition; Android receives all work windows', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    var now = 1000;
    final calls = <Map<Object?, Object?>>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(OpeningRule.channel, (call) async {
      switch (call.method) {
        case 'status':
          return {'connected': true, 'targets': <String>[]};
        case 'takePrompt':
          return null;
        case 'apps':
          return {'app.video': 'Video'};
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
    Future<void> tap(String label) async {
      final text = find.text(label);
      await Scrollable.ensureVisible(tester.element(text), alignment: .4);
      await tester.pumpAndSettle();
      await tester.tap(text);
      await tester.pumpAndSettle();
    }

    await tap('Start focus');
    await tap('Pomodoro');
    await tap('3 min break');
    await tap('2 rounds');
    await tap('Choose apps to block');
    await tap('Video');
    await tap('Use selected apps');
    await tap('Start focus');

    expect(find.text('Focus time'), findsOneWidget);
    expect(find.text('Round 1 of 2'), findsOneWidget);
    expect(calls.single, {
      'session': 1000,
      'targets': ['app.video'],
      'remainingMs': 3180000,
      'workWindows': [
        [0, 1500000],
        [1680000, 3180000],
      ],
    });

    now += 1500000;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Break time'), findsOneWidget);
    expect(
      find.textContaining('Your other rules still apply.'),
      findsOneWidget,
    );
    expect(calls, hasLength(1)); // Android already has the full schedule.

    now += 180000;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Round 2 of 2'), findsOneWidget);
    expect(find.text('Focus time'), findsOneWidget);

    now += 1500000;
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(book.active, isNull);
    expect(book.history.single['actual'], 3000000);
    expect(calls.last, {'targets': [], 'remainingMs': 0});
  });
}
