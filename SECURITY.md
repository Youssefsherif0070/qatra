# Security notes

What Qatra does with the user's data, what was hardened, and what is still open.

## The short version

Readings are health data. The app keeps them on the phone, encrypted, and never sends them anywhere.

- **No internet.** The release build has no `INTERNET` permission. Only the debug and profile
  manifests declare it, for hot reload. The shipped app physically cannot upload anything.
- **No secrets to steal.** No API keys, no `.env`, no backend, no analytics, no third-party SDK that
  phones home. There is nothing in the APK worth extracting.
- **Encrypted at rest.** Readings, medicines, dose logs, reminders and settings are stored through
  `flutter_secure_storage`, which seals them with the Android Keystore (iOS: Keychain). A rooted
  phone or a pulled backup sees ciphertext, not glucose values.
- **No cloud backup.** `android:allowBackup="false"` plus `res/xml/data_extraction_rules.xml` keep
  the app's data out of Google's backup and out of device-to-device transfer.
- **Your own signing key.** Release builds use `android/key.properties` when it exists. The file, the
  keystore and its passwords are git-ignored and never leave your machine.
- **Quiet notifications.** Reminder text is generic (no readings, no advice) and the notification
  visibility is `private`, so the lock screen hides the content by default.

## How the storage migration works

Older builds wrote plain JSON into `shared_preferences`. On the first launch of this build,
`Storage.init()` (in `lib/services/storage.dart`) reads the encrypted store, and for every key that is
not there yet it copies the old plain value in, then deletes the plain copy. Order matters: the
encrypted write happens first, so a failure leaves the old data intact.

If the keystore cannot be opened at all (a restored backup, a corrupted Keystore, a desktop with no
keyring), `main.dart` falls back to plain `shared_preferences` and the app still starts. Losing access
to your own readings is worse than the risk that fallback covers.

## Signing a release

```
keytool -genkey -v -keystore C:/Users/Youssef/keys/qatra-upload.jks -storetype JKS ^
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Copy `android/key.properties.example` to `android/key.properties`, fill in the four values, then:

```
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```

Without `key.properties` the release build is signed with the Flutter **debug** key. That key is
public and identical on every Flutter machine, so an APK signed with it can be replaced by a modified
one that keeps the same package id and the same data. It is fine for `flutter run --release` on your
own phone. It is not fine for anything you publish, and Play Console rejects it.

Switching from a debug-signed install to your own key needs one uninstall, which wipes the local
data. Do it before you hand the app to anyone.

## Tradeoffs you are accepting

- **No export yet.** With backup off and the data encrypted, moving to a new phone means starting a
  new log. An export/import (JSON or the PDF plus a data file) is the next thing worth building.
- **No app lock.** Anyone holding the unlocked phone sees everything.
- **The screen shows in the recent-apps switcher.** `FLAG_SECURE` is not set, so the last screen is
  visible when the phone is handed around.
- **Obfuscation is optional.** It slows reading the Dart code. It never hides a secret, because the
  app has none.

## What was verified, and where

- `flutter analyze`: no errors. 8 warnings, all pre-existing, all in `tool/` screenshot scripts.
- `flutter test`: 57 passing, including 6 new tests for the encrypted store, the migration, the
  restart path, a failing keystore and the plain fallback.
- `flutter build web --release`: compiles.
- **Not verified here: the Android build.** No Android SDK on the build machine, so the Gradle
  signing block and the manifest changes have not been compiled. Run `flutter build apk --release`
  once on your PC before pushing; that is the check.
