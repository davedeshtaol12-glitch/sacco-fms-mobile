# SACCO member mobile app (`sacco-fms-mobile`)

One Flutter codebase for **members** of any SACCO that runs the SACCO FMS backend. Staff keep using the Next.js administration portal. The app talks only to the SACCO's **own** API (`docs/MOBILE_API.md` in `sacco-fms-core`); it uses no company server, SMS gateway, push service, bank or payment provider.

Status: **Phase 7E-2** (read-only financial information on top of the Phase 7E-1 secure authentication foundation). No money can be moved from this app.

## What it does today
- Enrolment of an existing member (member number, phone on file, one-time code, credential), sign-in, sign-out, sign out everywhere, credential change.
- Recovery of a lost credential or phone, and adding this phone to an existing account (credential plus code).
- Device registration with a P-256 key and challenge-response signatures (`ES256`), refresh-token rotation with a single-flight refresh, session-expired handling, device list, remove device and report-lost.
- Signed-in shell: Home, Savings, Loans, Shares, Profile. Home and Profile read `GET /me`; Profile has devices, change credential and sign-out.

## Architecture
```
lib/
  main.dart               loads the installation file, starts the app
  app/                    providers (wiring), router (redirect rules), app widget
  core/
    config/               AppConfig: installation file, environment rules
    branding/             Branding from the SACCO's installation file
    network/              ApiClient (Dio), Endpoints, ApiException (closed set of failures)
    security/             SecureStore, DeviceKeyStore (key + signatures), SessionStore
    ui/                   theme (Material 3 from the SACCO's colors), reusable widgets
  features/
    auth/                 data (models, AuthRepository), presentation (controllers, screens)
    shell/ home/ savings/ loans/ shares/ profile/
```
State: Riverpod (`Notifier`s). Routing: go_router; the redirect rules (`redirectFor`) are a pure function and unit-tested. Models are typed Dart classes written against the documented responses; secrets override `toString`. No code generation is needed.

## One codebase, many SACCOs
Everything institution-specific is in one JSON file per installation under `assets/config/` (see `installation.example.json`): environment, API base URL, tenant code, name, short name, colors, optional logo asset and support contacts. Choose it at build time:

```bash
flutter build apk --release --dart-define=SACCO_INSTALLATION=yoursacco
flutter build ipa --release --dart-define=SACCO_INSTALLATION=yoursacco
```
Per-SACCO values that must also be set in the native projects: Android `applicationId` and `android:label`, iOS bundle id and display name, launcher icons. Files named `*.private.json`, keystores and signing properties are git-ignored.

Rules enforced by `AppConfig` (tested): staging and production need `https`; plain `http` is allowed only in a development installation and only for `localhost`, `127.0.0.1` and `10.0.2.2`; **a release build refuses a development installation**, so the development outbox of one-time codes can never meet real members. The development installation shows a notice on the code screen that codes are not sent by SMS; there is no production bypass, no auto-fill of codes and no hidden switch.

## Security design
- **Device key**: generated once on the phone (ECDSA P-256 via the established PointyCastle library, OS-seeded randomness). The private key, device id, refresh token and member number are stored only in the platform secure store (`flutter_secure_storage`: iOS Keychain `first_unlock_this_device`, Android Keystore-protected storage). Never in preferences or files. The access token lives in memory only. The credential is never stored.
- **Protocols** (exact texts in `SignedMessages`): registration proof, sign-in challenge-response, step-up (used from Phase 7E-2 for money-moving calls). Signatures are 64-byte `r||s`, which the backend accepts (verified against the real API).
- **Sessions**: refresh tokens rotate. Concurrent 401s share one refresh. A refused refresh (expired, revoked or replayed) clears the session and shows "Your session has ended". A network failure during refresh keeps the stored session. Reporting or removing *this* phone wipes its key, device id, tokens and member number.
- **Networking**: Dio with default TLS verification; there is no certificate callback anywhere (a test scans for it). Redirects are not followed. Android: cleartext off, no user-added CAs in release; only the **debug** source set allows `10.0.2.2`, `localhost`, `127.0.0.1`. iOS: ATS stays on (only `NSAllowsLocalNetworking`). Android backup is off.
- **Privacy**: no logging, no `print`, no request logging interceptor (tests scan the source); models and records redact `toString`. Release Android builds set `FLAG_SECURE` (no screenshots, screen recording or recents thumbnail); debuggable builds stay capturable for testers.
- **Failures** are a closed set (`ApiException`): no connection, TLS, unauthenticated, forbidden, validation, conflict, rate-limited, unavailable, server, session expired. Sign-in refusals are deliberately generic, as the API's are.

