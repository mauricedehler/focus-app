# Timing-Architektur (Reaktionszeit-Tasks)

Stand: Phase 3 abgeschlossen · Datenformat v2 · gilt für `simpleReaction` und `goNoGo`.

> Ein Smartphone ist kein Labor-Reaktionszeitgerät. Ziel ist nicht, das zu verbergen, sondern
> Timing-Fehler **klein zu halten, zu messen, zu kennzeichnen und mitzuspeichern**.

## Begriffe — konsequent getrennt

| Art | Bedeutung | Beispiele (Feldnamen) |
|---|---|---|
| **geplant** | von der Software festgelegt | `trialStartMs`, `plannedStimulusOnsetMs` |
| **gemessen** | von einer Uhr abgelesen | `PresentationTiming.callbackMs`, `rawResponseTimestampsMs`, `responseTimestampMs` |
| **vom System vorhergesagt** | Angabe von iOS, keine Messung | `PresentationTiming.targetTimestampMs` |
| **geschätzt** | von uns abgeleitet, mit Methode | `PresentationTiming.estimatedDisplayMs` (+ `estimateMethod`), `estimatedStimulusOnsetMs/OffsetMs` |
| **abgeleitet** | berechnet aus obigen | `reactionTimeMs` = gemessene Antwort − **geschätzter** Onset; `estimatedOnsetErrorMs` = geschätzt − geplant |

Kein Feld behauptet einen gemessenen Pixel-/Photonen-Onset. (v1 hieß das Feld `actualStimulusOnsetMs` — irreführend, daher in v2 umbenannt.)

## Schichten

| Schicht | Datei | Aufgabe | Kennt Uhr? | Kennt UI? |
|---|---|---|---|---|
| Planung | `FocusCore/Runtime/TrialScheduler.swift` | Reproduzierbare Trial-Folge aus Seed | nein | nein |
| Logik | `FocusCore/Runtime/TrialStateMachine.swift` | Zustände, nächstes Ereignis, Antwortklassifikation, Scoring, Pausen | nein — bekommt Zeitstempel | nein |
| Zeitwerte | `FocusCore/Records/PresentationTiming.swift` | gemessen / vorhergesagt / geschätzt + Schätzregel | nein | nein |
| Zeitbasis | `FocusCore/Runtime/SessionClock.swift` | Host-Sekunden → Session-ms | ja | nein |
| Timing | `FocusUI/Runtime/DisplayLinkTrialRunner.swift` | Synchronisation mit der Bildwiederholung (`CADisplayLink`) | ja | nur über Protokoll |
| Darstellung | `FocusUI/Runtime/StimulusCanvasView.swift` | Reiz per Core-Animation-Layer, Touch-Zeitstempel | nein | ja |

## Zeitbasis

- Alle Trial-Zeiten: **Millisekunden seit Session-Start** (`SessionClock`, Ursprung = `CACurrentMediaTime()`).
- `CACurrentMediaTime`, `CADisplayLink.timestamp/targetTimestamp`, `UITouch.timestamp` und
  `ProcessInfo.systemUptime` teilen eine Basis — im Simulator gemessen: Offset ≈ 0,0001 ms.
- Monoton; **steht still, während das Gerät schläft**. Wanduhr (`Date`) nur für Lifecycle-Ereignisse.

## PresentationTiming — was pro Ein-/Ausblendung gespeichert wird

| Feld | Art | Technisch |
|---|---|---|
| `callbackMs` | gemessen | `CACurrentMediaTime()` im Display-Link-Callback, **unmittelbar vor** der Layer-Änderung |
| `targetTimestampMs` | vorhergesagt | `CADisplayLink.targetTimestamp` dieses Callbacks |
| `frameDurationMs` | vorhergesagt | `targetTimestamp − timestamp` (Nominal-Frame) |
| `callbackAfterTarget` | abgeleitet, explizit gespeichert | `callbackMs > targetTimestampMs` |
| `estimatedDisplayMs` | geschätzt | siehe Schätzregel |
| `estimateMethod` | Metadaten | welche Regel angewendet wurde |

### Schätzregel

| Fall | `estimateMethod` | `estimatedDisplayMs` |
|---|---|---|
| Callback vor/zum `targetTimestamp` | `targetTimestamp` | `targetTimestamp` |
| Callback **nach** `targetTimestamp` | `nextFrameAfterLateCallback` | erste Frame-Grenze nach dem Callback: `target + n × frame` |
| Callback danach, Frame-Dauer unbekannt | `lateCallbackUnadjusted` | `targetTimestamp` (vermutlich zu früh, gekennzeichnet) |
| Tests/Simulation | `simulated` | synthetisch |

