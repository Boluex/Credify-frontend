# Credify implementation report

## Scope and evidence

The starting workspace contained `Credify — Mobile UI.zip` and `credify-brand-guidelines.html`. **No Flutter project, existing source, routing, dependencies, logo files, or backend integrations were supplied.** This delivery therefore establishes a Flutter project from the supplied design references; it cannot claim to preserve existing code or backend behavior.

Before implementation, the ZIP was fully extracted, the text of every PDF was reviewed, and all 33 single-page PDFs were rendered and visually inspected. The complete inventory is [design-inventory.json](design-inventory.json). Source PDFs, extracted text, individual renders, and three contact sheets remain in `design_reference/`. These are historical references and are not bundled in the application.

The implementation plan was: shared brand system; recreate supplied journeys and remove payment cards; integrate configurable verification tiers and missing KYC/biometric states; clearly separate previews from live service results; validate navigation, privacy boundaries, small-screen layouts and capture screenshots.

## Existing screens inspected

| Export | Finding and implementation |
| --- | --- |
| 01 Onboarding | Preserved connect/fund/send journey; bank-only copy; original logo. |
| 02 Wallet home, light and dark | Retained wallet summary, eight quick actions, recent activity and floating navigation. Replaced the payment-card-shaped summary, expiry and add-card button with a wallet balance panel. Unconnected account shows no invented balance. |
| 03 Fund wallet, light and dark | Preserved amount entry and external bank funding; fees are unconfirmed until a service is connected. |
| 04 Send money, light and dark | Recipient, amount, optional note, review and PIN UI. Added a bank-recipient option. |
| 05 Activity, light and dark | All/sent/received/pending filters; honest empty state and separate sample history. |
| 06 Sign up | Registration validation, login counterpart, service-unavailable behavior. |
| 07 Link a bank | Search, bank selection, secure-linking boundary. External bank accounts retained. |
| 08 Cards | Excluded entirely from runtime implementation. |
| 09 Transaction details | Sample amount, status, source, fee, reference, note and receipt/support actions. |
| 10 Money sent | Explicitly labelled sample receipt. Never shown as the result of a local payment. |
| 11 Profile and settings | Account, preferences and help structure retained. Added tier/status panel, verification entry and appearance selection. |
| 12 Payment failed | Bank-payment language and bank-funding recovery; removed payment-card decline/retry language. |
| 13 Verify code | Validated six-digit phone-code UI; no fake code delivery or verification. |
| 14 Card detail | Excluded entirely from runtime implementation. |
| 15 Empty activity | Default history state; fund-wallet entry preserved. |
| 16 Buy airtime | Recipient, Nigerian phone validation, network and sample amounts, payment review. |
| 17 Buy data | Recipient/network selection, supplied sample plans, nearby entry and review. Prices labelled sample. |
| 18 Receive | Empty account state and separate sample Credify ID with a genuine QR encoding a non-payment preview string. |
| 19 Nearby | Send/request/data entry points retained; discovery unavailable rather than invented people or distances. |
| 20 Enter PIN | Masked four-digit PIN, numeric input, recovery entry and explicit unconnected authentication. |
| 21 Fund bank transfer | Dedicated account setup state and transfer instructions; replaced card tab with linked bank. No invented account number or partner bank. |
| 22 Offline queued | Sample-only queue/cancel state; no actual queued request or reserved funds. |
| 23 Purchase status | Sample-only pending result and support entry; no invented payment, delivery or refund. |
| 24 Referrals | Invite/progress entry points and empty state; no unapproved reward promises. |
| 25 Notifications | Empty feed and separate sample feed; local notification preference. |
| 26 Help | Searchable FAQs, category-relevant guidance, support connection boundary. No invented support contact. |
| 27 Security | PIN, fingerprint authentication entry, login-alert preferences and trusted-device management entry. No fabricated device trust or fingerprint enablement. |
| Components; Icon receive | Reviewed shared buttons, navigation, statuses, rows and receive direction. Rebuilt coherent reusable components. |

The four dark exports cover wallet, funding, send and activity. The new shared dark theme extends the same brand treatment across every implemented route.

## Removed payment-card functionality

No Cards navigation item, My Cards, card details, Add Card, issuance, virtual/physical cards, freeze, card-number display, expiry, card limits, card funding, management, illustrations or card placeholders exist in runtime content. Removed references from onboarding, wallet summary, funding options, activity failure text and recovery actions. The original ZIP and reference PDFs are retained for audit purposes only.

Funding now has **Bank transfer** and **Linked bank** choices. Profile retains **Linked bank accounts**, searchable bank linking and bank management entries. No bank credentials are collected.