## Run and test
```bash
flutter pub get
flutter analyze
flutter test                      # 89 unit and widget tests, no network needed
```
Real-API integration (needs the packaged Spring Boot jar running on an isolated database with `APP_MOBILE_OTP_OUTBOX_ALLOWED=true`; the variables are listed at the top of `integration_real/real_api_test.dart`):
```bash
flutter test integration_real/real_api_test.dart
```
Development against a local API: start the API, then `flutter run` (the default `development` installation points an Android emulator at `http://10.0.2.2:8080`; edit `assets/config/development.json`).

## Known limits (Phase 7E-1)
- The device key is held in secure storage and loaded into memory to sign; it is **not a non-exportable hardware key**. Signing inside the Secure Enclave or Android StrongBox needs a native plugin and physical devices to verify. The contract does not change when that is added.
- No biometric unlock, app attestation, inactivity lock or iOS screen-capture shield yet.
- Not executed: any Android emulator or physical-device run, and any iOS build (no tooling on this machine). The Android debug and release APKs do build.
- A release build is refused until a SACCO supplies its own keystore (`android/key.properties`, git-ignored); see Phase 7E-2 below.
- Transfers, loan applications and push notifications are Phase 7E-3 and later.


---

## Phase 7E-2: read-only financial information

Status: **Phase 7E-2**. Members can see their money. They cannot move any: no transfer, quote, confirmation, repayment, share purchase or loan application call exists in the app (a test scans the source), and the SACCO's own switches for those stay off.

### Screens
| Area | What it shows | API |
|---|---|---|
| Home | greeting, total savings, loans outstanding, share capital, overdue notice, proportional bars of where the money is, quick links, five recent transactions, unread-notification bell | `GET /dashboard`, `GET /notifications/unread-count` |
| Savings | accounts with balance, available balance and holds; account detail with server-side paging (25 a page), period filter (API) and money in/out filter, balance trend line, account statement for a chosen period | `/savings/accounts`, `/transactions`, `/statement` |
| Loans | active and completed loans, outstanding principal, next payment, arrears, loan detail with schedule (overdue and paid marked) and repayment history | `/loans`, `/loans/{id}`, `/schedule`, `/repayments` |
| Shares | holdings and subscribed capital, share transactions, dividends and patronage refunds (held ones marked) | `/shares`, `/shares/{id}/transactions`, `/dividends` |
| Statements | the combined member statement for a period | `/statement` |
| Notifications | the member's inbox, unread marks, dates, mark one or all as read, load more | `/notifications*` |
| Profile | identity (identifiers masked by the API), branch, member since, contact details, linked accounts, the member's contact-change requests (request, withdraw; staff decide), devices, credential, sign-out | `/profile`, `/profile/update-requests` and the 7E-1 calls |

### Rules the code keeps
- **No figure is created or calculated in the app.** Amounts are read as whole cents from the API (`Money`, which has no arithmetic); balances, available balances, arrears, schedules, statements, totals and dividends are the SACCO's. Cents are used only to draw bars and the trend line (tests scan the source for arithmetic on amounts, literal balances and sample names).
- **Identity comes from the session.** No request carries a member or tenant id (tested); another member's account, loan or share id is a plain "not found", exactly like an unknown id.
- **Modules.** `features` in the installation file (`savings`, `loans`, `shares`, `notifications`, `profileUpdates`, default on) remove a module's tab, entry points and routes; the API enforces its own switches independently.
- **Caching.** Financial data is held in memory only, only while a screen uses it (every provider is auto-disposed), and a data epoch advances at sign-in, sign-out, session expiry and device removal, so a member's data is gone when the session ends and can never show for the next sign-in. Nothing financial is written to the secure store, preferences or files (tested). A failed refresh keeps the last data on screen under a notice; automatic retries are off, so the member chooses to try again.
- **Language, currency, calendar.** All text of the financial screens is in `lib/l10n/app_en.arb` (generated from `tool/gen_arb.js`; a test forbids hard-coded text there). Amounts read `ETB 12,500.50` (Amharic uses the word birr). Dates follow the installation's `calendar` (`gregorian` or `ethiopian`; the Ethiopian converter is exact and tested for every day of ten years and the leap-year cases). Adding Amharic means adding `app_am.arb`; the authentication screens of Phase 7E-1 still have English-only text.
- **Release signing.** `android/app/build.gradle.kts` signs releases with the SACCO's own keystore from `android/key.properties` (git-ignored). Without it `assembleRelease` and `bundleRelease` stop with an explanation; only `SACCO_ALLOW_DEBUG_SIGNING=true` allows a local test build, which must never be distributed. Verified: refused without a key, built with the flag, built with a keystore.