Die Regel ist eine **Annahme** (Änderung erscheint frühestens mit dem nächsten Frame-Takt nach dem
Callback); Render-Server- und Display-Latenz sind darin nicht enthalten und nicht messbar.

## Display-Synchronisation

1. `CADisplayLink` (bevorzugt 120 Hz, min. 60 Hz) ruft pro Frame `frame(_:)` auf. Auf ProMotion-iPhones
   wirkt das nur mit `CADisableMinimumFrameDurationOnPhone = true` im Info.plist (`App/Info.plist`);
   ohne den Eintrag begrenzt iOS die App auf 60 Hz (auf dem iPhone 16 Pro gemessen, behoben in `fd93f90`).
2. Für jede anstehende Änderung wird zuerst das `PresentationTiming` gebildet.
3. Der Reiz wird in dem Frame sichtbar geschaltet, dessen **geschätzte** Anzeigezeit dem geplanten
   Onset am nächsten liegt (`estimatedDisplayMs ≥ planned − ½ Frame`) → Rasterfehler ±½ Frame.
4. Layer-Änderungen ohne implizite Animation (`CATransaction.setDisableActions`); keine SwiftUI-Animationen.
5. Fenster-Ende: geschlossen erst bei `now ≥ Deadline + 20 ms`, damit spät zugestellte Touches noch nach
   ihrem eigenen Zeitstempel gewertet werden. Noch später zugestellte Touches werden im Folgetrial als
   `beforeTrialStart` erkannt (Zeitstempel < Trial-Start), roh gespeichert, separat gezählt
   (`responsesBeforeTrialStartCount`) und **nicht** als vorzeitig gewertet.

## Scoring-Regeln ("Onset" = geschätzter Onset)

- Zeitstempel vor Trial-Start → `beforeTrialStart` (roh, separat gezählt)
- vor Darstellung oder < 100 ms nach Onset → **premature**
- erste Antwort in `[Onset + 100 ms, Onset + Fenster]` → gewertet, RT = Antwort − Onset
- weitere → **extra**; nach Fenster → **late**
- Ziel ohne Antwort bei Fensterende → **omission**; Nicht-Ziel mit/ohne Antwort → **commission / correct rejection**
- Pause während aktivem Trial oder nie dargestellt → **invalid** (Rohdaten bleiben)
- Kein Ausblenden gemeldet → `offsetPresentation = nil` (es wird **kein** Offset erfunden)

## Unterbrechungen

`pause()` invalidiert den aktiven Trial, pausiert den Display-Link; `resume()` startet einen neuen Trial.
Abbruch der Diagnose erfasst den aktiven Trial ebenfalls als invalid. Lücken während protokollierter
Unterbrechungen zählen in der Diagnose nicht als verpasste Frames.

## Timing-Diagnose (nur DEBUG)

*Home → Entwicklung → Timing-Diagnose* (`#if DEBUG && canImport(UIKit)`; im Release-Binary nachweislich
nicht enthalten). Nutzt denselben Pfad wie Drills; einziger Zusatz: optionaler `frameObserver` im Runner
(nur lesend, in Produktion `nil`). Rohdaten: `Application Support/FocusData/diagnostics/*.json`, Export per Teilen.

Kennzahlen: geschätzt − geplant (Median, Mittel, SD, IQR, Min/Max, p90/p95/p99; ±1 / >1 / >2 Frames),
vorhergesagt − geplant, Callback-Vorlauf, Anteil später Callbacks, Schätzmethoden, Frame-Intervalle,
beobachtete Rate, verpasste Frames, Callback-Latenz, Uhren-Drift, Host-Clock-Offset, Unterbrechungen.

### Befund Simulator (iPhone 18 Pro / `iPhone19,2`, iOS 27.0, 60 Hz) — *nicht* auf Geräte übertragbar

| | v1-Runner | v2-Runner |
|---|---|---|
| Callback nach `targetTimestamp` | 60/60 (unbemerkt) | 60/60, gekennzeichnet |
| Callback-Vorlauf Median | ≈ −0,5 ms | −0,52 ms |
| geschätzt − geplant Median / Bereich | (gespeichert als „actual“: 1,8 ms, ±8,3 ms) | 2,0 ms, −8,3 … +8,3 ms |
| vorhergesagt − geplant Median | — | −14,7 ms |

