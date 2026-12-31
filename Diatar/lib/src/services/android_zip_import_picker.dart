import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../utils/file_system_provider.dart';

const MethodChannel _channel = MethodChannel('diatar.eu/zip_import');
const String _stagedFilePrefix = 'dtz_import_';

/// Selects a ZIP through Android's document provider and streams it to the
/// app cache natively. This avoids materializing large provider files in the
/// Flutter engine before the import starts.
Future<XFile?> pickAndroidZipImportFile() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return null;
  }
  final selection = await _channel.invokeMapMethod<String, String>(
    'pickZipToCache',
  );
  final path = selection?['path'];
  if (path == null || path.isEmpty) return null;
  final name = selection?['name'];
  return name == null ? XFile(path) : _StagedZipFile(path, name);
}

// The native XFile implementation derives its name from the local path.
class _StagedZipFile extends XFile {
  _StagedZipFile(super.path, this.name);

  @override
  final String name;
}

Future<void> deleteAndroidZipImportFile(String path) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return;
  }
  final String normalized = path.replaceAll('\\', '/');
  if (!normalized.split('/').last.startsWith(_stagedFilePrefix)) {
    return;
  }
  final file = FileSystemProvider.instance.file(path);
  if (await file.exists()) {
    await file.delete();
  }
}
