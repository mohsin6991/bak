import 'package:bak/focus/book.dart';
import 'package:bak/home/meadow_navigation.dart';
import 'package:bak/main.dart';
import 'package:bak/rules/opening_rule.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('named lists persist; editing and deleting keep current Focus apps', () {
    String? saved;
    var book = FocusBook((value) => saved = value, now: () => 1000);
    final apps = {'app.video', 'app.game'};
    book.saveAppList('  Study  ', apps);
    apps.clear(); // Save took a copy.
    book.saveAppList('Evening', {'app.video'});
    expect(book.savedAppLists.map((list) => list.id).toSet(), hasLength(2));
    expect(() => book.saveAppList('study', {'app.video'}), throwsStateError);
    expect(() => book.saveAppList('Empty', {}), throwsStateError);
    book = FocusBook((value) => saved = value, now: () => 1000, stored: saved);
    final list = book.savedAppLists.first;
    expect(list.name, 'Study');
    expect(list.apps, {'app.video', 'app.game'});
    expect(list.availableAmong({'app.video', 'app.other'}), {'app.video'});
    book.start(25, '', apps: list.apps);
    book.saveAppList('Renamed', {'app.video'}, id: list.id);
    book.deleteAppList(list.id);
    expect(book.savedAppLists.map((list) => list.name), ['Evening']);
    expect(book.activeFocusApps.toSet(), {'app.video', 'app.game'});
  });

  testWidgets(
    'Create via Block and apply in Bedtime and Focus without saving a rule',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final operations = <String>[];
      final bridge = tester.binding.defaultBinaryMessenger;
      bridge.setMockMethodCallHandler(OpeningRule.channel, (call) async {
        operations.add(call.method);
        return switch (call.method) {
          'status' => {
            'connected': true,
            'targets': <String>[],
            'hasUsageAccess': true,
          },
          'apps' => {'app.video': 'Video app', 'app.game': 'Game app'},
          'appUsage' => <String, int>{},
          _ => null,
        };
      });
      addTearDown(
        () => bridge.setMockMethodCallHandler(OpeningRule.channel, null),
      );
      final book = FocusBook((_) {}, now: () => 1000)..write({'welcome': true});
      await tester.pumpWidget(BakApp(book: book));
      await tester.pumpAndSettle();

      Future<void> hit(Finder finder) async {
        await Scrollable.ensureVisible(tester.element(finder), alignment: .35);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> tap(String label) => hit(find.text(label));

      await tap('Block');
      await tap('Saved app lists');
      await tap('New app list');
      await tester.enterText(find.byType(TextFormField), 'Study');
      await tap('Choose apps for the list');
      final saveList = find.widgetWithText(FilledButton, 'Save app list');
      expect(tester.widget<FilledButton>(saveList).onPressed, isNull);
      await tap('Video app');
      await tap('Save app list');
      expect(book.savedAppLists.single.apps, {'app.video'});

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap('Bedtime');
      await tap('Game app');
      await tap('Use a saved app list');
      await tap('Study');
      bool? selected(String name) => tester
          .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, name))
          .value;
      expect(selected('Video app'), true);
      expect(selected('Game app'), false); // the draft was replaced, not merged
      expect(operations, isNot(contains('schedule')));

      await tester.pageBack();
      await tester.pumpAndSettle();
      await hit(
        find.descendant(
          of: find.byType(MeadowNavigation),
          matching: find.text('Focus'),
        ),
      );
      await tap('Choose apps to block');
      await tap('Use a saved app list');
      await tap('Study');
      expect(selected('Video app'), true);
      await tap('Use selected apps');
      expect(find.text('1 app selected for this session.'), findsOneWidget);
      expect(operations, isNot(contains('syncFocus')));
    },
  );
}
