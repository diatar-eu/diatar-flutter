import 'package:diatar_app/src/services/windows_wireless_display_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const Duration pollInterval = Duration(milliseconds: 500);
const WindowsMiracastDisplay tv = WindowsMiracastDisplay(
  id: 'tv',
  name: r'\\.\DISPLAY2',
  extended: true,
);
const WindowsMiracastDisplay clonedTv = WindowsMiracastDisplay(
  id: 'tv',
  name: r'\\.\DISPLAY1',
  extended: false,
);
const WindowsMiracastDisplay projector = WindowsMiracastDisplay(
  id: 'projector',
  name: r'\\.\DISPLAY3',
  extended: true,
);

void main() {
  late WindowsWirelessDisplayService service;
  late List<WindowsMiracastDisplay> displays;
  late int pickerCalls;
  late int extendCalls;
  late bool pickerOpens;
  late bool queryFails;

  setUp(() {
    displays = <WindowsMiracastDisplay>[];
    pickerCalls = 0;
    extendCalls = 0;
    pickerOpens = true;
    queryFails = false;
    service = WindowsWirelessDisplayService(
      readDisplays: () async {
        if (queryFails) {
          throw StateError('The native display query failed');
        }
        return displays;
      },
      openPicker: () async {
        pickerCalls++;
        return pickerOpens;
      },
      extendDesktop: () async {
        extendCalls++;
      },
      pollInterval: pollInterval,
      pickerPollLimit: 6,
    );
  });

  tearDown(() => service.dispose());

  testWidgets('starts only when the Miracast output is extended', (
    tester,
  ) async {
    expect(await service.openPicker(), isTrue);
    expect(service.connecting, isTrue);
    expect(pickerCalls, 1);
    displays = <WindowsMiracastDisplay>[clonedTv];
    await tester.pump(pollInterval);
    expect(extendCalls, 1);
    expect(service.projectionDisplayName, isNull);
    await tester.pump(pollInterval);
    expect(extendCalls, 1);

    displays = <WindowsMiracastDisplay>[
      const WindowsMiracastDisplay(id: 'tv', name: null, extended: true),
    ];
    await tester.pump(pollInterval);
    expect(service.projectionDisplayName, isNull);
    expect(service.connecting, isTrue);
    expect(extendCalls, 1);

    displays = <WindowsMiracastDisplay>[tv];
    await tester.pump(pollInterval);
    expect(service.projectionDisplayName, tv.name);
    expect(service.connecting, isFalse);
    service.stopWatching();
  });

  testWidgets('tracks the selected receiver across loss and reappearance', (
    tester,
  ) async {
    final List<String?> changes = <String?>[];
    service.addListener(() => changes.add(service.projectionDisplayName));
    displays = <WindowsMiracastDisplay>[tv];
    expect(await service.openPicker(), isTrue);
    await tester.pump();
    expect(pickerCalls, 0);
    expect(service.projectionDisplayName, tv.name);

    displays = <WindowsMiracastDisplay>[tv, projector];
    await tester.pump(pollInterval);
    expect(service.projectionDisplayName, tv.name);
    displays = <WindowsMiracastDisplay>[projector];
    await tester.pump(pollInterval);
    expect(service.projectionDisplayName, isNull);
    displays = <WindowsMiracastDisplay>[projector, tv];
    await tester.pump(pollInterval);
    expect(service.projectionDisplayName, tv.name);
    expect(changes, <String?>[null, tv.name, null, tv.name]);
    service.stopWatching();
  });

  testWidgets('restores only the remembered receiver after startup', (
    tester,
  ) async {
    displays = <WindowsMiracastDisplay>[projector];
    service.watchRemembered(tv.id);
    for (int poll = 0; poll < 7; poll++) {
      await tester.pump(pollInterval);
    }
    expect(service.failed, isTrue);
    expect(service.projectionDisplayName, isNull);

    displays = <WindowsMiracastDisplay>[projector, tv];
    await tester.pump(pollInterval);
    expect(service.projectionDisplayName, tv.name);
    expect(service.failed, isFalse);
    expect(pickerCalls, 0);
    service.stopWatching();
  });

  testWidgets('does not choose arbitrarily between two new receivers', (
    tester,
  ) async {
    expect(await service.openPicker(), isTrue);
    displays = <WindowsMiracastDisplay>[tv, projector];
    for (int poll = 0; poll < 7; poll++) {
      await tester.pump(pollInterval);
    }
    expect(service.connecting, isFalse);
    expect(service.projectionDisplayName, isNull);
    expect(extendCalls, 0);
  });

  testWidgets('an unsuccessful query is not a disconnect', (tester) async {
    displays = <WindowsMiracastDisplay>[tv];
    expect(await service.openPicker(), isTrue);
    await tester.pump();
    queryFails = true;
    await tester.pump(pollInterval);
    expect(service.projectionDisplayName, tv.name);
    queryFails = false;
    expect(await service.openDisconnectPanel(), isTrue);
    expect(service.disconnecting, isTrue);
    displays = <WindowsMiracastDisplay>[projector];
    await tester.pump(pollInterval);
    expect(service.projectionDisplayName, isNull);
    expect(service.disconnecting, isFalse);
    service.stopWatching();
  });

  testWidgets('uses the native monitor result when Windows topology settles', (
    tester,
  ) async {
    const channel = MethodChannel('diatar/windows_wireless_display');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final WindowsWirelessDisplayService windows =
        WindowsWirelessDisplayService.instance;
    addTearDown(() {
      windows.stopWatching();
      messenger.setMockMethodCallHandler(channel, null);
    });

    final List<String> methods = <String>[];
    String? desktopName;
    messenger.setMockMethodCallHandler(channel, (call) async {
      methods.add(call.method);
      return <Object?>[
        <String, Object?>{'id': 'tv', 'name': desktopName, 'extended': true},
      ];
    });

    // The target exists but its desktop monitor hasn't appeared yet.
    expect(await windows.openPicker(), isTrue);
    await tester.pump();
    expect(windows.projectionDisplayName, isNull);
    expect(windows.connecting, isTrue);

    desktopName = tv.name;
    await tester.pump(pollInterval);
    expect(methods, List<String>.filled(3, 'getMiracastDisplays'));
    expect(windows.projectionDisplayName, tv.name);
    expect(windows.connecting, isFalse);
    windows.stopWatching();
  });

  testWidgets('a failed picker returns to idle', (tester) async {
    pickerOpens = false;
    expect(await service.openPicker(), isFalse);
    expect(service.connecting, isFalse);
    expect(service.projectionDisplayName, isNull);
  });
}
