import 'dart:io' as io;

import 'package:flutter/foundation.dart';

import '../utils/file_system_provider.dart';
import 'streaming_zip_service.dart';

bool isDownloadStorageFull(Object error) {
  if (error is StreamingZipException && error.cause != null) {
    return isDownloadStorageFull(error.cause!);
  }
  if (error is io.FileSystemException) {
    final int? code = error.osError?.errorCode;
    if (kIsWeb) return false;
    if (io.Platform.isWindows) {
      return code == 39 || code == 112 || code == 1295 || code == 1816;
    }
    if (io.Platform.isMacOS || io.Platform.isIOS) {
      return code == 28 || code == 69;
    }
    return code == 28 || code == 122;
  }
  final String description = error.toString().toLowerCase();
  return description.contains('quotaexceeded') ||
      description.contains('quota exceeded');
}

/// Stages one download before replacing any installed files.
class DownloadTransaction {
  DownloadTransaction._(this._target, this.staging);

  final Directory _target;
  final Directory staging;
  bool _retainBackups = false;

  File destination(String name) =>
      _target.fileSystem.file('${_target.path}/$name');
  File staged(String name) => staging.fileSystem.file('${staging.path}/$name');

  static Future<T> run<T>(
    Directory target,
    Future<T> Function(DownloadTransaction transaction) action,
  ) async {
    final Directory work = await target.parent.createTemp('.diatar-download-');
    final Directory staging = work.fileSystem.directory('${work.path}/files');
    final transaction = DownloadTransaction._(target, staging);
    try {
      await staging.create();
      final T result = await action(transaction);
      await work.delete(recursive: true);
      return result;
    } catch (_) {
      if (!transaction._retainBackups) {
        try {
          if (await work.exists()) await work.delete(recursive: true);
        } catch (cleanupError) {
          debugPrint('Could not clean up download staging: $cleanupError');
        }
      }
      rethrow;
    }
  }

  Future<void> publish(Iterable<String> names) async {
    final Map<String, File> files = {
      for (final name in names) destination(name).path: staged(name),
    };
    if (kIsWeb) await FileSystemProvider.persistWebDownload(files);

    final Map<String, File> backups = {};
    final List<String> published = [];
    try {
      for (final entry in files.entries) {
        final File target = _target.fileSystem.file(entry.key);
        await target.parent.create(recursive: true);
        if (await target.exists()) {
          final File backup = staging.fileSystem.file(
            '${staging.parent.path}/backup/${backups.length}',
          );
          await backup.parent.create(recursive: true);
          backups[entry.key] = await target.rename(backup.path);
        }
        await entry.value.rename(entry.key);
        published.add(entry.key);
      }
    } catch (_) {
      _retainBackups = true;
      try {
        for (final path in published.reversed) {
          await _target.fileSystem.file(path).delete();
        }
        for (final entry in backups.entries) {
          await entry.value.rename(entry.key);
        }
        _retainBackups = false;
      } catch (rollbackError) {
        debugPrint(
          'Download rollback failed (${staging.parent.path}): $rollbackError',
        );
        rethrow;
      }
      rethrow;
    }
  }
}
