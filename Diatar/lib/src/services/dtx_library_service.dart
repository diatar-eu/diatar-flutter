import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:file_selector/file_selector.dart';
import '../utils/path_helper.dart';
import '../utils/file_system_provider.dart';

import '../core/dtx/dtx_import_policy.dart';

enum DtxImportFailureKind {
  file,
  unsupportedFile,
  invalidZip,
  noDtxInZip,
  duplicateZipEntry,
}

class DtxImportFailure {
  const DtxImportFailure(this.name, this.kind, {this.cause});

  final String name;
  final DtxImportFailureKind kind;
  final Object? cause;
}

class DtxLibraryImportResult {
  const DtxLibraryImportResult({
    required this.importedCount,
    required this.importedFileNames,
    required this.failures,
  });

  final int importedCount;
  final Set<String> importedFileNames;
  final List<DtxImportFailure> failures;
}

class DtxLibraryService {
  const DtxLibraryService({
    required DtxParser parser,
    DtxImportPolicy importPolicy = const DtxImportPolicy(),
  }) : _parser = parser,
       _importPolicy = importPolicy;

  final DtxParser _parser;
  final DtxImportPolicy _importPolicy;

  Future<Directory> resolveDirectory() async {
    final String docsPath = await PathHelper.getDocumentsDirectoryPath();
    return FileSystemProvider.instance.directory('$docsPath/diatar/DTXs');
  }

  Future<List<DtxBook>> loadBooks() async {
    final Directory dtxDir = await resolveDirectory();
    final List<DtxBook> loaded = <DtxBook>[];

    if (!await dtxDir.exists()) {
      return loaded;
    }

    final List<FileSystemEntity> children = dtxDir.listSync();
    children.sort(
      (FileSystemEntity a, FileSystemEntity b) => a.path.compareTo(b.path),
    );
    for (final FileSystemEntity child in children) {
      if (child is! File || !child.path.toLowerCase().endsWith('.dtx')) {
        continue;
      }
      try {
        final String content = await child.readAsString();
        loaded.add(
          _parser.parse(
            fileName: child.uri.pathSegments.isNotEmpty
                ? child.uri.pathSegments.last
                : child.path,
            content: content,
          ),
        );
      } catch (_) {
        // Invalid dtx files are skipped to keep the app usable.
      }
    }
    return loaded;
  }

  Future<DtxLibraryImportResult> importFiles(List<XFile> files) async {
    final Directory dtxDir = await resolveDirectory();
    await dtxDir.create(recursive: true);
    final List<DtxImportFailure> failures = <DtxImportFailure>[];
    final Set<String> importedFileNames = <String>{};
    int importedCount = 0;

    Future<void> importBook(String targetName, List<int> bytes) async {
      final String content = utf8.decode(bytes, allowMalformed: true);
      _parser.parse(fileName: targetName, content: content);
      await dtxDir.childFile(targetName).writeAsBytes(bytes);
      importedFileNames.add(targetName);
      importedCount++;
    }

    for (int i = 0; i < files.length; i++) {
      final XFile file = files[i];
      final String originalName = _importPolicy.displayNameForImportedPath(
        directName: file.name,
        path: file.path,
        index: i,
      );
      final String lowerName = originalName.toLowerCase();
      final bool isZip = lowerName.endsWith('.zip');
      final bool isCacheCopy = lowerName.endsWith('.bin');
      if (!isZip && !isCacheCopy && !lowerName.endsWith('.dtx')) {
        failures.add(
          DtxImportFailure(originalName, DtxImportFailureKind.unsupportedFile),
        );
        continue;
      }
      try {
        final List<int> bytes = await file.readAsBytes();
        if (isZip || (isCacheCopy && _hasZipSignature(bytes))) {
          await _importZip(bytes, originalName, i, importBook, failures);
        } else {
          await importBook(
            _importPolicy.safeImportFileName(originalName, i),
            bytes,
          );
        }
      } catch (error) {
        failures.add(
          DtxImportFailure(
            originalName,
            DtxImportFailureKind.file,
            cause: error,
          ),
        );
      }
    }

    await FileSystemProvider.persistWebFileSystem();

    return DtxLibraryImportResult(
      importedCount: importedCount,
      importedFileNames: importedFileNames,
      failures: failures,
    );
  }

  // Android may give a document reported as application/octet-stream a .bin suffix.
  bool _hasZipSignature(List<int> bytes) =>
      bytes.length >= 4 &&
      bytes[0] == 0x50 &&
      bytes[1] == 0x4b &&
      ((bytes[2] == 3 && bytes[3] == 4) || (bytes[2] == 5 && bytes[3] == 6));

  Future<void> _importZip(
    List<int> zipBytes,
    String zipName,
    int index,
    Future<void> Function(String, List<int>) importBook,
    List<DtxImportFailure> failures,
  ) async {
    final ZipDecoder decoder = ZipDecoder();
    final Archive archive;
    try {
      archive = decoder.decodeBytes(zipBytes);
      if (decoder.directory.filePosition < 0 ||
          decoder.directory.fileHeaders.length !=
              decoder.directory.totalCentralDirectoryEntries) {
        failures.add(
          DtxImportFailure(zipName, DtxImportFailureKind.invalidZip),
        );
        return;
      }
    } catch (_) {
      failures.add(DtxImportFailure(zipName, DtxImportFailureKind.invalidZip));
      return;
    }

    final Set<String> seen = <String>{};
    for (final ArchiveFile entry in archive) {
      if (!entry.isFile || entry.isSymbolicLink) continue;
      final String baseName = entry.name.replaceAll('\\', '/').split('/').last;
      if (!baseName.toLowerCase().endsWith('.dtx')) continue;
      final String name = '$zipName / ${entry.name}';
      final String targetName = _importPolicy.safeImportFileName(
        baseName,
        index,
      );
      if (!seen.add(targetName.toLowerCase())) {
        failures.add(
          DtxImportFailure(name, DtxImportFailureKind.duplicateZipEntry),
        );
        continue;
      }
      try {
        final List<int> bytes = entry.content;
        if (bytes.length != entry.size || getCrc32(bytes) != entry.crc32) {
          failures.add(DtxImportFailure(name, DtxImportFailureKind.invalidZip));
          continue;
        }
        await importBook(targetName, bytes);
      } catch (error) {
        failures.add(
          DtxImportFailure(name, DtxImportFailureKind.file, cause: error),
        );
      } finally {
        entry.closeSync();
      }
    }
    if (seen.isEmpty) {
      failures.add(DtxImportFailure(zipName, DtxImportFailureKind.noDtxInZip));
    }
  }
}
