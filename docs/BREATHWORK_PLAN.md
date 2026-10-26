# BREATH-001 – Physiological Sigh: Implementierungsplan

Status: **Entwurf zur Freigabe** (noch nichts umgesetzt). Basis: Commit `ddefaef` (Breathwork-Tab + Katalog).

## 1. Leitlinie: kein Parallel-System

Der Physiologische Seufzer wird ein **normaler Drill** in der bestehenden Drill-Architektur, genau wie der jüngste
Drill „Unendlicher Daumen-Kreis“ (`SmoothPursuit`, Vorlage für Aufbau und Dateischnitt). Er erscheint nur im
Breathwork-Tab statt im Training-Tab.

| Baustein | Wiederverwendet | Neu für Breathwork |
|---|---|---|
| Definition | `DrillDefinition`, `DrillCatalog.all`, `DrillRegistry`, Validierung | Paradigma `.pacedBreathing`, Kategorie `.breathRegulation`, `DrillCatalog.breathworkDrillIds` |
| Modi/Konfiguration | Muster `PursuitMode` / `PursuitModeConfiguration` | `BreathMode { quickReset, dailyRegulation }`, `BreathPattern` (versioniert) |
| Zeitbasis | `SessionClock`, `PausableTimeline`, CADisplayLink-Controller-Muster | `BreathSessionEngine` (uhrfrei, testbar) |
| Atemkurve | – | `BreathCurve` (reine Funktion Zeit → Lungenvolumen 0…1, in FocusCore) |
| DISCOVER | `DrillDiscoverView`, `DrillPhaseBar`, `InfoTile` | Hero-Visual der Atemkurve (statisch) |
| UNDERSTAND | `DrillInstructionsView`, `InstructionStep`, `InstructionGate` (+ Fingerprint), `SafetyStepCard` | Schrittexte `BreathTexts` |
| Modus/Ready | `FocusSegmentedChoice`, `DrillReadyLayout`, `ReadyChecklist` | Wahl 1/2/3 Zyklen (Quick Reset) |
| EXECUTE | `ProgressTrack`, `RoundPauseButton`, `TrainingPausedOverlay`, `CompletionGongPlayer`, Idle-Timer-/ScenePhase-Handling | `BreathCurveView` (UIView, Kurve + leuchtender Punkt) |
| Ergebnis/Verlauf | `ResultHeader(arrival:)`, Feedback-Muster, `.neuroDrillHistory(id)`, `TrainingActivity` | `BreathRecord`, `BreathHistory` |
| Persistenz | `SessionRecord` (+ optionales Feld), Autosave, Papierkorb, `SessionVisibility` | `SessionRecord.breathwork: BreathRecord?` |

`BreathworkExercise` / `BreathworkCatalog` aus v1 werden dabei **aufgelöst**: Die Karte im Breathwork-Tab liest
dann die `DrillDefinition` (eine Quelle der Wahrheit). Es gibt noch keine Daten zu dieser ID, also keine Migration.

Nicht angefasst: Assessments, Scores, Metriken, bestehende Drills und ihre Texte/Fingerprints, Datenformat-Version.

## 2. Datenmodell (FocusCore)

- `Sources/FocusCore/Breath/PhysiologicalSigh.swift`
  - `PhysiologicalSigh.drillId = "breath-physiological-sigh"`, `version = 1`, `drill: DrillDefinition`
    (`scoring: nil`, `difficultyLevels: []`, `progression: ProgressionRules(allowedVariables: [])`,
    Evidenz-Tier und Rationale **ohne Wirkungsversprechen**, vom Wissenschafts-Direktor zu prüfen).
  - `BreathPattern` (Codable, versioniert): `firstInhaleMs`, `secondInhaleMs`, `exhaleMs`, `restMs`,
    Volumenanteile (z. B. 1. Einatmung bis 0,8, 2. bis 1,0). **Kein Atemanhalten** (Brief §27): zwischen den
    Phasen keine Haltephase; `restMs` ist eine natürliche Pause nach dem Ausatmen (Wert zu klären, ggf. 0).
  - `BreathMode`, `BreathQuickResetConfiguration(cycles: 1…3)`, `BreathDailyConfiguration(durationSeconds: 300)`,
    `BreathModeConfiguration` (enum wie bei Pursuit).
  - Daily Regulation endet **nach dem laufenden Zyklus**, sobald 5 min erreicht sind. Ein Ausatmen wird nie abgeschnitten.
