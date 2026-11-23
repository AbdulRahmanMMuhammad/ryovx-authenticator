# Ryovx Authenticator

A small TOTP (RFC 6238) authenticator for Android, written in Kotlin with Jetpack Compose.
Languages: English, Arabic (RTL), Japanese. Status: **prototype, version 0.1.0**.

## What it does
- Shows 6/7/8-digit TOTP codes (SHA-1, SHA-256, SHA-512, 10-120 s) with a countdown ring.
- Add an account from a setup key or an `otpauth://totp/...` link (QR scanning is not included yet).
- **Show setup key**: needs your screen lock / fingerprint every time, hides after 30 s.
- **Export**: encrypted backup file (`.ryovx`), PBKDF2-HMAC-SHA256 (600k) + AES-256-GCM, password of 10+ characters. Import reads the same file.
- Per-app language picker on Android 13+; follows the system language on Android 11-12.

## Security design (and limits)
- Keys are stored in `vault.bin`, encrypted with an AES-256-GCM key held in Android Keystore (StrongBox when available).
- Reveal and export use a second Keystore key that requires a fresh authentication per use; the result counts only if that key operation succeeds.
- No `INTERNET` permission, `FLAG_SECURE` on the window, `allowBackup=false`, cloud backup and device transfer excluded.
- Codes are copied with the "sensitive" clipboard flag (Android 13+ hides the preview). Setup keys cannot be copied.
- The app locks after 60 s in the background. If no screen lock is set, reveal and export are refused.
- Only standard platform crypto (`javax.crypto`, Keystore). No homemade primitives.
- **Not independently audited. Not yet run on a real device or emulator by the author.** A rooted or compromised phone can read anything the app can.
- Anyone who can unlock your phone can also unlock the app.
- Losing the phone without an exported backup means losing the accounts; keep the original setup keys or a backup.

## Build
Requires JDK 17 and the Android SDK 34 (`ANDROID_HOME`). Then:

```
gradle :app:testDebugUnitTest      # 10 JVM tests, including the RFC 6238 vectors
gradle :app:assembleDebug          # app/build/outputs/apk/debug
gradle :app:assembleRelease        # needs keystore.properties (ignored by git), see app/build.gradle.kts
```

Minimum Android 11 (API 30). `keystore.properties` format: `storeFile`, `storePassword`, `keyAlias`, `keyPassword`.

## Layout
`app/src/main/java/com/ryovx/auth`: `Totp`, `Base32`, `Account` (JSON + otpauth), `ExportCrypto`, `Vault`, `Gate`, `App` (screens), `Theme`.
Strings are in `res/values`, `values-ar`, `values-ja`.

## Not done yet
QR scan, search/reorder, device testing, a size/security review, accessibility test with TalkBack, Japanese/Arabic proof-reading by a native speaker.
