import 'package:diatar_app/l10n/generated/app_localizations.dart';
import 'package:diatar_app/src/services/pic_plc_service.dart';
import 'package:diatar_app/src/ui/settings_sheet.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _press(WidgetTester tester, String label) async {
  final button = find.text(label).last;
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _openSettings(
  WidgetTester tester, {
  AppSettings settings = const AppSettings(tcpClientEnabled: false),
  DiatarSettingsInitialSection? initialSection,
  Future<void> Function(AppSettings)? onApply,
  Future<void> Function(PicPlcConfiguration)? onApplyPicPlc,
  List<SongHotkeyOption> Function()? availableSongsLoader,
  List<CustomOrderSetOption> Function()? availableOrderSetsLoader,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('hu'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => DiatarSettingsSheet(
                initialSettings: settings,
                initialPicPlcConfiguration: const PicPlcConfiguration(),
                initialSection: initialSection,
                onApply: onApply ?? (_) async {},
                onApplyPicPlc: onApplyPicPlc ?? (_) async {},
                onExitRequested: () {},
                onReloadBooksRequested: () {},
                onRemoteStopRequested: () {},
                onRemoteShutdownRequested: () {},
                availableSongsLoader: availableSongsLoader,
                availableOrderSetsLoader: availableOrderSetsLoader,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byIcon(Icons.settings));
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
    'Android backup import opens the streaming ZIP picker',
    (tester) async {
      const picker = MethodChannel('diatar.eu/zip_import');
      final messenger = tester.binding.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(picker, (call) async {
        calls.add(call.method);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(picker, null));

      await _openSettings(tester);
      await _press(tester, l10n.settingsFilesTitle);
      await _press(tester, l10n.diatarImportButton);

      expect(calls, ['pickZipToCache']);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(l10n.diatarImportButton), findsOneWidget);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
    }),
  );

  testWidgets('save lists all hotkey conflicts until explicitly acknowledged', (
    tester,
  ) async {
    int saves = 0;
    await _openSettings(
      tester,
      settings: const AppSettings(
        tcpClientEnabled: false,
        desktopActionHotkeys: <String, String>{
          'prevSong': 'Page Up',
          'nextSong': 'PageUp',
          'toggleMusic': 'F5',
        },
        desktopSongHotkeys: <String, String>{'F5': 'book.dtx::3'},
        desktopOrderSetHotkeys: <String, String>{'F5': 'set-1'},
      ),
      availableSongsLoader: () => <SongHotkeyOption>[
        SongHotkeyOption(id: 'book.dtx::3', label: l10n.songOrder),
      ],
      availableOrderSetsLoader: () => <CustomOrderSetOption>[
        CustomOrderSetOption(id: 'set-1', name: l10n.settingsOrderSetLabel),
      ],
      onApply: (_) async {
        saves++;
      },
    );
    await _press(tester, l10n.save);

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(l10n.settingsErrorTitle), findsOneWidget);
    for (final text in <String>[
      l10n.settingsHotkeyConflict('PageUp'),
      l10n.settingsHotkeyConflict('F5'),
      l10n.settingsHotkeyActionPrevSong,
      l10n.settingsHotkeyActionNextSong,
      l10n.settingsHotkeyActionToggleMusic,
      l10n.settingsHotkeyConflictAssignment(l10n.songLabel, l10n.songOrder),
      l10n.settingsHotkeyConflictAssignment(
        l10n.settingsOrderSetLabel,
        l10n.settingsOrderSetLabel,
      ),
    ]) {
      expect(find.textContaining(text), findsOneWidget);
    }
    expect(saves, 0);
    expect(find.byType(SnackBar), findsNothing);
    await tester.pump(const Duration(seconds: 15));
    await tester.tapAt(const Offset(1, 1));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    await _press(tester, l10n.ok);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(DiatarSettingsSheet), findsOneWidget);
    expect(saves, 0);
  });

  testWidgets('invalid network settings remain editable after acknowledging', (
    tester,
  ) async {
    AppSettings? applied;
    await _openSettings(
      tester,
      settings: const AppSettings(
        tcpClientEnabled: true,
        tcpTargets: <String>['projector:invalid'],
      ),
      initialSection: DiatarSettingsInitialSection.localNetwork,
      onApply: (value) async => applied = value,
    );
    await _press(tester, l10n.ok);

    expect(
      find.text(l10n.tcpInvalidTargetFormat('projector:invalid')),
      findsOneWidget,
    );
    expect(applied, isNull);
    await _press(tester, l10n.ok);
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.widgetWithText(TextField, l10n.tcpTargetsLabel),
      findsOneWidget,
    );
    expect(find.text('projector:invalid'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, l10n.tcpTargetsLabel),
      'projector:1024',
    );
    await _press(tester, l10n.ok);
    expect(applied?.tcpTargets, <String>['projector:1024']);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(DiatarSettingsSheet), findsOneWidget);
  });

  testWidgets('Wake on LAN validation appears above its settings section', (
    tester,
  ) async {
    int saves = 0;
    await _openSettings(
      tester,
      settings: const AppSettings(tcpClientEnabled: false, wolEnabled: true),
      onApply: (_) async {
        saves++;
      },
    );
    await tester.scrollUntilVisible(
      find.text(l10n.settingsWolTitle),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _press(tester, l10n.settingsWolTitle);
    await _press(tester, l10n.ok);

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(l10n.wolNoTargets), findsOneWidget);
    expect(saves, 0);
    await _press(tester, l10n.ok);
    expect(
      find.widgetWithText(TextField, l10n.wolTargetsLabel),
      findsOneWidget,
    );
    expect(find.byType(AlertDialog), findsNothing);
  });

  for (final bool picPlcFailure in <bool>[false, true]) {
    testWidgets(
      'save failure stays open and can be retried (PICPLC: $picPlcFailure)',
      (tester) async {
        bool fail = true;
        await _openSettings(
          tester,
          onApply: (_) async {
            if (fail && !picPlcFailure) {
              throw StateError('test settings failure');
            }
          },
          onApplyPicPlc: (_) async {
            if (fail && picPlcFailure) {
              throw StateError('test PICPLC failure');
            }
          },
        );
        await _press(tester, l10n.save);
        expect(find.text(l10n.settingsApplyError), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
        await _press(tester, l10n.ok);
        expect(find.byType(DiatarSettingsSheet), findsOneWidget);

        fail = false;
        await _press(tester, l10n.save);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(DiatarSettingsSheet), findsNothing);
      },
    );
  }

  testWidgets(
    'asynchronous apply failure does not close the section or error',
    (tester) async {
      await _openSettings(
        tester,
        initialSection: DiatarSettingsInitialSection.localNetwork,
        onApply: (_) async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          throw StateError('test network apply failure');
        },
      );
      await _press(tester, l10n.ok);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text(l10n.settingsApplyError), findsOneWidget);
      await _press(tester, l10n.ok);
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.widgetWithText(TextField, l10n.tcpTargetsLabel),
        findsOneWidget,
      );
      expect(find.byType(DiatarSettingsSheet), findsOneWidget);
    },
  );
}
