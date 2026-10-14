# Timing-Architektur (Reaktionszeit-Tasks)

Stand: Phase 2 Foundation · gilt für `simpleReaction` und `goNoGo`.

> Ein Smartphone ist kein Labor-Reaktionszeitgerät. Ziel ist nicht, das zu verbergen, sondern
> Timing-Fehler **klein zu halten, zu messen und mitzuspeichern**.

## Schichten

| Schicht | Datei | Aufgabe | Kennt Uhr? | Kennt UI? |
|---|---|---|---|---|
| Planung | `FocusCore/Runtime/TrialScheduler.swift` | Reproduzierbare Trial-Folge aus Seed (Übung + Blöcke, Zielanteil, Foreperiods) | nein | nein |
| Logik | `FocusCore/Runtime/TrialStateMachine.swift` | Zustände, nächstes Ereignis, Antwortklassifikation, Scoring, Pausen | nein — bekommt Zeitstempel | nein |
| Zeitbasis | `FocusCore/Runtime/SessionClock.swift` | Host-Sekunden → Session-Millisekunden | ja | nein |
| Timing | `FocusUI/Runtime/DisplayLinkTrialRunner.swift` | Synchronisiert Logik mit der Bildwiederholung (`CADisplayLink`) | ja | nur über Protokoll |
| Darstellung | `FocusUI/Runtime/StimulusCanvasView.swift` | Zeichnet Reiz per Core-Animation-Layer, meldet Touch-Zeitstempel | nein | ja |

Die Logik ist komplett ohne Uhr testbar (`RuntimeTests.swift` simuliert Sessions deterministisch).

## Zeitbasis

- Alle Trial-Zeiten sind **Millisekunden seit Session-Start** (`SessionClock`).
- Host-Zeit = Systemuptime in Sekunden. Dieselbe Basis haben `CACurrentMediaTime()`,
  `CADisplayLink.timestamp/targetTimestamp` und `UITouch.timestamp` → direkt vergleichbar.
- Monoton: unabhängig von Uhrzeit-/Zeitzonenänderungen. **Steht still, während das Gerät schläft.**
- Wanduhrzeit (`Date`) wird nur für Lifecycle-Ereignisse gespeichert, nie für Reaktionszeiten.
- `SessionRecord.timingClock` dokumentiert die Quelle (`machAbsoluteTime` bzw. `simulated` in Tests).

## Welche Zeitstempel was bedeuten

| Feld (`TrialRecord`) | Bedeutung | Quelle |
|---|---|---|
| `trialStartMs` | Logischer Trial-Beginn = Ende des vorherigen Trials (Fenster-Ende bzw. Antwort) | Zustandsmaschine (Deadline, nicht Frame-Zeit → kein Drift durch Frame-Jitter) |
| `plannedStimulusOnsetMs` | **Geplanter Onset** = `trialStartMs + foreperiod` (Foreperiod aus Seed, gleichverteilt, ganze ms) | Zustandsmaschine |
| `actualStimulusOnsetMs` | **Tatsächliche Darstellung (Schätzung)** = `CADisplayLink.targetTimestamp` des Frames, in dem der Reiz-Layer sichtbar geschaltet wurde | Runner |
| `actualStimulusOffsetMs` | `targetTimestamp` des Frames, in dem der Reiz ausgeblendet wurde (bzw. Trial-Ende) | Runner |
| `rawResponseTimestampsMs` | Alle Touch-Downs: `UITouch.timestamp` (Zeitpunkt des Hardware-Ereignisses, nicht der Zustellung) | Canvas → Runner |
| `responseTimestampMs` | Erste Antwort im gültigen Fenster | Zustandsmaschine |
| `reactionTimeMs` | `responseTimestampMs − actualStimulusOnsetMs` (nie gegen den geplanten Onset) | `TrialRecord` |

`onsetErrorMs = actual − planned` wird pro Trial abgeleitet und in `TimingQuality`
(Mittel, p95, Max, Anteil > 1 Frame) zusammengefasst.

## Display-Synchronisation

