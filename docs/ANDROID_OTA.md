# Android OTA pilot

Credify uses Shorebird for a **USB-phone test build**. `shorebird.yaml` pins
Flutter 3.35.7 because Shorebird documents a Dart/Flutter mismatch for the
workspace's system Flutter 3.35.3. Automatic patch checks remain enabled.
The Android app ID is `app.credify.credify`, and the current version is
`2.2.0+5` (Shorebird app ID `407540bd-3e42-4eaf-8fc0-7b96fc945c75`).
Release `2.2.0+5` adds native Android shake-to-activity detection,
`credify://pay` QR deep linking, on-device ML Kit active guided liveness
(turn left/right, open mouth wide, blink twice), in-app QR scanning, live
notification alerts with unread badge, explicit save-to-beneficiaries, clean
splash without progress bar, zero internal ledger brand copy, and event
sub-wallet + Remita/Flutterwave-style web checkout links. Earlier releases
`2.1.0+4`, `2.0.1+3` (with stable patches 1–2), `2.0.0+2`, and `1.0.0+1`
remain available for older installs. This pilot
uses the existing Android debug signing key. Keep it on the same development
machine for pilot builds; set up a durable release key before broader
distribution. Switching signing keys requires reinstalling the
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

The current Shorebird release is built with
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
  --release-version=2.0.1+3 --track=staging \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1 \
  -- --target-platform=android-arm64 --no-tree-shake-icons
```

Preview on a connected device, then promote the verified patch to `stable`:

```sh
~/.shorebird/bin/shorebird preview --platform=android \
  --device-id=<adb-device-id> --release-version=2.0.1+3 --track=staging
~/.shorebird/bin/shorebird patches promote \
  --release-version=2.0.1+3 --patch-number=<patch-number> --track=stable
```

`shorebird preview` reinstalls the app and clears its data on Android. Use it
before creating a test account, or back up any data you need first. Launch the
preview once to download the patch, then fully close and relaunch it to apply.
The default updater checks when the app opens, downloads in the background,
and applies a patch on the following cold start. A native plugin, Android
configuration, asset, or Flutter upgrade requires a new Shorebird release and
a new APK install.

The version 2 artwork and Android launch theme required a new release. For an
existing USB pilot install, use `adb install -r` with the Shorebird release APK;
this retains Android app data when the signing key is unchanged. Do not use
`shorebird preview` when preserving a local session matters, because preview
clears app data. Server accounts live in the backend's named PostgreSQL volume
and are not deleted by reinstalling or restarting the phone app.

Before remote testers use Credify, deploy a separate staging backend at a
reachable HTTPS URL and create a new signed Shorebird release that points to
that URL. The local loopback API address in this pilot will not work away from
this computer. Do not publish the current debug-signed, localhost-configured
APK as a production app.

## Verified on the USB phone

On 2026-12-14, release `1.0.0+1` installed and opened on Android device
`EE441L038512` (Redmi 24048RN6CG). Patch 1 changed the welcome-screen transfer
request wording. The original text appeared on the first launch; the revised
text appeared after a force stop and relaunch, with no APK install between
launches. This was checked first on `staging`, then on a clean install of the
normal release APK after promoting patch 1 to `stable`. The local backend
readiness check passed on the computer; user signup and the camera
liveness flow still need a person to complete them on the phone.

On 2026-12-16, release `2.0.0+2` was published and its APK installed on the same
device with `adb install -r`. Android reported version code 2/name 2.0.0 and
retained the original first-install time from 2026-12-14. The app process
launched and stayed foreground; account login and celebration flows were not
manually completed on the device. The backend readiness endpoint returned 200,
and ADB reverse remained active. `flutter analyze` and all 31 Flutter tests
passed before publication. This release includes the animated splash, default
light theme, narrower home side padding, removed bottom navigation, celebration
preferences/cards, and seven new art assets. The backend API remains local to
this development machine, so remote users need a hosted backend and a release
configured for its HTTPS URL.

On 2026-12-24, the Flutter UI was redesigned with a modern fintech theme, a full
deep-emerald (`#087254`) animated splash screen, and a matching native Android
launch window (`values/colors.xml`, `drawable/launch_background.xml`,
`drawable-v21/launch_background.xml`, `values-v31/styles.xml`, and
`values-night-v31/styles.xml`), and the Nearby feature was removed from the
frontend (the backend had no Nearby code). Patching `2.0.0+2` directly was
skipped because the redesign added new Material icons that caused a tree-shaken
`MaterialIcons-Regular.otf` asset diff against `2.0.0+2`. Instead, release
`2.0.1+3` was published with `--no-tree-shake-icons` so future Dart-only patches
targeting `--release-version=2.0.1+3` can add Material icons without asset
diffs. Before publication, `flutter analyze` reported no issues and all 34
Flutter tests passed. The `2.0.1+3` APK was installed on `EE441L038512` (Redmi
24048RN6CG) with `adb install -r` (retaining the 2026-12-14 first-install time
and reporting `versionCode=3` / `versionName=2.0.1`), ADB reverse `tcp:8000`
was active, the local backend `/api/v1/health/ready` returned `ready`, and live
device captures confirmed the seamless green native-to-Flutter splash and
redesigned screens with no runtime errors in `logcat`. Patch 1 on `2.0.1+3`
(`stable`, ~66 KB) was then published to keep `ServiceTile` labels single-line
on 360dp devices (fixing `Celebrate` wrapping), and live OTA download +
cold-restart verification on `EE441L038512` confirmed the fix applied without
reinstalling the APK.

On 2026-12-25, the app was upgraded with a redesigned minimal animated splash
screen (zero concentric circles) + 3-slide onboarding carousel, live BVN/NIN
synthetic KYC approval + 10-digit Fineract wallet provisioning, sandbox wallet
top-up, recipient lookup + live password-confirmed P2P Fineract transfer
execution, live QR receive, unified activity receipts, Electricity DISCO bills
(20-digit STS tokens + kWh), Education e-PINs (JAMB, WAEC, NECO, NABTEB), live
Airtime/Data, and Event Ticketing (customizable Regular/Premium/Exclusive tiers,
QR ticket passes, and organizer check-in). Patch 2 (`stable`) was published onto
`2.0.1+3` for existing installs, and standalone release `2.1.0+4` (`--artifact=apk`
with `--no-tree-shake-icons` and `API_BASE_URL=http://127.0.0.1:8000/api/v1`)
was published for installing onto multiple USB test phones via:

```sh
adb devices
adb -s <phone-1-serial> reverse tcp:8000 tcp:8000
adb -s <phone-1-serial> install -r build/app/outputs/flutter-apk/app-release.apk
adb -s <phone-2-serial> reverse tcp:8000 tcp:8000
adb -s <phone-2-serial> install -r build/app/outputs/flutter-apk/app-release.apk
```

Sources: https://docs.shorebird.dev/code-push/release/
https://docs.shorebird.dev/code-push/patch/
https://docs.shorebird.dev/code-push/preview/
https://docs.shorebird.dev/getting-started/flutter-version/
