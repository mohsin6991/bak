import 'package:bak/main.dart';
import 'package:bak/focus/book.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('welcome, start and pause a session', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final book = FocusBook((_) {}, now: () => 1000);
    await tester.pumpWidget(BakApp(book: book));
    await tester.pumpAndSettle();
    Future<void> tapText(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tapText('Get started');
    await tapText('Start focus'); // Home hero -> Focus tab
    await tapText('Start focus'); // begin the session
    await tapText('Pause');
    expect(find.text('Resume'), findsOneWidget);
  });
  test('pause and restart exclude paused time and record completion once', () {
    var now = 100000;
    String? stored;
    FocusBook open() =>
        FocusBook((value) => stored = value, now: () => now, stored: stored);
    var book = open()..start(1, 'Read');
    now += 15000;
    book.togglePause();
    now += 900000;
    book = open();
    expect(book.elapsed, 15000);
    book.togglePause();
    now += 50000;
    book = open();
    expect(book.active, isNull);
    expect(book.history.single['actual'], 60000);
    expect(book.history.single['end'], now - 5000);
    expect(open().history.length, 1);
  });
  test('early ending counts only recorded time', () {
    var now = 0;
    final book = FocusBook((_) {}, now: () => now)..start(1, '');
    expect(() => book.start(1, ''), throwsStateError);
    now = 2300;
    book.end();
    expect(book.history.single['actual'], 2300);
    expect(book.history.single['complete'], false);
  });
}
