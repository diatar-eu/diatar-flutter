import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum _AutostartStatus { disabled, enabled, requiresApproval, unavailable }

class AutostartSwitch extends StatefulWidget {
  const AutostartSwitch({
    super.key,
    required this.title,
    this.hint,
    this.approvalHint,
    required this.errorTitle,
    required this.errorMessage,
    required this.okLabel,
  });

  final String title;
  final String? hint;
  final String? approvalHint;
  final String errorTitle;
  final String errorMessage;
  final String okLabel;

  @override
  State<AutostartSwitch> createState() => _AutostartSwitchState();
}

class _AutostartSwitchState extends State<AutostartSwitch>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('diatar/autostart');
  _AutostartStatus? _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _update();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _update();
  }

  Future<void> _update([bool? enabled]) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final String? value = await _channel.invokeMethod<String>(
        enabled == null ? 'getStatus' : 'setEnabled',
        enabled,
      );
      final _AutostartStatus status = switch (value) {
        'disabled' => _AutostartStatus.disabled,
        'enabled' => _AutostartStatus.enabled,
        'requiresApproval' => _AutostartStatus.requiresApproval,
        'unavailable' => _AutostartStatus.unavailable,
        _ => throw PlatformException(code: 'invalid_autostart_status'),
      };
      if (mounted) setState(() => _status = status);
    } on PlatformException catch (error) {
      await _showError(error);
    } on MissingPluginException catch (error) {
      await _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showError(Exception error) async {
    debugPrint('Autostart settings: $error');
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(widget.errorTitle),
          content: Text(widget.errorMessage),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(widget.okLabel),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final _AutostartStatus? status = _status;
    if (status == null || status == _AutostartStatus.unavailable) {
      return const SizedBox.shrink();
    }
    final bool requiresApproval = status == _AutostartStatus.requiresApproval;
    final String? hint = requiresApproval ? widget.approvalHint : widget.hint;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: status == _AutostartStatus.enabled || requiresApproval,
      onChanged: _busy ? null : _update,
      title: Text(widget.title),
      subtitle: hint == null ? null : Text(hint),
    );
  }
}
