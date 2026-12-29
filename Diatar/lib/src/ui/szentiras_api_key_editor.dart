import 'package:flutter/material.dart';

import '../core/szentiras/szentiras_error_message.dart';
import '../l10n/l10n.dart';
import '../services/szentiras_api_service.dart';

/// API key input with an optional live check against `/api/forditasok`.
///
/// The check never persists the key; saving stays with the hosting dialog.
class SzentirasApiKeyEditor extends StatefulWidget {
  const SzentirasApiKeyEditor({
    super.key,
    required this.controller,
    this.apiService,
    this.onChanged,
  });

  final TextEditingController controller;
  final SzentirasApiService? apiService;
  final VoidCallback? onChanged;

  @override
  State<SzentirasApiKeyEditor> createState() => _SzentirasApiKeyEditorState();
}

class _SzentirasApiKeyEditorState extends State<SzentirasApiKeyEditor> {
  SzentirasApiService? _ownedApiService;
  bool _testing = false;
  bool? _testSucceeded;
  String? _testMessage;

  SzentirasApiService get _apiService =>
      widget.apiService ?? (_ownedApiService ??= SzentirasApiService());

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleTextChanged);
  }

  @override
  void didUpdateWidget(covariant SzentirasApiKeyEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleTextChanged);
      widget.controller.addListener(_handleTextChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleTextChanged);
    _ownedApiService?.dispose();
    super.dispose();
  }

  void _handleTextChanged() {
    if (!mounted || (_testMessage == null && _testSucceeded == null)) {
      return;
    }
    setState(() {
      _testMessage = null;
      _testSucceeded = null;
    });
  }

  Future<void> _runTest() async {
    if (_testing) {
      return;
    }
    final String testedKey = widget.controller.text.trim();
    setState(() {
      _testing = true;
      _testMessage = null;
      _testSucceeded = null;
    });

    bool succeeded = false;
    Object? failure;
    try {
      await _apiService.testApiKey(testedKey);
      succeeded = true;
    } catch (error) {
      failure = error;
    }

    if (!mounted) {
      return;
    }
    final String message = succeeded
        ? context.l10n.szentirasApiKeyTestSuccess
        : szentirasApiKeyTestFailureMessage(context.l10n, failure);
    setState(() {
      _testing = false;
      // Ignore the verdict if the field was edited while the request ran.
      if (widget.controller.text.trim() != testedKey) {
        return;
      }
      _testSucceeded = succeeded;
      _testMessage = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color resultColor = _testSucceeded == true
        ? (isDark ? Colors.green.shade300 : Colors.green.shade700)
        : theme.colorScheme.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: widget.controller,
          onChanged: (_) => widget.onChanged?.call(),
          decoration: InputDecoration(
            labelText: l10n.settingsSzentirasApiKeyLabel,
            hintText: l10n.settingsSzentirasApiKeyHint,
          ),
        ),
        const SizedBox(height: 8),
        Text(l10n.szentirasApiKeyHelp, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _testing ? null : _runTest,
            icon: _testing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.network_check),
            label: Text(
              _testing
                  ? l10n.szentirasApiKeyTesting
                  : l10n.szentirasApiKeyTestButton,
            ),
          ),
        ),
        if (_testMessage != null) ...<Widget>[
          const SizedBox(height: 4),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  _testSucceeded == true ? Icons.check_circle : Icons.error,
                  size: 18,
                  color: resultColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _testMessage!,
                    style: TextStyle(color: resultColor),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
