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
  VoidCallback? onReloadBooksRequested,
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
                onReloadBooksRequested: onReloadBooksRequested ?? () {},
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
    'settings list follows the operator workflow',
    (tester) async {
      await _openSettings(tester);

      final tiles = find.descendant(
        of: find.byType(DiatarSettingsSheet),
        matching: find.byType(ListTile),
      );
      expect(
        tester.widgetList<ListTile>(tiles).map((tile) {
          return (tile.title! as Text).data;
        }),
        [
          l10n.settingsInternetTitle,
          l10n.settingsLocalNetworkTitle,
          l10n.settingsGeneralTitle,
          l10n.projectionSettingsTitle,
          l10n.settingsFilesTitle,
          l10n.settingsControlButtonsTitle,
          l10n.settingsHotkeysTitle,
          l10n.settingsApiKeysTitle,
          l10n.speechSettingsTitle,
          l10n.picPlcSettingsTitle,
          l10n.externalCommandsTitle,
          l10n.systemActionsTitle,
          l10n.impresszumTitle,
        ],
      );
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.windows,
    }),
  );

  testWidgets('internet settings separate login, sharing and actions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _openSettings(
      tester,
      settings: const AppSettings(
        tcpClientEnabled: false,
        internetRelayEnabled: true,
        mqttUser: 'test-channel',
        mqttPassword: 'stored-password',
      ),
    );
    await _press(tester, l10n.settingsInternetTitle);

    Finder field(String label) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == label,
    );

    final relaySwitch = find.widgetWithText(
      SwitchListTile,
      l10n.internetRelaySwitchTitle,
    );
    final section = find.ancestor(
      of: relaySwitch,
      matching: find.byType(SingleChildScrollView),
    );
    Finder inSection(Type type) =>
        find.descendant(of: section, matching: find.byType(type));

    final dividers = inSection(Divider);
    expect(dividers, findsNWidgets(2));
    final password = field(l10n.userFieldPassword);
    final login = [
      relaySwitch,
      field('Csatorna név'),
      password,
      find.text(l10n.internetPasswordRemove),
    ];
    final sectionsInOrder = [
      ...login,
      dividers.first,
      inSection(SelectableText),
      find.text(l10n.internetRelayQrButton),
      dividers.last,
      find.text(l10n.internetUserActionsTitle),
      find.text('Csatorna törlése'),
    ];
    final tops = sectionsInOrder.map((item) {
      expect(item, findsOneWidget);
      return tester.getTopLeft(item).dy;
    }).toList();
    for (int i = 1; i < tops.length; i++) {
      expect(tops[i], greaterThan(tops[i - 1]));
    }

    await tester.enterText(password, 'a');
    await tester.pumpAndSettle();
    expect(password, findsOneWidget);
    expect(field(l10n.userFieldNewPassword), findsNothing);
  });

  testWidgets('projection groups compact fields and chord options', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 650));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _openSettings(tester);
    await tester.enterText(find.byType(TextField), l10n.settingsChordsTitle);
    await tester.pumpAndSettle();
    expect(find.text(l10n.settingsGeneralTitle), findsNothing);
    await _press(tester, l10n.projectionSettingsTitle);

    double fieldTop(String label) {
      final field = find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );
      return tester.getTopLeft(field).dy;
    }

    expect(fieldTop(l10n.titleSize), fieldTop(l10n.fontSize));
    expect(fieldTop(l10n.leftMargin), fieldTop(l10n.fontSize));
    expect(
      fieldTop(l10n.projectionMarginRight),
      fieldTop(l10n.projectionMarginLeft),
    );
    expect(
      fieldTop(l10n.projectionMarginTop),
      fieldTop(l10n.projectionMarginLeft),
    );
    expect(
      fieldTop(l10n.projectionMarginBottom),
      fieldTop(l10n.projectionMarginLeft),
    );
    expect(find.text(l10n.showChords), findsOneWidget);
    expect(find.text(l10n.chordNotationLabel), findsOneWidget);

    final dropdowns = find.byType(DropdownButton<int>);
    expect(dropdowns, findsNWidgets(6));
    final positions = List.generate(
      6,
      (index) => tester.getTopLeft(dropdowns.at(index)),
    );
    for (final start in [0, 3]) {
      expect(positions[start + 1].dy, positions[start].dy);
      expect(positions[start + 2].dy, positions[start].dy);
      expect(positions[start + 1].dx, greaterThan(positions[start].dx));
      expect(positions[start + 2].dx, greaterThan(positions[start + 1].dx));
    }
    expect(positions[3].dy, greaterThan(positions[0].dy));
  });

  testWidgets('system actions contains diagnostics and reloads songbooks', (
    tester,
  ) async {
    int reloads = 0;
    await _openSettings(tester, onReloadBooksRequested: () => reloads++);
    await tester.enterText(find.byType(TextField), l10n.diagnosticsTitle);
    await tester.pumpAndSettle();
    expect(find.text(l10n.settingsGeneralTitle), findsNothing);
    await _press(tester, l10n.systemActionsTitle);

    expect(
      find.widgetWithText(SwitchListTile, l10n.diagnosticsTitle),
      findsOneWidget,
    );
    await _press(tester, l10n.systemActionsReloadBooks);
    expect(reloads, 1);
    expect(find.byType(DiatarSettingsSheet), findsNothing);
  });

  testWidgets('impressum data sources each have a linked row', (tester) async {
    await _openSettings(tester);
    await _press(tester, l10n.impresszumTitle);

    for (final label in [
      l10n.impresszumSzentiras,
      l10n.impresszumZsolozsma,
      l10n.impresszumNapiLelkiBatyu,
    ]) {
      final row = tester.widget<ListTile>(
        find.ancestor(of: find.text(label), matching: find.byType(ListTile)),
      );
      expect(row.onTap, isNotNull);
      expect(row.subtitle, isNull);
      expect((row.trailing as Icon).icon, Icons.open_in_new);
    }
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
    final saves = <AppSettings>[];
    await _openSettings(
      tester,
      settings: const AppSettings(
        tcpClientEnabled: true,
        tcpTargets: ['projector:1024'],
        wolEnabled: true,
      ),
      onApply: (value) async => saves.add(value),
    );
    await tester.enterText(find.byType(TextField), l10n.settingsWolTitle);
    await tester.pumpAndSettle();
    await _press(tester, l10n.settingsLocalNetworkTitle);
    final tcpField = find.widgetWithText(TextField, l10n.tcpTargetsLabel);
    await tester.enterText(tcpField, 'display:2048');
    await _press(tester, l10n.ok);

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(l10n.wolNoTargets), findsOneWidget);
    expect(saves, isEmpty);
    await _press(tester, l10n.ok);
    final wolField = find.widgetWithText(TextField, l10n.wolTargetsLabel);
    expect(wolField, findsOneWidget);
    expect(tester.widget<TextField>(tcpField).controller!.text, 'display:2048');
    expect(find.byType(AlertDialog), findsNothing);

    await tester.ensureVisible(wolField);
    await tester.enterText(wolField, '00:11:22:33:44:55');
    await _press(tester, l10n.ok);
    expect(saves.single.tcpTargets, ['display:2048']);
    expect(saves.single.wolTargets, ['00:11:22:33:44:55']);

    await _press(tester, l10n.settingsLocalNetworkTitle);
    await tester.ensureVisible(wolField);
    await tester.enterText(wolField, '00:11:22:33:44:66');
    await _press(tester, l10n.cancel);
    await _press(tester, l10n.settingsLocalNetworkTitle);
    expect(
      tester.widget<TextField>(wolField).controller!.text,
      '00:11:22:33:44:55',
    );
    await _press(tester, l10n.cancel);
    await _press(tester, l10n.save);
    expect(saves.last.wolTargets, ['00:11:22:33:44:55']);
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
