import 'package:diatar_app/src/services/android_external_display_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final TestWidgetsFlutterBinding binding =
      TestWidgetsFlutterBinding.ensureInitialized();
  final TestDefaultBinaryMessenger messenger = binding.defaultBinaryMessenger;
  const MethodChannel displays = MethodChannel('diatar.eu/external_display');
  final AndroidExternalDisplayService service =
      AndroidExternalDisplayService.instance;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(displays, null);
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test(
    'requires explicit selection for the offered default-route display',
    () async {
      messenger.setMockMethodCallHandler(displays, (MethodCall call) async {
        final bool selecting = call.method == 'selectPresentationDisplay';
        if (selecting) {
          expect(call.arguments, <String, Object>{'id': 10});
        }
        return <Object?>[
          <String, Object?>{'id': 10, 'requiresSelection': !selecting},
        ];
      });

      await service.refresh();
      expect(service.displays.single.id, 10);
      expect(service.hasCompatibleDisplay, isFalse);
      expect(await service.selectDisplay(10), isTrue);
      expect(service.hasCompatibleDisplay, isTrue);
    },
  );
}
