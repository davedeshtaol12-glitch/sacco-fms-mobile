# SACCO member mobile app (`sacco-fms-mobile`)

One Flutter codebase for **members** of any SACCO that runs the SACCO FMS backend. Staff keep using the Next.js administration portal. The app talks only to the SACCO's **own** API (`docs/MOBILE_API.md` in `sacco-fms-core`); it uses no company server, SMS gateway, push service, bank or payment provider.

Status: **Phase 7E-1** (foundation and secure member authentication). Savings, Loans and Shares are marked empty states until Phase 7E-2. No money can be moved from this app yet.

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
flutter test                      # 49 unit and widget tests, no network needed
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
- Release APKs are signed with the debug key until a SACCO supplies its own keystore (`android/key.properties`, git-ignored).
- Notifications, push, statements, transfers and loan applications are Phase 7E-2 and later.
