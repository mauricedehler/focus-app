#!/usr/bin/env python3
"""Summarize exported timing-diagnostic runs (FocusData/diagnostics/*.json) and compare them.

Usage:  python3 -I tools/analyze_timing_runs.py run1.json run2.json ...

Reports per run: device, iOS, build, timing-architecture version, Low Power Mode, thermal state,
refresh behavior, ESTIMATED − PLANNED onset error distribution, frame categories, late callbacks,
dropped frames, interruptions and clock checks — then a run-to-run consistency table.

"Estimated" onset is the app's best estimate of the display time of the frame that contained the
stimulus change (see docs/TIMING.md). It is NOT a measured pixel onset.
"""
import json
import statistics as st
import sys
from datetime import datetime

TOL = 1e-6


def pct(xs, p):
    s = sorted(xs)
    h = (len(s) - 1) * p
    lo = int(h)
    hi = min(lo + 1, len(s) - 1)
    return s[lo] + (h - lo) * (s[hi] - s[lo])


def dist(xs):
    if not xs:
        return None
    return {
        "n": len(xs), "median": pct(xs, .5), "mean": st.mean(xs),
        "sd": st.stdev(xs) if len(xs) > 1 else None, "iqr": pct(xs, .75) - pct(xs, .25),
        "min": min(xs), "max": max(xs), "p90": pct(xs, .9), "p95": pct(xs, .95), "p99": pct(xs, .99),
    }


def fmt(d, key, digits=2):
    v = d.get(key) if d else None
    return "–" if v is None else f"{v:.{digits}f}"


def parse_date(s):
    return datetime.fromisoformat(s.replace("Z", "+00:00"))


def analyze(path):
    r = json.load(open(path))
    trials = r["trials"]
    pres = [(t["plannedStimulusOnsetMs"], t["onsetPresentation"]) for t in trials if t.get("onsetPresentation")]
    err = [p["estimatedDisplayMs"] - planned for planned, p in pres]
    pred = [p["targetTimestampMs"] - planned for planned, p in pres]
    lead = [p["targetTimestampMs"] - p["callbackMs"] for _, p in pres]

    pauses, start = [], None
    for e in r["events"]:
        if e["kind"] == "interruptionBegan":
            start = e["sessionMs"]
        elif e["kind"] == "interruptionEnded" and start is not None:
            pauses.append((start, e["sessionMs"]))
            start = None
    if start is not None:
        pauses.append((start, float("inf")))

    frames = sorted(r["frames"], key=lambda f: f["index"])
    intervals, dropped, gaps = [], 0, 0
    for a, b in zip(frames, frames[1:]):
        if b["index"] != a["index"] + 1:
            continue
        if any(s <= b["timestampMs"] and a["timestampMs"] <= e for s, e in pauses):
            continue
        iv = b["timestampMs"] - a["timestampMs"]
        intervals.append(iv)
        nominal = a["targetTimestampMs"] - a["timestampMs"]
        if nominal > 0 and iv > 1.5 * nominal:
            gaps += 1
            dropped += round(iv / nominal) - 1
    frame = pct(intervals, .5) if intervals else None

    drift = None
    if r.get("clockEnd"):
        mono = r["clockEnd"]["sessionMs"] - r["clockStart"]["sessionMs"]
        wall = (parse_date(r["clockEnd"]["wallClock"]) - parse_date(r["clockStart"]["wallClock"])).total_seconds() * 1000
        drift = wall - mono

    env = r.get("environment") or {}
    return {
        "file": path.split("/")[-1], "model": r["device"]["model"], "os": r["device"]["osVersion"],
        "simulator": r.get("isSimulator"), "maxFPS": r.get("maximumFramesPerSecond"),
        "build": env.get("buildConfiguration"), "timingVersion": env.get("timingArchitectureVersion"),
        "lowPower": (env.get("lowPowerModeAtStart"), env.get("lowPowerModeAtEnd")),
        "thermal": (env.get("thermalStateAtStart"), env.get("thermalStateAtEnd")),
        "config": r["configuration"], "trials": len(trials), "presented": len(pres),
        "invalid": sum(t["outcome"] == "invalid" for t in trials),
        "responses": sum(len(t["rawResponseTimestampsMs"]) for t in trials),
        "err": dist(err), "pred": dist(pred), "lead": dist(lead),
        "late": sum(p["callbackAfterTarget"] for _, p in pres),
        "frame": frame, "hz": 1000 / frame if frame else None, "interval": dist(intervals),
        "within1": sum(abs(e) <= frame + TOL for e in err) if frame else None,
        "gt1": sum(e > frame + TOL for e in err) if frame else None,
        "gt2": sum(e > 2 * frame + TOL for e in err) if frame else None,
        "dropped": dropped, "gaps": gaps, "frames": len(frames),
        "interruptions": sum(e["kind"] == "interruptionBegan" for e in r["events"]),
        "drift": drift, "hostOffset": r.get("hostClockOffsetMs"),
    }


