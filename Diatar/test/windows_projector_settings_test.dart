import 'package:diatar_app/src/services/desktop_projector_bridge.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const MethodChannel _channels = MethodChannel(
  'mixin.one/desktop_multi_window/channels',
);
const MethodChannel _windows = MethodChannel('mixin.one/desktop_multi_window');
const MethodChannel _windowManager = MethodChannel('window_manager');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  testWidgets(
    'saving during a wireless connection keeps the exact Windows output',
    (WidgetTester tester) async {
      final DesktopProjectorBridge bridge = DesktopProjectorBridge.instance;
      final List<Map<Object?, Object?>> commands = <Map<Object?, Object?>>[];
      const String target = r'\\.\DISPLAY2';

      messenger.setMockMethodCallHandler(_channels, (MethodCall call) async {
        if (call.method == 'invokeMethod') {
          commands.add(call.arguments as Map<Object?, Object?>);
        }
        return null;
      });
      messenger.setMockMethodCallHandler(_windows, (MethodCall call) async {
        if (call.method == 'getAllWindows') {
          return <Map<String, Object?>>[
            <String, Object?>{
              'windowId': 'projector',
              'windowArgument': '{"businessId":"desktop_projector"}',
            },
          ];
        }
        return null;
      });
      final List<String> windowCalls = <String>[];
      messenger.setMockMethodCallHandler(_windowManager, (call) async {
        windowCalls.add(call.method);
        return null;
      });
      addTearDown(bridge.dispose);

      await bridge.start(const AppSettings(desktopProjectorEnabled: true));
      commands.clear();
      final Future<void> connect = bridge.updateWindowsWirelessDisplay(target);
      final Future<void> save = bridge.updateSettings(
        const AppSettings(
          desktopProjectorEnabled: true,
          desktopProjectorMonitor: 0,
        ),
      );
      await Future.wait(<Future<void>>[connect, save]);

      final relocations = commands.where(
        (call) => call['method'] == 'relocate',
      );
      expect(
        relocations.map((call) => call['arguments']),
        <Map<String, Object?>>[
          <String, Object?>{
            'monitor': -1,
            'mainMonitor': -1,
            'wirelessDisplayName': target,
            'linuxShareTitle': null,
          },
          <String, Object?>{
            'monitor': 0,
            'mainMonitor': -1,
            'wirelessDisplayName': target,
            'linuxShareTitle': null,
          },
        ],
      );
      expect(windowCalls, isEmpty);
      expect(commands.where((call) => call['method'] == 'show'), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );
}
