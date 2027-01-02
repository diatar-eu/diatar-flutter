import 'dart:async';
import 'dart:io';

import 'package:diatar_app/l10n/generated/app_localizations.dart';
import 'package:diatar_app/src/controllers/diatar_main_controller.dart';
import 'package:diatar_app/src/services/pic_plc_service.dart';
import 'package:diatar_app/src/ui/camera_view_dock.dart';
import 'package:diatar_app/src/ui/home_page.dart';
import 'package:diatar_app/src/ui/projection_controls.dart';
import 'package:diatar_app/src/ui/settings_sheet.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StartupController extends DiatarMainController {
  @override
  void notifyListeners() {}

  @override
  Future<void> restoreNavigationSession() async {}

  @override
  Future<void> checkStartupContentUpdates() async {}
}

class _Controller extends DiatarMainController {
  bool hasOrder = false;
  bool hasPhoto = false;
  bool hasDesktopProjector = false;
  final List<ProjectionControlAction> invoked = [];
  final List<AppSettings> appliedSettings = [];

  @override
  Future<void> applySettings(AppSettings newSettings) async {
    appliedSettings.add(newSettings);
    settings = newSettings;
    notifyListeners();
  }

  @override
  bool get hasAnyLoadedVersePhoto => hasPhoto;

  @override
  bool get desktopProjectorEnabled => hasDesktopProjector;

  @override
  List<CustomOrderEntry> get customOrder => hasOrder
      ? const [
          CustomOrderEntry(
            fileName: '',
            songIndex: -1,
            verseIndex: 0,
            label: '',
          ),
        ]
      : const [];

  @override
  Future<void> showSongOrder(String title) async =>
      invoked.add(ProjectionControlAction.songOrder);

  @override
  Future<void> toggleMusicPlayback() async =>
      invoked.add(ProjectionControlAction.musicPlayback);

  @override
  Future<void> toggleAdvanceAfterMusic() async =>
      invoked.add(ProjectionControlAction.advanceAfterMusic);

  @override
  Future<void> toggleSheetMusicVisible() async =>
      invoked.add(ProjectionControlAction.kotta);

  @override
  Future<void> toggleChordsVisible() async =>
      invoked.add(ProjectionControlAction.chords);

  @override
  Future<void> toggleBackgroundImageVisible() async =>
      invoked.add(ProjectionControlAction.backgroundImage);

  @override
  Future<void> hideControlWindow() async =>
      invoked.add(ProjectionControlAction.hideControlWindow);

  @override
  void toggleControlPhotoView() =>
      invoked.add(ProjectionControlAction.controlPhoto);

