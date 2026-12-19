#!/usr/bin/env bash
# Build arm64 IPAs without an Apple developer certificate:
#   dist/CarrierSwitch.ipa               App Group = worse_query + hotd0g fallback
#   dist/CarrierSwitch-hotd0g-only.ipa    no App Group, hotd0g fallback only
#   dist/CarrierSwitch-trollstore.tipa    no-sandbox direct file access (TrollStore)
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT"

DIST="$ROOT/dist"
DERIVED="$ROOT/.build/DerivedData"
LOG="$ROOT/.build/build-release.log"
APP="$DERIVED/Build/Products/Release-iphoneos/CarrierSwitch.app"

# Stage in the system temporary directory. The workspace may be backed by a
# File Provider that re-adds FinderInfo xattrs to app copies, which codesign
# rejects ("resource fork, Finder information, or similar detritus not allowed").
STAGE=$(mktemp -d "${TMPDIR:-/tmp}/CarrierSwitch-ipa-stage.XXXXXX")
cleanup() { rm -rf -- "$STAGE"; }
trap cleanup EXIT

if command -v xcodegen >/dev/null 2>&1; then
    xcodegen generate >/dev/null
fi

mkdir -p "$ROOT/.build" "$DIST"

echo "› Building Release (arm64)..."
if ! xcodebuild \
    -project CarrierSwitch.xcodeproj \
    -scheme CarrierSwitch \
    -configuration Release \
    -sdk iphoneos \
    -destination 'generic/platform=iOS' \
    -derivedDataPath "$DERIVED" \
    CODE_SIGNING_ALLOWED=NO \
    build > "$LOG" 2>&1; then
    tail -80 "$LOG"
    echo "Build failed. Full log: $LOG" >&2
    exit 1
fi
grep -E 'BUILD SUCCEEDED|\*\* BUILD SUCCEEDED' "$LOG" | tail -1

[[ -x "$APP/CarrierSwitch" ]] || { echo "Missing app executable" >&2; exit 1; }

for variant in standard hotdog trollstore; do
    mkdir -p "$STAGE/$variant/Payload"
    cp -R "$APP" "$STAGE/$variant/Payload/"
done

STD_APP="$STAGE/standard/Payload/CarrierSwitch.app"
HD_APP="$STAGE/hotdog/Payload/CarrierSwitch.app"
TS_APP="$STAGE/trollstore/Payload/CarrierSwitch.app"

# The workspace can be backed by a File Provider. Copies made from it may
# carry com.apple.FinderInfo / provenance xattrs, which codesign rejects as
# "resource fork, Finder information, or similar detritus". These are fresh
# staging copies, so clearing metadata here is safe.
xattr -cr "$STD_APP" "$HD_APP" "$TS_APP"

# Standard: App Group entitlement activates worse_query on iOS 26/27.
# hotd0g remains available as the fallback (and works alone on some versions).
codesign --force --sign - --timestamp=none \
    --entitlements "$ROOT/CarrierSwitch/CarrierSwitch.entitlements" \
    "$STD_APP" >/dev/null

# Same binary without the App Group. Useful when a signer cannot authorize an
# App Group; this variant can only use hotd0g.
codesign --force --sign - --timestamp=none \
    --entitlements "$ROOT/CarrierSwitch/CarrierSwitch-NoGroup.entitlements" \
    "$HD_APP" >/dev/null

# TrollStore: preserve the live entitlement set via its arbitrary-entitlement
# install path. no-sandbox avoids both hotd0g and the FileProvider carrier.
codesign --force --sign - --timestamp=none \
    --entitlements "$ROOT/CarrierSwitch/CarrierSwitch-TrollStore.entitlements" \
    "$TS_APP" >/dev/null

entitlements_of() {
    codesign -d --entitlements :- "$1" 2>/dev/null || true
}

verify_signed() {
    local app=$1
    local verification
    verification=$(codesign --verify --deep --strict --verbose=2 "$app" 2>&1) || {
        printf '%s\n' "$verification" >&2
        return 1
    }
    [[ "$verification" == *"valid on disk"* ]] || {
        printf '%s\n' "$verification" >&2
        return 1
    }
}

verify_signed "$STD_APP"
verify_signed "$HD_APP"
verify_signed "$TS_APP"

STD_ENTS=$(entitlements_of "$STD_APP")
HD_ENTS=$(entitlements_of "$HD_APP")
TS_ENTS=$(entitlements_of "$TS_APP")
grep -q 'com.apple.security.application-groups' <<<"$STD_ENTS"
grep -q 'group.com.aaron.carrierswitch' <<<"$STD_ENTS"
! grep -q 'com.apple.private.security.no-sandbox' <<<"$STD_ENTS"
! grep -q 'com.apple.security.application-groups' <<<"$HD_ENTS"
grep -q 'com.apple.private.security.no-sandbox' <<<"$TS_ENTS"
grep -q 'platform-application' <<<"$TS_ENTS"
grep -q 'CSWITCH000.com.aaron.carrierswitch' <<<"$TS_ENTS"

rm -f "$DIST/CarrierSwitch.ipa" \
      "$DIST/CarrierSwitch-hotd0g-only.ipa" \
      "$DIST/CarrierSwitch-trollstore.tipa"
(cd "$STAGE/standard" && zip -qry -X "$DIST/CarrierSwitch.ipa" Payload)
(cd "$STAGE/hotdog" && zip -qry -X "$DIST/CarrierSwitch-hotd0g-only.ipa" Payload)
(cd "$STAGE/trollstore" && zip -qry -X "$DIST/CarrierSwitch-trollstore.tipa" Payload)

# Validate the archives themselves, not only the staging folders.
for ipa in "$DIST/CarrierSwitch.ipa" \
           "$DIST/CarrierSwitch-hotd0g-only.ipa" \
           "$DIST/CarrierSwitch-trollstore.tipa"; do
    unzip -tqq "$ipa"
done

version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Info.plist")
build=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Info.plist")
{
    echo "CarrierSwitch $version ($build)"
    echo "Bundle ID: com.aaron.carrierswitch"
    echo "Built: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    echo "Minimum iOS: $(/usr/libexec/PlistBuddy -c 'Print :MinimumOSVersion' "$APP/Info.plist")"
    echo "Architecture: arm64"
    echo
    echo "CarrierSwitch.ipa: App Group (worse_query first, hotd0g fallback)"
    echo "CarrierSwitch-hotd0g-only.ipa: no App Group (hotd0g only)"
    echo "CarrierSwitch-trollstore.tipa: no-sandbox direct access"
    echo
    (cd "$ROOT" && shasum -a 256 dist/CarrierSwitch.ipa dist/CarrierSwitch-hotd0g-only.ipa dist/CarrierSwitch-trollstore.tipa)
} > "$DIST/BUILD-INFO.txt"

echo
echo "Done:"
ls -lh "$DIST/CarrierSwitch.ipa" \
       "$DIST/CarrierSwitch-hotd0g-only.ipa" \
       "$DIST/CarrierSwitch-trollstore.tipa"
echo
cat "$DIST/BUILD-INFO.txt"
