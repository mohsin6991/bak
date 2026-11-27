import 'package:bak/l10n/app_localizations.dart';
import 'package:bak/usage/report.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('reports only authorized observations and rechecks on resume', (
    tester,
  ) async {
    var granted = false;
    int? count;
    const channel = MethodChannel('bak/usage');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'settings'
          ? null
          : {'status': granted ? 'granted' : 'required', 'count': count},
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: UsageReport()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open usage access settings'));
    await tester.pumpAndSettle();
    expect(find.text('Usage access is off.'), findsOneWidget);
    granted = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(
      find.text('No foreground activity reported for this hour yet.'),
      findsOneWidget,
    );
    count = 3;
    await tester.tap(find.text('Refresh'));
    await tester.pumpAndSettle();
    expect(find.textContaining('past hour: 3'), findsOneWidget);
    granted = false;
    await tester.tap(find.text('Refresh'));
    await tester.pumpAndSettle();
    expect(find.textContaining('past hour: 3'), findsNothing);
  });
}
