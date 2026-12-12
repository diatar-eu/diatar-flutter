import 'package:diatar_app/l10n/generated/app_localizations.dart';
import 'package:diatar_app/src/services/miracast_session.dart';
import 'package:diatar_app/src/ui/miracast_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'the main icon opens one connection action and follows its state',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final session = MiracastSession.instance;
      const channel = MethodChannel('diatar/windows_wireless_display');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'getMiracastDisplays');
        return <Object>[
          <String, Object>{
            'id': 'receiver',
            'name': 'DISPLAY2',
            'extended': true,
          },
        ];
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await session.initialize(
        androidEnabled: false,
        applyAndroidEnabled: (_) async {},
        linuxTitle: 'Display',
      );

      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en'),
          home: Scaffold(body: MiracastStatusButton()),
        ),
      );
      final statusIcon = find.byIcon(Icons.cast_connected);
      expect(tester.widget<Icon>(statusIcon).color, Colors.grey);
      await tester.tap(statusIcon);
      await tester.pumpAndSettle();
      expect(find.text('Connect Miracast'), findsOneWidget);
      expect(find.text('Disconnect'), findsNothing);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Connect Miracast'));
      await tester.pumpAndSettle();

      expect(find.text('Connect Miracast'), findsNothing);
      expect(find.text('Disconnect'), findsOneWidget);
      expect(
        tester
            .widgetList<Icon>(statusIcon)
            .any((icon) => icon.color == Colors.green.shade600),
        isTrue,
      );
      await session.setEnabled(false);
      await tester.pumpAndSettle();
      expect(find.text('Connect Miracast'), findsOneWidget);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.windows,
    }),
  );
}