Interpretation: Im Simulator läuft der Callback systematisch kurz nach seinem `targetTimestamp`.
v1 speicherte die (vergangene) Vorhersage als „tatsächlich“ → ca. 1 Frame zu früh. v2 kennzeichnet das
und schätzt den nächsten Frame. Ob der Simulator echtes Geräteverhalten abbildet, ist **offen**.

### Befund iPhone 16 Pro (`iPhone17,1`, iOS 27.0, ProMotion) — 14.10.2026, Timing-Architektur v1

Debug-Build 0.1.0 (1), Energiesparmodus aus (außer D), Thermik durchgehend `nominal`, per USB verbunden
(lädt). Details: docs/DEVICE_VALIDATION.md, Skript-Ausgabe: docs/validation/2026-10-14-iphone16pro-analysis.txt.
„geschätzt − geplant“ = geschätzte Anzeigezeit des Frames minus geplanter Onset — **kein** Pixel-Onset.
Gilt nur für die 120-Hz-Klasse; die 60-Hz-Klasse ist offen. Pixel-Onset, Display-Scanout und isolierte
Touchscreen-Latenz wurden nicht gemessen (dafür wäre externe Hardware wie eine Fotodiode nötig);
Reaktionszeiten sind app-erfasste RTs.

| Lauf | Konfiguration | Rate | geschätzt − geplant Median / p99 / Bereich (ms) | > 1 Frame | späte Callbacks | verpasste Frames |
|---|---|---|---|---|---|---|
| A | 120 Trials Standard | 120,0 Hz | −0,27 / 3,91 / −4,16 … 3,93 | 0 | 0/120 | 1 / 20 319 |
| B | 120 Trials Standard | 120,0 Hz | 0,11 / 3,95 / −4,10 … 4,16 | 0 | 0/120 | 2 / 20 321 |
| C | 120 Trials Standard | 120,0 Hz | −0,13 / 3,94 / −4,16 … 4,04 | 0 | 0/120 | 2 / 20 320 |
| D | wie A, Energiesparmodus an | 60,0 Hz | −0,60 / 7,90 / −8,07 … 8,16 | 0 | 0/120 | 0 / 10 156 |
| E | 240 Trials, FP 150–350, Reiz 250, Fenster 900 | 120,0 Hz | −0,16 / 3,86 / −4,16 … 3,90 | 0 | 0/240 | 1 / 33 107 |
| F | 60 Trials, Hintergrund + Kontrollzentrum | 120,0 Hz | −0,33 / 3,89 / −4,04 … 3,91 | 0 | 0/59 | 0 (Pausen ausgenommen) |
| G | 60 Trials, Antippen | 120,0 Hz | −0,36 / 3,89 / −4,03 … 3,91 | 0 | 0/60 | 0 / 10 125 |

- Alle Onsets innerhalb ±½ Frame (Rasterfehler); Callback-Vorlauf vor `targetTimestamp` ≈ 9,25 ms
  (120 Hz) bzw. ≈ 17,6 ms (60 Hz), Minimum 8,87 ms → Schätzmethode durchgehend `targetTimestamp`.
- Verpasste Frames: bis auf einen (C, 151 s) alle in den ersten 0,4 s nach Start; keiner in Onset-Nähe.
- Host-Clock-Offset ≤ 0,0005 ms; Uhren-Drift (Wand − Session) −1,1 … −4,5 ms über 1,5–4,6 min.
- `maximumFramesPerSecond` meldet im Energiesparmodus weiterhin 120, tatsächlich liefen 60 Hz →
  gespeicherte `displayRefreshRateHz` ist die *maximale*, nicht die tatsächliche Rate; maßgeblich ist die
  pro Präsentation gespeicherte Frame-Dauer (wird von Metriken/Datenqualität bereits verwendet).

## Ausstehend: Messungen auf echten iPhones

Stand 14.10.2026: Zeilen 2–6 für die **120-Hz-Klasse** (iPhone 16 Pro) erledigt, siehe Befund oben.
Die **60-Hz-Klasse** (Zeile 1 und 4–6 auf einem 60-Hz-Gerät) ist weiterhin **offen**.

Simulator-Werte sind nur Software-Debugging. Vor Stable Response mit echten Probanden sind nötig:

