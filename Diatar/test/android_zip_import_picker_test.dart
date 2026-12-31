import 'dart:convert';

import 'package:diatar_app/src/services/android_zip_import_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'keeps the original 250-byte ZIP name separate from the cache path',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      const channel = MethodChannel('diatar.eu/zip_import');
      const cachePath = '/data/user/0/diatar.eu/cache/dtz_import_42.zip';
      final names = [
        '${List.filled(246, 'a').join()}.zip',
        '${List.filled(123, 'ő').join()}.zip',
      ];

      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      for (final displayName in names) {
        expect(utf8.encode(displayName), hasLength(250));
        messenger.setMockMethodCallHandler(channel, (_) async {
          return {'path': cachePath, 'name': displayName};
        });

        final selected = await pickAndroidZipImportFile();
        expect(selected?.path, cachePath);
        expect(selected?.name, displayName);
      }
    },
  );
}
