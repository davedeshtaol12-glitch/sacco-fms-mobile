#!/usr/bin/env bash
# Prints the two values the SACCO's server must be told so that device attestation matches the app that is actually
# distributed: the Application ID and the SHA-256 digest of the certificate that signs the release.
#
#   tool/print_signing_identity.sh apk  <path-to.apk>          (uses apksigner from the Android SDK build-tools)
#   tool/print_signing_identity.sh keystore <keystore> <alias>  (uses keytool; asks for the keystore password)
#
# It only READS. It invents nothing: with the Play App Signing service the certificate that phones see is Google's
# app-signing certificate, not your upload key; copy that digest from the Play Console (Setup > App signing) and list
# BOTH digests (up to five, comma separated) in the server setting.
set -euo pipefail
mode="${1:-}"; shift || true
sha_from_cert_lines() { grep -iE 'SHA-?256' | sed -E 's/.*(SHA-?256)[^:]*:[[:space:]]*//I' | tr -d ': ' | tr 'A-F' 'a-f'; }
case "$mode" in
  apk)
    apk="${1:?apk path}"
    sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
    [[ -z "$sdk" && -f "$(dirname "$0")/../android/local.properties" ]] && sdk="$(sed -n 's/^sdk.dir=//p' "$(dirname "$0")/../android/local.properties" | sed 's/\\\\/\//g; s/\\:/:/g')"
    tool="$(ls -d "$sdk"/build-tools/*/apksigner* 2>/dev/null | sort -V | tail -1 || true)"
    [[ -n "$tool" ]] || { echo "apksigner not found under the Android SDK build-tools" >&2; exit 2; }
    out="$("$tool" verify --print-certs "$apk" 2>&1)" || { echo "$out" >&2; exit 1; }
    echo "$out" | grep -E "certificate DN|SHA-256" | head -4
    digest="$(echo "$out" | grep -E 'certificate SHA-256 digest' | head -1 | sed -E 's/.*digest: *//' | tr -d ': ' | tr 'A-F' 'a-f')"
    aapt="$(ls -d "$sdk"/build-tools/*/aapt2* 2>/dev/null | sort -V | tail -1 || true)"
    id="$([[ -n "$aapt" ]] && "$aapt" dump badging "$apk" 2>/dev/null | grep "^package:" | cut -d"'" -f2 || true)"
    ;;
  keystore)
    ks="${1:?keystore}"; al="${2:?alias}"
    out="$(keytool -list -v -keystore "$ks" -alias "$al")"
    digest="$(echo "$out" | grep -E '^ *SHA256:' | head -1 | sed -E 's/.*SHA256: *//' | tr -d ': ' | tr 'A-F' 'a-f')"
    id="(not stored in a keystore: see android/key.properties or -PsaccoApplicationId)"
    ;;
  *) sed -n '2,13p' "$0"; exit 64 ;;
esac
[[ "$digest" =~ ^[0-9a-f]{64}$ ]] || { echo "could not read a SHA-256 certificate digest" >&2; exit 1; }
echo
echo "Application ID : $id"
echo "Certificate SHA-256 : $digest"
echo
echo "Server setting (PUT /api/v1/mobile-admin/banking-settings, a SACCO administrator; the two fields are set together):"
echo "  { \"attestationPackage\": \"<the Application ID above>\", \"attestationCertSha256\": \"$digest\" }"
echo "A debug-signed or locally built APK shows the machine's DEBUG certificate: never register that value for a SACCO."
