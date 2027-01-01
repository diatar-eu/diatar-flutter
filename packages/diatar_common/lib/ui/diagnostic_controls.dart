import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/diagnostic_export.dart';
import '../services/diagnostic_log.dart';

class DiagnosticLabels {
  const DiagnosticLabels({
    required this.title,
    required this.hint,
    required this.save,
    required this.saved,
    required this.savedTo,
    required this.clear,
    required this.cleared,
    required this.error,
    required this.retry,
    required this.empty,
    required this.saveUnavailable,
    required this.ok,
  });

  final String title;
  final String hint;
  final String save;
  final String saved;
  final String savedTo;
  final String clear;
  final String cleared;
  final String error;
  final String retry;
  final String empty;
  final String saveUnavailable;
  final String ok;
}

class DiagnosticControls extends StatefulWidget {
  const DiagnosticControls({
    super.key,
    required this.app,
    required this.labels,
    this.log,
    this.savingAvailable = true,
    this.exportLog,
  });

  final DiagnosticApp app;
  final DiagnosticLabels labels;
  final DiagnosticLog? log;
  final bool savingAvailable;
  final Future<bool> Function(String text)? exportLog;

  @override
  State<DiagnosticControls> createState() => _DiagnosticControlsState();
}

class _DiagnosticControlsState extends State<DiagnosticControls> {
  bool _busy = false;
  Future<bool> Function()? _retryAction;
  bool _cleared = false;
  bool _saved = false;

  DiagnosticLog get _log => widget.log ?? DiagnosticLog.instance;

  Future<void> _run(Future<bool> Function() action) async {
    setState(() {
      _busy = true;
      _retryAction = null;
      _cleared = false;
      _saved = false;
    });
    bool success;
    try {
      success = await action();
    } catch (error) {
      // Do not display or persist raw platform errors: they can contain paths.
      debugPrint('Diagnostic action failed.');
      success = false;
    }
    if (mounted) {
      if (!success) {
        await _showNotice(Text(widget.labels.error));
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (!success) _retryAction = action;
      });
    }
  }

  Future<void> _showNotice(Widget content) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        scrollable: true,
        content: content,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(widget.labels.ok),
          ),
        ],
      ),
    ),
  );

  Future<bool> _save() async {
    final String? flatpakPath = _log.flatpakFilePath;
    if (flatpakPath != null) {
      if (!await _log.flush(refreshFile: true)) return false;
      if (mounted) {
        await _showNotice(
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(widget.labels.savedTo),
              const SizedBox(height: 8),
              SelectableText(flatpakPath),
            ],
          ),
        );
      }
      return true;
    }
    final bool saved;
    if (widget.exportLog == null &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.iOS) {
      // The automatically maintained copy is already visible in Files.
      if (!await _log.flush(refreshFile: true)) return false;
      saved = true;
    } else {
      final String text = _log.exportText();
      unawaited(_log.flush());
      saved = await (widget.exportLog ?? saveDiagnosticExport)(text);
    }
    if (saved && mounted) {
      setState(() => _saved = true);
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final DiagnosticLabels labels = widget.labels;
    return AnimatedBuilder(
      animation: _log,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(labels.title),
            subtitle: Text(labels.hint),
            value: _log.enabled,
            onChanged: _busy || !_log.initialized
                ? null
                : (value) => _run(() => _log.setEnabled(value)),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: _busy || !_log.hasEntries || !widget.savingAvailable
                    ? null
                    : () => _run(_save),
                icon: const Icon(Icons.save_alt),
                label: Text(labels.save),
              ),
              TextButton.icon(
                onPressed: _busy || (!_log.hasEntries && !_log.failed)
                    ? null
                    : () => _run(() async {
                        final bool success = await _log.clear();
                        if (mounted && success) {
                          setState(() => _cleared = true);
                        }
                        return success;
                      }),
                icon: const Icon(Icons.delete_outline),
                label: Text(labels.clear),
              ),
              if (_log.failed || _retryAction != null)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(_retryAction ?? _retryStorage),
                  child: Text(labels.retry),
                ),
            ],
          ),
          if (!widget.savingAvailable) Text(labels.saveUnavailable),
          if (_log.failed && _retryAction == null)
            Text(
              labels.error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            )
          else if (_cleared)
            Text(labels.cleared)
          else if (_saved)
            Text(labels.saved)
          else if (!_log.hasEntries)
            Text(labels.empty),
        ],
      ),
    );
  }

  Future<bool> _retryStorage() => _log.initialized
      ? _log.flush(refreshFile: true)
      : _log.initialize(widget.app);
}
