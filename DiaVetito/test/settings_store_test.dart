import 'package:diatar_common/diatar_common.dart';
import 'package:diavetito/src/services/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('camera opt-in and device survive a preference reload', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{'Port': 4321});
    final SettingsStore store = SettingsStore();
    expect((await store.load()).cameraStreamEnabled, isFalse);

    await store.saveCameraSettings(enabled: true, deviceId: 'usb');
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    AppSettings restored = await SettingsStore().load();
    expect(restored.cameraStreamEnabled, isTrue);
    expect(restored.cameraStreamDeviceId, 'usb');
    expect(restored.port, 4321);

    await store.saveCameraSettings(enabled: false, deviceId: 'usb');
    await store.save(const AppSettings(port: 5432));
    await preferences.reload();
    restored = await SettingsStore().load();
    expect(restored.cameraStreamEnabled, isFalse);
    expect(restored.cameraStreamDeviceId, 'usb');
    expect(restored.port, 5432);
  });
}
