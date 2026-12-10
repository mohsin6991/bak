import 'package:bak/focus/book.dart';
import 'package:bak/main.dart';
import 'package:bak/rules/opening_rule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'native event opens the pause and scopes the break to its ticket',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final messenger = tester.binding.defaultBinaryMessenger;
      var taken = false;
      final breaks = <Object?>[];
      final dismissed = <Object?>[];
      messenger.setMockMethodCallHandler(OpeningRule.channel, (call) async {
        switch (call.method) {
          case 'status':
            return {
              'connected': true,
              'targets': ['sample.app'],
            };
          case 'takePrompt':
            if (taken) return null;
            taken = true;
            return {'ticket': 'native-test-event', 'label': 'Sample app'};
          case 'break':
            breaks.add(call.arguments);
            return null;
          case 'dismissPrompt':
            dismissed.add(call.arguments);
            return null;
          default:
            return null;
        }
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(OpeningRule.channel, null),
      );
      final book = FocusBook((_) {}, now: () => 1000)..write({'welcome': true});
      await tester.pumpWidget(BakApp(book: book));
      await tester.pumpAndSettle();
      expect(find.text('Pause before you open'), findsOneWidget);
      expect(find.textContaining('Sample app'), findsOneWidget);
      expect(breaks, isEmpty);

      await tester.tap(find.text('Consider a break'));
      await tester.pumpAndSettle();
      expect(find.textContaining('this app only'), findsOneWidget);
      await tester.tap(find.text('10 minutes'));
      await tester.pumpAndSettle();
      expect(breaks, [
        {'ticket': 'native-test-event', 'minutes': 10},
      ]);
      expect(dismissed, [
        {'ticket': 'native-test-event'},
      ]);
    },
  );
}
