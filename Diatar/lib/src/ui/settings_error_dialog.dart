import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

Future<void> showSettingsErrorDialog(BuildContext context, String message) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(dialogContext.l10n.settingsErrorTitle),
        content: SingleChildScrollView(child: Text(message)),
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.l10n.ok),
          ),
        ],
      ),
    ),
  );
}
