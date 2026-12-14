# Android OTA pilot

Credify uses Shorebird for a **USB-phone test build**. `shorebird.yaml` pins
Flutter 3.35.7 because Shorebird documents a Dart/Flutter mismatch for the
workspace's system Flutter 3.35.3. Automatic patch checks remain enabled.
The Android app ID is `app.credify.credify`, and the current version is
`1.0.0+1`. This pilot uses the existing Android debug signing key. Keep it on
the same development machine for pilot builds; set up a durable release key
before broader distribution. Switching signing keys requires reinstalling the
app. An APK built by `flutter build apk` cannot receive Shorebird patches.

## First install on the USB phone

Run from the repository root. The Shorebird CLI is installed at
`~/.shorebird/bin/shorebird` on this workspace.

```sh
cd backend && ./scripts/start_backend.sh
```

In another terminal:

```sh
adb devices
adb reverse tcp:8000 tcp:8000
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

The first Shorebird release is built with
`API_BASE_URL=http://127.0.0.1:8000/api/v1`. `adb reverse` must remain active
when the phone needs the local API. Shorebird downloads patches from its own
service over the phone's internet connection; it does not host the Credify API.
The Android release network policy permits cleartext HTTP only to loopback for
this USB pilot; other HTTP destinations remain blocked.

## Subsequent Dart changes

Verify a change with `flutter analyze` and `flutter test`, then build a patch
against the exact installed release and with the same Dart define:

```sh
~/.shorebird/bin/shorebird patch android \
  --release-version=1.0.0+1 --track=staging \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Use `shorebird preview` on a connected device to test the staging patch, then
promote it to `stable` in the Shorebird console. The default updater checks
when the app opens, downloads in the background, and applies a patch on the
following cold start. A native plugin, Android configuration, asset, or Flutter
upgrade requires a new Shorebird release and a new APK install.

Before remote testers use Credify, deploy a separate staging backend at a
reachable HTTPS URL and create a new signed Shorebird release that points to
that URL. The local loopback API address in this pilot will not work away from
this computer. Do not publish the current debug-signed, localhost-configured
APK as a production app.

Sources: https://docs.shorebird.dev/code-push/release/
https://docs.shorebird.dev/code-push/patch/
https://docs.shorebird.dev/getting-started/flutter-version/