| # | Gerät / Modus | Lauf | Warum |
|---|---|---|---|
| 1 | iPhone mit **60 Hz** (Nicht-Pro), Low-Power aus | 3 × 120 Trials, Standardkonfiguration | Basisverhalten ohne variable Bildrate |
| 2 | iPhone **Pro / ProMotion 120 Hz** | 3 × 120 Trials | Rate, Frame-Dauer-Wechsel, Anteil später Callbacks bei 8,3-ms-Frames |
| 3 | Pro-Gerät mit **Low-Power-Modus an** (Rate auf 60 Hz begrenzt) | 1 × 120 Trials | Verhalten bei vom System gedrosselter Rate |
| 4 | beide Geräte, **kurze Foreperiods** (Min 150 / Max 350 ms, Reiz 250, Fenster 900 — wie Continuous Shapes) | 1 × 240 Trials | dichte Taktung wie im echten Drill, Main-Thread-Last |
| 5 | beide Geräte, **Unterbrechung** (Home, Kontrollzentrum, Anruf-Banner) | 1 × 60 Trials | Pause/Resume-Pfad, keine falschen Frame-Drops |
| 6 | beide Geräte, **mit Antippen** im Takt | 1 × 60 Trials | Touch-Pfad, `beforeTrialStart`/`late`, Plausibilität der RTs |
| 7 | optional, später: **Fotodiode** am Bildschirm | – | einzige Möglichkeit, echte Pixel-Latenz zu messen |

Entscheidende Ergebnisse (je Gerät/Modus dokumentieren):

1. **Anteil `callbackAfterTarget`** — nahe 0 % → `targetTimestamp` ist auf dem Gerät eine brauchbare Vorhersage;
   hoher Anteil → Schätzregel trägt die Last, Bedeutung der Werte entsprechend vorsichtig formulieren.
2. **Callback-Vorlauf (Median, Min)** — wie viel Spielraum der Callback vor dem Frame hat; negativ = Problem.
3. **geschätzt − geplant**: p95/p99 und Anzahl **> 1 Frame** — Ziel: |Fehler| ≤ ½ Frame für ≥ 99 %,
   0 Fälle > 2 Frames. Ausreißer müssen mit verpassten Frames erklärbar sein.
4. **beobachtete Rate und Frame-Intervall-SD** — bei 120 Hz: hält das System die Rate während des Laufs?
5. **verpasste Frames** pro 1 000 Frames (ohne Unterbrechungen) — Ziel: ≈ 0.
6. **Callback-Latenz p99** — Main-Thread-Engpässe.
7. **Host-Clock-Offset** ≈ 0 auf dem Gerät (gemeinsame Zeitbasis bestätigen).
8. **Uhren-Drift** über ≥ 5 min plausibel (|Drift| im Bereich weniger ms).
9. Mit Antippen: keine gewerteten Antworten < 100 ms, `beforeTrialStart` nur in seltenen Ausnahmen.

Erst wenn 1–6 auf mindestens einem 60-Hz- und einem 120-Hz-Gerät dokumentiert sind, sollten RT-Werte
als belastbar (innerhalb der genannten Grenzen) gelten. Absolute RTs bleiben geräteabhängig; Vergleiche
primär innerhalb einer Person und eines Geräts.

## Erwartete Fehlerquellen

| Quelle | Größenordnung | Behandlung |
|---|---|---|
| Frame-Raster | ≤ ½ Frame | in `estimatedOnsetErrorMs` sichtbar |
| `targetTimestamp` ist Vorhersage; Callback evtl. danach | ≥ 1 Frame | `callbackAfterTarget`, Schätzregel, Methode gespeichert |
| Render-Server/Display-Pipeline | geräteabhängig, unbekannt | nicht messbar ohne Fotodiode → dokumentiert |
| verpasste Frames (Last, Thermik, Low-Power) | ≥ 1 Frame | Frame-Samples, Kategorien >1/>2 Frames |
| variable Bildrate (ProMotion) | Frame-Dauer variiert | Frame-Dauer pro Callback gespeichert |
| Touchscreen-Abtastung/-Latenz | geräteabhängig, ms-Bereich | `UITouch.timestamp`; Restlatenz nicht korrigierbar |
| verspätete Event-Zustellung | ms | Zeitstempel-basierte Wertung, Grace 20 ms, `beforeTrialStart` |
| Gerät schläft | Uptime pausiert | Lifecycle-Unterbrechung, Trials invalid |
| Energiesparmodus | Bildrate auf 60 Hz gedrosselt (gemessen) | Frame-Dauer pro Präsentation, `lowPowerMode` im Environment |
| Geräteunterschiede | systematisch | Modell (bzw. `SIMULATOR_MODEL_IDENTIFIER`), `isSimulator`, Bildrate gespeichert |
