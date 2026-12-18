import 'package:diatar_app/l10n/generated/app_localizations.dart';
import 'package:diatar_app/src/controllers/diatar_main_controller.dart';
import 'package:diatar_app/src/ui/desktop_hotkeys_layer.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Controller extends DiatarMainController {
  int musicToggles = 0;
  int verseAdvances = 0;
  final List<String> orderTitles = <String>[];

  @override
  void nextVerse() {
    verseAdvances++;
  }

  @override
  Future<void> toggleMusicPlayback() async {
    musicToggles++;
  }

  @override
  Future<void> showSongOrder(String title) async => orderTitles.add(title);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final String language in <String>['hu', 'en', '']) {
    testWidgets('dispatches music and localized song order ($language)', (
      WidgetTester tester,
    ) async {
      tester.binding.platformDispatcher.localesTestValue = const <Locale>[
        Locale('en'),
      ];
      addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
      final controller = _Controller()
        ..settings = AppSettings(
          appLanguage: language,
          desktopActionHotkeys: const <String, String>{
            'toggleMusic': 'F5',
            'songOrder': 'F6',
          },
        );
      await tester.pumpWidget(
        MaterialApp(
          home: DesktopHotkeysLayer(
            controller: controller,
            child: const SizedBox(),
          ),
        ),
      );
      for (final key in <LogicalKeyboardKey>[
        LogicalKeyboardKey.f5,
        LogicalKeyboardKey.f6,
        LogicalKeyboardKey.f5,
      ]) {
        await tester.sendKeyDownEvent(key);
        await tester.sendKeyUpEvent(key);
      }

      expect(controller.musicToggles, 2);
      final l10n = await AppLocalizations.delegate.load(
        Locale(language.isEmpty ? 'en' : language),
      );
      expect(controller.orderTitles, <String>[l10n.songOrder]);
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  }

  testWidgets('handles hotkeys after focus leaves the layer subtree', (
    WidgetTester tester,
  ) async {
    final DiatarMainController controller = DiatarMainController()
      ..settings = const AppSettings(
        desktopActionHotkeys: <String, String>{'toggleProjection': 'Escape'},
      );
    final FocusNode outsideFocus = FocusNode();
    addTearDown(outsideFocus.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: <Widget>[
              DesktopHotkeysLayer(
                controller: controller,
                child: const SizedBox.expand(),
              ),
              Focus(focusNode: outsideFocus, child: const SizedBox()),
            ],
          ),
        ),
      ),
    );

    outsideFocus.requestFocus();
    await tester.pump();
    expect(outsideFocus.hasFocus, isTrue);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);

    expect(controller.showing, isTrue);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets(
    'a slide hotkey advances without moving widget focus',
    (WidgetTester tester) async {
      final controller = _Controller()
        ..settings = const AppSettings(
          desktopActionHotkeys: <String, String>{'nextVerse': 'ArrowDown'},
        );
      final first = FocusNode();
      final second = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(first.dispose);
      addTearDown(second.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: DesktopHotkeysLayer(
            controller: controller,
            child: Scaffold(
              body: Column(
                children: [
                  ListTile(focusNode: first, onTap: () {}),
                  ListTile(focusNode: second, onTap: () {}),
                ],
              ),
            ),
          ),
        ),
      );
      first.requestFocus();
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(controller.verseAdvances, 1);
      expect(first.hasPrimaryFocus, isTrue);

      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(controller.verseAdvances, 1);
      expect(first.hasPrimaryFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(second.hasPrimaryFocus, isTrue);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.windows,
      TargetPlatform.linux,
    }),
  );

  testWidgets('does not handle hotkeys while typing', (
    WidgetTester tester,
  ) async {
    final DiatarMainController controller = DiatarMainController()
      ..settings = const AppSettings(
        desktopActionHotkeys: <String, String>{'toggleProjection': 'Escape'},
      );

    await tester.pumpWidget(
      MaterialApp(
        home: DesktopHotkeysLayer(
          controller: controller,
          child: const Scaffold(body: TextField(autofocus: true)),
        ),
      ),
    );
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
    expect(controller.showing, isFalse);
    expect(controller.showing, isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
