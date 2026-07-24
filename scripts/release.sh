#!/bin/bash
# Builds, signs, packages, optionally notarizes, and verifies a TokenScope release.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=${1:-1.1.0}
BUILD_NUMBER=${TOKENSCOPE_BUILD_NUMBER:-2}
SIGN_IDENTITY=${TOKENSCOPE_SIGN_IDENTITY:-"Developer ID Application: wangzhang wu (46KF5Z549N)"}
NOTARY_PROFILE=${TOKENSCOPE_NOTARY_PROFILE:-}
DIST="build/release/v$VERSION"
APP="build/TokenScope.app"
STAGE="$DIST/dmg-root"
VERIFY_DIR="$DIST/verify-zip"
DMG="$DIST/TokenScope-v$VERSION-macos-universal.dmg"
ZIP="$DIST/TokenScope-v$VERSION-macos-universal.zip"
NOTARY_UPLOAD="$DIST/TokenScope-v$VERSION-notary-upload.zip"

export TOKENSCOPE_VERSION="$VERSION"
export TOKENSCOPE_BUILD_NUMBER="$BUILD_NUMBER"
export TOKENSCOPE_SIGN_IDENTITY="$SIGN_IDENTITY"

./scripts/make_app.sh

rm -rf "$DIST"
mkdir -p "$DIST"
trap 'rm -rf "$STAGE" "$VERIFY_DIR"' EXIT

notarize_archive() {
    local archive=$1
    local label=$2
    local receipt="$DIST/notary-$label-submit.json"
    local log="$DIST/notary-$label-log.json"
    local submission_id
    local status
    local issue_count

    xcrun notarytool submit "$archive" \
        --keychain-profile "$NOTARY_PROFILE" \
        --wait \
        --output-format json \
        > "$receipt"

    submission_id=$(plutil -extract id raw -o - "$receipt")
    status=$(plutil -extract status raw -o - "$receipt")

    xcrun notarytool log "$submission_id" "$log" \
        --keychain-profile "$NOTARY_PROFILE"

    jq . "$receipt"
    jq . "$log"

    if [ "$status" != "Accepted" ]; then
        echo "error: Apple notarization rejected $archive (status: $status)" >&2
        exit 1
    fi

    issue_count=$(jq '.issues | length' "$log")
    if [ "$issue_count" -ne 0 ]; then
        echo "error: Apple notarization reported $issue_count issue(s) for $archive" >&2
        exit 1
    fi
}

if [ -n "$NOTARY_PROFILE" ]; then
    ditto -c -k --sequesterRsrc --keepParent "$APP" "$NOTARY_UPLOAD"
    notarize_archive "$NOTARY_UPLOAD" app
    xcrun stapler staple "$APP"
    xcrun stapler validate "$APP"
    rm -f "$NOTARY_UPLOAD"
fi

# Create every public artifact from the stapled app. A zip archive itself cannot
# carry a stapled ticket, so the app must be stapled before the final zip exists.
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -quiet -fs HFS+ -format UDZO -volname "tokenScope" \
    -srcfolder "$STAGE" "$DMG"
codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG"

if [ -n "$NOTARY_PROFILE" ]; then
    notarize_archive "$DMG" dmg
    xcrun stapler staple "$DMG"
    xcrun stapler validate "$DMG"
else
    echo "warning: TOKENSCOPE_NOTARY_PROFILE is not set; artifacts are Developer ID signed but not notarized" >&2
fi

(
    cd "$DIST"
    shasum -a 256 \
        "TokenScope-v$VERSION-macos-universal.dmg" \
        "TokenScope-v$VERSION-macos-universal.zip" \
        > SHA256SUMS.txt
)

codesign --verify --deep --strict --verbose=2 "$APP"
mkdir -p "$VERIFY_DIR"
ditto -x -k "$ZIP" "$VERIFY_DIR"
codesign --verify --deep --strict --verbose=2 "$VERIFY_DIR/TokenScope.app"

if [ -n "$NOTARY_PROFILE" ]; then
    xcrun stapler validate "$VERIFY_DIR/TokenScope.app"
    spctl --assess --type execute --verbose=2 "$VERIFY_DIR/TokenScope.app"
    spctl --assess --type open --context context:primary-signature \
        --verbose=2 "$DMG"
else
    spctl --assess --type execute --verbose=2 "$APP" || true
fi

file "$APP/Contents/MacOS/TokenScope"
hdiutil imageinfo "$DMG" >/dev/null
(
    cd "$DIST"
    shasum -a 256 -c SHA256SUMS.txt
)

echo "Release artifacts:"
ls -lh "$DMG" "$ZIP" "$DIST/SHA256SUMS.txt"
