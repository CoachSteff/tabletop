#!/bin/bash
# Archives Tabletop for iOS and macOS and exports both for App Store Connect (B-041).
# Without flags it only builds and signs, to prove the builds are ready. With --upload it sends
# both to App Store Connect, where they appear in TestFlight; that needs the app record there.
# Uploads go through the Apple account signed in to Xcode. Build numbers are a timestamp, so
# every upload is higher than the last.
# Run from anywhere: bash scripts/release-app-store.sh [--upload] [ios|mac]
set -euo pipefail
cd "$(dirname "$0")/.."

TEAM=D285U6J897
OUT=build/release
LOG=$OUT/release-app-store.log
DEST=export; PLATFORMS="ios mac"
for a in "$@"; do case $a in --upload) DEST=upload ;; ios|mac) PLATFORMS=$a ;; *) echo "Unknown option $a" >&2; exit 2 ;; esac; done
VERSION=$(sed -n 's/.*MARKETING_VERSION = \(.*\);/\1/p' Tabletop.xcodeproj/project.pbxproj | head -1)
BUILD=$(date +%Y%m%d%H%M)
mkdir -p "$OUT"; : >"$LOG"

fail() { echo "ERROR: $*" >&2; echo "Full log: $LOG" >&2; exit 1; }
step() {
  local label=$1; shift; echo "==> $label"
  if ! "$@" >>"$LOG" 2>&1; then
    tail -n 15 "$LOG" >&2
    grep -qiE 'No suitable application records|app record|Cannot determine the Apple ID' "$LOG" &&
      fail "App Store Connect has no app for be.csworkx.tabletop yet. Create it there first (B-042)."
    fail "$label failed."
  fi
}

OPTS=$OUT/app-store-export-options.plist
cat >"$OPTS" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>$DEST</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>$TEAM</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict></plist>
PLIST

for p in $PLATFORMS; do
  case $p in ios) DESTINATION='generic/platform=iOS' ;; mac) DESTINATION='generic/platform=macOS' ;; esac
  ARCHIVE=$OUT/Tabletop-$p.xcarchive; EXPORT=$OUT/app-store-$p
  rm -rf "$ARCHIVE" "$EXPORT"
  step "Archiving Tabletop $VERSION ($BUILD) for $p" \
    xcodebuild -project Tabletop.xcodeproj -scheme Tabletop -configuration Release \
      -destination "$DESTINATION" -archivePath "$ARCHIVE" \
      CURRENT_PROJECT_VERSION="$BUILD" -allowProvisioningUpdates archive
  if [ "$DEST" = upload ]; then label="Uploading $p to App Store Connect"; else label="Signing $p for the App Store"; fi
  step "$label" xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$OPTS" \
    -exportPath "$EXPORT" -allowProvisioningUpdates
done

if [ "$DEST" = upload ]; then
  echo "Done. Version $VERSION ($BUILD) is uploaded; it shows in TestFlight after Apple processes it (10-30 minutes)."
else
  echo "Done. Version $VERSION ($BUILD) is built and signed for the App Store in $OUT. Add --upload to send it."
fi
