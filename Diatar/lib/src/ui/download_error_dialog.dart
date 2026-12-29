import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

Future<bool> showDownloadErrorDialog(
  BuildContext context,
  String message, {
  bool canExclude = false,
  String? title,
}) async {
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          final l10n = dialogContext.l10n;
          return PopScope(
            canPop: false,
            child: AlertDialog(
              title: Text(title ?? l10n.downloadErrorTitle),
              content: SingleChildScrollView(child: Text(message)),
              actions: [
                if (canExclude)
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    child: Text(l10n.downloadExcludeUninstalled),
                  ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(l10n.ok),
                ),
              ],
            ),
          );
        },
      ) ??
      false;
}
