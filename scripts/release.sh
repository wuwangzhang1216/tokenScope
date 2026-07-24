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
DMG="$DIST/TokenScope-v$VERSION-macos-universal.dmg"
ZIP="$DIST/TokenScope-v$VERSION-macos-universal.zip"

export TOKENSCOPE_VERSION="$VERSION"
export TOKENSCOPE_BUILD_NUMBER="$BUILD_NUMBER"
export TOKENSCOPE_SIGN_IDENTITY="$SIGN_IDENTITY"

./scripts/make_app.sh

rm -rf "$DIST"
mkdir -p "$DIST" "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"
hdiutil create -quiet -fs HFS+ -format UDZO -volname "tokenScope" \
    -srcfolder "$STAGE" "$DMG"
codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG"

if [ -n "$NOTARY_PROFILE" ]; then
    xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$DMG"
    xcrun stapler validate "$DMG"
else
    echo "warning: TOKENSCOPE_NOTARY_PROFILE is not set; artifacts are Developer ID signed but not notarized" >&2
fi

rm -rf "$STAGE"
(
    cd "$DIST"
    shasum -a 256 \
        "TokenScope-v$VERSION-macos-universal.dmg" \
        "TokenScope-v$VERSION-macos-universal.zip" \
        > SHA256SUMS.txt
)

codesign --verify --deep --strict --verbose=2 "$APP"
spctl --assess --type execute --verbose=2 "$APP" || true
file "$APP/Contents/MacOS/TokenScope"
hdiutil imageinfo "$DMG" >/dev/null

echo "Release artifacts:"
ls -lh "$DMG" "$ZIP" "$DIST/SHA256SUMS.txt"
