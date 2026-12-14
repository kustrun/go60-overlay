#!/usr/bin/env bash
# Builds "build/Go60 Overlay.app" (universal: Apple silicon + Intel).
#
#   scripts/build-app.sh            build only
#   scripts/build-app.sh --install  build and copy to /Applications
#
# Environment: BUNDLE_ID, VERSION, SIGN_IDENTITY (codesign identity; "-" = ad-hoc, the default),
#              BUG_REPORT_URL (anonymous bug-report relay, see relay/README.md).
# Icons come from ./branding if that folder exists (kept out of git), otherwise from ./Resources.
set -euo pipefail
cd "$(dirname "$0")/.."

BUNDLE_ID="${BUNDLE_ID:-io.github.go60overlay}"
VERSION="${VERSION:-1.0.0}"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
BUG_REPORT_URL="${BUG_REPORT_URL:-}"
APP="build/Go60 Overlay.app"
ARCHS=(--arch arm64 --arch x86_64)

swift build -c release "${ARCHS[@]}"
BIN_DIR="$(swift build -c release "${ARCHS[@]}" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Go60Overlay" "$APP/Contents/MacOS/"
sed -e "s|@BUNDLE_ID@|$BUNDLE_ID|" -e "s|@VERSION@|$VERSION|" -e "s|@BUG_REPORT_URL@|$BUG_REPORT_URL|" Resources/Info.plist > "$APP/Contents/Info.plist"

ICONS=Resources
[[ -f branding/AppIcon.icns ]] && ICONS=branding
cp "$ICONS/AppIcon.icns" "$APP/Contents/Resources/"
cp "$ICONS"/MenuIcon*.png "$APP/Contents/Resources/" 2>/dev/null || true

codesign --force --options runtime --sign "$SIGN_IDENTITY" "$APP"
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
    rm -rf "/Applications/Go60 Overlay.app"
    ditto "$APP" "/Applications/Go60 Overlay.app"
    echo "Installed to /Applications/Go60 Overlay.app"
fi
