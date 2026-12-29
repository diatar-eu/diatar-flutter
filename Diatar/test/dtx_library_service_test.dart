import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:diatar_app/src/services/dtx_library_service.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

XFile _file(String name, String content) => XFile.fromData(
  Uint8List.fromList(utf8.encode(content)),
  name: name,
  path: name,
);

XFile _zip(String name, Map<String, String> files) {
  final Archive archive = Archive();
  for (final MapEntry<String, String> entry in files.entries) {
    archive.addFile(ArchiveFile.string(entry.key, entry.value));
  }
  return XFile.fromData(
    ZipEncoder().encodeBytes(archive),
    name: name,
    path: name,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const service = DtxLibraryService(parser: DtxParser());
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  late Directory root;

  setUp(() async {
    root = await const LocalFileSystem().systemTempDirectory.createTemp(
      'dtx_library_',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (_) async => root.path);
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, null);
    await root.delete(recursive: true);
  });

  test('imports loose DTX and only DTX entries from a ZIP', () async {
    final result = await service.importFiles([
      _file('loose.dtx', 'NLoose\n>Song\nVerse'),
      _zip('books.ZIP', {
        'root.dtx': 'NRoot\n>Song\nVerse',
        'nested/inside.DTX': 'NInside\n>Song\nVerse',
        r'..\outside.dtx': 'NOutside\n>Song\nVerse',
        'nested/readme.txt': 'Not a songbook',
      }),
    ]);

    expect(result.failures, isEmpty);
    expect(result.importedCount, 4);
    expect(result.importedFileNames, {
      'loose.dtx',
      'root.dtx',
      'inside.DTX',
      'outside.dtx',
    });
    final dir = await service.resolveDirectory();
    expect(
      dir.listSync().map((entry) => entry.basename),
      unorderedEquals(result.importedFileNames),
    );
    expect(await dir.parent.childFile('outside.dtx').exists(), isFalse);
    expect(
      (await service.loadBooks()).map((book) => book.title),
      unorderedEquals(['Loose', 'Root', 'Inside', 'Outside']),
    );
  });

  test(
    'recognizes both formats when the picker adds a .bin extension',
    () async {
      final result = await service.importFiles([
        _file('loose.bin', 'NLoose\n>Song\nVerse'),
        _zip('books.bin', {'packed.dtx': 'NPacked\n>Song\nVerse'}),
        _file('readme.txt', 'Not a songbook'),
      ]);

      expect(result.importedFileNames, {'loose.dtx', 'packed.dtx'});
      expect(result.failures.single.kind, DtxImportFailureKind.unsupportedFile);
    },
  );

  test(
    'reports failed archives without discarding successful imports',
    () async {
      final result = await service.importFiles([
        _zip('missing.zip', {'nested/readme.txt': 'No songbooks'}),
        _file('broken.zip', 'Not a ZIP'),
        _zip('books.zip', {
          'a/book.dtx': 'NFirst\n>Song\nVerse',
          'b/book.DTX': 'NSecond\n>Song\nVerse',
          'other.dtx': 'NOther\n>Song\nVerse',
        }),
      ]);

      expect(result.importedCount, 2);
      expect(result.failures.map((failure) => failure.kind), [
        DtxImportFailureKind.noDtxInZip,
        DtxImportFailureKind.invalidZip,
        DtxImportFailureKind.duplicateZipEntry,
      ]);
      expect(
        (await service.loadBooks()).map((book) => book.title),
        unorderedEquals(['First', 'Other']),
      );
    },
  );
}
