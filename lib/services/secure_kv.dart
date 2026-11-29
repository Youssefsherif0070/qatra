import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A small key/value store that the operating system encrypts.
///
/// On Android the values are sealed with a key held in the Android Keystore,
/// on iOS with the Keychain, on web with WebCrypto. The app only ever sees
/// plain strings.
abstract class SecureKv {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Real implementation, backed by flutter_secure_storage.
class FlutterSecureKv implements SecureKv {
  static const _probeKey = 'qatra_secure_probe_v1';

  final FlutterSecureStorage _store;
  FlutterSecureKv([FlutterSecureStorage? store])
    : _store = store ?? const FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _store.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _store.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _store.delete(key: key);

  /// True when this platform can actually encrypt.
  ///
  /// Some platforms have no keystore (a bare Linux desktop without libsecret,
  /// a test binding, a broken Keystore after a restore). Writing, reading and
  /// deleting a throwaway value proves it works before the app relies on it.
  Future<bool> probe() async {
    try {
      await write(_probeKey, 'ok');
      final back = await read(_probeKey);
      await delete(_probeKey);
      return back == 'ok';
    } catch (_) {
      return false;
    }
  }
}
