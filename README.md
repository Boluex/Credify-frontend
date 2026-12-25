# Credify

Flutter mobile fintech app based on the supplied Credify mobile design export and official brand guide, paired with a FastAPI + PostgreSQL + Redis + Apache Fineract backend in [backend/](backend/README.md).

## What works end-to-end (Local Fintech Sandbox)

- **Redesigned Splash & 3-Slide Onboarding:** Clean deep-emerald animated splash (no concentric circles) and a 3-slide onboarding carousel introducing Credify accounts, bills/exams, and event ticketing.
- **BVN/NIN Synthetic KYC & 10-Digit Account Numbers:** Submitting a synthetic BVN inside **Account verification** encrypts/audits the submission, approves it in local development sandbox mode, provisions an active Apache Fineract NGN savings account, and issues a unique 10-digit Credify account number (`81XXXXXXXX`).
- **Live Wallet Funding & P2P Transfers:** Instant sandbox top-up directly onto the Fineract savings ledger, recipient lookup by 10-digit account number/email/phone, password-confirmed P2P transfer execution settling both sender and recipient balances in Fineract, personal receive QR code, and unified Activity receipts.
- **Bills & Utilities:**
  - **Electricity:** 8 Nigerian DISCOs (IKEDC, EKEDC, AEDC, IBEDC, PHED, KEDCO, EEDC, BEDC), prepaid/postpaid meter verification, Fineract-debited payments, and copyable 20-digit STS meter tokens + kWh units.
  - **Education e-PINs:** JAMB (UTME With/Without Mock, Direct Entry), WAEC (Result Checker & GCE), NECO, and NABTEB with candidate verification and copyable PIN + serial receipts.
  - **Airtime & Data:** Live MTN, Airtel, Glo, and 9mobile VTU and data bundle purchases debited from the Fineract wallet.
- **Event Ticketing:** Create events with venue, date, expected attendance, and customizable ticket tiers (e.g. **Regular**, **Premium**, **Exclusive**); explore/search events; purchase tickets settling directly from buyer → organizer in Fineract; view scannable QR ticket passes; and verify/check in guest tickets as an organizer.
- **Celebrations & Liveness:** Celebration preferences/reminders and front-camera passive anti-spoofing liveness demo.

> Note: Development sandbox mode (`CREDIFY_DEMO_SANDBOX_ENABLED=true`) is strictly local-development-only (`Settings` rejects it in production) and uses synthetic KYC and synthetic NGN ledger fixtures. It is not connected to real-money external payment rails or official BVN/NIN registries.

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
