#!/bin/bash
# Builds Tabletop (Release) from this checkout and puts it in /Applications, so Steff runs what was
# tested. Standing rule (Steff, 22 Dec 2026): after every release and every live sitting.
# Quits a running Tabletop first; the old copy goes to the Trash, not deleted.
set -euo pipefail
cd "$(dirname "$0")/.."

BUILD_DIR=build/install-mac
APP="$BUILD_DIR/Build/Products/Release/Tabletop.app"
LOG="$BUILD_DIR/install-mac.log"
mkdir -p "$BUILD_DIR"

echo "==> Building (Release)"
if ! xcodebuild -project Tabletop.xcodeproj -scheme Tabletop -configuration Release \
     -destination 'platform=macOS' -derivedDataPath "$BUILD_DIR" -allowProvisioningUpdates build >"$LOG" 2>&1; then
  tail -n 15 "$LOG" >&2; echo "ERROR: the build failed. Full log: $LOG" >&2; exit 1
fi
codesign --verify --deep --strict "$APP"

# Only the installed copy is quit; Debug copies run by other checks are left alone.
running() { pgrep -f "/Applications/Tabletop.app/Contents/MacOS/Tabletop"; }
if running >/dev/null; then
  echo "==> Quitting the installed Tabletop"
  kill -TERM $(running) || true
  for _ in $(seq 1 20); do running >/dev/null || break; sleep 0.5; done
  running >/dev/null && { echo "ERROR: Tabletop is still running. Quit it and run this again." >&2; exit 1; }
fi

if [ -d /Applications/Tabletop.app ]; then
  old=$(defaults read /Applications/Tabletop.app/Contents/Info.plist CFBundleShortVersionString 2>/dev/null || echo old)
  mv /Applications/Tabletop.app "$HOME/.Trash/Tabletop-$old-$(date +%Y%m%d-%H%M%S).app"
fi
ditto "$APP" /Applications/Tabletop.app
echo "Done. /Applications/Tabletop.app is version $(defaults read /Applications/Tabletop.app/Contents/Info.plist CFBundleShortVersionString), built from $(git rev-parse --short HEAD)."
