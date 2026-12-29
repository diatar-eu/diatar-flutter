import 'dart:async';

import 'package:diatar_app/l10n/generated/app_localizations.dart';
import 'package:diatar_app/src/services/szentiras_api_service.dart';
import 'package:diatar_app/src/ui/szentiras_api_key_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late AppLocalizations l10n;
  late AppLocalizations l10nEn;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('hu'));
    l10nEn = await AppLocalizations.delegate.load(const Locale('en'));
  });

  Future<void> pumpEditor(
    WidgetTester tester, {
    required SzentirasApiService apiService,
    String initialText = '',
    TextEditingController? controller,
    Locale locale = const Locale('hu'),
  }) async {
    final TextEditingController fieldController =
        controller ?? TextEditingController(text: initialText);
    addTearDown(fieldController.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 420,
            child: SzentirasApiKeyEditor(
              controller: fieldController,
              apiService: apiService,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('successful test shows inline success and trims pasted key', (
    tester,
  ) async {
    http.Request? seenRequest;
    final client = MockClient((http.Request request) async {
      seenRequest = request;
      return http.Response(
        '{"translations":[{"abbrev":"KG","name":"Károli"}]}',
        200,
      );
    });
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);

    await pumpEditor(tester, apiService: service, initialText: '  good-key\n');
    await tester.tap(find.text(l10n.szentirasApiKeyTestButton));
    await tester.pumpAndSettle();

    expect(seenRequest, isNotNull);
    expect(seenRequest!.headers['x-api-key'], 'good-key');
    expect(find.text(l10n.szentirasApiKeyTestSuccess), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('button is disabled during the check and only fires once', (
    tester,
  ) async {
    int calls = 0;
    final pending = Completer<http.Response>();
    final client = MockClient((_) {
      calls++;
      return pending.future;
    });
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);

    await pumpEditor(tester, apiService: service, initialText: 'key');
    await tester.tap(find.text(l10n.szentirasApiKeyTestButton));
    await tester.pump();

    expect(find.text(l10n.szentirasApiKeyTesting), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final button = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
    expect(button.onPressed, isNull);

    pending.complete(http.Response('{"translations":[]}', 200));
    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(find.text(l10n.szentirasApiKeyTesting), findsNothing);
    expect(find.text(l10n.szentirasApiKeyTestButton), findsOneWidget);
    expect(find.text(l10n.szentirasApiKeyTestSuccess), findsOneWidget);
  });

  testWidgets('invalid, disabled and rate-limited keys show inline messages', (
    tester,
  ) async {
    int status = 401;
    final client = MockClient((_) async => http.Response('', status));
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);

    await pumpEditor(tester, apiService: service, initialText: 'bad-key');

    await tester.tap(find.text(l10n.szentirasApiKeyTestButton));
    await tester.pumpAndSettle();
    expect(find.text(l10n.szentirasApiKeyTestInvalid), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'bad-key',
    );

    status = 403;
    await tester.tap(find.text(l10n.szentirasApiKeyTestButton));
    await tester.pumpAndSettle();
    expect(find.text(l10n.szentirasApiKeyTestDisabled), findsOneWidget);

    status = 429;
    await tester.tap(find.text(l10n.szentirasApiKeyTestButton));
    await tester.pumpAndSettle();
    expect(
      find.text(
        l10n.szentirasApiKeyTestFailed(l10n.szentirasErrorReasonRateLimited),
      ),
      findsOneWidget,
    );
  });

  testWidgets('network failure shows test failure with reason', (tester) async {
    final client = MockClient(
      (_) async => throw http.ClientException('offline'),
    );
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);

    await pumpEditor(tester, apiService: service, initialText: 'key');
    await tester.tap(find.text(l10n.szentirasApiKeyTestButton));
    await tester.pumpAndSettle();

    expect(
      find.text(
        l10n.szentirasApiKeyTestFailed(l10n.szentirasErrorReasonNetwork),
      ),
      findsOneWidget,
    );
  });

  testWidgets('empty key fails immediately without HTTP request', (
    tester,
  ) async {
    int calls = 0;
    final client = MockClient((_) async {
      calls++;
      return http.Response('{"translations":[]}', 200);
    });
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);

    await pumpEditor(tester, apiService: service, initialText: '   ');
    await tester.tap(find.text(l10n.szentirasApiKeyTestButton));
    await tester.pumpAndSettle();

    expect(calls, 0);
    expect(find.text(l10n.szentirasApiKeyTestEmpty), findsOneWidget);
  });

  testWidgets('editing the key clears the previous result', (tester) async {
    final client = MockClient(
      (_) async => http.Response('{"translations":[]}', 200),
    );
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);

    await pumpEditor(tester, apiService: service, initialText: 'first-key');
    await tester.tap(find.text(l10n.szentirasApiKeyTestButton));
    await tester.pumpAndSettle();
    expect(find.text(l10n.szentirasApiKeyTestSuccess), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'second-key');
    await tester.pump();

    expect(find.text(l10n.szentirasApiKeyTestSuccess), findsNothing);
  });

  testWidgets('a result arriving after a key edit is not shown as current', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    final client = MockClient((_) => pending.future);
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);

    await pumpEditor(tester, apiService: service, initialText: 'first-key');
    await tester.tap(find.text(l10n.szentirasApiKeyTestButton));
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'edited-key');
    pending.complete(http.Response('{"translations":[]}', 200));
    await tester.pumpAndSettle();

    expect(find.text(l10n.szentirasApiKeyTestSuccess), findsNothing);
    expect(find.text(l10n.szentirasApiKeyTestButton), findsOneWidget);
  });

  testWidgets('closing the widget during a pending test is safe', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    final client = MockClient((_) => pending.future);
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);
    final controller = TextEditingController(text: 'key');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('hu'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SzentirasApiKeyEditor(
            controller: controller,
            apiService: service,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.szentirasApiKeyTestButton));
    await tester.pump();

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    pending.complete(http.Response('{"translations":[]}', 200));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('English localization renders the result in English', (
    tester,
  ) async {
    final client = MockClient(
      (_) async => http.Response('{"translations":[]}', 200),
    );
    addTearDown(client.close);
    final service = SzentirasApiService(client: client);

    await pumpEditor(
      tester,
      apiService: service,
      initialText: 'key',
      locale: const Locale('en'),
    );
    await tester.tap(find.text(l10nEn.szentirasApiKeyTestButton));
    await tester.pumpAndSettle();

    expect(find.text('The API key works.'), findsOneWidget);
  });
}