def main(paths):
    runs = [analyze(p) for p in paths]
    for a in runs:
        print(f"\n=== {a['file']}")
        print(f"device {a['model']} · iOS {a['os']} · simulator {a['simulator']} · max FPS {a['maxFPS']}")
        print(f"build {a['build']} · timing v{a['timingVersion']} · Low Power {a['lowPower']} · thermal {a['thermal']}")
        c = a["config"]
        print(f"config trials {c['trialCount']} · foreperiod {c['minForeperiodMs']:.0f}–{c['maxForeperiodMs']:.0f} ms "
              f"· stimulus {c['stimulusDurationMs']:.0f} · window {c['responseWindowMs']:.0f} · seed {c['seed']}")
        print(f"trials {a['trials']} · presented {a['presented']} · invalid {a['invalid']} · touches {a['responses']} "
              f"· interruptions {a['interruptions']}")
        e = a["err"]
        print("estimated − planned (ms): " + " · ".join(f"{k} {fmt(e, k)}" for k in
              ["median", "mean", "sd", "iqr", "min", "max", "p90", "p95", "p99"]))
        print(f"predicted − planned median {fmt(a['pred'], 'median')} · callback lead median {fmt(a['lead'], 'median')} "
              f"min {fmt(a['lead'], 'min')} · late callbacks {a['late']}/{a['presented']}")
        print(f"observed {fmt(a, 'hz', 1)} Hz · frame interval SD {fmt(a['interval'], 'sd', 3)} p99 {fmt(a['interval'], 'p99')} "
              f"max {fmt(a['interval'], 'max')} · dropped {a['dropped']} in {a['gaps']} gaps / {a['frames']} frames")
        print(f"±1 frame {a['within1']} · >1 frame {a['gt1']} · >2 frames {a['gt2']}")
        print(f"clock drift (wall − session) {fmt(a, 'drift', 3)} ms · host clock offset {fmt(a, 'hostOffset', 5)} ms")

    if len(runs) > 1:
        print("\n=== run-to-run consistency")
        print(f"{'file':42} {'Hz':>6} {'med':>6} {'p95':>6} {'p99':>6} {'max':>6} {'>1f':>4} {'late%':>6} {'drop':>5}")
        for a in runs:
            late = 100 * a["late"] / a["presented"] if a["presented"] else 0
            print(f"{a['file'][:42]:42} {fmt(a, 'hz', 1):>6} {fmt(a['err'], 'median'):>6} {fmt(a['err'], 'p95'):>6} "
                  f"{fmt(a['err'], 'p99'):>6} {fmt(a['err'], 'max'):>6} {str(a['gt1']):>4} {late:6.1f} {a['dropped']:>5}")
        meds = [a["err"]["median"] for a in runs if a["err"]]
        if len(meds) > 1:
            print(f"median onset error across runs: range {min(meds):.2f}…{max(meds):.2f} ms, SD {st.stdev(meds):.3f} ms")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
