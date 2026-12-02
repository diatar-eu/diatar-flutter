import 'dart:async';

import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/hotkeys/desktop_hotkey.dart';

class DesktopProjectorInputLayer extends StatefulWidget {
  const DesktopProjectorInputLayer({super.key, required this.child});

  final Widget child;

  @override
  State<DesktopProjectorInputLayer> createState() =>
      _DesktopProjectorInputLayerState();
}

class _DesktopProjectorInputLayerState
    extends State<DesktopProjectorInputLayer> {
  static const WindowMethodChannel _controlChannel = WindowMethodChannel(
    'diatar/desktop_projector_control',
    mode: ChannelMode.unidirectional,
  );

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKeyEvent);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    super.dispose();
  }

  void _send(String method, [Object? arguments]) {
    unawaited(
      _controlChannel.invokeMethod<void>(method, arguments).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        debugPrint('[DesktopProjector] $method forward failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }),
    );
  }

  bool _onKeyEvent(KeyEvent event) {
    _send('keyEvent', <String, Object?>{
      'type': event is KeyDownEvent
          ? 'down'
          : event is KeyUpEvent
          ? 'up'
          : 'repeat',
      'physicalKey': event.physicalKey.usbHidUsage,
      'logicalKey': event.logicalKey.keyId,
      'character': event.character,
      'synthesized': event.synthesized,
      // Modifier state belongs to this engine, not the control engine.
      'combo': desktopHotkeyComboForEvent(event),
    });
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _send('showControl'),
      child: widget.child,
    );
  }
}
