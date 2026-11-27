import 'package:bak/focus/book.dart';
import 'package:flutter/services.dart';
import 'package:bak/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final size in [const Size(320, 640), const Size(448, 997)]) {
    testWidgets('Home supports large type at $size', (tester) async {
      const channel = MethodChannel('bak/usage');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => {'status': 'required'},
      );
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final book = FocusBook((_) {}, now: () => 0)..write({'welcome': true});
      await tester.pumpWidget(BakApp(book: book));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp('brain companion reading')),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Activity'));
      await tester.pumpAndSettle();
      expect(find.text('Session history'), findsOneWidget);
    });
  }
}
