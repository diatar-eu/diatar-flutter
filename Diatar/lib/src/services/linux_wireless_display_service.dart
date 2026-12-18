import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter/foundation.dart';

class LinuxMiracastTarget {
  const LinuxMiracastTarget({
    required this.devicePath,
    required this.peerPath,
    required this.address,
    required this.name,
  });

  final DBusObjectPath devicePath;
  final DBusObjectPath peerPath;
  final String address;
  final String name;

  // GNOME Network Displays 0.99: ND_SINK_PROTOCOL_WFD_P2P is 3.
  Uri get workerUri => Uri(
    scheme: 'gnome-network-displays',
    host: 'sink',
    queryParameters: {
      'protocol': '3',
      'device': devicePath.value,
      'peer': peerPath.value,
    },
  );
}

/// NetworkManager exposes the Wi-Fi Display subelements, without the
/// vendor IE header. Subelement 0 contains the device role and availability.
bool isAvailableMiracastVideoSink(Iterable<int> informationElements) {
  final List<int> bytes = informationElements.toList();
  bool? availableSink;
  for (int offset = 0; offset < bytes.length;) {
    if (offset + 3 > bytes.length) {
      return false;
    }
    final int id = bytes[offset];
    final int length = (bytes[offset + 1] << 8) | bytes[offset + 2];
    offset += 3;
    if (offset + length > bytes.length) {
      return false;
    }
    if (id == 0) {
      if (availableSink != null || length != 6) {
        return false;
      }
      final int flags = (bytes[offset] << 8) | bytes[offset + 1];
      final int role = flags & 0x03;
      availableSink = (role == 1 || role == 3) && (flags & 0x30) == 0x10;
    }
    offset += length;
  }
  return availableSink ?? false;
}

class LinuxWirelessDisplayService extends ChangeNotifier {
  LinuxWirelessDisplayService._({
    required Future<Process> Function(LinuxMiracastTarget) start,
  }) : _start = start;

  static final LinuxWirelessDisplayService instance =
      LinuxWirelessDisplayService._(start: _startValidated);

  @visibleForTesting
  factory LinuxWirelessDisplayService.test({
    required Future<Process> Function(LinuxMiracastTarget) start,
  }) => LinuxWirelessDisplayService._(start: start);

  final Future<Process> Function(LinuxMiracastTarget) _start;
  Future<void>? _session;
  Process? _process;
  bool _stopRequested = false;

  /// Configure this on the control engine. Null restores normal desktop mode.
  Future<void> Function(String?)? prepareProjector;

  bool _streaming = false;
  bool get streaming => _streaming;
  bool get sessionRequested => _session != null;

  Future<void> connect(LinuxMiracastTarget target, String windowTitle) {
    final Future<void>? existing = _session;
    if (existing != null) {
      return existing;
    }
    _stopRequested = false;
    // Defer work by a microtask so observers see the reserved session first.
    final Future<void> session =
        Future<void>.microtask(() => _run(target, windowTitle)).whenComplete(
          () {
            _session = null;
            notifyListeners();
          },
        );
    _session = session;
    notifyListeners();
    return session;
  }

  Future<void> _run(LinuxMiracastTarget target, String windowTitle) async {
    final Future<void> Function(String?) prepare =
        prepareProjector ?? (throw StateError('Projector unavailable'));
    try {
      if (_stopRequested) {
        return;
      }
      await prepare(windowTitle);
      if (_stopRequested) {
        return;
      }
      final Process process = await _start(target);
      _process = process;
      final output = <Future<void>>[
        _readWorkerOutput(process.stdout),
        _readWorkerOutput(process.stderr),
      ];
      if (_stopRequested) {
        await _stopProcess(process);
      }
      final int code = await process.exitCode;
      await Future.wait(output);
      if (!_stopRequested && code != 0) {
        throw StateError('Miracast worker exited with code $code');
      }
    } finally {
      _process = null;
      _streaming = false;
      await prepare(null);
    }
  }

  Future<void> _readWorkerOutput(Stream<List<int>> stream) async {
    await for (final line
        in stream
            .transform(const Utf8Decoder(allowMalformed: true))
            .transform(const LineSplitter())) {
      if (!_stopRequested &&
          !_streaming &&
          (line.contains('Got play request from client') ||
              line.contains('ND_SINK_STATE_STREAMING'))) {
        _streaming = true;
        notifyListeners();
      }
    }
  }

  Future<void> disconnect() async {
    _stopRequested = true;
    final Process? process = _process;
    if (process != null) {
      await _stopProcess(process);
    }
    try {
      await _session;
    } catch (error) {
      debugPrint('Miracast shutdown: $error');
    }
  }

  static Future<void> _stopProcess(Process process) async {
    process.kill();
    try {
      await process.exitCode.timeout(const Duration(seconds: 3));
    } on TimeoutException {
      process.kill(ProcessSignal.sigkill);
    }
  }

  static const String _nm = 'org.freedesktop.NetworkManager';
  static const String _p2p = '$_nm.Device.WifiP2P';
  static const String _peer = '$_nm.WifiP2PPeer';
  static const String _portal = 'org.freedesktop.portal.Desktop';
  static const String _worker = '/usr/libexec/gnome-network-displays-stream';
  static const Duration _dbusTimeout = Duration(seconds: 3);

