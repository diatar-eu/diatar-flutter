import 'package:flutter/foundation.dart';

typedef MicrophoneCommands = ({String on, String off});

/// Tracks the last launch of the configured commands. The commands provide
/// no feedback about the microphone itself.
class ExternalMicrophoneControl extends ChangeNotifier {
  ExternalMicrophoneControl({required Future<bool> Function(String) send})
    : _send = send;

  final Future<bool> Function(String) _send;
  Future<void> _queue = Future<void>.value();
  int _pending = 0;
  bool _disposed = false;
  MicrophoneCommands? _lastSuccessfulCommands;
  bool? _assumedEnabled;
  MicrophoneCommands? _failedCommands;

  bool get isSending => _pending != 0;

  bool? assumedEnabled(MicrophoneCommands commands) =>
      _lastSuccessfulCommands == commands ? _assumedEnabled : null;

  bool lastCommandFailed(MicrophoneCommands commands) =>
      _failedCommands == commands;

  bool canToggle(MicrophoneCommands commands) =>
      !isSending && commands.on.isNotEmpty && commands.off.isNotEmpty;

  Future<void> toggle(MicrophoneCommands commands) async {
    if (canToggle(commands)) {
      await setEnabled(commands, assumedEnabled(commands) != true);
    }
  }

  /// Orders launch requests from projection and the manual control together.
  Future<void> setEnabled(MicrophoneCommands commands, bool enabled) {
    final command = enabled ? commands.on : commands.off;
    if (_disposed || command.isEmpty) return Future<void>.value();

    _pending++;
    final request = _queue
        .then((_) async {
          if (_disposed) return;
          if (await _send(command)) {
            _lastSuccessfulCommands = commands;
            _assumedEnabled = enabled;
            _failedCommands = null;
          } else {
            _failedCommands = commands;
          }
        })
        .whenComplete(() {
          _pending--;
          if (!_disposed) notifyListeners();
        });
    _queue = request.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    notifyListeners();
    return request;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
