# Ryovx Authenticator

[![CI](../../actions/workflows/ci.yml/badge.svg)](../../actions/workflows/ci.yml)
[![CodeQL](../../actions/workflows/codeql.yml/badge.svg)](../../actions/workflows/codeql.yml)
[![License: Proprietary](https://img.shields.io/badge/license-proprietary-40E0D0.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-Android-3DDC84.svg)

Authenticator app for Android. Codes are generated on the device. Built with Flutter (Dart UI) over a small Kotlin core. Languages: English, Arabic (RTL), Japanese, Chinese, Russian.

Status: version 1.0.0 (build 30, versionCode 2030). Automated tests pass with dummy data. It has not been tested on a range of real devices yet, so use accounts you can recover first.

## Features
- TOTP (SHA-1, SHA-256, SHA-512, 5 to 10 digits, custom period) and HOTP with a next-code button. Steam accounts that were imported keep working, but Steam cannot be created.
- Add by scanning a QR code (in-app camera scanner using CameraX and ZXing, decoded on the device), by pasting an otpauth:// link, or by typing the setup key. Google Authenticator export links (otpauth-migration://) are imported.
- Tags (defaults plus custom), service filters, search, multi-select with bulk tag, export and delete, and a drag reorder page.
- Transfer: "Any authenticator" imports and exports Google Authenticator migration QR codes, and plain Aegis, 2FAS and andOTP files. "Ryovx protected" exports an encrypted `.rac` file (PBKDF2-HMAC-SHA256 600k + AES-256-GCM, password of 10+ characters).
- Service icons: 3,472 bundled Simple Icons glyphs matched by name, plus an optional icon fetch for a domain you type.
- Optional Accessibility fill: after you unlock and pick an account, one code is typed into the focused field that has a view id. Nothing else is read or stored.
- Onboarding: language, theme (light, dark AMOLED, device), features, End User License Agreement and Privacy consent, then the Google Authenticator question.

## Security design
- App lock is optional, chosen in Settings: no lock, device lock, or app password. This is separate from encryption of the stored data.
- Device lock: accounts are in an AES-256-GCM file whose Android Keystore key (StrongBox when available) needs a screen-lock check within 30 s.
- App password: the vault is a separate file encrypted with a key derived from the password (PBKDF2-HMAC-SHA256, 600k iterations, AES-256-GCM, 10+ characters). 5 failed tries add growing delays that survive restarts. A forgotten password cannot be recovered.
- No lock: the vault is encrypted with a Keystore key that needs no authentication, and the app opens without a prompt. Anyone who opens the app on an unlocked phone sees the codes.
- Switching modes writes the new vault first, commits the setting, then removes the old one. The vault can be read under either Keystore key if a switch is interrupted.
- Codes are computed in Kotlin. The Dart UI never holds setup keys except when you add, reveal or export an account.
- The app locks after the timeout you choose in Settings (immediately, 15 s, 1, 5, 15 or 30 min, 1 hour, or never, with a warning) and wipes keys from memory. While the file picker or Accessibility settings are open it stays unlocked for at most 3 minutes after the app goes to the background.
- The vault is written atomically. If it cannot be read, the app blocks writes and offers a retry or an explicitly confirmed erase.
- The app declares the internet permission for one optional feature: when you save a domain for a service or tap Refresh icon, it fetches that site's icon over HTTPS from the domain you typed, and nothing else. Only the domain, your IP address and standard TLS and HTTP headers are visible to that site; no service name, account name, key, code or tag is sent. Cleartext traffic is disabled. It requests the camera permission only for scanning. The window is hidden from screenshots and recent apps. Cloud backup is disabled.
- Copied codes are marked sensitive and cleared after 30 s if the clipboard still holds that exact copy (best effort).
- Sensitive actions (reveal, export, delete) ask again for the device lock or app password when that setting is on.

## Build
Requires Flutter (stable), JDK 17, Node.js 22 with npm, Python 3 with Pillow and PyMuPDF (`pip install pillow pymupdf`). The Gradle wrapper and the generated binary assets are not in the repo. On a fresh clone:

    flutter create --platforms android --project-name ryovx_auth .
    rm test/widget_test.dart
    python3 tools/gen_assets.py
    python3 tools/gen_brands.py
    flutter pub get
    dart run flutter_launcher_icons
    flutter build apk --release --split-per-abi

`tools/gen_assets.py` draws the mark into `assets/logo.png`, `assets/icon/` and the notification icon. `dart run flutter_launcher_icons` makes the launcher icons from `assets/icon/` (they are not kept in `android/`). `tools/gen_brands.py` downloads `simple-icons@16.38.1` (CC0 1.0) with npm, checks its integrity hash, renders the glyphs into `assets/brands/` and writes `lib/utils/BrandsData.utils.dart`.

Release signing reads `android/key.properties` (git-ignored) with storeFile, storePassword, keyAlias and keyPassword. Without it the release APK is left unsigned. For a throwaway test build only, pass `-PryovxTestSign=true` to Gradle to sign with the debug key. Never commit keys. The release workflow expects the repository secrets `KEYSTORE_BASE64` and `KEY_PROPERTIES`.

## Tests
- `cd android && ./gradlew :app:testDebugUnitTest` runs the Kotlin tests (RFC 6238 and RFC 4226 vectors, Steam format, URI and migration parsing, encrypted-export round trips, tags, lock policy, icon fetch rules).
- `flutter test` runs the Dart flow, cubit and golden tests against a fake native layer. This does not replace a test on a real device.

## Limits
Not run on a range of devices. Arabic, Japanese, Chinese and Russian text is machine-written and not native-reviewed. The EULA and Privacy texts (`legal/*.md`, compiled by `tools/md2legal.py` into `lib/utils/LegalData.utils.dart`) are translated drafts that have not had legal review. The contact is the WhatsApp link https://wa.me/@MsgRyovx. Test with dummy data only. Encrypted Aegis and 2FAS exports are not supported.

Consent versioning: the accepted policy version is stored. If it differs from the version in the app, a consent screen is shown again before the app opens.

Backups and transfer files use the `.rac` extension (Ryovx Authenticator Codes). Import accepts any file name.

Custom services: the service name, description and optional logo are stored inside the encrypted vault and in protected `.rac` backups as an optional additive "services" section. Standard otpauth export and Google migration cannot carry them.

Brand names and logos belong to their owners. Simple Icons is CC0 1.0 and does not grant trademark rights. No trademark clearance is claimed.

## Repository
- `docs/` and `tools/site.py` build the GitHub Pages site (landing page, EULA, Privacy Policy).
- `.github/` has issue and pull request templates, CI, CodeQL, dependency review, release and Pages workflows, and Dependabot.
- See CONTRIBUTING.md, SECURITY.md, SUPPORT.md, CODE_OF_CONDUCT.md and CHANGELOG.md.

## License
Proprietary. Copyright (c) 2020-2026 Ryovx. All rights reserved. See LICENSE and the End User License Agreement in `legal/`. This repository is private. Bundled Simple Icons glyphs are CC0 1.0.

## Source layout

- `lib/main.dart` starts the app. `lib/page.dart` shows the pages and links them together.
- `lib/pages/` has one file per page and `Base.page.dart`, which the pages inherit from.
- `lib/localization/` has one `(page).l10n.dart` per page and `l10n.dart`, the unified API by language and page.
- `lib/utils/` has the shared `Name.utils.dart` files.
- `assets/` has the logo, `icon/` (launcher icon sources) and `brands/` (generated glyphs).
- `tools/` has the asset, brand, legal and site generators.

Android: minSdk 24, compileSdk 37, targetSdk 36. Devices below Android 11 use the device credential confirmation screen and time-limited keys instead of the Android 11 authentication parameters. This path is untested on real devices.