  Future<bool> isAvailable() async {
    if (!Platform.isLinux || !await File(_worker).exists()) {
      return false;
    }
    final DBusClient system = DBusClient.system();
    final DBusClient session = DBusClient.session();
    try {
      final DBusValue sourceTypes =
          await DBusRemoteObject(
                session,
                name: _portal,
                path: DBusObjectPath('/org/freedesktop/portal/desktop'),
              )
              .getProperty(
                'org.freedesktop.portal.ScreenCast',
                'AvailableSourceTypes',
                signature: DBusSignature('u'),
              )
              .timeout(_dbusTimeout);
      // The portal must offer individual windows.
      return (sourceTypes.asUint32() & 2) != 0 &&
          (await _devices(system)).isNotEmpty;
    } catch (_) {
      return false;
    } finally {
      await Future.wait([system.close(), session.close()]);
    }
  }

  Future<List<LinuxMiracastTarget>> discover() async {
    final DBusClient client = DBusClient.system();
    try {
      final List<DBusObjectPath> devices = await _devices(client);
      if (devices.isEmpty) {
        return [];
      }
      await Future.wait(
        devices.map((device) async {
          await _nmObject(client, device)
              .callMethod(_p2p, 'StartFind', [
                DBusDict.stringVariant({'timeout': const DBusInt32(5)}),
              ], replySignature: DBusSignature(''))
              .timeout(_dbusTimeout);
        }),
      );
      await Future<void>.delayed(const Duration(seconds: 4));
      final List<LinuxMiracastTarget> targets = [];
      for (final DBusObjectPath device in devices) {
        for (final DBusObjectPath peer in await _peers(client, device)) {
          final LinuxMiracastTarget? target = await _readPeer(
            client,
            device,
            peer,
          );
          if (target != null) {
            targets.add(target);
          }
        }
      }
      targets.sort((a, b) => a.name.compareTo(b.name));
      return targets;
    } finally {
      await client.close();
    }
  }

  static Future<Process> _startValidated(LinuxMiracastTarget selected) async {
    final DBusClient client = DBusClient.system();
    try {
      final List<DBusObjectPath> peers = await _peers(
        client,
        selected.devicePath,
      );
      final LinuxMiracastTarget? current = peers.contains(selected.peerPath)
          ? await _readPeer(client, selected.devicePath, selected.peerPath)
          : null;
      if (current == null || current.address != selected.address) {
        throw StateError('Selected Miracast video sink is unavailable');
      }
      return await Process.start(
        _worker,
        [current.workerUri.toString()],
        environment: {'G_MESSAGES_DEBUG': 'all'},
      );
    } finally {
      await client.close();
    }
  }

  static DBusRemoteObject _nmObject(DBusClient client, DBusObjectPath path) =>
      DBusRemoteObject(client, name: _nm, path: path);

  static Future<List<DBusObjectPath>> _devices(DBusClient client) async {
    final List<DBusValue> values =
        (await _nmObject(
                  client,
                  DBusObjectPath('/org/freedesktop/NetworkManager'),
                )
                .callMethod(
                  _nm,
                  'GetDevices',
                  [],
                  replySignature: DBusSignature('ao'),
                )
                .timeout(_dbusTimeout))
            .returnValues;
    final Iterable<DBusObjectPath> devices = values.single.asObjectPathArray();
    final List<DBusObjectPath> capable = [];
    for (final DBusObjectPath device in devices) {
      final Map<String, DBusValue> properties = await _nmObject(
        client,
        device,
      ).getAllProperties('$_nm.Device').timeout(_dbusTimeout);
      if (properties['DeviceType']?.asUint32() == 30 &&
          properties['Managed']?.asBoolean() == true) {
        capable.add(device);
      }
    }
    return capable;
  }

  static Future<List<DBusObjectPath>> _peers(
    DBusClient client,
    DBusObjectPath device,
  ) async {
    final DBusValue peers = await _nmObject(client, device)
        .getProperty(_p2p, 'Peers', signature: DBusSignature('ao'))
        .timeout(_dbusTimeout);
    return peers.asObjectPathArray().toList();
  }

  static Future<LinuxMiracastTarget?> _readPeer(
    DBusClient client,
    DBusObjectPath device,
    DBusObjectPath peer,
  ) async {
    final Map<String, DBusValue> properties;
    try {
      properties = await _nmObject(
        client,
        peer,
      ).getAllProperties(_peer).timeout(_dbusTimeout);
    } on DBusMethodResponseException {
      // The peer can disappear between listing and reading its properties.
      return null;
    }
    final DBusValue? wfd = properties['WfdIEs'];
    final String? address = properties['HwAddress']?.asString();
    if (wfd == null ||
        address == null ||
        address.isEmpty ||
        !isAvailableMiracastVideoSink(wfd.asByteArray())) {
      return null;
    }
    final String name = properties['Name']?.asString().trim() ?? '';
    return LinuxMiracastTarget(
      devicePath: device,
      peerPath: peer,
      address: address,
      name: name.isEmpty ? address : name,
    );
  }
}
