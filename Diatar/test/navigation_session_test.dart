import 'dart:convert';
import 'dart:io';

import 'package:diatar_app/l10n/generated/app_localizations.dart';
import 'package:diatar_app/src/controllers/diatar_main_controller.dart';
import 'package:diatar_app/src/services/dtx_order_store.dart';
import 'package:diatar_app/src/services/navigation_session_store.dart';
import 'package:diatar_app/src/ui/home_page.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _entries = <CustomOrderEntry>[
  CustomOrderEntry(fileName: 'b.dtx', songIndex: 1, verseIndex: 1, label: ''),
  CustomOrderEntry(
    fileName: '',
    songIndex: -1,
    verseIndex: 0,
    label: '',
    customTextTitle: '',
    customTextBody: 'Last slide',
  ),
  CustomOrderEntry(fileName: 'b.dtx', songIndex: 1, verseIndex: 1, label: ''),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final audioEventChannels = <MethodChannel>[];
  late Directory root;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    root = await Directory.systemTemp.createTemp('diatar_session_');
    final books = await Directory.fromUri(
      root.uri.resolve('diatar/DTXs/'),
    ).create(recursive: true);
    for (final name in <String>['a', 'b']) {
      await File.fromUri(books.uri.resolve('$name.dtx')).writeAsString(
        'N$name\n'
        '>1 First\n/1\n First verse\n'
        '>2 Second\n/1\n First verse\n/2\n Second verse\n',
      );
    }
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => root.path,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async {
        if (call.method == 'create') {
          final id = (call.arguments as Map)['playerId'] as String;
          final channel = MethodChannel('xyz.luan/audioplayers/events/$id');
          audioEventChannels.add(channel);
          messenger.setMockMethodCallHandler(channel, (_) async => null);
        }
        return null;
      },
    );
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      null,
    );
    for (final channel in audioEventChannels) {
      messenger.setMockMethodCallHandler(channel, null);
    }
    audioEventChannels.clear();
    await root.delete(recursive: true);
  });

  Future<DiatarMainController> open() async {
    final controller = DiatarMainController();
    addTearDown(controller.dispose);
    await controller.restoreNavigationSession();
    expect(controller.books, hasLength(2));
    return controller;
  }

  test(
    'restores book, song and verse by filename in every screen mode',
    () async {
      for (final mode in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
        final controller = await open();
        controller.setBookIndex(1);
        controller.setSongIndex(1);
        controller.setVerseIndex(1);
        await Future.wait([
          controller.setHomeViewMode(mode.$1),
          controller.setHomeLayoutMode(mode.$2),
        ]);
        await controller.saveNavigationSession();

        final restored = await open();
        expect(restored.settings.homeViewMode, mode.$1);
        expect(restored.settings.homeLayoutMode, mode.$2);
        expect(restored.diaVirtualBookSelected, isFalse);
        expect(restored.currentBook!.fileName, 'b.dtx');
        expect(restored.songIndex, 1);
        expect(restored.verseIndex, 1);
        expect(restored.showing, isFalse);
      }
    },
  );

  for (final cursor in [0, 1, 2]) {
    test('restores the selected order and exact occurrence $cursor', () async {
      final controller = await open();
      await controller.applyCustomOrder(_entries, activate: true);
      await controller.createCustomOrderSet('Second');
      await controller.applyCustomOrder(_entries, activate: true);
      controller.selectCustomOrderEntryAt(cursor);
      await controller.saveNavigationSession();
      final id = controller.activeCustomOrderSetId;

      final stored = await DtxOrderStore().loadCustomOrderSets();
      expect(stored.sets[stored.activeIndex].cursor, cursor);
      await DtxOrderStore().saveCustomOrderSets(stored.sets, activeIndex: 0);

      final restored = await open();
      expect(restored.activeCustomOrderSetId, id);
      expect(restored.diaVirtualBookSelected, isTrue);
      expect(restored.selectedCustomOrderCursor, cursor);
      expect(
        restored.customOrderProjectionLinesAt(cursor),
        cursor == 1 ? ['Last slide'] : ['Second verse'],
      );
      if (cursor == 1) {
        expect(restored.projectedCustomOrderEntry!.isCustomText, isTrue);
      }
    });
  }

  test('persists navigation immediately without relying on exit', () async {
    final controller = await open();
    controller.goToSong(1, 1, 1);
    await controller.syncProjectionToCurrentDia();

    final restored = await open();
    expect(restored.currentBook!.fileName, 'b.dtx');
    expect(restored.songIndex, 1);
    expect(restored.verseIndex, 1);
  });

  test(
    'restores a book by filename even when its sorted index changes',
    () async {
      final controller = await open();
      controller.goToSong(1, 1, 1);
      await controller.saveNavigationSession();
      final firstBook = File.fromUri(root.uri.resolve('diatar/DTXs/a.dtx'));
      await firstBook.writeAsString('Nz\n>1 Remaining\n/1\n Remaining verse\n');

      final restored = await open();
      expect(restored.currentBook!.fileName, 'b.dtx');
      expect(restored.bookIndex, 0);
      expect(restored.songIndex, 1);
      expect(restored.verseIndex, 1);
    },
  );

  test('screen mode hotkeys persist the same mode as the menu', () async {
    final controller = await open();
    for (final (action, view, layout) in [
      ('homeDialist', 1, 0),
      ('homePresentation', 1, 1),
      ('homeBooks', 0, 0),
    ]) {
      controller.runDesktopHotkeyAction(action);
      await Future<void>.delayed(Duration.zero);
      await controller.saveNavigationSession();

      final restored = await open();
      expect(restored.settings.homeViewMode, view);
      expect(restored.settings.homeLayoutMode, layout);
    }
  });

  test('restores an empty order rather than the underlying book', () async {
    final controller = await open();
    await controller.createCustomOrderSet('Empty');
    await controller.saveNavigationSession();

    final restored = await open();
    expect(restored.emptyCustomOrderSelected, isTrue);
    expect(restored.selectedCustomOrderCursor, -1);
    expect(restored.currentSong, isNull);
  });

  test(
    'reselecting an order after a book retains its identity and cursor',
    () async {
      final controller = await open();
      await controller.createCustomOrderSet('Second');
      await controller.applyCustomOrder(_entries, activate: true);
      controller.selectCustomOrderEntryAt(2);
      final id = controller.activeCustomOrderSetId;
      controller.setBookIndex(0);
      controller.selectDiaVirtualBook();
      await controller.syncProjectionToCurrentDia();
      await controller.saveNavigationSession();

      final restored = await open();
      expect(restored.activeCustomOrderSetId, id);
      expect(restored.diaVirtualBookSelected, isTrue);
      expect(restored.selectedCustomOrderCursor, 2);
    },
  );

  test(
    'clamps a removed verse and falls back when a book disappears',
    () async {
      final controller = await open();
      controller.goToSong(1, 1, 1);
      await controller.saveNavigationSession();
      final file = File.fromUri(root.uri.resolve('diatar/DTXs/b.dtx'));
      await file.writeAsString('Nb\n>1 Remaining\n/1\n Remaining verse\n');

      final shortened = await open();
      expect(shortened.currentBook!.fileName, 'b.dtx');
      expect(shortened.songIndex, 0);
      expect(shortened.verseIndex, 0);
      await shortened.saveNavigationSession();
      await file.delete();

      final restored = DiatarMainController();
      addTearDown(restored.dispose);
      await restored.restoreNavigationSession();
      expect(restored.currentBook!.fileName, 'a.dtx');
      expect(restored.songIndex, 0);
      expect(restored.verseIndex, 0);
    },
  );

  test('today order is loaded only without a saved session', () async {
    final now = DateTime.now();
    final name =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    await File.fromUri(root.uri.resolve('$name.dia')).writeAsString(
      '[main]\ndiaszam=1\nutf8=1\n\n'
      '[1]\ncaption=\nlines=1\nline0=Today\n',
    );
    final first = DiatarMainController()
      ..settings = AppSettings(diaExportPath: root.path);
    addTearDown(first.dispose);
    await first.restoreNavigationSession();
    expect(first.diaVirtualBookSelected, isTrue);
    expect(first.customOrder.single.customTextBody, 'Today');
    first.goToSong(1, 1, 1);
    await first.saveNavigationSession();

    final restored = DiatarMainController()
      ..settings = AppSettings(diaExportPath: root.path);
    addTearDown(restored.dispose);
    await restored.restoreNavigationSession();
    expect(restored.diaVirtualBookSelected, isFalse);
    expect(restored.currentBook!.fileName, 'b.dtx');
    expect(restored.verseIndex, 1);
  });

  test('invalid stored sessions are logged and ignored', () async {
    final prefs = await SharedPreferences.getInstance();
    for (final value in [
      '{',
      jsonEncode({'viewMode': -1}),
    ]) {
      await prefs.setString('NavigationSession', value);
      expect(await NavigationSessionStore().load(), isNull);
    }
  });

  testWidgets('synchronizing screen settings does not change selection', (
    tester,
  ) async {
    final controller = await tester.runAsync(open);
    final active = controller!;
    await tester.runAsync(() async {
      await active.applyCustomOrder(_entries, activate: true);
      active.goToSong(0, 1, 1);
      await active.setHomeViewMode(1);
      await active.setHomeLayoutMode(1);
    });
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('hu'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DiatarHomePage(controller: active),
      ),
    );
    await tester.pumpAndSettle();
    expect(active.diaVirtualBookSelected, isFalse);
    expect(active.currentBook!.fileName, 'a.dtx');
    expect(active.verseIndex, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