  @override
  Future<void> toggleProjectionLock() async =>
      invoked.add(ProjectionControlAction.projectionLock);
}

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('hu'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppLocalizations l10n;
  final audioEventChannels = <MethodChannel>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Diatar',
      packageName: 'eu.diatar',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async {
        if (call.method == 'create') {
          final playerId = (call.arguments as Map)['playerId'] as String;
          final channel = MethodChannel(
            'xyz.luan/audioplayers/events/$playerId',
          );
          audioEventChannels.add(channel);
          messenger.setMockMethodCallHandler(channel, (_) async => null);
        }
        return null;
      },
    );
    l10n = await AppLocalizations.delegate.load(const Locale('hu'));
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      null,
    );
    for (final channel in audioEventChannels) {
      messenger.setMockMethodCallHandler(channel, null);
    }
    audioEventChannels.clear();
  });

  test('startup requests the saved TCP camera without a tap', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final received = Completer<CameraSignal>();
    final clients = <Socket>[];
    final subscription = server.listen((client) {
      clients.add(client);
      final parser = ProjectionPacketParser();
      client.listen((chunk) {
        for (final packet in parser.addChunk(chunk)) {
          if (packet.type == RecTypes.camera && !received.isCompleted) {
            received.complete(decodeCameraSignal(packet.body));
          }
        }
      });
    });
    SharedPreferences.setMockInitialValues({
      'ShowCameraView': true,
      'TcpTargets': ['127.0.0.1:${server.port}'],
    });
    final controller = _StartupController();
    addTearDown(() async {
      controller.dispose();
      for (final client in clients) {
        client.destroy();
      }
      await subscription.cancel();
      await server.close();
    });

    await controller.init();

    final signal = await received.future.timeout(const Duration(seconds: 5));
    expect(signal.kind, CameraSignalKind.request);
  });

  testWidgets(
    'docks the camera under only the selected column and resizes it',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 650));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = _Controller()
        ..settings = const AppSettings(showCameraView: true)
        ..cameraAvailable = true;
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(DiatarHomePage(controller: controller)));
      await tester.pumpAndSettle();

      CameraViewDock column(int index) =>
          tester.widget<CameraViewDock>(find.byType(CameraViewDock).at(index));
      Rect contentRect(int index) =>
          tester.getRect(find.byWidget(column(index).content));
      Rect cameraRect(int index) =>
          tester.getRect(find.byWidget(column(index).camera!));
      Future<void> choosePlacement(String label) async {
        await tester.tap(find.byTooltip(l10n.cameraViewPlacement));
        await tester.pumpAndSettle();
        await tester.tap(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(CheckedPopupMenuItem<CameraViewPlacement>),
          ),
        );
        await tester.pumpAndSettle();
      }

      final Rect fullLeft = contentRect(0);
      final Rect fullRight = contentRect(1);
      final Rect floatingMenu = tester.getRect(
        find.byTooltip(l10n.cameraViewPlacement),
      );
      await choosePlacement(l10n.cameraViewDockLeft);
      expect(contentRect(1), fullRight);
      expect(cameraRect(0).left, fullLeft.left);
      expect(cameraRect(0).bottom, fullLeft.bottom);
      expect(cameraRect(0).top, greaterThan(contentRect(0).bottom));

      final Rect initialCamera = cameraRect(0);
      await tester.dragFrom(
        Offset(
          initialCamera.center.dx,
          (initialCamera.top + contentRect(0).bottom) / 2,
        ),
        const Offset(0, -1000),
      );
      await tester.pumpAndSettle();
      final double resizedHeight = cameraRect(0).height;
      expect(resizedHeight, greaterThan(initialCamera.height));
      expect(contentRect(0).height, greaterThanOrEqualTo(200));
      expect(contentRect(1), fullRight);

      await choosePlacement(l10n.cameraViewDockRight);
      expect(contentRect(0), fullLeft);
      expect(cameraRect(1).height, closeTo(resizedHeight, 0.01));
      expect(cameraRect(1).right, fullRight.right);
      expect(cameraRect(1).top, greaterThan(contentRect(1).bottom));

      await tester.binding.setSurfaceSize(const Size(1000, 350));
      await tester.pumpAndSettle();
      expect(column(1).camera, isNull);
      expect(find.byTooltip(l10n.cameraViewPlacement), findsOneWidget);
      expect(
        controller.settings.cameraViewPlacement,
        CameraViewPlacement.dockRight,
      );

      await tester.binding.setSurfaceSize(const Size(1000, 650));
      await tester.pumpAndSettle();
      expect(cameraRect(1).height, closeTo(resizedHeight, 0.01));

      await controller.applySettings(
        controller.settings.copyWith(showCameraView: false),
      );
      await tester.pumpAndSettle();
      expect(contentRect(1), fullRight);
      expect(find.byTooltip(l10n.cameraViewPlacement), findsNothing);
      await controller.applySettings(
        controller.settings.copyWith(showCameraView: true),
      );
      await tester.pumpAndSettle();
      expect(cameraRect(1).height, closeTo(resizedHeight, 0.01));

      await choosePlacement(l10n.cameraViewFloating);
      expect(contentRect(0), fullLeft);
      expect(contentRect(1), fullRight);
      expect(
        tester.getRect(find.byTooltip(l10n.cameraViewPlacement)),
        floatingMenu,
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  test('hides unavailable actions without losing button selections', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final controller = _Controller()
      ..settings = AppSettings(
        projectionControlButtons: ProjectionControlAction.values.toSet(),
        advanceAfterMusic: true,
      );
    final controls = ProjectionControls(controller);

    expect(controls.availableActions, [
      ProjectionControlAction.musicPlayback,
      ProjectionControlAction.kotta,
      ProjectionControlAction.chords,
      ProjectionControlAction.projectionLock,
      ProjectionControlAction.externalMicrophone,
    ]);
    expect(controls.buttonActions, controls.availableActions);

    controller
      ..hasOrder = true
      ..hasPhoto = true
      ..hasDesktopProjector = true
      ..settings = controller.settings.copyWith(
        useSound: true,
        blankPicPath: 'background.png',
      );
    expect(controls.availableActions, ProjectionControlAction.values);
    expect(controls.buttonActions, ProjectionControlAction.values);

    controller.settings = controller.settings.copyWith(
      projectionControlButtons: {},
    );
    expect(controls.buttonActions, isEmpty);
    expect(controls.availableActions, ProjectionControlAction.values);
  });

  testWidgets('buttons and menu dispatch the same nine actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2200, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = _Controller()
      ..hasOrder = true
      ..hasPhoto = true
      ..hasDesktopProjector = true
      ..settings = AppSettings(
        useSound: true,
        blankPicPath: 'background.png',
        projectionControlButtons: ProjectionControlAction.values.toSet(),
      );
    await tester.pumpWidget(_app(DiatarHomePage(controller: controller)));
    await tester.pumpAndSettle();

    final actions = ProjectionControlAction.values.where(
      (action) => action != ProjectionControlAction.externalMicrophone,
    );
    for (final action in actions) {
      final button = find.byTooltip(action.label(l10n));
      expect(button, findsOneWidget);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(controller.invoked.last, action);

      await tester.tap(find.byTooltip(l10n.projectionDisplayMenu));
      await tester.pumpAndSettle();
      final item = find.byWidgetPredicate(
        (widget) =>
            widget is PopupMenuItem<ProjectionControlAction> &&
            widget.value == action,
      );
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(controller.invoked.last, action);
    }
    expect(controller.invoked, actions.expand((action) => [action, action]));
  });

  testWidgets(
    'the external microphone button controls the same commands as projection',
    (tester) async {
      const channel = MethodChannel('diatar.eu/external_command');
      final sent = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        expectSync(call.method, 'run');
        sent.add((call.arguments as Map)['command'] as String);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final controller = _Controller()
        ..settings = const AppSettings(
          tcpClientEnabled: false,
          externalCommandOnProjectionOn: 'mic-on',
          externalCommandOnProjectionOff: 'mic-off',
          projectionControlButtons: {
            ProjectionControlAction.externalMicrophone,
          },
        );
      await tester.pumpWidget(_app(DiatarHomePage(controller: controller)));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(l10n.externalMicrophoneUnknown));
      await tester.pumpAndSettle();
      expect(controller.showing, isFalse);
      expect(find.byTooltip(l10n.externalMicrophoneOn), findsOneWidget);

      await tester.tap(find.byTooltip(l10n.externalMicrophoneOn));
      await tester.pumpAndSettle();
      expect(controller.showing, isFalse);
      expect(find.byTooltip(l10n.externalMicrophoneOff), findsOneWidget);

      controller.setShowing(true);
      await tester.pumpAndSettle();
      expect(find.byTooltip(l10n.externalMicrophoneOn), findsOneWidget);
      await tester.tap(find.byTooltip(l10n.externalMicrophoneOn));
      await tester.pumpAndSettle();
      expect(controller.showing, isTrue);
      expect(find.byTooltip(l10n.externalMicrophoneOff), findsOneWidget);

      controller.setShowing(false);
      await tester.pumpAndSettle();
      expect(sent, ['mic-on', 'mic-off', 'mic-on', 'mic-off', 'mic-off']);

      await controller.applySettings(
        controller.settings.copyWith(projectionControlButtons: {}),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip(l10n.externalMicrophoneOff), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  test('offers the external microphone on external-command platforms only', () {
    final control = ProjectionControls(_Controller());
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        control.availableActions.contains(
          ProjectionControlAction.externalMicrophone,
        ),
        switch (platform) {
          TargetPlatform.windows ||
          TargetPlatform.linux ||
          TargetPlatform.android ||
          TargetPlatform.iOS => true,
          _ => false,
        },
        reason: platform.name,
      );
    }
  });

  testWidgets('unselected actions remain in the menu but not the button row', (
    tester,
  ) async {
    final controller = _Controller()
      ..settings = const AppSettings(projectionControlButtons: {});
    await tester.pumpWidget(_app(DiatarHomePage(controller: controller)));
    await tester.pumpAndSettle();
    for (final action in ProjectionControlAction.values) {
      expect(find.byTooltip(action.label(l10n)), findsNothing);
    }
    expect(
      find.descendant(
        of: find.byTooltip(l10n.projectionDisplayMenu),
        matching: find.byIcon(Icons.visibility_outlined),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip(l10n.projectionDisplayMenu));
    await tester.pumpAndSettle();
    for (final action in ProjectionControlAction.values) {
      expect(
        find.text(action.label(l10n)),
        ProjectionControls(controller).availableActions.contains(action)
            ? findsOneWidget
            : findsNothing,
      );
    }
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is PopupMenuItem<ProjectionControlAction> &&
            widget.value == ProjectionControlAction.kotta,
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.invoked, [ProjectionControlAction.kotta]);
  });

  testWidgets('new hotkey actions can be assigned and saved independently', (
    tester,
  ) async {
    AppSettings? saved;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: DiatarSettingsSheet(
            initialSettings: const AppSettings(tcpClientEnabled: false),
            initialPicPlcConfiguration: const PicPlcConfiguration(),
            onApply: (settings) async => saved = settings,
            onApplyPicPlc: (_) async {},
            onExitRequested: () {},
            onReloadBooksRequested: () {},
            onRemoteStopRequested: () {},
            onRemoteShutdownRequested: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(l10n.settingsHotkeysTitle),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.settingsHotkeysTitle));
    await tester.pumpAndSettle();

    final labels = <String>[
      l10n.settingsHotkeyActionToggleMusic,
      l10n.songOrderSlide,
      l10n.hideControlWindow,
    ];
    final keys = <LogicalKeyboardKey>[
      LogicalKeyboardKey.f5,
      LogicalKeyboardKey.f6,
      LogicalKeyboardKey.f7,
    ];
    for (int i = 0; i < labels.length; i++) {
      final row = find
          .ancestor(of: find.text(labels[i]), matching: find.byType(Column))
          .first;
      final capture = find.descendant(
        of: row,
        matching: find.widgetWithText(FilledButton, l10n.settingsHotkeyCapture),
      );
      await tester.ensureVisible(capture);
      await tester.tap(capture);
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(keys[i]);
      await tester.sendKeyUpEvent(keys[i]);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsHotkeyConfirm));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text(l10n.ok));
    await tester.tap(find.text(l10n.ok));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(l10n.save));
    await tester.tap(find.text(l10n.save));
    await tester.pumpAndSettle();

    expect(saved?.desktopActionHotkeys, <String, String>{
      'toggleMusic': 'F5',
      'songOrder': 'F6',
      'toggleControlWindow': 'F7',
    });
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets(
    'control button submenu saves the independently selected actions',
    (tester) async {
      AppSettings? saved;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: DiatarSettingsSheet(
              initialSettings: const AppSettings(tcpClientEnabled: false),
              initialPicPlcConfiguration: const PicPlcConfiguration(),
              onApply: (settings) async => saved = settings,
              onApplyPicPlc: (_) async {},
              onExitRequested: () {},
              onReloadBooksRequested: () {},
              onRemoteStopRequested: () {},
              onRemoteShutdownRequested: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        l10n.settingsControlButtonsTitle.toLowerCase(),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.settingsControlButtonsSummary), findsOneWidget);
      expect(find.text(l10n.settingsControlButtonsDescription), findsNothing);
      await tester.tap(find.text(l10n.settingsControlButtonsTitle));
      await tester.pumpAndSettle();
      expect(find.text(l10n.settingsControlButtonsDescription), findsOneWidget);

      for (final action in ProjectionControlAction.values) {
        final checkbox = find.widgetWithText(
          CheckboxListTile,
          action.label(l10n),
        );
        await tester.ensureVisible(checkbox);
        expect(
          tester.widget<CheckboxListTile>(checkbox).value,
          AppSettings.defaultProjectionControlButtons.contains(action),
        );
        await tester.tap(checkbox);
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text(l10n.ok));
      await tester.tap(find.text(l10n.ok));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(l10n.save));
      await tester.tap(find.text(l10n.save));
      await tester.pumpAndSettle();

      expect(
        saved?.projectionControlButtons,
        ProjectionControlAction.values.toSet().difference(
          AppSettings.defaultProjectionControlButtons,
        ),
      );
    },
  );

  for (final save in [false, true]) {
    testWidgets('menu settings opens only button settings (save: $save)', (
      tester,
    ) async {
      final controller = _Controller()
        ..settings = const AppSettings(projectionControlButtons: {});
      await tester.pumpWidget(_app(DiatarHomePage(controller: controller)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l10n.projectionDisplayMenu));
      await tester.pumpAndSettle();

      final menuEntries = tester
          .widgetList<PopupMenuEntry<Object>>(
            find.byWidgetPredicate(
              (widget) => widget is PopupMenuEntry<Object>,
            ),
          )
          .toList();
      expect(menuEntries[menuEntries.length - 2], isA<PopupMenuDivider>());
      expect(
        (menuEntries.last as PopupMenuItem<DiatarSettingsInitialSection>).value,
        DiatarSettingsInitialSection.controlButtons,
      );
      final settingsItem = find.text(l10n.projectionDisplaySettings);
      await tester.ensureVisible(settingsItem);
      await tester.tap(settingsItem);
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsControlButtonsDescription), findsOneWidget);
      expect(
        find.byType(CheckboxListTile),
        findsNWidgets(ProjectionControlAction.values.length),
      );
      expect(find.text(l10n.settingsSearchLabel).hitTestable(), findsNothing);
      final checkbox = find.widgetWithText(CheckboxListTile, l10n.showKotta);
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      final microphoneCheckbox = find.widgetWithText(
        CheckboxListTile,
        l10n.externalMicrophoneControl,
      );
      await tester.ensureVisible(microphoneCheckbox);
      await tester.tap(microphoneCheckbox);
      await tester.pumpAndSettle();
      final close = find.text(save ? l10n.ok : l10n.cancel).hitTestable();
      await tester.ensureVisible(find.text(save ? l10n.ok : l10n.cancel).last);
      await tester.tap(close);
      await tester.pumpAndSettle();

      expect(find.byType(DiatarSettingsSheet), findsNothing);
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(controller.appliedSettings, hasLength(save ? 1 : 0));
      expect(
        controller.settings.projectionControlButtons,
        save
            ? {
                ProjectionControlAction.kotta,
                ProjectionControlAction.externalMicrophone,
              }
            : <ProjectionControlAction>{},
      );
      expect(
        find.byTooltip(l10n.showKotta),
        save ? findsOneWidget : findsNothing,
      );
      expect(
        find.byTooltip(l10n.externalMicrophoneCommandsRequired),
        save ? findsOneWidget : findsNothing,
      );
    });
  }
}
