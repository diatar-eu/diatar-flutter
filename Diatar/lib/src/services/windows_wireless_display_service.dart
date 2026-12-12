import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class WindowsMiracastDisplay {
  const WindowsMiracastDisplay({
    required this.id,
    required this.name,
    required this.extended,
  });

  final String id;
  final String? name;
  final bool extended;
}

/// Watches the Miracast display selected through the Windows display picker.
/// The native runner supplies the connection type and exact desktop output.
class WindowsWirelessDisplayService extends ChangeNotifier {
  @visibleForTesting
  WindowsWirelessDisplayService({
    required Future<List<WindowsMiracastDisplay>> Function() readDisplays,
    required Future<bool> Function() openPicker,
    required Future<void> Function() extendDesktop,
    Duration pollInterval = const Duration(milliseconds: 500),
    int pickerPollLimit = 180,
  }) : _readDisplays = readDisplays,
       _openPicker = openPicker,
       _extendDesktop = extendDesktop,
       _pollInterval = pollInterval,
       _pickerPollLimit = pickerPollLimit;

  static const MethodChannel _channel = MethodChannel(
    'diatar/windows_wireless_display',
  );
  static final WindowsWirelessDisplayService instance =
      WindowsWirelessDisplayService(
        readDisplays: _getMiracastDisplays,
        openPicker: _openWindowsPicker,
        extendDesktop: _extendWindowsDesktop,
      );

  final Future<List<WindowsMiracastDisplay>> Function() _readDisplays;
  final Future<bool> Function() _openPicker;
  final Future<void> Function() _extendDesktop;
  final Duration _pollInterval;
  final int _pickerPollLimit;

  Timer? _timer;
  bool _refreshing = false;
  bool _connecting = false;
  bool _disconnecting = false;
  int _remainingPolls = 0;
  String? _selectedTargetId;
  String? _projectionDisplayName;
  Set<String> _beforePicker = const <String>{};
  bool _resolvePicker = false;
  bool _extendRequested = false;
  int _session = 0;

  bool _failed = false;
  bool get failed => _failed;
  String? get selectedTargetId => _selectedTargetId;

  void watchRemembered(String id) {
    stopWatching();
    _selectedTargetId = id;
    _extendRequested = false;
    _connecting = true;
    _remainingPolls = _pickerPollLimit;
    _watch();
    notifyListeners();
  }

  bool get connecting => _connecting;
  bool get disconnecting => _disconnecting;
  String? get projectionDisplayName => _projectionDisplayName;

  Future<bool> openPicker() async {
    if (_connecting || _disconnecting) {
      return true;
    }
    final int session = _session;
    _connecting = true;
    _failed = false;
    notifyListeners();
    try {
      final List<WindowsMiracastDisplay> before = await _readDisplays();
      if (session != _session) {
        return false;
      }
      if (_selectedTargetId == null && before.length == 1) {
        // Adopt a uniquely identifiable existing Miracast connection.
        _selectTarget(before.single);
        _remainingPolls = _pickerPollLimit;
        _watch();
        return true;
      }
      if (await _openPicker() && session == _session) {
        _beforePicker = before.map((display) => display.id).toSet();
        _resolvePicker = true;
        _remainingPolls = _pickerPollLimit;
        _watch();
        return true;
      }
    } catch (error) {
      debugPrint('Windows wireless display picker: $error');
    }
    if (session == _session) {
      _connecting = false;
      _failed = true;
      notifyListeners();
    }
    return false;
  }

  Future<bool> openDisconnectPanel() async {
    if (_disconnecting || _connecting) {
      return true;
    }
    final int session = _session;
    _disconnecting = true;
    _failed = false;
    notifyListeners();
    try {
      if (await _openPicker() && session == _session) {
        _remainingPolls = _pickerPollLimit;
        _watch();
        return true;
      }
    } catch (error) {
      debugPrint('Windows wireless display disconnect panel: $error');
    }
    if (session == _session) {
      _disconnecting = false;
      _failed = true;
      notifyListeners();
    }
    return false;
  }

  void _selectTarget(WindowsMiracastDisplay display) {
    _selectedTargetId = display.id;
    _resolvePicker = false;
    _extendRequested = false;
  }