1. `CADisplayLink` (bevorzugt 120 Hz, min. 60 Hz) ruft pro Frame `frame(_:)` auf.
2. `targetTimestamp` = vom System **vorhergesagter** Anzeigezeitpunkt des Frames, der gerade vorbereitet wird.
3. Der Reiz wird in dem Frame sichtbar geschaltet, dessen `targetTimestamp` dem geplanten Onset am
   nächsten liegt (`targetTimestamp ≥ planned − ½ Frame`). Fehler dadurch: max. ±½ Frame
   (±4,2 ms bei 120 Hz, ±8,3 ms bei 60 Hz), zusätzlich zu den unten genannten Quellen.
4. Änderungen am `CAShapeLayer` laufen ohne implizite Animation (`CATransaction.setDisableActions`).
   **SwiftUI-Animationen werden für Reize nicht verwendet** — sie haben keinen definierten Onset.
5. Fenster-Ende: geschlossen wird erst bei `now ≥ Deadline + 20 ms` (`closeGraceMs`), damit
   Touches, die vor der Deadline passierten, aber später zugestellt werden, noch nach ihrem
   eigenen Zeitstempel gewertet werden. Die Wertung selbst nutzt nur Zeitstempel, nie den Schließzeitpunkt.

## Scoring-Regeln

- Antwort vor Darstellung oder < `anticipationThresholdMs` (100 ms) nach Onset → **premature** (gezählt, nicht gewertet)
- Erste Antwort in `[Onset + 100 ms, Onset + responseWindowMs]` → gewertete Antwort
- Weitere Antworten → **extra**; nach Fensterende → **late** (beide gezählt, roh gespeichert)
- Ziel ohne gewertete Antwort bei Fensterende → **omission** (Timeout)
- Nicht-Ziel mit Antwort → **commission**, ohne → **correct rejection**
- `simpleReaction`: Antwort beendet den Trial, nächste Foreperiod startet ab Antwortzeitpunkt
- `goNoGo`: feste Taktung — Reiz 250 ms, Fenster 900 ms ab Onset, unabhängig von Antworten

## Unterbrechungen / Hintergrund

- `pause()` (z. B. bei `scenePhase != .active`): aktiver Trial wird **invalid** (Rohdaten bleiben),
  keine neuen Trials bis `resume()`. Nach `resume()` beginnt ein neuer Trial.
- Session-seitig wird die Unterbrechung im `SessionLifecycle` (Wanduhr + Session-ms) protokolliert.
- Invalide Trials sind in allen Metriken ausgeschlossen, werden aber gezählt.

## Erwartete Fehlerquellen

| Quelle | Größenordnung | Behandlung |
|---|---|---|
| Frame-Quantisierung des Onsets | ≤ ½ Frame | gemessen als `onsetErrorMs` |
| `targetTimestamp` ist Vorhersage, kein Photon-Messwert; Compositor/Display-Pipeline | einige ms, geräteabhängig | nicht messbar ohne Fotodiode → dokumentiert |
| Verpasster Frame (Main-Thread-Last, Thermik, Low-Power-Mode) | +1 Frame oder mehr | sichtbar in `onsetsLaterThanOneFrame` / p95 / Max |
| ProMotion/variable Bildrate (Gerät senkt Rate) | Frame-Dauer variiert | Frame-Dauer pro Callback aus `targetTimestamp − timestamp` |
| Touchscreen-Abtastung und -Latenz | geräteabhängig, typ. einige ms bis >10 ms | `UITouch.timestamp` statt Zustellzeit; Restlatenz nicht korrigierbar |
| Unterschiede zwischen Geräten | systematisch | Gerätemodell + Bildrate pro Session gespeichert; Vergleiche primär innerhalb einer Person/eines Geräts |
| Gerät schläft während Session | Uptime pausiert | Session wird über Lifecycle unterbrochen; Trials invalid |

## Grenzen (bewusst)

- Keine Labor-Genauigkeit; absolute RTs sind zwischen Geräten nur eingeschränkt vergleichbar.
- Keine Fotodioden-Kalibrierung; Display-Latenz bleibt eine unbekannte Konstante je Gerät.
- Runner und Canvas sind kompiliert, aber noch **nicht auf echter Hardware vermessen** —
  das ist Teil der nächsten Phase (Timing-Diagnose-Screen + Messung von `onsetErrorMs`).
