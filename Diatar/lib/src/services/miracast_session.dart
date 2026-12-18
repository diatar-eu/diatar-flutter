import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'android_external_display_service.dart';
import 'android_projector_bridge.dart';
import 'linux_wireless_display_service.dart';
import 'windows_wireless_display_service.dart';

enum MiracastStatus { off, ready, connecting, connected, error }

class MiracastSession extends ChangeNotifier {
  MiracastSession._();

  static final instance = MiracastSession._();

  final windows = WindowsWirelessDisplayService.instance;
  final android = AndroidExternalDisplayService.instance;
  final linux = LinuxWirelessDisplayService.instance;

  bool get isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
  bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get isLinux => !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;
  bool get available =>
      _preferences != null &&
      (isWindows || isAndroid || (isLinux && _linuxAvailable));
  bool get enabled => _enabled;
  bool get busy => _busy || (isWindows && windows.disconnecting);
  bool get usesWindowsDisplay =>
      isWindows && windows.projectionDisplayName != null;
  bool get usesDesktopProjector =>
      _enabled && (usesWindowsDisplay || (isLinux && linux.sessionRequested));
  bool get actionAvailable =>
      _enabled &&
      !busy &&
      !(isWindows && windows.connecting) &&
      !(isAndroid && _androidPickerTimeout != null);
  bool get canDisconnect => isWindows
      ? windows.projectionDisplayName != null
      : isAndroid
      ? android.hasCompatibleDisplay
      : linux.sessionRequested;

  bool _enabled = false;
  bool _linuxAvailable = false;
  bool _busy = false;
  bool _failed = false;
  bool _initialized = false;
  bool _restoringAndroid = false;
  bool _windowsDisconnectRequested = false;
  int? _androidRestoreAttempt;
  Timer? _androidPickerTimeout;
  SharedPreferences? _preferences;
  Future<void> Function(bool)? _applyAndroidEnabled;
  String? _currentLinuxAddress;
  String? _remembered;

  String get _enabledKey =>
      isWindows ? 'miracastWindowsEnabled' : 'miracastLinuxEnabled';
  String get _targetKey => 'miracastTarget.${defaultTargetPlatform.name}';

  bool get _androidActive =>
      AndroidProjectorBridge.instance.presentationActive.value;

  MiracastStatus get status {
    if (!_enabled) return MiracastStatus.off;
    if (_failed ||
        (isWindows && windows.failed) ||
        (isAndroid && android.lastError != null)) {
      return MiracastStatus.error;
    }
    if (_busy ||
        (isWindows && (windows.connecting || windows.disconnecting)) ||
        (isLinux && linux.sessionRequested && !linux.streaming) ||
        (isAndroid &&
            (_androidPickerTimeout != null ||
                _restoringAndroid ||
                (android.checking && !_androidActive)))) {
      return MiracastStatus.connecting;
    }
    if (isWindows
        ? windows.projectionDisplayName != null
        : isAndroid
        ? _androidActive
        : linux.streaming) {
      return MiracastStatus.connected;
    }
    return MiracastStatus.ready;
  }

  Future<void> initialize({
    required bool androidEnabled,
    required Future<void> Function(bool) applyAndroidEnabled,
    required String linuxTitle,
  }) async {
    if (!isWindows && !isAndroid && !isLinux) return;
    _applyAndroidEnabled = applyAndroidEnabled;
    if (_initialized) return;
    _initialized = true;
    final prefs = _preferences = await SharedPreferences.getInstance();
    _remembered = prefs.getString(_targetKey);
    _enabled = isAndroid
        ? androidEnabled
        : (prefs.getBool(_enabledKey) ?? false);
    if (isWindows) {
      windows.addListener(_platformChanged);
      if (_enabled && _remembered != null) {
        windows.watchRemembered(_remembered!);
      }
    } else if (isAndroid) {
      android.addListener(_platformChanged);
      AndroidProjectorBridge.instance.presentationActive.addListener(
        _platformChanged,
      );
      await android.initialize();
    } else {
      _linuxAvailable = await linux.isAvailable();
      linux.addListener(_platformChanged);
      if (_enabled && _linuxAvailable && _remembered != null) {
        unawaited(_restoreLinux(_remembered!, linuxTitle));
      }
    }
    _platformChanged();
  }

