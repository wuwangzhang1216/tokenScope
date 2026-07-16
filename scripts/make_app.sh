#!/bin/bash
# Builds TokenScope in release mode and assembles TokenScope.app.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release

APP=build/TokenScope.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"

cp .build/release/TokenScope "$APP/Contents/MacOS/TokenScope"

# SwiftPM emits resources as a SEPARATE bundle next to the binary, and Bundle.module
# resolves it via Bundle.main.resourceURL — so it must be copied into the .app or
# Inter silently never loads and every label falls back to the system font. The
# render harness runs from .build/release and DOES find it, so this failure is
# invisible to screenshots. Copy it, then assert it landed.
mkdir -p "$APP/Contents/Resources"
cp -R .build/release/TokenScope_TokenScope.bundle "$APP/Contents/Resources/"
test -f "$APP/Contents/Resources/TokenScope_TokenScope.bundle/Inter-variable.ttf" \
    || { echo "error: Inter did not make it into the bundle" >&2; exit 1; }

# App icon. assets/appicon.svg is full-bleed with NO mask: Apple's current
# guidance for macOS 26 is "Never include a rounded rectangle or circle mask in
# your exports" — the system applies the shape itself. Regenerated on every
# build so the icon can never drift from the SVG source of truth.
mkdir -p "$APP/Contents/Resources"
if command -v rsvg-convert >/dev/null 2>&1; then
    ICONSET=$(mktemp -d)/TokenScope.iconset
    mkdir -p "$ICONSET"
    for spec in 16:icon_16x16 32:icon_16x16@2x 32:icon_32x32 64:icon_32x32@2x \
                128:icon_128x128 256:icon_128x128@2x 256:icon_256x256 \
                512:icon_256x256@2x 512:icon_512x512 1024:icon_512x512@2x; do
        px="${spec%%:*}"; name="${spec##*:}"
        rsvg-convert -w "$px" -h "$px" assets/appicon.svg -o "$ICONSET/$name.png"
    done
    iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
    rm -rf "$(dirname "$ICONSET")"
else
    echo "warning: rsvg-convert missing — shipping without an app icon" >&2
fi

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>TokenScope</string>
    <key>CFBundleDisplayName</key><string>TokenScope</string>
    <key>CFBundleIdentifier</key><string>local.tokenscope</string>
    <key>CFBundleVersion</key><string>1.0</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleExecutable</key><string>TokenScope</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "Built $APP"
