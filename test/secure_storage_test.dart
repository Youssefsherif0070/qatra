import 'package:flutter_test/flutter_test.dart';
import 'package:glucose_log/models/reading.dart';
import 'package:glucose_log/models/settings.dart';
import 'package:glucose_log/services/secure_kv.dart';
import 'package:glucose_log/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// In-memory stand-in for the OS keystore.
class FakeKv implements SecureKv {
  final Map<String, String> data = {};
  int writes = 0;
  bool failWrites = false;

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('keystore unavailable');
    writes++;
    data[key] = value;
  }

  @override
  Future<void> delete(String key) async => data.remove(key);
}

Reading reading(String id, double mgdl) => Reading(
  id: id,
  mgdl: mgdl,
  time: DateTime(2026, 11, 26, 9, 30),
  context: MealContext.fasting,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('moves old plain readings into the encrypted store on first run', () async {
    SharedPreferences.setMockInitialValues({
      'readings_v1': Reading.encodeList([reading('a', 110)]),
      'settings_v1': const AppSettings(onboarded: true).encode(),
    });
    final prefs = await SharedPreferences.getInstance();
    final kv = FakeKv();

    final storage = Storage(prefs, secure: kv);
    await storage.init();

    expect(storage.encrypted, isTrue);
    expect(kv.data.containsKey('readings_v1'), isTrue);
    expect(kv.data.containsKey('settings_v1'), isTrue);
    // The plain copy is gone, so a pulled backup no longer holds the readings.
    expect(prefs.getString('readings_v1'), isNull);
    expect(prefs.getString('settings_v1'), isNull);
    // And the data itself survived.
    expect(storage.loadReadings().single.mgdl, 110);
    expect(storage.loadSettings().onboarded, isTrue);
  });

  test('new readings go to the encrypted store, not shared_preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final kv = FakeKv();
    final storage = Storage(prefs, secure: kv);
    await storage.init();

    await storage.saveReadings([reading('b', 95)]);

    expect(kv.data['readings_v1'], contains('95'));
    expect(prefs.getString('readings_v1'), isNull);
    expect(storage.loadReadings().single.id, 'b');
  });

  test('data comes back after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final kv = FakeKv();
    final first = Storage(await SharedPreferences.getInstance(), secure: kv);
    await first.init();
    await first.saveReadings([reading('c', 130)]);
    await first.saveSettings(const AppSettings(onboarded: true, arabic: true));

    // New process: empty shared_preferences, same keystore.
    SharedPreferences.setMockInitialValues({});
    final second = Storage(await SharedPreferences.getInstance(), secure: kv);
    await second.init();

    expect(second.loadReadings().single.mgdl, 130);
    expect(second.loadSettings().arabic, isTrue);
  });

  test('a failing keystore keeps the plain copy and the app still starts', () async {
    SharedPreferences.setMockInitialValues({
      'readings_v1': Reading.encodeList([reading('d', 100)]),
    });
    final prefs = await SharedPreferences.getInstance();
    final kv = FakeKv()..failWrites = true;

    final storage = Storage(prefs, secure: kv);
    await storage.init();

    // Nothing was lost: the reading is readable and the plain copy is intact.
    expect(storage.loadReadings().single.id, 'd');
    expect(prefs.getString('readings_v1'), isNotNull);
  });

  test('without a keystore the app still works, unencrypted', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = Storage(prefs);
    await storage.init();

    await storage.saveReadings([reading('e', 88)]);

    expect(storage.encrypted, isFalse);
    expect(prefs.getString('readings_v1'), contains('88'));
    expect(storage.loadReadings().single.id, 'e');
  });

  test('damaged readings are quarantined in the encrypted store too', () async {
    SharedPreferences.setMockInitialValues({'readings_v1': '{not json'});
    final prefs = await SharedPreferences.getInstance();
    final kv = FakeKv();
    final storage = Storage(prefs, secure: kv);
    await storage.init();

    await storage.quarantineReadings();

    expect(kv.data['readings_corrupt_backup'], '{not json');
    expect(kv.data.containsKey('readings_v1'), isFalse);
    expect(prefs.getString('readings_v1'), isNull);
    expect(storage.loadReadings(), isEmpty);
  });
}
