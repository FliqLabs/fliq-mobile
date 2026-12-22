# Releasing fliq for Android

The app ID is `cash.fliq.app`. It can never change once a store has it.

## Signing keys

Each store gets its own key. The Solana dApp Store requires a key that is not
the Google Play key, so never reuse one for the other.

Keys and passwords never go in the repo. The build finds them through a
`key.properties` file, read from (in order):

1. the path in the `FLIQ_KEY_PROPERTIES` environment variable, or
2. `android/key.properties` (git ignores it).

The file holds four keys:

```properties
storePassword=...
keyPassword=...
keyAlias=...
storeFile=/absolute/path/to/the.jks
```

or a single line that points at such a file kept outside the repo:

```properties
include=/Users/YOU/.config/fliq/dapp-store-release.properties
```

Without a key, release builds fall back to the debug key so
`flutter run --release` works on your own phone. Store builds must never do
that: set `FLIQ_REQUIRE_RELEASE_KEY=1` and the build fails instead.

Make a new key (once per store), and back it up with its password in the team
password manager. Losing it means the app can never be updated in that store.

```sh
keytool -genkeypair -keystore ~/.config/fliq/<store>-release.jks \
  -alias fliq-<store> -keyalg RSA -keysize 4096 -validity 10000
```

## Every release

1. Bump `version:` in `pubspec.yaml`. The number after `+` (the versionCode)
   must go up every upload, in every store.
2. Run `flutter analyze` and `flutter test`.
3. Build. Release builds talk to the live (mainnet) API by default
   (`lib/core/config/env.dart`).

### Solana dApp Store (APK)

The dApp Store takes a signed release APK, not an AAB, and it must include
`arm64-v8a`. Build one universal APK:

```sh
FLIQ_KEY_PROPERTIES=~/.config/fliq/dapp-store-release.properties \
FLIQ_REQUIRE_RELEASE_KEY=1 flutter build apk --release
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

Upload `build/app/outputs/flutter-apk/app-release.apk` at
https://publish.solanamobile.com (Releases, New Version).

### Google Play (AAB)

```sh
FLIQ_KEY_PROPERTIES=/path/to/play-upload.properties \
FLIQ_REQUIRE_RELEASE_KEY=1 flutter build appbundle --release
```

Upload `build/app/outputs/bundle/release/app-release.aab` in the Play Console.

### App Links and passkeys

Every signing key that ships must be listed in
`https://fliq.cash/.well-known/assetlinks.json` (pay links and passkeys), and
its `android:apk-key-hash:` origin must be allowed by the API
(`WEBAUTHN_ORIGINS`). Get the SHA-256 with `apksigner verify --print-certs`.

## Icons and launch screen

Both come from `assets/icon/app_icon.png` (the official fliq icon). After
changing it:

```sh
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```
