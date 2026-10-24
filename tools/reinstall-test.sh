#!/bin/bash
# Session Data Safety V1 – automated reinstall test (simulator, synthetic data only).
# Creates a temporary simulator, installs the Debug app, puts the synthetic fixtures (2 unfinished, 1 completed,
# 1 in the trash) into the app container and checks with SHA-256 that every session and trash file survives
# a reinstall and the first start unchanged. Three snapshots: before reinstall, after reinstall before start,
# after start. Exit code 0 = all identical, 1 = any difference or error. The simulator is deleted afterwards.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${1:-$ROOT/.build/xcode/Build/Products/Debug-iphonesimulator/FocusApp.app}"
FIX="$ROOT/Tests/FocusCoreTests/Fixtures/reinstall"
BID=de.mauricedehler.focusapp
WORK="$(mktemp -d)"
[ -d "$APP" ] || { echo "App nicht gefunden: $APP"; exit 1; }
RUNTIME=$(xcrun simctl list runtimes | grep -o 'com.apple.CoreSimulator.SimRuntime.iOS-[0-9-]*' | tail -1)
U=$(xcrun simctl create "Focus Reinstall-Test (temp)" com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro "$RUNTIME") || exit 1
cleanup() { xcrun simctl shutdown "$U" >/dev/null 2>&1; xcrun simctl delete "$U" >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT
xcrun simctl boot "$U" && xcrun simctl bootstatus "$U" -b >/dev/null
xcrun simctl install "$U" "$APP" && xcrun simctl launch "$U" $BID >/dev/null; sleep 4; xcrun simctl terminate "$U" $BID
data() { echo "$(xcrun simctl get_app_container "$U" $BID data)/Library/Application Support/FocusData"; }
D="$(data)"; mkdir -p "$D/sessions" "$D/trash"
cp "$FIX"/sessions/*.json "$D/sessions/"; cp "$FIX"/trash/*.json "$D/trash/"
snap() { (cd "$(data)" && find sessions trash -type f -name '*.json' -print0 | xargs -0 shasum -a 256 | sort -k2) > "$WORK/$1"; }
snap 1-before-reinstall
xcrun simctl install "$U" "$APP"; snap 2-after-install-before-start
xcrun simctl launch "$U" $BID >/dev/null; sleep 12; snap 3-after-start
fail=0
for s in 2-after-install-before-start 3-after-start; do
  if diff -q "$WORK/1-before-reinstall" "$WORK/$s" >/dev/null; then echo "OK   1 ↔ ${s}: $(wc -l < "$WORK/$s" | tr -d ' ') Dateien identisch"
  else echo "FEHLER 1 ↔ ${s}:"; diff "$WORK/1-before-reinstall" "$WORK/$s"; fail=1; fi
done
grep -c '"kind":"appStarted"' "$(data)/events.jsonl" >/dev/null 2>&1 && echo "OK   Ereignisprotokoll: App-Start erfasst" || { echo "FEHLER: kein App-Start im Ereignisprotokoll"; fail=1; }
exit $fail
