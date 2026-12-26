import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:diatar_app/src/services/zsolozsma_service.dart';
import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final date = DateTime(2026, 12, 26);
  late Directory storageDir;

  setUp(() async {
    storageDir = await const LocalFileSystem().systemTempDirectory.createTemp(
      'zsolozsma_',
    );
    addTearDown(() => storageDir.delete(recursive: true));
  });

  Future<ZsolozsmaDayPartsLoadResult> load(
    MockClientHandler respond, {
    String? archiveDownloadError,
  }) {
    final client = MockClient(respond);
    addTearDown(client.close);
    return http.runWithClient(
      () => ZsolozsmaService().listDayPartsWithDiagnostics(
        storageDir: storageDir,
        date: date,
        archiveDownloadError: archiveDownloadError,
      ),
      () => client,
    );
  }

  test('an HTTP rejection without a local ZIP is a load failure', () async {
    final result = await load((_) async => http.Response('', 403));

    expect(result.parts, isEmpty);
    expect(result.loadFailed, isTrue);
    expect(result.diagnostics, contains('webListHttpStatus=403'));
  });

  test('a challenge page with a successful HTTP status still fails', () async {
    final result = await load(
      (_) async => http.Response(
        '<html><body>Just a moment</body></html>',
        200,
        headers: {'cf-mitigated': 'challenge'},
      ),
    );

    expect(result.loadFailed, isTrue);
  });

  test('a valid empty overview is not a load failure', () async {
    final result = await load((_) async => http.Response('<html></html>', 200));

    expect(result.parts, isEmpty);
    expect(result.loadFailed, isFalse);
  });

  test('an empty overview does not hide a failed ZIP download', () async {
    final result = await load(
      (_) async => http.Response('<html></html>', 200),
      archiveDownloadError: 'HTTP 403',
    );

    expect(result.loadFailed, isTrue);
    expect(result.diagnostics, contains('archiveDownloadError=HTTP 403'));
  });

  test('a local ZIP provides dayparts despite an HTTP rejection', () async {
    final overview = utf8.encode(
      '<html><a href="261226_01.htm">Daypart</a></html>',
    );
    final archive = Archive()
      ..addFile(ArchiveFile('261226.htm', overview.length, overview));
    await storageDir
        .childFile('2026.zip')
        .writeAsBytes(ZipEncoder().encode(archive));

    final result = await load((_) async => http.Response('', 403));

    expect(result.loadFailed, isFalse);
    expect(result.parts.single.href, '261226_01.htm');
  });

  test('a corrupt local ZIP is not mistaken for an empty day', () async {
    await storageDir.childFile('2026.zip').writeAsString('Invalid ZIP');

    final result = await load((_) async => http.Response('', 403));

    expect(result.parts, isEmpty);
    expect(result.loadFailed, isTrue);
    expect(result.diagnostics, contains('archiveDecode=error'));
  });

  test('accepts a web prayer identified by its new heading class', () async {
    const html = '<html><div class="tts-heading">Prayer title</div></html>';
    final client = MockClient((_) async => http.Response(html, 200));
    addTearDown(client.close);

    final result = await http.runWithClient(
      () => ZsolozsmaService().loadDayPartHtml(
        storageDir: storageDir,
        date: date,
        part: const ZsolozsmaDayPart(title: 'Prayer', href: '261226_01.htm'),
      ),
      () => client,
    );

    expect(result.html, html);
  });

  XFile zip(Map<String, String> files) {
    final archive = Archive();
    for (final entry in files.entries) {
      archive.addFile(ArchiveFile.string(entry.key, entry.value));
    }
    return XFile.fromData(
      Uint8List.fromList(ZipEncoder().encode(archive)),
      name: 'renamed.zip',
    );
  }

  test('an imported archive lists and loads prayers without network', () async {
    final service = ZsolozsmaService();
    final year = await service.importYearArchive(
      storageDir: storageDir,
      source: zip({
        '261226_01.htm': '<html><body>Offline prayer</body></html>',
      }),
    );
    expect(year, 2026);

    final requests = <Uri>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      return http.Response('', 403);
    });
    addTearDown(client.close);
    await http.runWithClient(() async {
      final result = await service.listDayPartsWithDiagnostics(
        storageDir: storageDir,
        date: date,
      );
      expect(result.loadFailed, isFalse);
      final prayer = await service.loadDayPartHtml(
        storageDir: storageDir,
        date: date,
        part: result.parts.single,
      );
      expect(prayer.html, contains('Offline prayer'));
      expect(requests, isEmpty);

      await service.ensureYearArchives(
        storageDir: storageDir,
        centerYear: 2028,
      );
      expect(await service.importedYears(storageDir), [2026]);
      final afterSync = await service.listDayPartsWithDiagnostics(
        storageDir: storageDir,
        date: date,
      );
      expect(afterSync.parts.single.href, '261226_01.htm');
    }, () => client);
  });

  test('rejecting an invalid ZIP does not replace a valid import', () async {
    final service = ZsolozsmaService();
    await service.importYearArchive(
      storageDir: storageDir,
      source: zip({'261226_01.htm': '<html>Original</html>'}),
    );
    final installed = storageDir
        .childDirectory('imported')
        .childFile('2026.zip');
    final original = await installed.readAsBytes();

    for (final invalid in [
      zip({'unrelated.htm': '<html>Unrelated</html>'}),
      zip({
        '261226_01.htm': '<html>Replacement</html>',
        r'..\outside.htm': '<html>Outside</html>',
      }),
    ]) {
      await expectLater(
        service.importYearArchive(storageDir: storageDir, source: invalid),
        throwsFormatException,
      );
      expect(await installed.readAsBytes(), original);
    }

    await service.importYearArchive(
      storageDir: storageDir,
      source: zip({'261226_02.htm': '<html>Replacement</html>'}),
    );
    final result = await service.listDayPartsWithDiagnostics(
      storageDir: storageDir,
      date: date,
    );
    expect(result.parts.single.href, '261226_02.htm');
  });
}
