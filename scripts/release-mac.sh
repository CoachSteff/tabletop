#!/bin/bash
# Builds a Developer ID signed, notarised and stapled Mac download of Tabletop (B-040):
# build/release/Tabletop-<version>.zip, which opens on any Mac without a warning.
# Notarisation goes through the Apple account signed in to Xcode, so no password lives here.
# Fallback: set TABLETOP_NOTARY_PROFILE to a `xcrun notarytool store-credentials` profile name.
# Run from anywhere: bash scripts/release-mac.sh
set -euo pipefail
cd "$(dirname "$0")/.."

TEAM=D285U6J897
OUT=build/release
ARCHIVE=$OUT/Tabletop-mac.xcarchive
EXPORT=$OUT/mac-export
LOG=$OUT/release-mac.log
VERSION=$(sed -n 's/.*MARKETING_VERSION = \(.*\);/\1/p' Tabletop.xcodeproj/project.pbxproj | head -1)
BUILD=$(date +%Y%m%d%H%M)
mkdir -p "$OUT"; rm -rf "$ARCHIVE" "$EXPORT"; : >"$LOG"

fail() { echo "ERROR: $*" >&2; echo "Full log: $LOG" >&2; exit 1; }
step() { local label=$1; shift; echo "==> $label"; "$@" >>"$LOG" 2>&1 || { tail -n 15 "$LOG" >&2; fail "$label failed."; }; }

step "Archiving Tabletop $VERSION ($BUILD) for macOS" \
  xcodebuild -project Tabletop.xcodeproj -scheme Tabletop -configuration Release \
    -destination 'generic/platform=macOS' -archivePath "$ARCHIVE" \
    CURRENT_PROJECT_VERSION="$BUILD" -allowProvisioningUpdates archive

OPTS=$OUT/mac-export-options.plist
if [ -n "${TABLETOP_NOTARY_PROFILE:-}" ]; then DEST=export; else DEST=upload; fi
cat >"$OPTS" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>developer-id</string>
  <key>destination</key><string>$DEST</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>$TEAM</string>
</dict></plist>
PLIST

if [ "$DEST" = upload ]; then
  step "Signing with Developer ID and sending to Apple's notary service" \
    xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$OPTS" \
      -exportPath "$EXPORT" -allowProvisioningUpdates
  echo "==> Waiting for Apple to notarise (usually a few minutes)"
  for i in $(seq 1 60); do
    if xcodebuild -exportNotarizedApp -archivePath "$ARCHIVE" -exportPath "$EXPORT" >>"$LOG" 2>&1; then break; fi
    [ "$i" = 60 ] && fail "Apple did not finish notarising within 30 minutes. Run this again later."
    sleep 30
  done
else
  step "Signing with Developer ID" \
    xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$OPTS" \
      -exportPath "$EXPORT" -allowProvisioningUpdates
  ditto -c -k --keepParent "$EXPORT/Tabletop.app" "$OUT/notarise.zip"
  step "Notarising with profile $TABLETOP_NOTARY_PROFILE" \
    xcrun notarytool submit "$OUT/notarise.zip" --keychain-profile "$TABLETOP_NOTARY_PROFILE" --wait
  step "Stapling the ticket" xcrun stapler staple "$EXPORT/Tabletop.app"
  rm -f "$OUT/notarise.zip"
fi

APP=$EXPORT/Tabletop.app
[ -d "$APP" ] || fail "$APP is missing after export."
step "Checking the signature" codesign --verify --deep --strict "$APP"
step "Checking the notarisation ticket" xcrun stapler validate "$APP"
spctl -a -vv "$APP" 2>&1 | tee -a "$LOG" | grep -q "Notarized Developer ID" || fail "Gatekeeper does not see a notarised Developer ID app."

ZIP=$OUT/Tabletop-$VERSION.zip
rm -f "$ZIP"; ditto -c -k --keepParent "$APP" "$ZIP"
echo "Done. $ZIP is notarised and opens on any Mac (macOS 15 or later)."
