import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../services/linux_wireless_display_service.dart';

class LinuxMiracastSettings extends StatefulWidget {
  const LinuxMiracastSettings({super.key});

  @override
  State<LinuxMiracastSettings> createState() => _LinuxMiracastSettingsState();
}

class _LinuxMiracastSettingsState extends State<LinuxMiracastSettings> {
  final LinuxWirelessDisplayService _service =
      LinuxWirelessDisplayService.instance;
  late final Future<bool> _available = _service.isAvailable();
  bool _searching = false;

  Future<void> _selectReceiver(AppLocalizations l10n) async {
    setState(() => _searching = true);
    LinuxMiracastTarget? selected;
    try {
      final List<LinuxMiracastTarget> targets = await _service.discover();
      if (!mounted) {
        return;
      }
      if (targets.isEmpty) {
        _showMessage(l10n.linuxMiracastNoReceivers);
        return;
      }
      selected = await showDialog<LinuxMiracastTarget>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(l10n.linuxMiracastChooseReceiver),
          children: [
            for (final LinuxMiracastTarget target in targets)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, target),
                child: Text(
                  target.name == target.address
                      ? target.name
                      : '${target.name}\n${target.address}',
                ),
              ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) {
        _showMessage(l10n.linuxMiracastFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _searching = false);
      }
    }

    if (selected == null || !mounted) {
      return;
    }
    try {
      await _service.connect(selected, l10n.linuxMiracastWindowTitle);
    } catch (_) {
      if (mounted) {
        _showMessage(l10n.linuxMiracastFailed);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return FutureBuilder<bool>(
      future: _available,
      builder: (context, availability) => ListenableBuilder(
        listenable: _service,
        builder: (context, child) {
          if (availability.data != true && !_service.sessionRequested) {
            return const SizedBox.shrink();
          }
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.cast),
            title: Text(
              _service.sessionRequested
                  ? l10n.linuxMiracastStop
                  : _searching
                  ? l10n.linuxMiracastSearching
                  : l10n.linuxMiracastChooseReceiver,
            ),
            subtitle: Text(l10n.linuxMiracastShareHint),
            onTap: _service.sessionRequested
                ? _service.disconnect
                : _searching
                ? null
                : () => _selectReceiver(l10n),
          );
        },
      ),
    );
  }
}
