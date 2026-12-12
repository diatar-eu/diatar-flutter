import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:diatar_app/src/services/linux_wireless_display_service.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> deviceInfo(int flags) => [
  0,
  0,
  6,
  flags >> 8,
  flags & 0xff,
  0x1c,
  0x44,
  0,
  50,
];

final target = LinuxMiracastTarget(
  devicePath: DBusObjectPath('/org/freedesktop/NetworkManager/Devices/3'),
  peerPath: DBusObjectPath('/org/freedesktop/NetworkManager/WifiP2PPeer/7'),
  address: '02:00:00:00:00:07',
  name: 'Display',
);

class TestProcess extends Fake implements Process {
  final Completer<int> result = Completer<int>();
  bool wasKilled = false;
  final StreamController<List<int>>? _output;

  TestProcess({StreamController<List<int>>? output}) : _output = output;

  @override
  Future<int> get exitCode => result.future;

  @override
  Stream<List<int>> get stdout =>
      _output?.stream ?? const Stream<List<int>>.empty();

  @override
  Stream<List<int>> get stderr => const Stream<List<int>>.empty();

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    wasKilled = true;
    if (!result.isCompleted) {
      result.complete(-15);
    }
    return true;
  }
}

void main() {
  test('reports streaming only after the receiver starts playback', () async {
    final output = StreamController<List<int>>();
    final process = TestProcess(output: output);
    final service = LinuxWirelessDisplayService.test(
      start: (_) async => process,
    );
    service.prepareProjector = (_) async {};
    final session = service.connect(target, 'Display');
    await Future<void>.delayed(Duration.zero);
    expect(service.sessionRequested, isTrue);
    expect(service.streaming, isFalse);
    output.add(utf8.encode('Got play request from client\n'));
    await Future<void>.delayed(Duration.zero);
    expect(service.streaming, isTrue);
    final disconnect = service.disconnect();
    await output.close();
    await disconnect;
    await session;
    expect(service.streaming, isFalse);
  });

  test('accepts available primary and dual-role video receivers', () {
    expect(isAvailableMiracastVideoSink(deviceInfo(0x0011)), isTrue);
    expect(isAvailableMiracastVideoSink(deviceInfo(0x0013)), isTrue);
    // Primary sinks without audio still receive video.
    expect(isAvailableMiracastVideoSink(deviceInfo(0x0411)), isTrue);
    expect(
      isAvailableMiracastVideoSink([9, 0, 1, 0, ...deviceInfo(0x0011)]),
      isTrue,
    );
  });

  test('rejects source, secondary audio sink and unavailable sinks', () {
    for (final int flags in [0x0010, 0x0810, 0x0012, 0x0001, 0x0021, 0x0031]) {
      expect(isAvailableMiracastVideoSink(deviceInfo(flags)), isFalse);
    }
  });

  test('rejects absent, duplicated or truncated device information', () {
    expect(isAvailableMiracastVideoSink([]), isFalse);
    expect(isAvailableMiracastVideoSink([0, 0, 6, 0, 17]), isFalse);
    expect(isAvailableMiracastVideoSink([0, 0, 2, 0, 17]), isFalse);
    expect(isAvailableMiracastVideoSink([...deviceInfo(17), 3]), isFalse);
    expect(
      isAvailableMiracastVideoSink([...deviceInfo(17), ...deviceInfo(17)]),
      isFalse,
    );
  });

  test('encodes only the exact P2P device and peer paths', () {
    expect(target.workerUri.scheme, 'gnome-network-displays');
    expect(target.workerUri.host, 'sink');
    expect(target.workerUri.queryParameters, {
      'protocol': '3',
      'device': target.devicePath.value,
      'peer': target.peerPath.value,
    });
  });

  test(
    'starts one worker after preparing the window and restores on exit',
    () async {
      final List<String?> titles = [];
      final TestProcess process = TestProcess();
      final Completer<void> started = Completer<void>();
      final service = LinuxWirelessDisplayService.test(
        start: (selected) async {
          expect(selected, same(target));
          expect(titles, ['Projection']);
          started.complete();
          return process;
        },
      )..prepareProjector = (title) async => titles.add(title);
      addTearDown(service.dispose);

      final Future<void> session = service.connect(target, 'Projection');
      expect(service.connect(target, 'Other'), same(session));
      expect(service.sessionRequested, isTrue);
      await started.future;
      process.result.complete(0);
      await session;
      expect(service.sessionRequested, isFalse);
      expect(titles, ['Projection', null]);
    },
  );

  test(
    'explicit disconnect stops its worker and restores the projector',
    () async {
      final List<String?> titles = [];
      final TestProcess process = TestProcess();
      final Completer<void> started = Completer<void>();
      final service = LinuxWirelessDisplayService.test(
        start: (_) async {
          started.complete();
          return process;
        },
      )..prepareProjector = (title) async => titles.add(title);
      addTearDown(service.dispose);

      final Future<void> session = service.connect(target, 'Projection');
      await started.future;
      await service.disconnect();
      await session;
      expect(process.wasKilled, isTrue);
      expect(titles, ['Projection', null]);
      expect(service.sessionRequested, isFalse);
    },
  );

  test('rolls back after a stale target or an unsuccessful launch', () async {
    final List<String?> titles = [];
    final service = LinuxWirelessDisplayService.test(
      start: (_) async {
        throw StateError('The selected target disappeared');
      },
    )..prepareProjector = (title) async => titles.add(title);
    addTearDown(service.dispose);

    await expectLater(service.connect(target, 'Projection'), throwsStateError);
    expect(titles, ['Projection', null]);
    expect(service.sessionRequested, isFalse);
  });

  test('a stop requested during preparation prevents connection', () async {
    final Completer<void> ready = Completer<void>();
    final Completer<void> preparing = Completer<void>();
    final List<String?> titles = [];
    final service =
        LinuxWirelessDisplayService.test(
            start: (_) async {
              fail('A stopped request must not launch the worker');
            },
          )
          ..prepareProjector = (title) async {
            titles.add(title);
            if (title != null) {
              preparing.complete();
              await ready.future;
            }
          };
    addTearDown(service.dispose);

    final Future<void> session = service.connect(target, 'Projection');
    await preparing.future;
    final Future<void> stop = service.disconnect();
    ready.complete();
    await stop;
    await session;
    expect(titles, ['Projection', null]);
  });
}
