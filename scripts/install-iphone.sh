#!/bin/bash
# Builds Tabletop and puts it on Steff's iPhone (B-011). Signed by the CS Workx (BE) team
# (B-039); the development profile lasts a year. Xcode registers a new device with the team.
# Run from anywhere: bash scripts/install-iphone.sh [UDID]
# Without a UDID it takes the first connected iPhone. Build output goes to build/ (git-ignored).
set -euo pipefail
cd "$(dirname "$0")/.."

BUNDLE_ID=be.csworkx.tabletop
BUILD_DIR=build
APP="$BUILD_DIR/Build/Products/Debug-iphoneos/Tabletop.app"
LOG="$BUILD_DIR/install-iphone.log"
mkdir -p "$BUILD_DIR"

fail() { echo "ERROR: $*" >&2; [ -s "$LOG" ] && echo "Full log: $LOG" >&2; exit 1; }

# Turns a log full of Xcode or devicectl noise into one plain sentence, or nothing.
explain() {
  local log=$1
  if grep -qiE 'device is (passcode[- ])?locked|needs to be unlocked|DeviceLocked|is locked|could not be, unlocked|Description = Locked' "$log"; then
    echo "Your iPhone is locked. Unlock it, keep it awake, and run this again."
  elif grep -qiE 'MismatchedApplicationIdentifierEntitlement' "$log"; then
    echo "The Tabletop on the iPhone was signed by another team. Delete Tabletop from the iPhone (touch and hold its icon, Remove App), then run this again. Your backlogs are safe on GitHub; paste your token once more afterwards."
  elif grep -qiE 'developer mode' "$log"; then
    echo "Developer Mode is off. On the iPhone: Settings > Privacy & Security > Developer Mode, turn it on, restart, and run this again."
  elif grep -qiE 'not been explicitly trusted|untrusted developer|invalid code signature' "$log"; then
    echo "The iPhone does not trust your developer certificate yet. On the iPhone: Settings > General > VPN & Device Management, tap your Apple ID and choose Trust. Then run this again."
  elif grep -qiE 'not paired|pairing|trust this computer|InvalidHostID' "$log"; then
    echo "The iPhone does not trust this Mac. Connect it with a cable, unlock it, tap Trust on the iPhone, and run this again."
  elif grep -qiE 'provisioning profile|No profiles for|expired|No Account for Team|Signing for .* requires|certificate' "$log"; then
    echo "Signing failed: the profile or certificate is missing or expired. Open Xcode > Settings > Accounts, make sure your Apple ID is signed in, then run this again."
  fi
}

# Run a step quietly into the log; on failure print the plain hint (or the tail of the log).
step() {
  local label=$1; shift
  echo "==> $label"
  if ! "$@" >"$LOG" 2>&1; then
    local hint
    hint=$(explain "$LOG")
    [ -n "$hint" ] || { tail -n 15 "$LOG" >&2; hint="$label failed."; }
    fail "$hint"
  fi
}

# Find the iPhone. devicectl lists every paired device; a reachable one has a transport.
DEVICES_JSON="$BUILD_DIR/devices.json"
xcrun devicectl list devices --json-output "$DEVICES_JSON" >/dev/null 2>&1 || fail "Could not ask Xcode for the list of devices."
read -r UDID NAME DEVMODE < <(python3 - "$DEVICES_JSON" "${1:-}" <<'PY'
import json, sys
wanted = sys.argv[2]
for d in json.load(open(sys.argv[1]))["result"]["devices"]:
    h, c = d["hardwareProperties"], d["connectionProperties"]
    if h.get("reality") != "physical" or h.get("deviceType") != "iPhone" or not c.get("transportType"):
        continue
    if wanted and wanted not in (h.get("udid"), d["identifier"]):
        continue
    name = d["deviceProperties"]["name"].replace(" ", "_")
    print(h["udid"], name, d["deviceProperties"].get("developerModeStatus", "unknown"))
    break
else:
    print("none none none")
PY
)

if [ "$UDID" = none ]; then
  fail "No iPhone found. Connect it with a cable (or put it on the same Wi-Fi), unlock it, and run this again.${1:+ (Looked for $1.)}"
fi
echo "==> iPhone: ${NAME//_/ } ($UDID)"
if [ "$DEVMODE" = disabled ]; then
  echo "developer mode disabled" >"$LOG"
  fail "$(explain "$LOG")"
fi

step "Building (Debug, signed by CS Workx (BE))" \
  xcodebuild -project Tabletop.xcodeproj -scheme Tabletop -configuration Debug \
    -destination "id=$UDID" -derivedDataPath "$BUILD_DIR" -allowProvisioningUpdates -allowProvisioningDeviceRegistration build
[ -d "$APP" ] || fail "The build finished but $APP is missing."

step "Installing on the iPhone" xcrun devicectl device install app --device "$UDID" "$APP"
step "Opening Tabletop" xcrun devicectl device process launch --terminate-existing --device "$UDID" "$BUNDLE_ID"

echo "Done. Tabletop is on the iPhone and open. The signature lasts a year."
