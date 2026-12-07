import 'package:bak/rules/opening_rule.dart';
import 'package:bak/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('rule editor selects apps, restricts, breaks and ends', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final status = <String, dynamic>{'connected': false, 'targets': <String>[]};
    messenger.setMockMethodCallHandler(OpeningRule.channel, (call) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      switch (call.method) {
        case 'status':
          return status;
        case 'apps':
          return {'example.video': 'Video'};
        case 'appUsage':
          return {'example.video': 12};
        case 'settings':
          status['connected'] = true;
          return null;
        case 'start':
          expect(call.arguments['targets'], ['example.video']);
          status
            ..['targets'] = ['example.video']
            ..['label'] = 'Video'
            ..['until'] = now + 900000;
          return null;
        case 'break':
          expect(call.arguments['minutes'], 10);
          status['allow'] = now + 600000;
          return null;
        case 'end':
          status
            ..['targets'] = <String>[]
            ..remove('until')
            ..remove('allow');
          return null;
      }
      throw StateError(call.method);
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(OpeningRule.channel, null),
    );
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: SingleChildScrollView(child: OpeningRule())),
      ),
    );
    await tester.pumpAndSettle();

    // Before the service is connected, only the consent action is offered.
    expect(find.widgetWithText(FilledButton, 'Save rule'), findsNothing);
    await tester.tap(find.textContaining('I agree'));
    await tester.pumpAndSettle();

    // Connected but nothing selected: saving is disabled until an app is picked.
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save rule'))
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Video'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save rule'))
          .onPressed,
      isNull, // No schedule or budget selected yet.
    );

    final restrict = find.textContaining('Restrict now');
    await tester.ensureVisible(restrict);
    await tester.tap(restrict);
    await tester.pumpAndSettle();
    final breakButton = find.text('Take a timed break');
    await tester.ensureVisible(breakButton);
    await tester.tap(breakButton);
    await tester.pumpAndSettle();
    expect(find.text('Pause before you open'), findsOneWidget);
    expect(find.text('10 minutes'), findsNothing);
    await tester.tap(find.text('Consider a break'));
    await tester.pumpAndSettle();
    expect(find.text('How much time would help?'), findsOneWidget);
    await tester.tap(find.text('Keep my rule on'));
    await tester.pumpAndSettle();
    expect(status['allow'], isNull);
    await tester.ensureVisible(breakButton);
    await tester.tap(breakButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consider a break'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 minutes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Break until'), findsOneWidget);
    await tester.tap(find.text('End restriction'));
    await tester.pumpAndSettle();
    expect(find.text('No restriction configured'), findsOneWidget);
  });

  testWidgets('saving a schedule rule sends the full config', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final status = <String, dynamic>{'connected': true, 'targets': <String>[]};
    Map<Object?, Object?>? savedArgs;
    messenger.setMockMethodCallHandler(OpeningRule.channel, (call) async {
      switch (call.method) {
        case 'status':
          return status;
        case 'apps':
          return {'example.video': 'Video'};
        case 'appUsage':
          return null;
        case 'schedule':
          savedArgs = call.arguments as Map<Object?, Object?>;
          status
            ..['targets'] = ['example.video']
            ..['label'] = 'Video'
            ..['sched'] = true;
          return null;
      }
      throw StateError(call.method);
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(OpeningRule.channel, null),
    );
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: SingleChildScrollView(child: OpeningRule())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Video'));
    await tester.pumpAndSettle();
    final schedule = find.text('Block on a daily schedule');
    await tester.ensureVisible(schedule);
    await tester.tap(schedule);
    await tester.pumpAndSettle();
    final save = find.textContaining('Save rule');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(savedArgs?['targets'], ['example.video']);
    expect(savedArgs?.containsKey('days'), isTrue);
    expect(savedArgs?.containsKey('limit'), isTrue);
    expect(savedArgs?.containsKey('opens'), isTrue);
    expect(find.textContaining('Scheduled block'), findsOneWidget);
  });
}
