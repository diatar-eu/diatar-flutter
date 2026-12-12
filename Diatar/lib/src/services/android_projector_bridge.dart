import 'dart:async';
import 'dart:ui' as ui;

import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../ui/desktop_projector_window.dart';
import 'android_external_display_service.dart';

/// Renders the regular Diatar projector output for an Android Presentation.
///
/// The phone keeps its own Flutter view and orientation. Projector frames are
/// painted independently at the external display's landscape aspect ratio and
/// sent to a native, full-screen Presentation surface.
class AndroidProjectorBridge {
  AndroidProjectorBridge._();

  static final AndroidProjectorBridge instance = AndroidProjectorBridge._();

  static const MethodChannel _channel = MethodChannel(
    'diatar.eu/android_projector',
  );
  static const int _maximumRenderWidth = 1920;

  final DesktopProjectorController _controller = DesktopProjectorController();

  bool _initialized = false;
  bool _enabled = false;
  bool _presentationActive = false;
  int _displayWidth = 0;
  int _displayHeight = 0;
  int _requestedRevision = 0;
  int _renderedRevision = 0;
  bool _rendering = false;

  final ValueNotifier<bool> presentationActive = ValueNotifier<bool>(false);

  bool get isEnabled => _enabled;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> start(AppSettings settings) async {
    if (!_isAndroid) {
      return;
    }
    if (!_initialized) {
      _initialized = true;
      _channel.setMethodCallHandler(_handleNativeMethodCall);
    }
    await updateSettings(settings);
  }

  Future<void> updateSettings(AppSettings settings) async {
    if (!_isAndroid) {
      return;
    }
    await _controller.handleMethodCall(
      MethodCall('settings', settings.toMap()),
    );
    final bool newEnabled = settings.androidExternalDisplayEnabled;
    _enabled = newEnabled;
    if (!newEnabled) {
      _presentationActive = false;
      presentationActive.value = false;
      _displayWidth = 0;
      _displayHeight = 0;
      await _channel.invokeMethod<Object?>('hide');
      return;
    }
    final Object? response = await _channel.invokeMethod<Object?>('show');
    _applyPresentationStatus(response);
    _scheduleRender();
  }

  Future<void> sendState(Uint8List bytes) async {
    if (!_enabled) {
      return;
    }
    await _controller.handleMethodCall(MethodCall('state', bytes));
    _scheduleRender();
  }

  Future<void> sendText(Uint8List bytes) async {
    if (!_enabled) {
      return;
    }
    await _controller.handleMethodCall(MethodCall('text', bytes));
    _scheduleRender();
  }

  Future<void> sendPic(Uint8List bytes) async {
    if (!_enabled) {
      return;
    }
    await _controller.handleMethodCall(MethodCall('pic', bytes));
    _scheduleRender();
  }

  Future<void> sendBlank(Uint8List bytes) async {
    if (!_enabled) {
      return;
    }
    await _controller.handleMethodCall(MethodCall('blank', bytes));
    _scheduleRender();
  }

  Future<dynamic> _handleNativeMethodCall(MethodCall call) async {
    if (call.method != 'presentationChanged') {
      throw MissingPluginException(
        'Unknown Android projector method: ${call.method}',
      );
    }
    _applyPresentationStatus(call.arguments);
    _scheduleRender();
    return null;
  }

  void _applyPresentationStatus(Object? value) {
    if (value is! Map) {
      _presentationActive = false;
      presentationActive.value = false;
      return;
    }
    final Map<dynamic, dynamic> status = value;
    _presentationActive = _enabled && status['active'] == true;
    final int width = (status['width'] as num?)?.toInt() ?? 0;
    final int height = (status['height'] as num?)?.toInt() ?? 0;
    // Presentation displays from phones can report dimensions in the phone's
    // current orientation. The TV output is deliberately kept landscape.
    _displayWidth = width >= height ? width : height;
    _displayHeight = width >= height ? height : width;
    if (!_presentationActive) {
      _displayWidth = 0;
      _displayHeight = 0;
    }
    presentationActive.value = _presentationActive;
  }

  void _scheduleRender() {
    if (!_enabled || !_presentationActive) {
      return;
    }
    _requestedRevision++;
    if (!_rendering) {
      unawaited(_renderPendingFrames());
    }
  }

  Future<void> _renderPendingFrames() async {
    if (_rendering) {
      return;
    }
    _rendering = true;
    int revision = _requestedRevision;
    try {
      while (_enabled &&
          _presentationActive &&
          _renderedRevision != _requestedRevision) {
        revision = _requestedRevision;
        final ui.Size size = _renderSize();
        if (size.isEmpty) {
          _renderedRevision = revision;
          return;
        }
        final Uint8List? bytes = await _renderPng(size);
        if (bytes == null) {
          _renderedRevision = revision;
          return;
        }
        // Drop an obsolete frame instead of flashing stale content.
        if (revision != _requestedRevision) {
          continue;
        }
        final bool accepted =
            await _channel.invokeMethod<bool>('updateFrame', <String, Object>{
              'bytes': bytes,
              'width': size.width.round(),
              'height': size.height.round(),
            }) ??
            false;
        if (!accepted) {
          _presentationActive = false;
          presentationActive.value = false;
          return;
        }
        _renderedRevision = revision;
      }
    } catch (error, stackTrace) {
      _renderedRevision = revision;
      debugPrint('Android projector frame failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _rendering = false;
      if (_enabled &&
          _presentationActive &&
          _renderedRevision != _requestedRevision) {
        unawaited(_renderPendingFrames());
      }
    }
  }

  ui.Size _renderSize() {
    if (_displayWidth <= 0 || _displayHeight <= 0) {
      return ui.Size.zero;
    }
    if (_displayWidth <= _maximumRenderWidth) {
      return ui.Size(_displayWidth.toDouble(), _displayHeight.toDouble());
    }
    final double scale = _maximumRenderWidth / _displayWidth;
    return ui.Size(
      _maximumRenderWidth.toDouble(),
      (_displayHeight * scale).roundToDouble(),
    );
  }

  Future<Uint8List?> _renderPng(ui.Size size) async {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final ui.Canvas canvas = ui.Canvas(recorder);
    ProjectorPainter(
      frame: _controller.activeFrame,
      globals: _controller.globals,
      settings: _controller.settings,
    ).paint(canvas, size);
    final ui.Picture picture = recorder.endRecording();
    final ui.Image image = await picture.toImage(
      size.width.round(),
      size.height.round(),
    );
    picture.dispose();
    final ByteData? data = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    image.dispose();
    if (data == null) {
      return null;
    }
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  Future<void> dispose() async {
    if (_isAndroid) {
      try {
        final AndroidExternalDisplayService displayService =
            AndroidExternalDisplayService.instance;
        await displayService.refresh();
        if (displayService.hasCompatibleDisplay) {
          final bool disconnected = await displayService
              .disconnectWirelessDisplay();
          if (!disconnected) {
            await displayService.openWirelessDisplaySettings();
          }
        } else {
          await _channel.invokeMethod<Object?>('hide');
        }
      } catch (_) {
        // The activity may already be shutting down.
      }
      _channel.setMethodCallHandler(null);
    }
    _enabled = false;
    _presentationActive = false;
    _controller.dispose();
  }
}
