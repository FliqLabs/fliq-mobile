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

### Google sign-in

"Continue with Google" needs three things in Google Cloud (APIs & Services,
Credentials), all under one project:

1. An **OAuth consent screen**: app name fliq, support email, the fliq.cash
   privacy policy link. External user type, then publish it so anyone with a
   Google account can sign in.
2. A **Web application** client id. This is the one the phone asks Google to
   mint the ID token for, and the one the API trusts. It goes in two places:
   `GOOGLE_CLIENT_IDS` on the API deploy (comma separated if there is more than
   one) and `--dart-define=GOOGLE_SERVER_CLIENT_ID=...` on every Android build.
   A build without it shows "Google sign-in isn't set up on this build yet."
   when the button is tapped, and the API answers 503 until its side is set.
3. An **Android** client id per signing key, package name `cash.fliq.app`,
   with that key's SHA-1. Google uses these to recognise the app; they are not
   passed to the build. One for the debug key and one for the dApp Store
   release key (and the Play key once it exists):

   ```sh
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey \
     -storepass android -keypass android | grep SHA1
   keytool -list -v -keystore ~/.config/fliq/dapp-store-release.jks \
     -alias fliq-dapp-store | grep SHA1
   ```

Client ids are not secrets, but keep them out of the repo all the same; the
code has no default.

## Icons and launch screen

Both come from `assets/icon/app_icon.png` (the official fliq icon). After
changing it:

```sh
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```