  void _watch() {
    _timer ??= Timer.periodic(_pollInterval, (_) => unawaited(_refresh()));
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    if (_refreshing) {
      return;
    }
    _refreshing = true;
    final int session = _session;
    final bool wasConnecting = _connecting;
    final bool wasDisconnecting = _disconnecting;
    final bool wasFailed = _failed;
    final String? previousName = _projectionDisplayName;
    try {
      final List<WindowsMiracastDisplay> displays = await _readDisplays();
      if (session != _session) {
        return;
      }
      if (_resolvePicker) {
        final List<WindowsMiracastDisplay> added = displays
            .where((display) => !_beforePicker.contains(display.id))
            .toList();
        if (added.length == 1) {
          _selectTarget(added.single);
        }
      }

      WindowsMiracastDisplay? selected;
      for (final WindowsMiracastDisplay display in displays) {
        if (display.id == _selectedTargetId) {
          selected = display;
          break;
        }
      }
      _projectionDisplayName = selected != null && selected.extended
          ? selected.name
          : null;
      if (_projectionDisplayName != null &&
          previousName == null &&
          !_disconnecting) {
        _failed = false;
      }
      if (previousName != null &&
          _projectionDisplayName == null &&
          !_disconnecting &&
          !_resolvePicker) {
        _connecting = true;
        _remainingPolls = _pickerPollLimit;
        _extendRequested = false;
      }
      if (_remainingPolls > 0 &&
          _connecting &&
          !_resolvePicker &&
          _projectionDisplayName != null) {
        _connecting = false;
        _remainingPolls = 0;
      }
      if (_remainingPolls > 0 && _disconnecting && selected == null) {
        _selectedTargetId = null;
        _disconnecting = false;
        _remainingPolls = 0;
      }
      if (_remainingPolls > 0 &&
          _connecting &&
          !_resolvePicker &&
          selected != null &&
          !selected.extended &&
          !_extendRequested) {
        _extendRequested = true;
        // Only a confirmed Miracast target may trigger a topology change.
        await _extendDesktop();
      }
    } catch (_) {
      // A failed native topology query is not evidence of a disconnect.
    } finally {
      _refreshing = false;
      if (session == _session) {
        if (_remainingPolls > 0 && --_remainingPolls == 0) {
          _failed = _connecting || _disconnecting;
          _connecting = false;
          _disconnecting = false;
          _resolvePicker = false;
        }
        if (_selectedTargetId == null && _remainingPolls == 0) {
          _timer?.cancel();
          _timer = null;
        }
        if (wasConnecting != _connecting ||
            wasDisconnecting != _disconnecting ||
            wasFailed != _failed ||
            previousName != _projectionDisplayName) {
          notifyListeners();
        }
      }
    }
  }

  void stopWatching() {
    _session++;
    _timer?.cancel();
    _timer = null;
    _selectedTargetId = null;
    _projectionDisplayName = null;
    _remainingPolls = 0;
    _connecting = false;
    _disconnecting = false;
    _resolvePicker = false;
    _failed = false;
    notifyListeners();
  }

  @override
  void dispose() {
    stopWatching();
    super.dispose();
  }

  static Future<List<WindowsMiracastDisplay>> _getMiracastDisplays() async {
    final List<Object?>? raw = await _channel.invokeListMethod<Object?>(
      'getMiracastDisplays',
    );
    return (raw ?? const <Object?>[]).map((Object? item) {
      final Map<Object?, Object?> display = item as Map<Object?, Object?>;
      final String id = display['id'] as String;
      final String? name = display['name'] as String?;
      if (id.isEmpty || name?.isEmpty == true) {
        throw const FormatException('Missing Windows display identity');
      }
      return WindowsMiracastDisplay(
        id: id,
        name: name,
        extended: display['extended'] as bool,
      );
    }).toList();
  }

  static Future<void> _extendWindowsDesktop() async {
    await _channel.invokeMethod<bool>('extendDesktop');
  }

  static Future<bool> _openWindowsPicker() async {
    const String uri = 'ms-settings-connectabledevices:devicediscovery';
    try {
      await Process.start('explorer.exe', <String>[
        uri,
      ], mode: ProcessStartMode.detached);
      return true;
    } on ProcessException {
      try {
        await Process.start('cmd.exe', <String>[
          '/c',
          'start',
          '',
          uri,
        ], mode: ProcessStartMode.detached);
        return true;
      } on ProcessException {
        return false;
      }
    }
  }
}
