import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:file/memory.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import 'web_file_commit_stub.dart'
    if (dart.library.js_interop) 'web_file_commit_web.dart';

export 'package:file/file.dart'
    show Directory, File, FileSystemEntity, FileSystem;

/// A provider that returns a [FileSystem] implementation based on the platform.
class FileSystemProvider {
  static final FileSystem _local = LocalFileSystem();
  static final MemoryFileSystem _memory = MemoryFileSystem();
  static const String _hiveBoxName = 'diatar_web_fs';
  static Object? _webLoadError;

  /// Returns the appropriate [FileSystem] for the current platform.
  static FileSystem get instance {
    if (kIsWeb) {
      return _memory;
    }
    return _local;
  }

  /// Initializes the web file system by loading stored files from Hive.
  /// This should be called during app startup.
  static Future<void> init() async {
    if (!kIsWeb) return;

    try {
      final box = await Hive.openBox(_hiveBoxName);
      final Map<dynamic, dynamic> files = box.toMap();
      await box.close();

      for (final entry in files.entries) {
        final file = _memory.file(entry.key as String);
        final dir = file.parent;
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        await file.writeAsBytes((entry.value as List).cast<int>());
      }
    } catch (e) {
      _webLoadError = e;
      debugPrint('Error initializing WebFileSystem: $e');
    }
  }

  /// Persists the current state of the web file system to Hive.
  static Future<void> persistWebFileSystem() async {
    if (!kIsWeb) return;
    if (_webLoadError case final Object error) throw error;

    final box = await Hive.openBox(_hiveBoxName);
    final Map<dynamic, dynamic> saved = box.toMap();
    await box.close();
    final Set<Object> removed = saved.keys.cast<Object>().toSet();
    final Map<String, List<int>> changed = {};
    await for (final entity in _memory.directory('/').list(recursive: true)) {
      if (entity is File) {
        removed.remove(entity.path);
        final List<int> bytes = await entity.readAsBytes();
        final Object? previous = saved[entity.path];
        if (previous is! List || !listEquals<Object?>(previous, bytes)) {
          changed[entity.path] = bytes;
        }
      }
    }
    await commitWebFiles(_hiveBoxName, changed, removed);
  }

  static Future<void> persistWebDownload(Map<String, File> files) async {
    if (!kIsWeb) return;
    if (_webLoadError case final Object error) throw error;

    await commitWebFiles(_hiveBoxName, <String, List<int>>{
      for (final entry in files.entries)
        entry.key: await entry.value.readAsBytes(),
    }, const {});
  }
}
