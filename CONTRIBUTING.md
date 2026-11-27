# Contributing

Thanks for helping with Ryovx Authenticator.

## Ground rules
- Security first. Never weaken a lock, vault or backup check. Fail closed.
- Never post real secrets, real codes, keystores or `key.properties` anywhere.
- No code comments. Keep names clear instead.
- Text for users goes through `lib/localization` in all five languages: Arabic, English, Japanese, Chinese, Russian.
- The lock is optional and a No-lock mode exists. Do not write copy that implies a lock is always on.
- Keep vault, `.rac` and migration compatibility.

## Setup
    flutter pub get
    python3 tools/gen_assets.py
    python3 tools/gen_brands.py
    dart run flutter_launcher_icons
    flutter analyze
    flutter test
    cd android && ./gradlew :app:testDebugUnitTest

`tools/gen_brands.py` downloads `simple-icons@16.38.1` with npm and checks its integrity hash before use.

## Pull requests
1. Fork, branch from `main`, keep the change focused.
2. Add or update tests. Run the commands above.
3. Fill in the pull request template.
4. Native code that touches the lock or vault gets a security review.

This is a proprietary project owned by Ryovx. Contact the owner on WhatsApp (https://wa.me/@MsgRyovx) before starting work. Pull requests may be declined.
