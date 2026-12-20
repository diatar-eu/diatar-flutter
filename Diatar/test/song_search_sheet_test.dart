import 'package:diatar_app/l10n/generated/app_localizations.dart';
import 'package:diatar_app/src/controllers/diatar_main_controller.dart';
import 'package:diatar_app/src/ui/song_search_sheet.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
                  preferNumericKeyboard: preferNumericKeyboard,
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
