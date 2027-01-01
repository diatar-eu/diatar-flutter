import 'dart:convert';

import 'package:diatar_app/l10n/generated/app_localizations.dart';
import 'package:diatar_common/services/diagnostic_log.dart';
import 'package:diatar_common/ui/diagnostic_controls.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DiagnosticLog log;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<void> initializeLog({
    Future<void> Function(String, String?)? updateFile,
    String? Function(String)? flatpakFilePath,
  }) async {
    log = DiagnosticLog(
      updateFile: updateFile,
      flatpakFilePath: flatpakFilePath,
      metadataLoader: () async => const DiagnosticMetadata(
        version: '12.0.0',
        build: '158',
        os: 'ios',
        osVersion: '18.2',
      ),
    );
    await log.initialize(DiagnosticApp.sender);
  }

  tearDown(() {
    log.dispose();
    debugDefaultTargetPlatformOverride = null;
  });

  Future<void> showControls(
    WidgetTester tester, {
    Future<bool> Function(String)? exportLog,
  }) => tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) {
            final AppLocalizations l10n = AppLocalizations.of(context)!;
            return DiagnosticControls(
              app: DiagnosticApp.sender,
              log: log,
              exportLog: exportLog,
              labels: DiagnosticLabels(
                title: l10n.diagnosticsTitle,
                hint: l10n.diagnosticsHint,
                save: l10n.diagnosticsSave,
                saved: l10n.diagnosticsSaved,
                savedTo: l10n.diagnosticsSavedTo,
                clear: l10n.diagnosticsClear,
                cleared: l10n.diagnosticsCleared,
                error: l10n.diagnosticsError,
                retry: l10n.diagnosticsRetry,
                empty: l10n.diagnosticsEmpty,
                saveUnavailable: l10n.diagnosticsSaveUnavailable,
                ok: l10n.ok,
              ),
            );
          },
        ),
      ),
    ),
  );

  testWidgets('toggle persists immediately and clearing preserves opt-in', (
    tester,
  ) async {
    await initializeLog();
    await showControls(tester);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(log.enabled, isTrue);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('diagnostics.enabled'), isTrue);

    await tester.tap(find.text('Clear log'));
    await tester.pumpAndSettle();
    expect(log.hasEntries, isFalse);
    expect(log.enabled, isTrue);
    expect(find.text('Stored log cleared.'), findsOneWidget);
    expect(prefs.getKeys(), <String>{'diagnostics.enabled'});
  });

  testWidgets('Flatpak refreshes the stored log and shows its path', (
    tester,
  ) async {
    const path =
        '/home/test/.var/app/eu.diatar.diatar/data/Diatar/logs/diatar-diagnostics.txt';
    final snapshots = <String?>[];
    await initializeLog(
      updateFile: (app, text) async => snapshots.add(text),
      flatpakFilePath: (app) {
        expect(app, 'Diatar');
        return path;
      },
    );
    await log.setEnabled(true);
    await log.setEnabled(false);
    snapshots.clear();
    await showControls(
      tester,
      exportLog: (_) async => throw StateError('Unexpected file picker'),
    );
    await tester.tap(find.text('Save log'));
    await tester.pumpAndSettle();

    expect(snapshots.single, contains('"event":"loggingDisabled"'));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(path), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SwitchListTile), findsOneWidget);
  });

  testWidgets('a failed Flatpak write does not show a saved path', (
    tester,
  ) async {
    var fail = false;
    await initializeLog(
      updateFile: (_, _) async {
        if (fail) throw StateError('Write failed');
      },
      flatpakFilePath: (_) => '/diagnostics/diatar-diagnostics.txt',
    );
    await log.setEnabled(true);
    fail = true;
    await showControls(tester);
    await tester.tap(find.text('Save log'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('The diagnostic action failed.'), findsWidgets);
    expect(find.byType(SelectableText), findsNothing);
  });

  testWidgets('Windows offers Save log and exports the current log', (
    tester,
  ) async {
    await initializeLog();
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await log.setEnabled(true);
    log.record(DiagnosticEvent.mqttDisconnected);
    String? exported;
    await showControls(
      tester,
      exportLog: (text) async {
        exported = text;
        return true;
      },
    );
    expect(find.byIcon(Icons.share), findsNothing);
    await tester.tap(find.text('Save log'));
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;

    expect(exported, contains('"event":"mqttDisconnected"'));
    expect(find.textContaining('Saving started.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelling Save log does not show success or an error', (
    tester,
  ) async {
    await initializeLog();
    await log.setEnabled(true);
    await showControls(tester, exportLog: (_) async => false);
    await tester.tap(find.text('Save log'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Saving started.'), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNotNull,
    );
  });

  testWidgets('Android sends the text file to the native save dialog', (
    tester,
  ) async {
    await initializeLog();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await log.setEnabled(true);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('diatar/diagnostics');
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await showControls(tester);
    await tester.tap(find.text('Save log'));
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;

    expect(calls.single.method, 'save');
    expect(calls.single.arguments['name'], 'diatar-diagnostics.txt');
    expect(
      utf8.decode(calls.single.arguments['bytes'] as Uint8List),
      log.exportText(),
    );
  });

  testWidgets('export errors require acknowledgement and can be retried', (
    tester,
  ) async {
    await initializeLog();
    await log.setEnabled(true);
    var attempts = 0;
    await showControls(
      tester,
      exportLog: (_) async {
        if (attempts++ == 0) {
          throw StateError('private-user private-password private-path');
        }
        return true;
      },
    );
    await tester.tap(find.text('Save log'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('The diagnostic action failed.'),
      findsOneWidget,
    );
    expect(find.textContaining('private-user'), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.textContaining('Saving started.'), findsOneWidget);
    expect(find.textContaining('private-password'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