### Tests (Phase 7E-2)
`flutter test`: 89 unit and widget tests (formatting, Ethiopian calendar, configuration, models, source guards, repository and widget flows against a fake API that serves the documented shapes, cache clearing, modules off, accessibility guidelines, large text). Real API: `integration_real/run_isolated.sh` starts the packaged jar on a throwaway V52 database, seeds synthetic members with `seed_real_data.mjs` (two savings accounts with a hold, 40 transactions, a loan with a real overdue installment, shares, 30 inbox messages) and runs 25 integration tests that compare what the app receives and displays with SQL over the journal lines and the staff API.

### Not verified here
No Android emulator or physical device was available; no iOS build was possible. The Android debug and release APKs build. See `docs` in sacco-fms-core (`continuation/IMPLEMENTATION_STATUS.md`) for the Phase 7E-3 release blockers.


---

## Phase 7E-3A: hardware-backed device keys, key migration and local lock

- **Native keys.** On Android the device key is an EC P-256 key generated inside the Android Keystore (StrongBox when the phone has it, otherwise the trusted execution environment) with only the SIGN purpose; the app never has the private bytes and asks the Keystore to sign (`MainActivity.kt`). On iOS the key is created in the Secure Enclave and signing is done by the enclave (`AppDelegate.swift`). The Dart side (`NativeDeviceKeyStore`) only sees the public key (X.509 SubjectPublicKeyInfo) and ASN.1 DER signatures, which the API accepts. The protection level the platform reports (TEE, STRONGBOX, SECURE_ENCLAVE or SOFTWARE) is sent at registration; the SACCO records it as client-asserted.
- **Which key a phone uses** (`ActiveDeviceSigner`): a fresh phone with secure hardware uses the hardware key; a phone registered before this phase keeps its software key, reported as SOFTWARE and never treated as hardware; a phone with no secure hardware uses a software key and says so. Software keys can read banking data but the SACCO refuses money movement for them (403 `KEY_NOT_HARDWARE_PROTECTED`).
- **Migration.** Profile shows the key protection of this phone; a SOFTWARE phone that can create a hardware key offers "Protect this phone with secure hardware": credential and one-time code (the new-device flow) register the hardware key as a second device, the app switches to it and the old software device and key are removed.
- **Inactivity lock.** After `security.inactivityLockSeconds` (30 to 3600, default 120) without a touch, or in the background that long, the app covers itself and asks for the phone's own unlock (fingerprint, face or screen lock) via `local_auth`; with `security.localUnlock` false the period ends the session instead; a phone with no screen lock offers sign-out only. **Local unlock opens the screen; it never authorizes a banking action**, and no code path treats it as such.
- **Tests:** `flutter test` (112 tests passed (89 before plus 13 native-signer and 10 security UI)); `integration_real/run_isolated.sh` runs the real-API tests (31). The native tests use a simulated platform key store and the real-API hardware tests use a simulated hardware key: they prove how the app and the SACCO use the channel, not that any real Keystore or Secure Enclave behaves as described.
- **Not verified here:** any run on an Android emulator or phone, any iOS build (the Swift file has never been compiled), biometric prompts on a device. These are release blockers for the transfer screens (Phase 7E-3B).
- Build note for this machine: `android/gradle.properties` sets `kotlin.incremental=false` because the pub cache and the project sit on different drives.

## Phase 7E-3A.1: server-verified device attestation (Android)

