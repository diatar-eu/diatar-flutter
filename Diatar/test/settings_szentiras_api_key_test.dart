import 'package:diatar_app/l10n/generated/app_localizations.dart';
import 'package:diatar_app/src/services/pic_plc_service.dart';
import 'package:diatar_app/src/services/szentiras_api_service.dart';
import 'package:diatar_app/src/ui/settings_sheet.dart';
import 'package:diatar_app/src/ui/szentiras_api_key_editor.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _press(WidgetTester tester, String label) async {
  final Finder target = find.text(label).last;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppLocalizations l10n;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PackageInfo.setMockInitialValues(
      appName: 'Diatar',
      packageName: 'eu.diatar',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    l10n = await AppLocalizations.delegate.load(const Locale('hu'));
  });

  testWidgets(
    'API key test works inline in settings and never saves on its own',
    (tester) async {
      final client = MockClient((http.Request request) async {
        final String key = request.headers['x-api-key'] ?? '';
        if (key == 'good-key') {
          return http.Response('{"translations":[]}', 200);
        }
        return http.Response('{"error":"Invalid API key"}', 401);
      });
      addTearDown(client.close);
      final service = SzentirasApiService(client: client);
      final List<AppSettings> applied = <AppSettings>[];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('hu'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => DiatarSettingsSheet(
                    initialSettings: const AppSettings(
                      tcpClientEnabled: false,
                      szentirasApiKey: 'stored-key',
                    ),
                    initialPicPlcConfiguration: const PicPlcConfiguration(),
                    szentirasApiService: service,
                    onApply: (AppSettings value) async {
                      applied.add(value);
                    },
                    onApplyPicPlc: (_) async {},
                    onExitRequested: () {},
                    onReloadBooksRequested: () {},
                    onRemoteStopRequested: () {},
                    onRemoteShutdownRequested: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      await _press(tester, l10n.settingsApiKeysTitle);

      final Finder keyField = find.descendant(
        of: find.byType(SzentirasApiKeyEditor),
        matching: find.byType(TextField),
      );
      expect(keyField, findsOneWidget);
      await tester.enterText(keyField, 'bad-key');
      await _press(tester, l10n.szentirasApiKeyTestButton);

      expect(find.text(l10n.szentirasApiKeyTestInvalid), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(applied, isEmpty);
      expect(find.byType(DiatarSettingsSheet), findsOneWidget);
      expect(find.byType(SzentirasApiKeyEditor), findsOneWidget);

      await _press(tester, l10n.cancel);
      expect(applied, isEmpty);

      await _press(tester, l10n.settingsApiKeysTitle);
      expect(tester.widget<TextField>(keyField).controller!.text, 'stored-key');

      await tester.enterText(keyField, '  good-key  ');
      await _press(tester, l10n.szentirasApiKeyTestButton);
      expect(find.text(l10n.szentirasApiKeyTestSuccess), findsOneWidget);
      expect(applied, isEmpty);

      await _press(tester, l10n.ok);
      expect(applied, hasLength(1));
      expect(applied.single.szentirasApiKey, 'good-key');
      expect(find.byType(SzentirasApiKeyEditor), findsNothing);
      expect(find.byType(DiatarSettingsSheet), findsOneWidget);
    },
  );
}