## New verification screens

- Account verification overview, including an empty/setup state and a separately labelled Tier 1 sample.
- Tier selection/comparison, requirements, selected state, prerequisites and planned access explanations.
- BVN form, processing, success, failure/retry, pending review and rejection with next steps.
- NIN form, processing, success, failure/retry, pending review and rejection with next steps.
- Explicit provider-unavailable/not-submitted result.
- Facial introduction, camera permission explanation, face positioning, camera-first liveness layout, processing, success, failure/retry and camera-denied state.

Shared widgets implement consistent loading, error, empty, success and review treatments. The same status templates serve BVN and NIN with appropriate text and masked sample identifiers.

## Tier experience

Profile visibly identifies **Tier 1 · Basic account** with **Setup needed** because there is no authenticated account. The dedicated overview shows progress, status, the next required step and comparison access. The sample overview demonstrates one completed tier without changing app state.

`TierPolicy` in `lib/features/verification/verification_model.dart` centralizes provisional names, descriptions, requirements, planned service access and nullable approved-limit descriptions:

1. Basic registration and phone verification.
2. BVN, legal name, date of birth and explicit consent.
3. NIN, facial verification and liveness, after Tier 2.

No numerical transaction limits or legal entitlements are assigned. Selection respects earlier-tier prerequisites. A labelled BVN-success preview can open the NIN form; NIN-success preview continues into facial verification. These are design review transitions, not real account upgrades.

## Data and service boundaries

`UnconnectedVerificationGateway` explicitly reports no verification availability. Validating a form clears its identity fields and opens **Not submitted**. It never advances a tier or fabricates success. Result views without their preview flag render the unavailable state, even if passed a success enum.

Identity numbers are masked by default, limited to 11 digits and never sent, logged, persisted, copied or included in routes. Legal names and valid calendar dates are checked. Consent is explicit. Privacy guidance identifies missing provider/retention disclosures without presenting an invented final policy. Input controllers are disposed on closing the form. This is memory hygiene, not a claim of cryptographic memory erasure.

The camera layout never requests permission, opens a feed, captures an image or performs liveness. Capture remains disabled and clearly labelled. Fingerprint authentication and trusted devices have honest connection boundaries.

Likewise, authentication, bank linking, transfers, purchases, referrals, support and notifications have no new backend integration. Buttons validate and navigate where appropriate, then clearly explain the service boundary. No financial operation is declared completed. Sample history, QR, payment results and verification outcomes live in **Profile → Interface previews** and carry sample notices.

Before a real release, actual account state, approved policies, provider authorization, privacy terms, device authentication, payment services and notification/support channels must be connected. There was no working backend in the supplied workspace to retain.

## Brand and interaction system

- Emerald `#10B86D`, deep emerald `#087254`, ink `#0F181D`, mint `#6FEAB1`, emerald tint `#E8F9F0`, background `#F7F9FA`, border `#E1E7EA`.
- Light primary actions use white on deep emerald; dark actions use ink on mint.
- Original SVG paths and gradients extracted verbatim from the HTML guideline. PNGs are exports of those paths; the logo was not redrawn or retyped. Matching app icons replace template Flutter icons.
- Bundled Inter 400/500/600 and Outfit 600/700/800, including font licenses. Static instances avoid variable-font weight differences in Flutter renderers. No font-network dependency at runtime.
- Four-point spacing, 12px form/button radii, 20px major panels, 8px chips, minimum 48px interactive targets, 24px icons and compact type hierarchy.
- Shared status, forms, notices, panels, actions, empty states and app bar/footer patterns. Scrollable forms remain usable above the keyboard, with consistent action placement.
- 180ms forward / 150ms reverse route fades; route and progress animation honor reduced motion.
- Responsive mobile layouts with a centered 480px maximum on large windows; text scaling retained.

## Navigation and routes

`lib/core/routes.dart` owns named routes and typed arguments. Bottom navigation contains only **Home, Activity, Profile**. Home retains all eight quick actions. Funding and bank routes remain separate.

