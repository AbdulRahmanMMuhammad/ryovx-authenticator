# Ryovx Authenticator

Offline authenticator app for Android, built with Flutter (Dart UI) over a small Kotlin core. Languages: English, Arabic (RTL), Japanese. Status: test build 0.2.0-test (versionCode 3), not independently audited, not for real accounts yet.

## Features
- TOTP (SHA-1, SHA-256, SHA-512, 5 to 10 digits, custom period), HOTP with a next-code button, Steam Guard codes.
- Add from an otpauth:// link or by typing the setup key. Migration from Google Authenticator by pasting an otpauth-migration:// link (QR scanning is not built in).
- Light, dark or system theme. Language: system, English, Arabic or Japanese.
- Show an account's setup key and export an encrypted backup (PBKDF2-HMAC-SHA256 600k + AES-256-GCM, password of 10+ characters), both behind the screen lock. Import reads the same file.
- Glass-style interface with blur, translucency and spring motion, inspired by the Liquid Glass design that Apple continued in iOS 27. It is an imitation built with Flutter, not Apple's components.

## Security design
- Accounts are stored in an AES-256-GCM encrypted file. The key lives in Android Keystore (StrongBox when available) and is bound to the screen lock: usable only within 30 s after a biometric, PIN, pattern or password check. With no screen lock the app refuses to run.
- Codes are computed in Kotlin. The Dart UI never holds setup keys except when you add, reveal or export an account.
- The app locks and wipes keys from memory as soon as it leaves the foreground. Export is encrypted with the backup password before the system file picker opens, so only ciphertext is kept while the picker is open.
- The vault is written atomically. If the stored data cannot be read, the app blocks writes and offers a retry or an explicitly confirmed erase, after which an encrypted backup can be imported.
- No internet permission. The window is hidden from screenshots and recent apps (FLAG_SECURE). Cloud backup is disabled.
- Copied codes are marked sensitive and cleared after 30 s if the clipboard still holds that exact copy (best effort, only while the app process is alive).
- Removing the screen lock makes the Keystore key unusable, so keep an encrypted backup.

## Build
Requires Flutter (3.50.1 was used) and JDK 17. The Gradle wrapper script and jar are not in the repo. On a fresh clone, generate them first, then build:

    flutter create --platforms android --project-name ryovx_auth .
    rm test/widget_test.dart
    flutter pub get
    flutter build apk --release --target-platform android-arm64 --split-per-abi

`flutter create .` only adds missing files and keeps the existing ones, but it also adds a sample `test/widget_test.dart` that does not match this app, so delete it. Without `android/keystore.properties`, the release build is signed with the debug key and is only for testing. For your own key, create that git-ignored file with storeFile, storePassword, keyAlias and keyPassword. Do not commit keys.

## Tests
- After the wrapper is generated: `cd android && ./gradlew :app:testDebugUnitTest` runs the Kotlin tests: RFC 6238 and RFC 4226 vectors, Steam format, URI parsing, Google migration parsing with generated fake payloads, JSON and encrypted-export round trips.
- `flutter test` runs the Dart flow tests against a fake native layer (portable). `RYOVX_SHOTS=1 flutter test --update-goldens` also renders fake-data screenshots into `shots/` and needs local Noto and Roboto fonts. This does not replace a test on a real device.

## Limits
Not yet run on a device. The APK is signed with a disposable test key. Test with dummy data only.
