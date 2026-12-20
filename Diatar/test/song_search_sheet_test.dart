import 'package:diatar_app/l10n/generated/app_localizations.dart';
import 'package:diatar_app/src/controllers/diatar_main_controller.dart';
import 'package:diatar_app/src/services/song_search_keyboard_preference.dart';
import 'package:diatar_app/src/ui/home_page.dart';
import 'package:diatar_app/src/ui/song_search_field.dart';
import 'package:diatar_app/src/ui/song_search_sheet.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> openSearch(
    WidgetTester tester, {
    required bool preferNumericKeyboard,
  }) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (_) async => null,
    );
    final controller = DiatarMainController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => SongSearchSheet(
                  controller: controller,
                  onSelected: (_) {},
                  keyboardPreference: preferNumericKeyboard
                      ? SongSearchKeyboardPreference.toolbar
                      : null,
                ),
              ),
              child: const Icon(Icons.search),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
  }

  Object? keyboardConfiguration(WidgetTester tester) =>
      tester.testTextInput.setClientArgs?['inputType'];

  testWidgets(
    'the song selector switches keyboards without resetting its filtered list',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('xyz.luan/audioplayers'),
        (_) async => null,
      );
      final controller = DiatarMainController()
        ..books = const [
          DtxBook(
            fileName: 'test.dtx',
            title: 'Test',
            songs: [
              DtxSong(title: '10. Kezdet', verses: []),
              DtxSong(title: '42. Ének', verses: []),
              DtxSong(title: '42b. Másik', verses: []),
            ],
          ),
        ];
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('hu'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DiatarHomePage(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(DiatarHomePage)),
      )!;
      final songSelector = find.byWidgetPredicate(
        (widget) =>
            widget is InputDecorator &&
            widget.decoration.labelText == l10n.songLabel,
      );
      Future<void> open(Finder button) async {
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      Future<void> close() async {
        Navigator.of(tester.element(find.byType(SongSearchField))).pop();
        await tester.pumpAndSettle();
      }

      await open(songSelector);

      final field = find.descendant(
        of: find.byType(SongSearchField),
        matching: find.byType(TextField),
      );
      final firstMatch = find.widgetWithText(ListTile, '42. Ének');
      final secondMatch = find.widgetWithText(ListTile, '42b. Másik');
      expect(keyboardConfiguration(tester), TextInputType.number.toJson());
      await tester.enterText(field, '42');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, '10. Kezdet'), findsNothing);
      expect(firstMatch, findsOneWidget);
      expect(secondMatch, findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l10n.songSearchShowTextKeyboard));
      await tester.pumpAndSettle();
      expect(keyboardConfiguration(tester), TextInputType.text.toJson());
      expect(firstMatch, findsOneWidget);
      expect(secondMatch, findsOneWidget);
      await tester.enterText(field, 'enek');
      await tester.pumpAndSettle();
      expect(secondMatch, findsNothing);

      await tester.tap(find.byTooltip(l10n.songSearchShowNumericKeyboard));
      await tester.pumpAndSettle();
      expect(keyboardConfiguration(tester), TextInputType.number.toJson());
      expect(firstMatch, findsOneWidget);
      expect(secondMatch, findsNothing);
      await tester.tap(firstMatch);
      await tester.pumpAndSettle();
      expect(controller.songIndex, 1);
      expect(field, findsNothing);

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      final toolbarSearch = find.byTooltip(l10n.searchLabel);
      await open(toolbarSearch);
      expect(keyboardConfiguration(tester), TextInputType.number.toJson());
      await open(find.byTooltip(l10n.songSearchShowTextKeyboard));
      await close();
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();

      await open(songSelector);
      expect(keyboardConfiguration(tester), TextInputType.number.toJson());
      await open(find.byTooltip(l10n.songSearchShowTextKeyboard));
      await close();
      await open(toolbarSearch);
      expect(keyboardConfiguration(tester), TextInputType.text.toJson());
      await open(find.byTooltip(l10n.songSearchShowNumericKeyboard));
      await close();
      await prefs.reload();

      await open(songSelector);
      expect(keyboardConfiguration(tester), TextInputType.text.toJson());
      await close();
      await open(toolbarSearch);
      expect(keyboardConfiguration(tester), TextInputType.number.toJson());
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'mobile search switches the native keyboard without losing the query',
    (tester) async {
      await openSearch(tester, preferNumericKeyboard: true);
      expect(keyboardConfiguration(tester), TextInputType.number.toJson());
      expect(tester.testTextInput.isVisible, isTrue);

      final field = find.byType(TextField);
      final l10n = AppLocalizations.of(tester.element(field))!;
      const query = TextEditingValue(
        text: '123',
        selection: TextSelection.collapsed(offset: 1),
      );
      tester.testTextInput.updateEditingValue(query);
      await tester.pump(const Duration(milliseconds: 150));

      tester.testTextInput.hide();
      await tester.tap(find.byTooltip(l10n.songSearchShowTextKeyboard));
      await tester.pumpAndSettle();
      expect(keyboardConfiguration(tester), TextInputType.text.toJson());
      expect(tester.testTextInput.isVisible, isTrue);
      expect(tester.widget<TextField>(field).controller!.value, query);

      const mixedQuery = TextEditingValue(
        text: '1ének23',
        selection: TextSelection.collapsed(offset: 5),
      );
      tester.testTextInput.updateEditingValue(mixedQuery);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.byTooltip(l10n.songSearchShowNumericKeyboard));
      await tester.pumpAndSettle();
      expect(keyboardConfiguration(tester), TextInputType.number.toJson());
      expect(tester.widget<TextField>(field).controller!.value, mixedQuery);

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final content = find.descendant(
        of: find.byType(SongSearchSheet),
        matching: find.byType(Column),
      );
      expect(
        tester.getBottomLeft(content).dy,
        lessThanOrEqualTo(
          (tester.view.physicalSize.height - tester.view.viewInsets.bottom) /
              tester.view.devicePixelRatio,
        ),
      );
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'desktop and mobile order-editor search keep the text keyboard',
    (tester) async {
      await openSearch(
        tester,
        preferNumericKeyboard: defaultTargetPlatform == TargetPlatform.windows,
      );
      expect(keyboardConfiguration(tester), TextInputType.text.toJson());
      final l10n = AppLocalizations.of(tester.element(find.byType(TextField)))!;
      expect(find.byTooltip(l10n.songSearchShowTextKeyboard), findsNothing);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.windows,
      TargetPlatform.android,
    }),
  );
}
