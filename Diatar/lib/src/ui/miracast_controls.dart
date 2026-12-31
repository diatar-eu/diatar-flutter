import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/linux_wireless_display_service.dart';
import '../services/miracast_session.dart';
import 'settings_error_dialog.dart';

String _label(BuildContext context, MiracastStatus status) => switch (status) {
  MiracastStatus.off => context.l10n.miracastOff,
  MiracastStatus.ready => context.l10n.miracastReady,
  MiracastStatus.connecting => context.l10n.miracastConnecting,
  MiracastStatus.connected => context.l10n.miracastConnected,
  MiracastStatus.error => context.l10n.miracastError,
};

class MiracastStatusButton extends StatelessWidget {
  const MiracastStatusButton({super.key});

  @override
  Widget build(BuildContext context) {
    final session = MiracastSession.instance;
    return ListenableBuilder(
      listenable: session,
      builder: (context, child) {
        if (!session.available || !session.enabled) {
          return const SizedBox.shrink();
        }
        final color = switch (session.status) {
          MiracastStatus.connected => Colors.green.shade600,
          MiracastStatus.connecting => Colors.amber.shade700,
          MiracastStatus.error => Theme.of(context).colorScheme.error,
          MiracastStatus.off || MiracastStatus.ready => Colors.grey,
        };
        return IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          visualDensity: VisualDensity.compact,
          iconSize: 20,
          tooltip:
              '${context.l10n.miracastTitle} – ${_label(context, session.status)}',
          icon: Icon(Icons.cast_connected, color: color),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            builder: (context) => const SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: MiracastSettings(),
              ),
            ),
          ),
        );
      },
    );
  }
}

class MiracastSettings extends StatelessWidget {
  const MiracastSettings({super.key, this.showDivider = false});

  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final session = MiracastSession.instance;
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: session,
      builder: (context, child) {
        if (!session.available) return const SizedBox.shrink();
        final display = session.isAndroid
            ? session.android.displays.singleOrNull
            : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showDivider) const Divider(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.miracastEnabled),
              subtitle: Text(_label(context, session.status)),
              value: session.enabled,
              onChanged: (enabled) async {
                try {
                  await session.setEnabled(enabled);
                } catch (_) {
                  if (context.mounted) {
                    await showSettingsErrorDialog(context, l10n.miracastError);
                  }
                }
              },
            ),
            if (session.enabled)
              Text(
                session.isLinux
                    ? l10n.linuxMiracastShareHint
                    : session.isWindows
                    ? l10n.windowsWirelessDisplayHint
                    : display?.requiresSelection == true
                    ? l10n.androidExternalDisplaySelectHint
                    : display != null
                    ? l10n.androidExternalDisplayAvailableHint
                    : l10n.androidExternalDisplayUnavailableHint,
              ),
            if (session.enabled && display != null)
              Text(
                l10n.androidExternalDisplayAvailable(
                  display.name,
                  display.width,
                  display.height,
                ),
              ),
            FilledButton.tonalIcon(
              onPressed: session.actionAvailable
                  ? () async {
                      final success = await session.toggleConnection(
                        linuxTitle: l10n.linuxMiracastWindowTitle,
                        chooseReceiver: (targets) {
                          if (!context.mounted) return Future.value();
                          return showDialog<LinuxMiracastTarget>(
                            context: context,
                            builder: (context) => SimpleDialog(
                              title: Text(l10n.linuxMiracastChooseReceiver),
                              children: [
                                for (final target in targets)
                                  SimpleDialogOption(
                                    onPressed: () =>
                                        Navigator.pop(context, target),
                                    child: Text(target.name),
                                  ),
                              ],
                            ),
                          );
                        },
                      );
                      if (!success && context.mounted) {
                        await showSettingsErrorDialog(
                          context,
                          l10n.miracastError,
                        );
                      }
                    }
                  : null,
              icon: Icon(
                session.canDisconnect ? Icons.cast_connected : Icons.cast,
              ),
              label: Text(
                session.canDisconnect
                    ? l10n.miracastDisconnect
                    : l10n.miracastConnect,
              ),
            ),
          ],
        );
      },
    );
  }
}