- `BreathCurve`: `phase(atCycleMs:)` und `volume(atCycleMs:)`. Einatmungen mit Ease-out, Ausatmen langsam
  auslaufend, stetig (keine Sprünge). Wird von der Ansicht **und** vom Hero-Visual benutzt.
- `BreathSessionEngine` (Muster `PursuitSessionEngine`): Vorbereitung (Countdown) → Training → Ende + Gong.
  Ereignisse: `phaseChanged(BreathPhase, cycle)`, `cycleCompleted(n)`, `finished`. Alles abgeleitet aus *einer*
  aktiven Zeit (`PausableTimeline`).
- `BreathRecord` (Rohdaten, Brief: Aggregate nie allein): Modus, Konfiguration + Version, geplante/abgeschlossene
  Zyklen, `activeTrainingMs`, Pausen (`ConvergencePause` wiederverwenden), Start/Ende in Session-ms,
  **Zeitpunkte jedes Phasenwechsels** (geplant vs. dargestellt, getrennt wie in `PresentationTiming`),
  Render-Statistik (Muster `PursuitRenderingStats`), optionales Feedback.
- `BreathFeedback` (optional, Selbstauskunft, unbeantwortet = nil): Beschwerden (Schwindel, Kribbeln, Unwohlsein,
  Kurzatmigkeit). **Kein Score.**
- `SessionRecord.breathwork: BreathRecord?`, `TrainingActivity.activeSeconds` um `breathwork` ergänzt (siehe
  offene Entscheidung 3).

## 3. UI (FocusUI/Breath)

Routen (ersetzen `.breathworkExercise`): Einstieg über das bestehende `.neuroDrill(PhysiologicalSigh.drillId)`,
dazu `.breathModeSelection`, `.breathInstructions(BreathMode)`, `.breathReady(BreathMode)`,
`.breathSession(BreathModeConfiguration)` sowie `.neuroDrillHistory(id)` für den Verlauf. `InstructionGate.Flow`
bekommt `.breath(BreathMode)`.

1. **DISCOVER** – `DrillDiscoverView` mit Breath-Hero (statische Kurve mit Punkt), Kacheln Dauer / Ziel /
   Equipment („Nur Atmung“), kurze funktionale Beschreibung.
2. **Modus wählen** – zwei Karten im Stil der bestehenden Modus-Auswahl: Quick Reset (1–3 Zyklen, ca. 30 s),
   Daily Regulation (5 min). Getrennte Verläufe, keine Vergleiche zwischen den Modi.
3. **UNDERSTAND** – `DrillInstructionsView`: Haltung → zweimal einatmen durch die Nase → lang ausatmen durch den
   Mund → eigenes Tempo / sicher trainieren (`SafetyStepCard`, Stopp-Kriterien: Schwindel, Kribbeln, Unwohlsein).
4. **Ready** – `DrillReadyLayout`, bei Quick Reset `FocusSegmentedChoice` 1 / 2 / 3 Zyklen.
5. **EXECUTE** – Hochformat. Kopfzeile mit Schließen, Fortschritt, Phasenwort groß („Einatmen“ → „Noch einmal“ →
   „Ausatmen“), darunter die Atemkurve mit leuchtendem Punkt (CAShapeLayer + Punkt-Layer, gerendert pro Frame aus
   `BreathCurve`, Muster `PursuitTargetView`), Zyklus-Zähler, Pause-Button. Ende: ein Gong.
   - **Reduce Motion:** Punkt bewegt sich weiter (er *ist* die Anleitung), aber kein Glow-Pulsieren.
   - **VoiceOver:** Phasenwechsel werden angesagt (UIAccessibility-Announcement), damit die Übung auch mit
     geschlossenen Augen funktioniert.
   - **Haptik (Vorschlag):** ein leiser Impuls pro Phasenwechsel, abschaltbar (siehe offene Entscheidung 4).
