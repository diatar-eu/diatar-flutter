import 'package:diatar_common/ui/autostart_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('diatar/autostart');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  Future<void> openSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AutostartSwitch(
            title: 'Autostart',
            approvalHint: 'Approval required',
            errorTitle: 'Settings error',
            errorMessage: 'Could not change autostart',
            okLabel: 'OK',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  testWidgets('hide the switch when login items are unavailable', (
    tester,
  ) async {
    messenger.setMockMethodCallHandler(channel, (_) async => 'unavailable');

    await openSettings(tester);

    expect(find.byType(SwitchListTile), findsNothing);
  });

  testWidgets('show pending approval and allow unregistering', (tester) async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'getStatus') return 'disabled';
      return call.arguments == true ? 'requiresApproval' : 'disabled';
    });

    await openSettings(tester);
    final tile = find.byType(SwitchListTile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    expect(find.text('Approval required'), findsOneWidget);

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
    expect(find.text('Approval required'), findsNothing);
    expect(calls.map((call) => call.method), [
      'getStatus',
      'setEnabled',
      'setEnabled',
    ]);
    expect(calls.skip(1).map((call) => call.arguments), [true, false]);
  });

  testWidgets('failed changes keep the previous state and require OK', (
    tester,
  ) async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getStatus') return 'disabled';
      throw PlatformException(code: 'autostart_failed');
    });

    await openSettings(tester);
    final tile = find.byType(SwitchListTile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('Could not change autostart'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
  });
}