| Route | Destination |
| --- | --- |
| `/`, `/home`, `/activity`, `/profile` | Main shell destinations |
| `/welcome`, `/signup`, `/login`, `/phone-code` | Onboarding and authentication UI |
| `/fund`, `/banks`, `/banks/link` | Bank-only funding and linking |
| `/send`, `/receive`, `/payment/review`, `/pin` | Money movement and confirmation UI |
| `/airtime`, `/data`, `/nearby`, `/referrals` | Existing service journeys |
| `/notifications`, `/notification-settings`, `/security`, `/personal`, `/help`, `/more`, `/privacy`, `/terms` | Account and support UI |
| `/verification`, `/verification/tiers` | Account tier overview and selection |
| `/verification/identity` | Typed BVN/NIN form options |
| `/verification/status` | Typed status options; real results unavailable |
| `/verification/face` | Facial introduction and permission flow |
| `/previews`, `/previews/overview` | Explicit design gallery and sample basic tier |
| `/previews/{bvn,nin}/{form,processing,success,failed,pending,rejected}` | Labelled identity states |
| `/previews/face/{introduction,permission,positioning,capture,processing,success,failed,denied}` | Labelled facial states |
| `/activity/preview`, `/receive/preview`, `/notifications/preview`, `/transaction` | Labelled sample product data |
| `/payment/{sent,failed,queued}`, `/purchase/status` | Labelled sample financial statuses |

For browser review, startup queries support `?screen=/verification&theme=dark`. Normal in-app navigation uses named routes. Directly opened detail screens return to Home with Back if there is no earlier route. Unknown routes show a recovery screen.

## Flutter files created

All application code is new because no source existed initially:

- `lib/main.dart` — application root, theme selection, mobile presentation.
- `lib/core/app_state.dart` — session-only UI preferences; no sensitive data.
- `lib/core/routes.dart` — centralized route resolution and transitions.
- `lib/core/theme.dart` — light/dark design tokens and typography.
- `lib/core/widgets.dart` — shared screens, controls, inputs, statuses and service boundary.
- `lib/features/auth/auth_screens.dart` — onboarding, registration, login and phone code.
- `lib/features/wallet/home_screen.dart` — home and three-destination navigation.
- `lib/features/wallet/activity_screen.dart` — filters, empty/sample history and details.
- `lib/features/wallet/funding_screen.dart` — funding methods, external bank linking/search.
- `lib/features/wallet/send_receive_screens.dart` — send, review, PIN, receive and QR.
- `lib/features/profile/profile_screen.dart` — profile, appearance, security, preferences and privacy.
- `lib/features/services/purchase_screen.dart` — airtime/data forms.
- `lib/features/services/product_screens.dart` — nearby, referrals, notifications, support, more and sample payment states.
- `lib/features/verification/verification_model.dart` — configurable policies, typed states, validators and unavailable gateway.
- `lib/features/verification/overview_screen.dart` — verification status, progress and next steps.
- `lib/features/verification/tier_comparison_screen.dart` — tier selection, comparison and prerequisites.
- `lib/features/verification/identity_form_screen.dart` — reusable sensitive identity form.
- `lib/features/verification/status_screen.dart` — identity outcomes and review/retry guidance.
- `lib/features/verification/face_screen.dart` — facial/permission/capture/result UI.
- `lib/features/verification/preview_gallery.dart` — explicit sample-state navigation.

Also created the Android/iOS/web Flutter scaffolds, `pubspec.yaml`, `pubspec.lock`, standard analysis configuration, two test files, bundled logo/font assets and app icons. Modified generated web title/manifest, Android app label and platform icon images to use Credify. The supplied ZIP and brand HTML remain unchanged.

## Dependencies

- Flutter SDK.
- `qr_flutter` 4.1.0, with transitive `qr` 3.0.3: genuine QR generation for the clearly non-payment sample.
- `cupertino_icons` 1.0.9: Flutter’s adaptive native navigation symbols, retained from the standard scaffold to prevent missing iOS glyphs.
- Development: `flutter_test` from SDK and `flutter_lints` 5.0.0.

No state-management, networking, camera, biometric, storage or provider SDK was added. Python Playwright, CairoSVG and fontTools are development artifact tools outside the Flutter dependency graph.

## Verification and screenshots

Validation commands and final results are recorded in [validation.txt](validation.txt). Widget tests load the actual bundled fonts and cover every tested route in light/dark at 320px and 390px, plus representative 200% text layouts. All 19 tests pass. Tests also check Profile navigation, bank-only funding/search, form errors, identifier clearing, unavailable results, camera boundaries, preview notices, keyboard action placement and accessible navigation labels.

Screenshots are **actual Flutter web renders**, captured in system Chrome at a 390×844 viewport and 2× device scale. They are not Figma mockups or generated illustrations. Both themes are captured for 24 major screens, including every requested KYC/liveness result category. `screenshots/manifest.json` maps files to routes and records browser errors. [Light contact sheet](../screenshots/overview-light.png) · [Dark contact sheet](../screenshots/overview-dark.png).

The web release build is checked. Native Android/iOS scaffolds are present, but physical-device camera, biometric behavior, native builds and provider integrations have not been validated. No live-service readiness is claimed.