  Future<void> _restoreLinux(String address, String title) async {
    _busy = true;
    notifyListeners();
    try {
      final targets = await linux.discover();
      final target = targets
          .where((receiver) => receiver.address == address)
          .firstOrNull;
      if (_enabled && _remembered == address) {
        if (target == null) {
          _failed = true;
        } else {
          _startLinux(target, title);
        }
      }
    } catch (error) {
      debugPrint('Miracast discovery: $error');
      _failed = _enabled;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> _remember(String? target) async {
    if (_remembered == target) return;
    _remembered = target;
    final prefs = _preferences;
    if (target == null) {
      await prefs?.remove(_targetKey);
    } else {
      await prefs?.setString(_targetKey, target);
    }
  }

  void _platformChanged() {
    if (_enabled) {
      if (isWindows &&
          windows.projectionDisplayName != null &&
          !_windowsDisconnectRequested) {
        unawaited(_remember(windows.selectedTargetId));
      } else if (isLinux && linux.streaming) {
        unawaited(_remember(_currentLinuxAddress));
      } else if (isAndroid) {
        if (android.displays.isNotEmpty && _androidPickerTimeout != null) {
          _androidPickerTimeout?.cancel();
          _androidPickerTimeout = null;
          _failed = false;
        }
        final display = android.displays.singleOrNull;
        if (display == null) _androidRestoreAttempt = null;
        if (_androidActive && display != null) {
          _failed = false;
          unawaited(_remember(display.name));
        } else if (!_restoringAndroid &&
            !_busy &&
            display != null &&
            display.requiresSelection &&
            display.name == _remembered &&
            _androidRestoreAttempt != display.id) {
          _androidRestoreAttempt = display.id;
          _restoringAndroid = true;
          unawaited(
            android.selectDisplay(display.id).then((success) {
              _restoringAndroid = false;
              _failed = _enabled && !success;
              notifyListeners();
            }),
          );
        }
      }
    }
    notifyListeners();
  }

  Future<void> setEnabled(bool value) async {
    if (_enabled == value) return;
    _enabled = value;
    _failed = false;
    _androidPickerTimeout?.cancel();
    _androidPickerTimeout = null;
    notifyListeners();
    if (!value) await _remember(null);
    if (isAndroid) {
      await _applyAndroidEnabled?.call(value);
    } else {
      if (!value) {
        if (isWindows) windows.stopWatching();
        if (isLinux) await linux.disconnect();
      }
      await _preferences?.setBool(_enabledKey, value);
    }
  }

  void windowsPlacementFailed() {
    if (!isWindows || !_enabled) return;
    _failed = true;
    notifyListeners();
  }

  Future<bool> toggleConnection({
    required Future<LinuxMiracastTarget?> Function(List<LinuxMiracastTarget>)
    chooseReceiver,
    required String linuxTitle,
  }) async {
    if (!_enabled || busy || (isWindows && windows.connecting)) return true;
    final disconnect = canDisconnect;
    _failed = false;
    _busy = true;
    notifyListeners();
    try {
      bool success;
      if (isWindows) {
        _windowsDisconnectRequested = disconnect;
        success = disconnect
            ? await windows.openDisconnectPanel()
            : await windows.openPicker();
      } else if (isAndroid) {
        success = disconnect
            ? await android.disconnectWirelessDisplay()
            : await _connectAndroid();
        if (disconnect && !success) {
          success = await android.openWirelessDisplaySettings();
        }
      } else if (disconnect) {
        await linux.disconnect();
        success = true;
      } else {
        final targets = await linux.discover();
        if (!_enabled) return true;
        if (targets.isEmpty) {
          _failed = true;
          return false;
        }
        final target = await chooseReceiver(targets);
        if (_enabled && target != null) _startLinux(target, linuxTitle);
        success = true;
      }
      if (disconnect && success) await _remember(null);
      _failed = !success;
      return success;
    } catch (error) {
      debugPrint('Miracast: $error');
      _failed = true;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void _startLinux(LinuxMiracastTarget target, String title) {
    _currentLinuxAddress = target.address;
    unawaited(
      linux.connect(target, title).catchError((Object error) {
        debugPrint('Miracast: $error');
        _failed = _enabled;
        notifyListeners();
      }),
    );
  }

  Future<bool> _connectAndroid() async {
    final display = android.displays.singleOrNull;
    if (display != null && display.requiresSelection) {
      return android.selectDisplay(display.id);
    }
    if (!await android.openWirelessDisplaySettings()) return false;
    _androidPickerTimeout?.cancel();
    if (android.displays.isEmpty && _enabled) {
      _androidPickerTimeout = Timer(const Duration(seconds: 45), () {
        _androidPickerTimeout = null;
        _failed = android.displays.isEmpty;
        notifyListeners();
      });
    }
    return true;
  }
}