- **What changed.** The SACCO's server now issues a single-use attestation challenge with each registration flow token (`attestationChallenge`). The native key is generated **after** the one-time-code step with `setAttestationChallenge(...)`, the app reads the certificate chain Android issued for it (`attestation` channel method) and sends it as `device.attestationChain`. The app never interprets the chain: the server verifies it (`docs/MOBILE_DEVICE_ATTESTATION.md` in sacco-fms-core).
- **Claimed versus verified.** `MyDevice.keySecurityLevel` is what the app reported; `attestationStatus`, `verifiedSecurityLevel` and `attestationExpiresAt` are what the server established. The profile says "protected by secure hardware" only for `isServerVerified` (verified and unexpired); a reported hardware level the server did not verify is shown as a claim, with money transfers described as unavailable.
- **A registered key is never replaced to attest it.** `NativeDeviceKeyStore.identityWithAttestation` regenerates the key for a new challenge only while the key was never registered (`device.native.registered` marker, set after the SACCO accepts the registration). Phones registered before this phase stay unverified until the member registers a new key through the new-device flow.
- **Tests:** `flutter test` 120 passed (112 before, plus 7 in `test/core/attestation_test.dart` and 1 security UI test), `flutter analyze` clean. The native side is simulated (`FakeNativePlatform` now records the challenge a key was generated with and returns a stand-in chain): the tests prove how the app uses the channel, not that a real Keystore produces a chain the real server accepts. Debug and release APKs build with the new Kotlin code (release signed with the debug key via `SACCO_ALLOW_DEBUG_SIGNING=true`).
- **Not verified here:** a run on a physical Android phone or emulator (none available: `adb devices` is empty), any iOS build, Apple App Attest (not implemented).
- `integration_real/run_isolated.sh` now starts the isolated API with `APP_MOBILE_ALLOW_UNVERIFIED_KEYS=true`, because the simulated keys carry no real attestation; the hardware tests use the explicit `HARDWARE_CLAIMED` rule.

## Phase 7E-3B: secure own-account transfers

- **Screens** (`lib/features/transfers`): the transfer form (eligible accounts and limits from `GET /transfers/options`), the review of the SACCO's own quote, the confirmation (fresh device-key step-up, signature over the quote text, credential), the result in every state the API defines, a status refresh, the receipt and the transfer history. Entry points: a button on Savings and a quick link on Home, shown only where the installation turns the module on **and** the SACCO's server says transfers are enabled **and** it accepts this phone's key.
- **Off by default.** `features.transfers` is absent (false) in production installation files; it exists for isolated test installations. The server enforces its own gates (installation switch, SACCO setting, verified key) whatever the app shows.
- **Security.** The app never calculates a posting value; it checks the quote against what was asked and the text to sign field by field before signing; the credential is read from the field once, cleared at once and never stored or logged; the confirmation is sent once and never repeated automatically (`ApiClient.authedPostOnce`); after a dropped connection the original intent's status is read before anything can be resubmitted, and only the same intent can ever be confirmed again; POSTED is shown only when the API reports it.
- **Tests:** `flutter test` (see the status document for the exact count): 33 state-machine tests (every state and failure against a scripted repository), 17 widget tests through the whole app against a fake API, plus `integration_real/transfers_real_test.dart` against the real API (`run_isolated.sh`).
- **Not verified here:** any run on an Android emulator or phone or on iOS; real attestation. The simulated key in the real-API run signs correctly but carries no platform attestation, so the isolated API runs with unverified keys allowed (and the test that sets the production rule shows the server refusing that key).

## Phase 7E-4: UX, localization and release hardening

- **Localization.** `lib/l10n/app_en.arb` and `app_am.arb` (415 messages each, generated from `tool/l10n_new.json` and `tool/l10n_am_existing.json` by `node tool/build_arb.mjs`, then `flutter gen-l10n`). The app follows the phone's language; Profile has a Language choice (stored as `ui.locale`). Amharic texts are **unreviewed by a native financial-terminology reviewer**: have them reviewed before release. API messages are English; codes the app knows are translated (`lib/core/ui/failure_text.dart`).
- **Dates and money.** ETB as `ETB 1,234.50` (English) or `ብር 1,234.50` (Amharic); installation calendar Gregorian or Ethiopian (exact conversion, tested for every day from 1900 to 2100). Display conversion never changes an accounting date: requests use Gregorian `yyyy-MM-dd`.
- **Transfers.** The review shows the SACCO's fee, total debited and amount received; the credential is asked for only after the member continues. `features.transfers` is rejected in a production installation file.
- **Tests:** `flutter test` 199 passed; `integration_real/run_isolated.sh` 42 passed (isolated V55 database). Android debug and release (debug-signed) APKs build.
- **Not verified:** emulator (no system image; installing needs downloads), physical Android, iOS. See `sacco-fms-core/docs/MOBILE_RELEASE_READINESS.md`.
