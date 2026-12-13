@TestOn('browser')
library;

import 'package:diatar_app/src/utils/web_file_commit_web.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  test('IndexedDB abort leaves the previous Hive files intact', () async {
    final name = 'diatar_web_fs_test_${DateTime.now().microsecondsSinceEpoch}';
    var box = await Hive.openBox(name);
    addTearDown(() => Hive.deleteBoxFromDisk(name));
    await box.put('/old.dtx', [1]);
    await box.close();

    await commitWebFiles(name, {
      '/current.dtx': [2],
      '/magic.dtx': [0x90, 0xA9],
    }, {});
    await expectLater(
      commitWebFiles(
        name,
        {
          '/current.dtx': [3],
          '/unfinished.dtx': [4],
        },
        {'/old.dtx', double.nan},
      ),
      throwsA(anything),
    );

    box = await Hive.openBox(name);
    expect(box.toMap(), {
      '/old.dtx': [1],
      '/current.dtx': [2],
      '/magic.dtx': [0x90, 0xA9],
    });
    await box.close();
  });
}
