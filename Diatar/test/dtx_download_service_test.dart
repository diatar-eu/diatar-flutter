import 'package:diatar_app/src/services/download_transaction.dart';
import 'package:diatar_app/src/services/dtx_download_service.dart';
import 'package:file/local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('an interrupted publication rolls back file replacements', () async {
    final dir = await LocalFileSystem().systemTempDirectory.createTemp(
      'dtx_publish_',
    );
    addTearDown(() => dir.delete(recursive: true));
    final original = dir.childFile('old.dtx');
    await original.writeAsString('previous version');

    await expectLater(
      DownloadTransaction.run(dir, (transaction) async {
        await transaction.staged('old.dtx').writeAsString('replacement');
        await transaction.staged('new.dtx').writeAsString('new file');
        await transaction.publish(['old.dtx', 'new.dtx', 'missing.dtx']);
      }),
      throwsException,
    );

    expect(await original.readAsString(), 'previous version');
    expect(await dir.childFile('new.dtx').exists(), isFalse);
  });

  test(
    'a failed download leaves earlier books and old versions intact',
    () async {
      SharedPreferences.setMockInitialValues({
        'dtx_stamp_old.dtx': '1',
      });
      final dir = await LocalFileSystem().systemTempDirectory.createTemp(
        'dtx_batch_',
      );
      addTearDown(() => dir.delete(recursive: true));
      await dir.childFile('old.dtx').writeAsString('previous version');
      final client = MockClient((request) async {
        return request.url.path.endsWith('/old.dtx')
            ? http.Response('', 503)
            : http.Response('downloaded', 200);
      });
      addTearDown(client.close);

      await http.runWithClient(() async {
        await expectLater(
          DtxDownloadService().downloadUpdates(
            targetDir: dir,
            selected: [
              for (final name in ['new.dtx', 'old.dtx', 'remaining.dtx'])
                DtxDownloadItem(
                  fileName: name,
                  timestamp: '2',
                  size: 10,
                  group: '',
                  order: 0,
                  longName: name,
                  shortName: '',
                ),
            ],
          ),
          throwsException,
        );
      }, () => client);

      final prefs = await SharedPreferences.getInstance();
      expect(await dir.childFile('new.dtx').readAsString(), 'downloaded');
      expect(prefs.getString('dtx_stamp_new.dtx'), '2');
      expect(await dir.childFile('old.dtx').readAsString(), 'previous version');
      expect(prefs.getString('dtx_stamp_old.dtx'), '1');
      expect(await dir.childFile('remaining.dtx').exists(), isFalse);
    },
  );

  test(
    'manual refresh overwrites a current book while automatic refresh skips it',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final dir = await LocalFileSystem().systemTempDirectory.createTemp(
        'dtx_force_',
      );
      addTearDown(() => dir.delete(recursive: true));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('dtx_stamp_book.dtx', '1');
      await dir.childFile('book.dtx').writeAsString('damaged');
      const item = DtxDownloadItem(
        fileName: 'book.dtx',
        timestamp: '1',
        size: 7,
        group: '',
        order: 0,
        longName: 'Book',
        shortName: '',
        isInstalled: true,
      );
      int requests = 0;
      final client = MockClient((request) async {
        requests++;
        return http.Response('correct', 200);
      });
      addTearDown(client.close);
      await http.runWithClient(() async {
        final service = DtxDownloadService();
        final skipped = await service.downloadUpdates(
          targetDir: dir,
          selected: <DtxDownloadItem>[item],
        );
        expect(skipped.skipped, 1);
        expect(requests, 0);
        final refreshed = await service.downloadUpdates(
          targetDir: dir,
          selected: <DtxDownloadItem>[item],
          force: true,
        );
        expect(refreshed.downloaded, 1);
        expect(requests, 1);
        expect(await dir.childFile('book.dtx').readAsString(), 'correct');
        await service.deleteLocalFiles(
          targetDir: dir,
          fileNames: <String>['book.dtx'],
        );
        expect(dir.childFile('book.dtx').existsSync(), isFalse);
        expect(prefs.getString('dtx_stamp_book.dtx'), isNull);
      }, () => client);
    },
  );
}
