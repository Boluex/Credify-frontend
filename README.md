# Credify

Flutter UI based on the supplied Credify mobile design export and official brand guide. Includes bank-only wallet funding, the existing product journeys, configurable verification tiers, BVN/NIN forms and the facial/liveness interface. The UI was redesigned on 2026-12-24 with modern fintech styling and a matching green native/Flutter splash screen, and the Nearby feature was removed.

The starting workspace had design documents but **no existing Flutter source**. This is an implementation from those references. The Flutter client connects to the backend for account registration and login, wallet reads, internal beneficiary management, transfer-intent creation, and transfer history. A transfer intent is a request record only; it does not move money. Phone verification, external bank funding, Emergency Lock/Shield, no-receipt operations review, and the remaining payment previews are not connected.

A tested FastAPI backend with authentication and a Fineract adapter now lives in
[backend/](backend/README.md).
The initial backend scope is Credify-to-Credify transfers through Fineract;
external banking, referral and airtime/data payment integrations remain excluded.
See the [repository audit](docs/REPOSITORY_AUDIT.md),
[backend status](backend/docs/STATUS.md), and
[detailed continuation prompt for smaller models](docs/BACKEND_AGENT_PROMPT.md).

```sh
flutter pub get
flutter run -d chrome --web-port 3000 \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
# Or use an Android/iOS Flutter target.
```

## Run Flutter against the local backend

Start the backend using the local setup in [backend/README.md](backend/README.md).
For Flutter web, configure the backend to allow the exact browser origin and
start it with CORS enabled:

```sh
# In the backend/ directory, after the local environment has been initialized:
export CREDIFY_CORS_ORIGINS='["http://localhost:3000"]'
# Start the backend with the documented uvicorn command.

# In the repository root, in another terminal:
flutter run -d chrome --web-port 3000 \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Native builds also need an API URL reachable from the device. For example, an
Android emulator cannot reach the host computer through `127.0.0.1`; use the
emulator's host-loopback address or your computer's reachable LAN address. Pass
that URL with `--dart-define=API_BASE_URL=...`. The URL is configuration, not a
secret. Backend credentials must remain on the backend.

The backend intentionally leaves beneficiary and transfer policies disabled by
default. Wallet reads also require a provisioned Core account mapping. Until
those prerequisites are configured, the Flutter app shows the backend's
pending or unavailable state instead of sample balances. Do not enable synthetic
transfer execution outside its documented local development setup. The app is
not connected to real-money payment execution and is not ready for a financial
production launch.

## Test on an Android phone with an APK

For the OTA-enabled USB-phone pilot and patch workflow, see
[Android OTA](docs/ANDROID_OTA.md). The debug APK commands below remain useful
for local development; APKs built with `flutter build` do not receive Shorebird
patches.

Build the local test APK from the repository root:

```sh
flutter build apk --debug \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

The output is `build/app/outputs/flutter-apk/app-debug.apk`. Copy it to your
phone and open it to install, or use the USB commands below. This is a debug
build for testing. It can display the interface without a backend; account and
transfer requests require the backend to be running.

For API testing, start the local backend and its dependencies using
[backend/README.md](backend/README.md). Keep the API listening on
`127.0.0.1:8000`. Enable USB debugging on the phone, connect it to this computer,
accept the phone's debugging prompt, then run:

```sh
adb devices
adb reverse tcp:8000 tcp:8000
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Open Credify on the phone. The USB connection forwards the APK's local API
address to the computer. Repeat `adb reverse` if the connection is lost. Browser
CORS configuration is unnecessary for this native app. The debug Android
network configuration allows HTTP only to local/emulator addresses; a remote
API should use HTTPS. Release builds do not include that debug configuration.
Installing the APK does not provision wallets, enable transfer policy, or
connect real-money execution.

Open **Profile → Account verification** for the tier experience. Open **Profile → Interface previews** to review every KYC/liveness state, sample transactions, QR and payment outcomes. Preview successes never change account status. Appearance is under Profile; light appearance is the default.
Credify opens with an animated logo, then shows login when there is no saved
session. Light appearance is the default. After first sign-in, customers can
choose celebration occasions or skip them; choices and an optional birthday
month/day can be edited later under **Profile → Celebration reminders**. The
home screen shows the next selected occasion and an in-app greeting card on its
day. Birthday dates entered here are for celebrations only, not identity
verification. OS push reminders are not implemented.

```sh
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn
```

Browser startup supports `?screen=/verification&theme=dark`. Web renders center the mobile interface at a maximum width of 480px.

- [Implementation report: audit, removed features, new screens, tiers, files, dependencies and routing](docs/implementation-report.md)
- [Design inventory: all 33 source PDFs](docs/design-inventory.json)
- [Validation results](docs/validation.txt)
- [Light screenshots](screenshots/overview-light.png) · [Dark screenshots](screenshots/overview-dark.png)
- [Screenshot route manifest](screenshots/manifest.json)

To reproduce screenshots, install Playwright into a development Python environment and run `python tool/capture_screenshots.py --theme light`, then repeat with `--theme dark`. The script serves `build/web` locally and uses `/usr/bin/google-chrome`. CairoSVG/fontTools were used only to export the supplied logo and generate static instances of the licensed brand fonts.

Account limits and requirements are centralized in `lib/features/verification/verification_model.dart`. Numerical limits are intentionally unset. No camera/provider SDK, device permission, banking credentials or persistent sensitive-data storage has been added.
