import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:diatar_app/src/services/zsolozsma_service.dart';
import 'package:file/file.dart';
import 'package:file/local.dart';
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
}
