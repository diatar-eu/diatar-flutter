import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../l10n/l10n.dart';

class CameraSettingsSheet extends StatefulWidget {
  const CameraSettingsSheet({
    super.key,
    required this.enabled,
    required this.deviceId,
    required this.listDevices,
    required this.onSave,
  });

  final bool enabled;
  final String? deviceId;
  final Future<List<MediaDeviceInfo>> Function() listDevices;
  final Future<void> Function(bool enabled, String? deviceId) onSave;

  @override
  State<CameraSettingsSheet> createState() => _CameraSettingsSheetState();
}

class _CameraSettingsSheetState extends State<CameraSettingsSheet> {
  late bool _enabled = widget.enabled;
  late String? _deviceId = widget.deviceId;
  List<MediaDeviceInfo> _devices = const <MediaDeviceInfo>[];
  bool _loading = false;
  bool _loadFailed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (_enabled) {
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    if (_loading) {
      return;
    }
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final List<MediaDeviceInfo> devices = await widget.listDevices();
      if (mounted) {
        setState(() => _devices = devices);
      }
    } catch (error, stack) {
      debugPrint('CAM device enumeration failed: $error\n$stack');
      if (mounted) {
        setState(() => _loadFailed = true);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _save(String? deviceId) async {
    setState(() => _saving = true);
    try {
      await widget.onSave(_enabled, deviceId);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error, stack) {
      debugPrint('CAM settings apply failed: $error\n$stack');
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(context.l10n.cameraStreamTitle),
            content: Text(context.l10n.cameraStreamSaveFailed),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.l10n.ok),
              ),
            ],
          ),
        ),
      );
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final String? deviceId =
        _deviceId ?? (_devices.isEmpty ? null : _devices.first.deviceId);
    return PopScope(
      canPop: !_saving,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.cameraStreamTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _enabled,
                onChanged: _saving
                    ? null
                    : (bool enabled) {
                        setState(() => _enabled = enabled);
                        if (enabled) {
                          unawaited(_refresh());
                        }
                      },
                title: Text(l10n.cameraStreamEnabledTitle),
                subtitle: Text(l10n.cameraStreamEnabledHint),
              ),
              if (_enabled) ...<Widget>[
                const SizedBox(height: 8),
                Text(l10n.cameraStreamDevicesTitle),
                if (_loading)
                  const LinearProgressIndicator()
                else if (_devices.isEmpty)
                  Text(
                    _loadFailed
                        ? l10n.cameraStreamDevicesFailed
                        : l10n.cameraStreamNoDevices,
                  )
                else ...<Widget>[
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _devices.any((device) => device.deviceId == deviceId)
                        ? deviceId
                        : null,
                    hint: Text(l10n.cameraStreamDeviceUnavailable),
                    items: <DropdownMenuItem<String>>[
                      for (final (int index, MediaDeviceInfo device)
                          in _devices.indexed)
                        DropdownMenuItem<String>(
                          value: device.deviceId,
                          child: Text(
                            device.label.trim().isNotEmpty
                                ? device.label
                                : l10n.cameraStreamDeviceNumber(index + 1),
                          ),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (String? value) => setState(() => _deviceId = value),
                  ),
                  if (_loadFailed) Text(l10n.cameraStreamDevicesFailed),
                ],
                TextButton(
                  onPressed: _loading || _saving ? null : _refresh,
                  child: Text(l10n.refreshDevices),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: Text(l10n.cameraStreamCancel),
                  ),
                  FilledButton(
                    onPressed: _saving || (_enabled && _loading)
                        ? null
                        : () => _save(_enabled ? deviceId : _deviceId),
                    child: Text(l10n.cameraStreamSave),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
