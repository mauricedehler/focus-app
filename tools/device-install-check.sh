#!/bin/bash
# Session Data Safety V1 – install check on a real iPhone with three snapshots of the whole app data container:
#   1 before installation · 2 after installation, before the first start · 3 after the first start.
# If snapshot 1 fails, nothing is installed. Nothing on the device is changed except installing and starting the app.
# Results (snapshots and SHA-256 lists) go to validation-data/ (git-ignored – never commit raw data).
# Usage: tools/device-install-check.sh <device-udid> [path/to/FocusApp.app]
set -u
DEV="${1:?Geräte-UDID angeben}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${2:-$ROOT/.build/xcode-device/Build/Products/Debug-iphoneos/FocusApp.app}"
BID=de.mauricedehler.focusapp
OUT="$ROOT/validation-data/install-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"
# Relevant folders: all app data (sessions, trash, event log, profile, diagnostics) and the preferences. System-owned
# folders (SplashBoard snapshots, caches) are not copied – iOS may lock them and they hold no user data.
RELEVANT=("Library/Application Support" "Library/Preferences")
snap() {  # $1 = name; every relevant folder must be copied, otherwise the snapshot counts as failed
  mkdir -p "$OUT/$1"
  : > "$OUT/$1.log"
  for src in "${RELEVANT[@]}"; do
    mkdir -p "$OUT/$1/$src"
    xcrun devicectl device copy from --device "$DEV" --domain-type appDataContainer --domain-identifier $BID \
      --source "$src" --destination "$OUT/$1/$src" >>"$OUT/$1.log" 2>&1 || return 1
  done
  [ "$(find "$OUT/$1/Library/Application Support" -type f | wc -l | tr -d ' ')" -gt 0 ] || return 1
  (cd "$OUT/$1" && find . -type f -print0 | xargs -0 shasum -a 256 | sort -k2) > "$OUT/$1.sha"
  echo "$(date +%H:%M:%S) Snapshot $1: $(wc -l < "$OUT/$1.sha" | tr -d ' ') Dateien"
}
snap 1-before-install || { echo "Snapshot 1 fehlgeschlagen – KEINE Installation. iPhone per USB verbinden, entsperren und während der Prüfung entsperrt lassen (App-Dateien sind nur im entsperrten Zustand lesbar):"; tail -3 "$OUT/1-before-install.log"; exit 2; }
xcrun devicectl device install app --device "$DEV" "$APP" 2>&1 | grep -iE "installed|error" || { echo "Installation fehlgeschlagen"; exit 3; }
snap 2-after-install || echo "WARNUNG: Snapshot 2 fehlgeschlagen"
xcrun devicectl device process launch --device "$DEV" $BID 2>&1 | grep -iE "launched|error"
sleep 10
snap 3-after-start || echo "WARNUNG: Snapshot 3 fehlgeschlagen"
python3 - "$OUT" <<'PY'
import sys,os
out=sys.argv[1]
def load(n):
    p=f"{out}/{n}.sha"
    if not os.path.exists(p): return None
    return {l.split("  ",1)[1].strip(): l.split("  ",1)[0] for l in open(p) if "  " in l}
def group(path):
    if "/FocusData/sessions/" in path: return "Sessions"
    if "/FocusData/trash/" in path: return "Papierkorb"
    if path.endswith("/FocusData/events.jsonl"): return "Ereignisprotokoll"
    if "/FocusData/" in path or "/FocusDebug/" in path: return "Profil/Diagnose"
    if "/Library/Preferences/" in path: return "Einstellungen"
    return "System (Caches, Startbildschirm – erwartbar)"
snaps=[("1-before-install","2-after-install"),("2-after-install","3-after-start")]
bad=False
for a_n,b_n in snaps:
    a,b=load(a_n),load(b_n)
    print(f"\n== {a_n} ↔ {b_n}")
    if a is None or b is None: print("   nicht vergleichbar (Snapshot fehlt)"); bad=True; continue
    groups={}
    for k in set(a)|set(b):
        g=group(k); st="identisch" if a.get(k)==b.get(k) else ("fehlt" if k not in b else ("neu" if k not in a else "geändert"))
        groups.setdefault(g,{}).setdefault(st,[]).append(k)
    for g,sts in sorted(groups.items()):
        print(f"   {g}: "+", ".join(f"{len(v)} {s}" for s,v in sorted(sts.items())))
        if g in ("Sessions","Papierkorb","Profil/Diagnose") and any(s in sts for s in ("fehlt","geändert")):
            bad=True
            for s in ("fehlt","geändert"):
                for k in sts.get(s,[]): print(f"      !! {s}: {k}")
print("\nERGEBNIS:", "ABWEICHUNG bei Nutzerdaten – bitte prüfen" if bad else "alle Session-, Papierkorb- und Profildateien unverändert")
sys.exit(1 if bad else 0)
PY
rc=$?
echo "Ablage: $OUT"
exit $rc
