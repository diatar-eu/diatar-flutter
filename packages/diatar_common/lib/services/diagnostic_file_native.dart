import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'diagnostic_file_name.dart';

Future<void> updateDiagnosticFile(String appDirectory, String? text) async {
  final Directory? directory;
  if (Platform.isWindows) {
    final String? base = Platform.environment['LOCALAPPDATA'];
    directory = base == null ? null : Directory('$base\\$appDirectory\\Logs');
  } else if (Platform.isLinux) {
    final String? configured = Platform.environment['XDG_DATA_HOME'];
    final String? home = Platform.environment['HOME'];
    final String? base = configured != null && configured.startsWith('/')
        ? configured
        : home == null
        ? null
        : '$home/.local/share';
    directory = base == null ? null : Directory('$base/$appDirectory/logs');
  } else if (Platform.isMacOS) {
    final Directory library = await getLibraryDirectory();
    directory = Directory('${library.path}/Logs');
  } else if (Platform.isIOS) {
    final Directory documents = await getApplicationDocumentsDirectory();
    directory = Directory('${documents.path}/diagnostics');
  } else {
    directory = null;
  }
  if (directory != null) {
    await writeDiagnosticSnapshot(directory, text);
  }
}

Future<void> writeDiagnosticSnapshot(Directory directory, String? text) async {
  final String separator = Platform.pathSeparator;
  final File target = File('${directory.path}$separator$diagnosticFileName');
  if (text == null) {
    if (await target.exists()) {
      await target.delete();
    }
    return;
  }

  await directory.create(recursive: true);
  final Directory staging = await directory.createTemp('.diagnostics-');
  final File staged = File('${staging.path}$separator$diagnosticFileName');
  try {
    await staged.writeAsString(text, flush: true);
    await staged.rename(target.path);
  } finally {
    if (await staged.exists()) {
      await staged.delete();
    }
    await staging.delete();
  }
}
