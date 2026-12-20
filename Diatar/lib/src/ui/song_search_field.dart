import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../services/song_search_keyboard_preference.dart';

class SongSearchField extends StatefulWidget {
  const SongSearchField({
    super.key,
    this.controller,
    required this.onChanged,
    required this.textHint,
    this.keyboardPreference,
  });

  static bool get supportsKeyboardSwitch =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  final TextEditingController? controller;
  final ValueChanged<String> onChanged;
  final String textHint;
  final SongSearchKeyboardPreference? keyboardPreference;

  @override
  State<SongSearchField> createState() => _SongSearchFieldState();
}

class _SongSearchFieldState extends State<SongSearchField> {
  final FocusNode _focusNode = FocusNode();
  bool? _useTextKeyboard;

  bool get _canSwitchKeyboard =>
      widget.keyboardPreference != null &&
      SongSearchField.supportsKeyboardSwitch;

  @override
  void initState() {
    super.initState();
    if (_canSwitchKeyboard) unawaited(_loadKeyboard());
  }

  Future<void> _loadKeyboard() async {
    final useTextKeyboard = await widget.keyboardPreference!.load();
    if (mounted) setState(() => _useTextKeyboard = useTextKeyboard);
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _switchKeyboard() {
    // Reopen the keyboard even if it was dismissed without removing focus.
    _focusNode.unfocus();
    final useTextKeyboard = !_useTextKeyboard!;
    setState(() => _useTextKeyboard = useTextKeyboard);
    unawaited(widget.keyboardPreference!.save(useTextKeyboard));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final canSwitchKeyboard = _canSwitchKeyboard;
    if (canSwitchKeyboard && _useTextKeyboard == null) {
      return const SizedBox(height: 48);
    }
    final useNumericKeyboard = canSwitchKeyboard && !_useTextKeyboard!;
    final field = TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      autofocus: true,
      keyboardType: useNumericKeyboard
          ? TextInputType.number
          : TextInputType.text,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: useNumericKeyboard
            ? l10n.songSearchNumericHint
            : widget.textHint,
        prefixIcon: const Icon(Icons.search),
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
    if (!canSwitchKeyboard) return field;

    return Row(
      children: [
        Expanded(child: field),
        const SizedBox(width: 8),
        Tooltip(
          message: useNumericKeyboard
              ? l10n.songSearchShowTextKeyboard
              : l10n.songSearchShowNumericKeyboard,
          child: TextButton(
            onPressed: _switchKeyboard,
            child: Text(
              useNumericKeyboard
                  ? l10n.songSearchTextKeyboardButton
                  : l10n.songSearchNumericKeyboardButton,
            ),
          ),
        ),
      ],
    );
  }
}
