# Ryovx Authenticator

Authenticator app for Android (codes are generated on the device), built with Flutter (Dart UI) over a small Kotlin core. Languages: English, Arabic (RTL), Japanese, Chinese, Russian. Status: release 1.0.0 (build 20, versionCode 2020), built without R8 and signed with the debug signer for local re-signing. Not run on a device by the build agent; the first-navigation freeze fix is unproven on hardware.

## Features
- TOTP (SHA-1, SHA-256, SHA-512, 5 to 10 digits, custom period) and HOTP with a next-code button. Steam accounts that were imported keep working, but Steam cannot be created.
- Add by scanning a QR code (in-app camera scanner using CameraX and ZXing, decoded on the device), by pasting an otpauth:// link, or by typing the setup key. Google Authenticator export links (otpauth-migration://) are imported.
- Tags (defaults plus custom), service filters, search, multi-select with bulk tag, export and delete.
- Transfer: "Any authenticator" imports and exports Google Authenticator migration QR codes. "Ryovx protected" exports an encrypted file (PBKDF2-HMAC-SHA256 600k + AES-256-GCM, password of 10+ characters).
- Onboarding: language, theme (light, dark AMOLED, device), features, End User License Agreement and Privacy consent, then the Google Authenticator question.
- Light, dark or system theme. Language: system, English, Arabic or Japanese.

## Security design
- App lock is optional, chosen in Settings: no lock, device lock, or app password. This is separate from encryption of the stored data.
- Device lock: accounts are in an AES-256-GCM file whose Android Keystore key (StrongBox when available) needs a screen-lock check within 30 s.
- App password: the vault is a separate file encrypted with a key derived from the password (PBKDF2-HMAC-SHA256, 600k iterations, AES-256-GCM, 10+ characters). 5 failed tries add growing delays that survive restarts. A forgotten password cannot be recovered.
- No lock: the vault is encrypted with a Keystore key that needs no authentication, and the app opens without a prompt. Anyone who opens the app on an unlocked phone sees the codes.
- Switching modes writes the new vault first, commits the setting, then removes the old one. The vault can be read under either Keystore key if a switch is interrupted.
- Codes are computed in Kotlin. The Dart UI never holds setup keys except when you add, reveal or export an account.
- The app locks and wipes keys from memory when it leaves the foreground. While the file picker is open it stays unlocked for at most 3 minutes after the app goes to the background.
- The vault is written atomically. If it cannot be read, the app blocks writes and offers a retry or an explicitly confirmed erase.
- The app declares the internet permission for one optional feature: when you save a domain for a service or tap Refresh icon, it fetches that site's icon over HTTPS from the domain you typed, and nothing else. Only the domain, your IP address and standard TLS and HTTP headers are visible to that site; no service name, account name, key, code or tag is sent. Cleartext traffic is disabled. It requests the camera permission only for scanning. The window is hidden from screenshots and recent apps. Cloud backup is disabled.
- Copied codes are marked sensitive and cleared after 30 s if the clipboard still holds that exact copy (best effort).
- Sensitive actions (reveal, export, delete) ask again for the device lock or app password when that setting is on.

## Build
Requires Flutter (3.50.1 was used), JDK 17, Python 3 with Pillow and PyMuPDF (`pip install pillow pymupdf`). The Gradle wrapper and the binary brand assets are not in the repo. On a fresh clone, run these in order (the asset step must come after `flutter create` and before the build):

    flutter create --platforms android --project-name ryovx_auth .
    rm test/widget_test.dart
    python3 tools/gen_assets.py
    python3 tools/gen_brands.py
    flutter pub get
    flutter build apk --release --target-platform android-arm64 --split-per-abi

Release builds need `android/keystore.properties` (git-ignored) with storeFile, storePassword, keyAlias and keyPassword. Without it the release APK is left unsigned. For a throwaway test build only, pass `-PryovxTestSign=true` to Gradle to sign with the debug key. Do not commit keys.

## Tests
- `cd android && ./gradlew :app:testDebugUnitTest` runs the Kotlin tests (RFC 6238 and RFC 4226 vectors, Steam format, URI and migration parsing, encrypted-export round trips, tags).
- `flutter test` runs the Dart flow tests against a fake native layer. This does not replace a test on a real device.

## Limits
Not run on a device. Arabic, Japanese, Chinese and Russian text is machine-written and not native-reviewed. The EULA and Privacy texts (legal/*.md, compiled by tools/md2legal.py into lib/utils/LegalData.utils.dart) are translated wording and have not had legal review; the contact is the WhatsApp link supplied by the owner (no email). Test with dummy data only.

Consent versioning: the accepted policy version is stored (currently eula-v1). If it differs from the version in the app, a consent screen is shown again before the app opens.

Brand assets: the mark (turquoise refresh arrow with three stars) is drawn by code in tools/gen_assets.py. Run `python3 tools/gen_assets.py` (needs Pillow) to regenerate assets/logo.png, the adaptive, round, monochrome and notification icons before building. The script is deterministic.

Backups and transfer files use the .rac extension (Ryovx Authenticator Codes). Import accepts any file name.

Service icons: `python3 tools/gen_brands.py` renders the bundled brand glyphs (white masks, 96 px) into assets/brands/ from the Simple Icons sources in tools/brands_src (version 16.38.1, CC0 1.0, licence copy in assets/brands/LICENSE-simple-icons.md) and rewrites lib/utils/BrandsData.utils.dart and assets/brands/COVERAGE.md. It is deterministic and stops on any source file without an entry in tools/brands_src/data.json. The 37 bundled brands are listed in assets/brands/COVERAGE.md; other names get a coloured initial tile. Glyphs that Simple Icons no longer provides are not included and nothing was drawn as a substitute. No trademark clearance is claimed.

Custom services: the service name, description and optional logo are stored inside the encrypted vault and in protected .rac backups as an optional additive "services" section. Standard otpauth export and Google migration cannot carry them.


## Source layout

- `lib/main.dart` starts the app. `lib/page.dart` shows the pages and links them together.
- `lib/pages/` has one file per page and `Base.page.dart`, which the pages inherit from.
- `lib/localization/` has one `(page).l10n.dart` per page and `l10n.dart`, the unified API by language and page.
- `lib/utils/` has the shared `Name.utils.dart` files.
- `assets/` has the logo and brand glyphs.

Android: minSdk 24, compileSdk 37, targetSdk 36. Devices below Android 11 use the device credential confirmation screen and time-limited keys instead of the Android 11 authentication parameters. This path is untested on real devices.
