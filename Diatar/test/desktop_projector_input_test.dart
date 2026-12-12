import 'dart:async';

import 'package:diatar_app/src/controllers/diatar_main_controller.dart';
import 'package:diatar_app/src/core/hotkeys/desktop_hotkey_dispatch.dart';
import 'package:diatar_app/src/services/desktop_projector_bridge.dart';
import 'package:diatar_app/src/ui/desktop_projector_input_layer.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const MethodChannel _channels = MethodChannel(
  'mixin.one/desktop_multi_window/channels',
);
const MethodChannel _windows = MethodChannel('mixin.one/desktop_multi_window');
const MethodChannel _windowManager = MethodChannel('window_manager');
const String _controlChannel = 'diatar/desktop_projector_control';

Future<void> _receiveControl(String method, [Object? arguments]) async {
  final Completer<ByteData?> response = Completer<ByteData?>();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(
        _channels.name,
        _channels.codec.encodeMethodCall(
          MethodCall('methodCall', <String, Object?>{
            'channel': _controlChannel,
            'method': method,
            'arguments': arguments,
          }),
        ),
        response.complete,
      );
  _channels.codec.decodeEnvelope((await response.future)!);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(_channels, null);
    messenger.setMockMethodCallHandler(_windows, null);
    messenger.setMockMethodCallHandler(_windowManager, null);
  });

  testWidgets('forwards every key event even outside the focus subtree', (
    WidgetTester tester,
  ) async {
    final List<Map<dynamic, dynamic>> forwarded = <Map<dynamic, dynamic>>[];
    messenger.setMockMethodCallHandler(_channels, (MethodCall call) async {
      expect(call.method, 'invokeMethod');
      final Map<dynamic, dynamic> payload = call.arguments as Map;
      expect(payload['channel'], _controlChannel);
      expect(payload['method'], 'keyEvent');
      forwarded.add(payload['arguments'] as Map);
      return null;
    });
    final FocusNode outsideFocus = FocusNode();
    addTearDown(outsideFocus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: <Widget>[
            const DesktopProjectorInputLayer(child: SizedBox.expand()),
            Focus(focusNode: outsideFocus, child: const SizedBox()),
          ],
        ),
      ),
    );
    outsideFocus.requestFocus();
    await tester.pump();
    expect(outsideFocus.hasFocus, isTrue);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyQ);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyQ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyQ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    expect(forwarded.map((Map event) => event['type']), <String>[
      'down',
      'down',
      'repeat',
      'up',
      'up',
    ]);
    expect(forwarded[1]['combo'], 'Ctrl+Q');
    expect(forwarded[1]['logicalKey'], LogicalKeyboardKey.keyQ.keyId);
    expect(forwarded[1]['physicalKey'], PhysicalKeyboardKey.keyQ.usbHidUsage);

    await tester.pumpWidget(const SizedBox());
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
    expect(forwarded, hasLength(5));
  });

  testWidgets('every mouse button restores control on pointer down', (
    WidgetTester tester,
  ) async {
    final List<String> methods = <String>[];
    messenger.setMockMethodCallHandler(_channels, (MethodCall call) async {
      final Map<dynamic, dynamic> payload = call.arguments as Map;
      expect(payload['channel'], _controlChannel);
      methods.add(payload['method'] as String);
      return null;
    });
    await tester.pumpWidget(
      const MaterialApp(
        home: DesktopProjectorInputLayer(child: SizedBox.expand()),
      ),
    );
    int clickCount = 0;
    for (final int button in <int>[
      kPrimaryMouseButton,
      kSecondaryMouseButton,
      kMiddleMouseButton,
    ]) {
      final TestGesture mouse = await tester.startGesture(
        const Offset(50, 50),
        kind: PointerDeviceKind.mouse,
        buttons: button,
      );
      expect(methods, hasLength(++clickCount));
      await mouse.up();
    }
    expect(methods, <String>['showControl', 'showControl', 'showControl']);
  });

  testWidgets(
    'enabling after startup registers control and restores its window',
    (WidgetTester tester) async {
      final DesktopProjectorBridge bridge = DesktopProjectorBridge.instance;
      final List<String> registrations = <String>[];
      final List<String> windowCalls = <String>[];
      final List<DesktopHotkeyCommand> commands = <DesktopHotkeyCommand>[];
      bool projectorExists = false;
      messenger.setMockMethodCallHandler(_channels, (MethodCall call) async {
        if (call.method == 'registerMethodHandler') {
          registrations.add((call.arguments as Map)['channel'] as String);
        }
        return null;
      });
      messenger.setMockMethodCallHandler(_windows, (MethodCall call) async {
        if (call.method == 'getAllWindows') {
          return <Map<String, Object?>>[
            if (projectorExists)
              <String, Object?>{
                'windowId': 'projector',
                'windowArgument': '{"businessId":"desktop_projector"}',
              },
          ];
        }
        return null;
      });
      messenger.setMockMethodCallHandler(_windowManager, (
        MethodCall call,
      ) async {
        windowCalls.add(call.method);
        if (call.method == 'isMinimized') {
          return true;
        }
        return null;
      });
      bridge.onDesktopHotkeyCommand = commands.add;
      int restores = 0;
      bridge.onControlWindowRestored = () => restores++;
      addTearDown(() async {
        await bridge.dispose();
        bridge.onDesktopHotkeyCommand = null;
        bridge.onControlWindowRestored = null;
      });

      await bridge.start(const AppSettings(desktopProjectorEnabled: false));
      projectorExists = true;
      await bridge.updateSettings(
        const AppSettings(
          desktopProjectorEnabled: true,
          desktopActionHotkeys: <String, String>{
            'nextVerse': 'Ctrl+Q',
            'toggleControlWindow': 'F4',
          },
          desktopSongHotkeys: <String, String>{'F2': 'book.dtx::3'},
          desktopOrderSetHotkeys: <String, String>{'F3': 'set-7'},
        ),
      );
      expect(registrations, contains(_controlChannel));
      for (final String combo in <String>['Ctrl+Q', 'F2', 'F3']) {
        await _receiveControl('keyEvent', <String, Object?>{
          'type': 'down',
          'combo': combo,
        });
      }
      for (final String type in <String>['up', 'repeat']) {
        await _receiveControl('keyEvent', <String, Object?>{
          'type': type,
          'combo': 'Ctrl+Q',
        });
      }
      expect(commands, <DesktopHotkeyCommand>[
        const DesktopHotkeyCommand(DesktopHotkeyKind.action, 'nextVerse'),
        const DesktopHotkeyCommand(DesktopHotkeyKind.song, 'book.dtx::3'),
        const DesktopHotkeyCommand(DesktopHotkeyKind.orderSet, 'set-7'),
      ]);

      expect(await bridge.hideControlWindow(), isTrue);
      windowCalls.clear();
      await _receiveControl('showControl');
      expect(windowCalls, <String>['isMinimized', 'restore', 'show', 'focus']);
      expect(restores, 1);

      final controller = DiatarMainController();
      bridge.onDesktopHotkeyCommand = controller.runDesktopHotkeyCommand;
      windowCalls.clear();
      await _receiveControl('keyEvent', <String, Object?>{
        'type': 'down',
        'combo': 'F4',
      });
      await tester.pumpAndSettle();
      expect(controller.controlWindowHidden, isTrue);
      expect(windowCalls, contains('minimize'));

      windowCalls.clear();
      await _receiveControl('keyEvent', <String, Object?>{
        'type': 'down',
        'combo': 'F4',
      });
      await tester.pumpAndSettle();
      expect(controller.controlWindowHidden, isFalse);
      expect(windowCalls, <String>['isMinimized', 'restore', 'show', 'focus']);
      bridge.onDesktopHotkeyCommand = commands.add;

      await bridge.updateSettings(
        const AppSettings(desktopProjectorEnabled: false),
      );
      await bridge.updateSettings(
        const AppSettings(
          desktopProjectorEnabled: true,
          desktopActionHotkeys: <String, String>{'prevVerse': 'Ctrl+Q'},
        ),
      );
      await _receiveControl('keyEvent', <String, Object?>{
        'type': 'down',
        'combo': 'Ctrl+Q',
      });
      expect(
        commands.last,
        const DesktopHotkeyCommand(DesktopHotkeyKind.action, 'prevVerse'),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );
}
