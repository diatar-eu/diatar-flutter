import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'diagnostic_file_name.dart';

Future<bool> saveDiagnosticExport(String text) async {
  final Uint8List bytes = utf8.encode(text);
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return await const MethodChannel('diatar/diagnostics').invokeMethod<bool>(
          'save',
          <String, Object>{'name': diagnosticFileName, 'bytes': bytes},
        ) ??
        false;
  }

  final XFile file = XFile.fromData(
    bytes,
    mimeType: 'text/plain',
    name: diagnosticFileName,
  );
  if (kIsWeb) {
    await file.saveTo(diagnosticFileName);
    return true;
  }
  final FileSaveLocation? location = await getSaveLocation(
    suggestedName: diagnosticFileName,
    acceptedTypeGroups: const <XTypeGroup>[
      XTypeGroup(extensions: <String>['txt']),
    ],
  );
  if (location == null) {
    return false;
  }
  await file.saveTo(location.path);
  return true;
}
