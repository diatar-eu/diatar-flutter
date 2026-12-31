import 'package:diatar_app/l10n/generated/app_localizations.dart';
import 'package:diatar_app/sync/models/folder_selection.dart';
import 'package:diatar_app/sync/models/sync_progress.dart';
import 'package:diatar_app/sync/platform/sync_backend.dart';
import 'package:diatar_app/sync/ui/sync_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows each selected folder directly under its picker', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('hu'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SyncPage(backend: _FolderPickerBackend()),
      ),
    );
    await tester.pumpAndSettle();

    final localButton = find.widgetWithText(
      FilledButton,
      'SZÁMÍTÓGÉP MAPPA KIVÁLASZTÁSA',
    );
    final usbButton = find.widgetWithText(
      FilledButton,
      'PENDRIVE MAPPA KIVÁLASZTÁSA',
    );
    final unselected = find.text('Nincs kiválasztva');

    expect(find.text('Számítógép mappa'), findsNothing);
    expect(find.text('Pendrive mappa'), findsNothing);
    expect(unselected, findsNWidgets(2));
    expect(
      tester.getBottomLeft(localButton).dy,
      lessThan(tester.getTopLeft(unselected.first).dy),
    );
    expect(
      tester.getBottomLeft(unselected.first).dy,
      lessThan(tester.getTopLeft(usbButton).dy),
    );
    expect(
      tester.getBottomLeft(usbButton).dy,
      lessThan(tester.getTopLeft(unselected.last).dy),
    );

    await tester.tap(localButton);
    await tester.pumpAndSettle();
    final localFolder = find.text('Local folder');
    expect(
      tester.getBottomLeft(localButton).dy,
      lessThan(tester.getTopLeft(localFolder).dy),
    );
    expect(
      tester.getBottomLeft(localFolder).dy,
      lessThan(tester.getTopLeft(usbButton).dy),
    );
    expect(unselected, findsOneWidget);

    await tester.tap(usbButton);
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(usbButton).dy,
      lessThan(tester.getTopLeft(find.text('USB folder')).dy),
    );
    expect(localFolder, findsOneWidget);
    expect(unselected, findsNothing);
  });
}

class _FolderPickerBackend implements SyncBackend {
  @override
  SyncLocalDevice get localDevice => SyncLocalDevice.computer;

  @override
  bool get supportsUsbEject => false;

  @override
  Stream<SyncProgress> get progress => const Stream.empty();

  @override
  Future<FolderSelection?> loadLocalFolder() async => null;

  @override
  Future<FolderSelection?> loadUsbFolder() async => null;

  @override
  Future<FolderSelection> selectLocalFolder() async =>
      const FolderSelection(value: 'local', displayName: 'Local folder');

  @override
  Future<FolderSelection> selectUsbFolder() async =>
      const FolderSelection(value: 'usb', displayName: 'USB folder');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