6. **Abschluss** – `ResultHeader(arrival: true)` mit aktiver Zeit und Zyklen, optionale Beschwerde-Abfrage,
   „Fertig“. **Verlauf** – Liste wie `PursuitHistoryView`, nach Modus getrennt.

## 4. Tests

- Katalog: Validierung, Breath-Drill steht in `breathworkDrillIds`, **erscheint nicht** im Training-Tab und nicht in
  `TodaysFocus`. Bestehende Drill-Nummern (Index in `DrillCatalog.all`) bleiben gleich: anhängen, nicht einfügen.
- `BreathCurve`: Stetigkeit an allen Phasengrenzen, monotone Ein-/Ausatmung, Volumen in [0, 1], kein Plateau
  (Atemanhalten) zwischen den Einatmungen.
- `BreathSessionEngine`: Quick Reset 1/2/3 Zyklen exakt; Daily endet erst nach vollem Zyklus ≥ 300 s; Pausen zählen
  nicht als aktive Zeit; ein einziger Gong.
- `BreathRecord`: Codable-Rundreise, alte Sessions ohne `breathwork` dekodieren unverändert.
- Texte: Verbotsliste für Neuro-/Heilsversprechen (wie in `BreathworkCatalogTests`).
- Instruktions-Fingerprint: Breath-Texte ändern keine Fingerprints anderer Drills.

## 5. Phasen (jeweils Stopp + Freigabe)

- **A – Kern:** Definition, Pattern, Kurve, Engine, Record, Tests. Keine UI.
- **B – DISCOVER / Modus / UNDERSTAND / Ready**, Breathwork-Karte auf die DrillDefinition umgestellt.
- **C – EXECUTE + Abschluss + Verlauf**, Simulator-Screenshots 17e / 18 Pro, Gerätecheck der Animation (60/120 Hz).
- **D – Wissenschaftlicher Hintergrund** im Science Layer, erst nach PRÜFEN durch den Wissenschafts-Direktor und
  Einträgen im Evidenz-Register.

## 6. Offene Entscheidungen

1. **Animations-Referenz:** liegt nicht im Repo. Bitte als Bild/Video z. B. unter `docs/design/` ablegen.
2. **Wo steht der wissenschaftliche Hintergrund?** Bisher gilt: UNDERSTAND = Anleitung (fließt in den
   Instruktions-Fingerprint ein); Wissenschaft = optionaler Science Layer, nur DEBUG, bis jede Aussage geprüft ist.
   Empfehlung: dabei bleiben, statt Wissenschaft in den Pflicht-Flow zu legen.
3. **Zählt Atemzeit als Trainingsaktivität** (Fortschritt-Tab, Tagesverteilung)? Empfehlung: ja, als eigener Drill
   in der Verteilung. Es ist reale aktive Zeit, aber ohne Leistungswert.
4. **Haptik pro Phasenwechsel** als Standard ein/aus?
5. **Atemparameter** (Vorschlag zur Prüfung: 1. Einatmung ≈ 2,0 s, 2. ≈ 0,8 s, Ausatmen ≈ 6,0 s, Pause ≈ 1 s; das
   ergibt ca. 6 Zyklen pro Minute) sowie das Quick-Reset-Default (1, 2 oder 3 Zyklen): vom Wissenschafts-Direktor
   festlegen lassen (Balban et al. 2023, Cell Reports Medicine, Cyclic Sighing).
