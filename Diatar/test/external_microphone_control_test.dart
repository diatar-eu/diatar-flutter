import 'dart:async';

import 'package:diatar_app/src/services/external_microphone_control.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const commands = (on: 'mute off', off: 'mute on');
  const otherCommands = (on: 'other on', off: 'other off');

  test(
    'tracks launched commands and preserves the state on a launch failure',
    () async {
      final sent = <String>[];
      var succeed = true;
      final control = ExternalMicrophoneControl(
        send: (command) async {
          sent.add(command);
          return succeed;
        },
      );
      addTearDown(control.dispose);

      expect(control.assumedEnabled(commands), isNull);
      await control.toggle(commands);
      expect(control.assumedEnabled(commands), isTrue);
      expect(control.assumedEnabled(otherCommands), isNull);

      succeed = false;
      await control.toggle(commands);
      expect(control.assumedEnabled(commands), isTrue);
      expect(control.lastCommandFailed(commands), isTrue);

      succeed = true;
      await control.toggle(commands);
      expect(control.assumedEnabled(commands), isFalse);
      expect(control.lastCommandFailed(commands), isFalse);
      expect(sent, [commands.on, commands.off, commands.off]);
    },
  );

  test(
    'serializes projection and manual requests and blocks a pending toggle',
    () async {
      final firstLaunch = Completer<bool>();
      final sent = <String>[];
      final control = ExternalMicrophoneControl(
        send: (command) async {
          sent.add(command);
          return command == commands.on ? firstLaunch.future : true;
        },
      );
      addTearDown(control.dispose);

      final manualOn = control.toggle(commands);
      final projectionOff = control.setEnabled(commands, false);
      await control.toggle(commands);
      expect(control.isSending, isTrue);
      expect(sent, [commands.on]);
      firstLaunch.complete(true);
      await Future.wait([manualOn, projectionOff]);

      expect(sent, [commands.on, commands.off]);
      expect(control.assumedEnabled(commands), isFalse);
      expect(control.isSending, isFalse);
    },
  );

  test('keeps single configured automatic commands usable', () async {
    const onOnly = (on: 'start', off: '');
    final sent = <String>[];
    final control = ExternalMicrophoneControl(
      send: (command) async {
        sent.add(command);
        return true;
      },
    );
    addTearDown(control.dispose);

    expect(control.canToggle(onOnly), isFalse);
    await control.toggle(onOnly);
    await control.setEnabled(onOnly, true);
    await control.setEnabled(onOnly, false);
    expect(sent, [onOnly.on]);
    expect(control.assumedEnabled(onOnly), isTrue);
  });
}
