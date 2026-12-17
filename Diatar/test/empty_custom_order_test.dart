import 'dart:async';
import 'dart:io';

import 'package:diatar_app/l10n/generated/app_localizations.dart';
import 'package:diatar_app/src/controllers/diatar_main_controller.dart';
import 'package:diatar_app/src/ui/home_page.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _books = <DtxBook>[
  DtxBook(
    fileName: 'test.dtx',
    title: 'Test',
    songs: <DtxSong>[
      DtxSong(
        title: 'Song',
        verses: <DtxVerse>[
          DtxVerse(name: '1', lines: <String>['First verse']),
          DtxVerse(name: '2', lines: <String>['Second verse']),
        ],
      ),
      DtxSong(
        title: 'Next song',
        verses: <DtxVerse>[
          DtxVerse(name: '1', lines: <String>['Next song body']),
        ],
      ),
    ],
  ),
];

const _songEntry = CustomOrderEntry(
  fileName: 'test.dtx',
  songIndex: 0,
  verseIndex: 0,
  label: '',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('xyz.luan/audioplayers'),
          (_) async => null,
        );
  });

  test(
    'empty order stays blank across navigation and order switches',
    () async {
      final controller = DiatarMainController()..books = _books;
      addTearDown(controller.dispose);
      await controller.applyCustomOrder(const <CustomOrderEntry>[
        _songEntry,
      ], activate: true);
      await controller.createCustomOrderSet('Empty');
      final emptyIndex = controller.activeCustomOrderSetIndex;
      await controller.applyCustomOrder(
        const <CustomOrderEntry>[],
        activate: true,
      );

      expect(controller.customOrder, isEmpty);
      expect(controller.suggestedCustomOrderBaseName, 'Empty');
      expect(controller.emptyCustomOrderSelected, isTrue);
      expect(controller.currentSong, isNull);
      expect(controller.currentVerse, isNull);
      expect(controller.projectionDisplayLines, <String>['']);

      controller.nextVerse();
      controller.prevVerse();
      controller.nextSong();
      controller.prevSong();
      expect(controller.songIndex, 0);
      expect(controller.verseIndex, 0);
      expect(controller.emptyCustomOrderSelected, isTrue);

      await controller.setActiveCustomOrderSet(0);
      expect(controller.projectionDisplayLines, <String>['First verse']);
      await controller.setActiveCustomOrderSet(emptyIndex);
      expect(controller.projectionDisplayLines, <String>['']);
      expect(controller.suggestedCustomOrderBaseName, 'Empty');

      controller.setBookIndex(0);
      await controller.syncProjectionToCurrentDia();
      expect(controller.emptyCustomOrderSelected, isFalse);
      expect(controller.projectionDisplayLines, <String>['First verse']);
      await controller.setActiveCustomOrderSet(emptyIndex);
      expect(controller.emptyCustomOrderSelected, isTrue);
      expect(controller.suggestedCustomOrderBaseName, 'Empty');
      expect(controller.projectionDisplayLines, <String>['']);

      controller.setBookIndex(0);
      controller.selectDiaVirtualBook();
      await controller.syncProjectionToCurrentDia();
      expect(controller.emptyCustomOrderSelected, isTrue);
      expect(controller.projectionDisplayLines, <String>['']);
    },
  );

  test('removing the last entry leaves an empty order, not a song', () async {
    final controller = DiatarMainController()..books = _books;
    addTearDown(controller.dispose);
    await controller.applyCustomOrder(const <CustomOrderEntry>[
      _songEntry,
    ], activate: true);
    await controller.applyCustomOrder(
      const <CustomOrderEntry>[],
      activate: true,
    );

    expect(controller.emptyCustomOrderSelected, isTrue);
    expect(controller.suggestedCustomOrderBaseName, isNull);
    expect(controller.selectedCustomOrderCursor, -1);
    expect(controller.projectedCustomOrderEntry, isNull);
    expect(controller.projectionDisplayLines, <String>['']);
  });

  test(
    'creating an empty order sends blank text with no title over TCP',
    () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final received = Completer<RecTextRecord>();
      final clients = <Socket>[];
      final subscription = server.listen((client) {
        clients.add(client);
        final parser = ProjectionPacketParser();
        client.listen((chunk) {
          for (final packet in parser.addChunk(chunk)) {
            if (packet.type == RecTypes.text && !received.isCompleted) {
              final record = RecTextRecord.fromBytes(packet.body);
              if (record.lines.every((line) => line.isEmpty)) {
                received.complete(record);
              }
            }
          }
        });
      });
      final controller = DiatarMainController()..books = _books;
      addTearDown(() async {
        controller.dispose();
        for (final client in clients) {
          client.destroy();
        }
        await subscription.cancel();
        await server.close();
      });

      await controller.applySettings(
        AppSettings(
          tcpClientEnabled: true,
          tcpTargets: <String>['127.0.0.1:${server.port}'],
        ),
      );
      await controller.createCustomOrderSet('Empty');

      final record = await received.future.timeout(const Duration(seconds: 5));
      expect(record.title, isEmpty);
      expect(record.lines, isEmpty);
    },
  );

  for (final withBooks in <bool>[false, true]) {
    testWidgets('books view keeps empty selectors with DTX: $withBooks', (
      tester,
    ) async {
      tester.view.physicalSize = withBooks
          ? const Size(1000, 700)
          : const Size(450, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = DiatarMainController()
        ..books = withBooks ? _books : const <DtxBook>[];
      addTearDown(controller.dispose);
      final l10n = await AppLocalizations.delegate.load(const Locale('hu'));
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('hu'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DiatarHomePage(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      Finder selector(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is InputDecorator && widget.decoration.labelText == label,
      );
      void expectSelector(String label, {required bool empty}) {
        final field = selector(label);
        expect(field, findsOneWidget);
        expect(tester.getSize(field).height, greaterThan(0));
        expect(tester.widget<InputDecorator>(field).isEmpty, empty);
        expect(
          find.descendant(of: field, matching: find.text(label)),
          findsOneWidget,
        );
      }

      void expectBlankPreview() {
        final preview = tester.widget<CustomPaint>(
          find.byWidgetPredicate(
            (widget) =>
                widget is CustomPaint && widget.painter is ProjectorPainter,
          ),
        );
        final painter = preview.painter! as ProjectorPainter;
        final record = (painter.frame as TextFrame).record;
        expect(record.title, isEmpty);
        expect(record.lines, <String>['']);
      }

      expectSelector(l10n.bookLabel, empty: !withBooks);
      expectSelector(l10n.songLabel, empty: !withBooks);
      expectSelector(l10n.verseLabel, empty: !withBooks);
      if (!withBooks) expectBlankPreview();

      await controller.createCustomOrderSet('Empty');
      await tester.pumpAndSettle();

      expectSelector(l10n.bookLabel, empty: false);
      expectSelector(l10n.songLabel, empty: true);
      expectSelector(l10n.verseLabel, empty: true);
      expect(find.text('Empty'), findsOneWidget);
      expectBlankPreview();
      expect(controller.customOrder, isEmpty);

      if (!withBooks) {
        await controller.createCustomOrderSet('Another order');
        await tester.pumpAndSettle();
        await tester.tap(selector(l10n.bookLabel));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Empty'));
        await tester.pumpAndSettle();

        expect(controller.suggestedCustomOrderBaseName, 'Empty');
        expectSelector(l10n.songLabel, empty: true);
        expectSelector(l10n.verseLabel, empty: true);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in <Size>[const Size(1000, 700), const Size(450, 800)]) {
    testWidgets('empty order preview and list layout at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = DiatarMainController()
        ..books = _books
        ..settings = const AppSettings(homeViewMode: 1);
      await controller.createCustomOrderSet('Empty');
      await controller.applyCustomOrder(
        const <CustomOrderEntry>[],
        activate: true,
      );
      final l10n = await AppLocalizations.delegate.load(const Locale('hu'));
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('hu'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DiatarHomePage(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      final list = find.byWidgetPredicate(
        (widget) =>
            widget is InputDecorator &&
            widget.decoration.labelText == l10n.dialistNamedLabel('Empty'),
      );
      expect(list, findsOneWidget);
      final decorator = tester.widget<InputDecorator>(list);
      expect(
        decorator.decoration.floatingLabelBehavior,
        FloatingLabelBehavior.always,
      );
      expect(tester.getSize(list).height, greaterThan(48));
      expect(
        find.descendant(of: list, matching: find.byType(ListTile)),
        findsNothing,
      );
      final painters = tester.widgetList<CustomPaint>(
        find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint && widget.painter is ProjectorPainter,
        ),
      );
      expect(painters, hasLength(1));
      final painter = painters.single.painter! as ProjectorPainter;
      final record = (painter.frame as TextFrame).record;
      expect(record.title, isEmpty);
      expect(record.lines, <String>['']);
      expect(find.textContaining('Test: Song'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    });
  }
}
