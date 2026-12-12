import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

@immutable
class AndroidPresentationDisplay {
  const AndroidPresentationDisplay({
    required this.id,
    required this.name,
    required this.width,
    required this.height,
    required this.refreshRate,
    this.requiresSelection = false,
  });

  final int id;
  final String name;
  final int width;
  final int height;
  final double refreshRate;
  final bool requiresSelection;

  factory AndroidPresentationDisplay.fromMap(Map<Object?, Object?> map) {
    return AndroidPresentationDisplay(
      id: (map['id'] as num?)?.toInt() ?? -1,
      name: map['name'] as String? ?? '',
      width: (map['width'] as num?)?.toInt() ?? 0,
      height: (map['height'] as num?)?.toInt() ?? 0,
      refreshRate: (map['refreshRate'] as num?)?.toDouble() ?? 0,
      requiresSelection: map['requiresSelection'] == true,
    );
  }
}

class AndroidExternalDisplayService extends ChangeNotifier {
  AndroidExternalDisplayService._();

  static final AndroidExternalDisplayService instance =
      AndroidExternalDisplayService._();

  static const MethodChannel _methods = MethodChannel(
    'diatar.eu/external_display',
  );
  static const EventChannel _events = EventChannel(
    'diatar.eu/external_display_events',
  );

  StreamSubscription<Object?>? _subscription;
  List<AndroidPresentationDisplay> _displays =
      const <AndroidPresentationDisplay>[];
  bool _initialized = false;
  bool _checking = false;
  Object? _lastError;

  List<AndroidPresentationDisplay> get displays => _displays;
  bool get hasCompatibleDisplay => _displays.any(
    (AndroidPresentationDisplay display) => !display.requiresSelection,
  );
  bool get checking => _checking;
  Object? get lastError => _lastError;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> initialize() async {
    if (!_isAndroid || _initialized) return;
    _initialized = true;
    _subscription = _events.receiveBroadcastStream().listen(
      _handleDisplayPayload,
      onError: (Object error, StackTrace stackTrace) {
        _lastError = error;
        _checking = false;
        notifyListeners();
      },
    );
    await refresh();
  }

  Future<void> refresh() async {
    if (!_isAndroid) return;
    _checking = true;
    _lastError = null;
    notifyListeners();
    try {
      final List<Object?>? payload = await _methods.invokeListMethod<Object?>(
        'getPresentationDisplays',
      );
      _setDisplays(payload ?? const <Object?>[]);
    } catch (error) {
      _lastError = error;
    } finally {
      _checking = false;
      notifyListeners();
    }
  }

  Future<bool> openWirelessDisplaySettings() async {
    if (!_isAndroid) return false;
    return await _methods.invokeMethod<bool>('openWirelessDisplaySettings') ??
        false;
  }

  Future<bool> selectDisplay(int id) async {
    if (!_isAndroid) return false;
    try {
      final List<Object?>? payload = await _methods.invokeListMethod<Object?>(
        'selectPresentationDisplay',
        <String, Object>{'id': id},
      );
      if (payload == null) {
        await refresh();
        return false;
      }
      _setDisplays(payload);
      notifyListeners();
      return _displays.any(
        (AndroidPresentationDisplay display) =>
            display.id == id && !display.requiresSelection,
      );
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> copyDiagnostics() async {
    if (!_isAndroid) return false;
    try {
      final Map<String, Object?>? diagnostics = await _methods
          .invokeMapMethod<String, Object?>(
            'getPresentationDisplayDiagnostics',
          );
      if (diagnostics == null) return false;
      final String text = const JsonEncoder.withIndent(
        '  ',
      ).convert(diagnostics);
      await Clipboard.setData(ClipboardData(text: text));
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> disconnectWirelessDisplay() async {
    if (!_isAndroid) return false;
    try {
      await _methods.invokeMethod<bool>('disconnectWirelessDisplay');
    } catch (_) {
      // The state check below still decides whether a fallback is needed.
    }
    // Route changes are asynchronous on several vendor implementations.
    // Verify the actual display state instead of trusting the request alone.
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    await refresh();
    return !hasCompatibleDisplay;
  }

  void _handleDisplayPayload(Object? payload) {
    if (payload is List<Object?>) {
      _setDisplays(payload);
      _checking = false;
      _lastError = null;
      notifyListeners();
    }
  }

  void _setDisplays(List<Object?> payload) {
    _displays = payload
        .whereType<Map<Object?, Object?>>()
        .map(AndroidPresentationDisplay.fromMap)
        .where((AndroidPresentationDisplay display) => display.id >= 0)
        .toList(growable: false);
  }

  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
    _initialized = false;
  }
}
