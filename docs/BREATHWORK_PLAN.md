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

---

# Phase C – Detailplan: aktive Atemsession (Entwurf zur Freigabe)

Stand: HEAD `df5aa6b` (Phase A `2315d91`, Phase B `eac31be`). Status der Entscheidungen aus §6: 2 = Science Layer,
3 = zählt als Trainingsaktivität, 4 = Haptik aus, 5 = Designwerte 2,0 / 0,8 / 6,0 s ohne Pause.

## C0. Vorab: Science Layer pro Drill für Release (Prüfergebnis, nichts umgesetzt)

Heute ist der Science Layer dreifach an DEBUG gebunden: die ganze Datei `ScienceLayerPreview.swift`
(`#if DEBUG && canImport(UIKit)`), die Route `.scienceLayerPreview` (`AppRouter`, DEBUG) und der Einstieg in
`DrillDiscoverView` (DEBUG). Eine Freigabe **pro Drill** ist technisch einfach möglich:

- `ScienceContent` bekommt `release: ScienceRelease` (`.preview` | `.released(reviewedOn:)`), Standard `.preview`.
- Typen und Inhalte wandern aus dem DEBUG-Block; die Ansicht bleibt dieselbe. Die Route existiert in Release, der
  Einstieg in DISCOVER erscheint in Release nur für `.released`, in DEBUG weiter für alle (mit „Vorschau“).
- Freigabe-Regel als Test: jede Aussage `status == .verified`, keine `.unverified`/`.textbook`, Eintrag im
  `EVIDENCE_REGISTER.md`, Prüfung durch den Wissenschafts-Direktor. BREATH-001 erfüllt die Quellen-Bedingung bereits
  (alle sieben Aussagen geprüft), die Review fehlt.
- Daily vs. Quick bleibt getrennt: Balban-Aussage `plausible` bezieht sich ausdrücklich auf das 5-Minuten-Protokoll,
  Quick Reset steht als eigene `open`-Aussage; dazu die Evidenzhinweise auf den Moduskarten. Ein Test sichert die
  Trennung (Quick Reset darf nie in einer `established`/`plausible`-Aussage vorkommen).
- **Keine globale Freischaltung**; nur nach gesonderter Freigabe pro Drill.

## C1. Ablauf und Bildschirme

DISCOVER → Moduswahl → (Anleitung, beim ersten Mal Pflicht über `InstructionGate`) → **Bereit** → **Session** →
**Abschluss** (→ Verlauf). Abbruch und Pause wie bei den anderen Drills.

| Bildschirm | Inhalt | Wiederverwendung |
|---|---|---|
| Bereit | Modus, Kurzsicherheit (3 Punkte), bei Quick Reset 1/2/3 Zyklen (Standard 1), Schalter Haptik (aus) und Endton (aus), „Starten“ | `DrillReadyLayout`, `ReadyChecklist`, `FocusSegmentedChoice`, Toggle-Stil aus den Ready-Screens |
| Session | Phasenwort groß (Einatmen / Nachatmen / Ausatmen), goldene Kurve mit leuchtendem Punkt, Zyklus „2 von 3“ bzw. Restzeit, Pause, Schließen | Kopf/Steuerung aus `CountdownTrainingLayout` (`ProgressTrack`, `RoundPauseButton`), `TrainingPausedOverlay` |
| Abschluss | Modus, vollständige Zyklen, tatsächliche Dauer, optional kurze Rückmeldung, „Fertig“ | `ResultHeader(arrival:)` (eine Erfolgs-Haptik nur bei regulärem Abschluss), Feedback-Muster von Pursuit |
| Verlauf | Liste pro Modus: Datum, Zyklen, Dauer, Status | Muster `PursuitHistoryView`, Session-Detail |

## C2. Betroffene Dateien

**FocusCore**
- `Breath/PhysiologicalSigh.swift`: `BreathFeedback` (optional, nil = unbeantwortet), `BreathHistory` (Einträge pro
  Modus, Zusammenfassung), Texte für Bereit/Session/Abschluss/VoiceOver.
- **neu** `Breath/BreathSessionRecorder.swift`: reine, testbare Logik zwischen Engine und Record – nimmt
  Engine-Ereignisse + Zeitstempel entgegen und schreibt Phasenwechsel (geplant / erkannt / dargestellt), Pausen,
  Start/Ende, vollständige Zyklen, aktive Zeit, Audio-Cues in den `BreathRecord`. Der UI-Controller bleibt dünn.

**FocusUI**
- **neu** `Breathwork/BreathCurveView.swift` (UIKit-Layer, siehe C3) + `BreathCurveRepresentable`.
- **neu** `Breathwork/BreathworkSessionController.swift` (Muster `PursuitSessionController`: `SessionClock`,
  `CADisplayLink`, Autosave, Idle-Timer, ScenePhase, Abbruch, finaler Save).
- **neu** `Breathwork/BreathworkSessionViews.swift`: Bereit, Session, Abschluss, Verlauf (ersetzt den Platzhalter).
- `Breathwork/BreathworkIntroViews.swift`: Anleitung → Bereit, `InstructionGate.markCompleted`; Platzhalterhinweis weg.
- `Navigation/AppRouter.swift`: `.breathReady(BreathMode)`, `.breathSession(BreathModeConfiguration)`.
- `Navigation/RootView.swift`: Routen, QC-Pfade (`bready:`, `bstart:`).
- `Support/InstructionGate.swift`: `Flow.breath(BreathMode)` (Fingerprint über die Breath-Anleitungstexte).
- `Screens/SessionDetailView.swift`: Breathwork-Zweig in `NeuroSessionDetail` (Modus, Status, Zyklen x von y,
  aktive und tatsächliche Dauer, Pausen, Atemparameter, Haptik/Ton, beobachtete Bildrate, Selbstauskunft,
  Hinweis „Atmung wird nicht gemessen“).
- `Screens/SessionHistoryView.swift`: `JournalRow` sucht den Drill in `model.drillRegistry` statt in `model.drills`
  (sonst fehlt Name und Symbol); Untertitel mit Kategorie „Breathwork“.
- `Screens/TabScreens.swift` (`DrillDistributionCard`): Breathwork-Zeilen mit Kategorie-Kennung
  („Breathwork · Physiologischer Seufzer“) bzw. eigener Gruppe; Gesamtzeit enthält Breathwork bereits.
- `Screens/HomeView.swift` (`LastTrainedCard`): zeigt die letzte abgeschlossene Session jeder Art; eine
  Breathwork-Session erscheint dort und führt in ihren Verlauf (Route existiert). Today's Focus bleibt ohne Breathwork.
- `Support/DisplayNames.swift`: ggf. Equipment/Labels.

**Tests**: `PhysiologicalSighSessionTests.swift` (neu), Erweiterung `BreathworkTabTests`.

Hinweis Zusammenarbeit: `SessionHistoryView`, `TabScreens`, `HomeView`, `FocusTheme` sind auch Arbeitsbereich der
Design-Werkstatt. Änderungen dort minimal und als eigene Hunks; vor dem Commit Abgleich mit dem Stand der Werkstatt.

## C3. Atemkurve – technische Umsetzung

- **Geometrie** aus der bestehenden `BreathCurve` (eine Quelle für Bild, Anleitung und Session). Die Kurve eines
  Zyklus wird einmal pro Layout als Pfad aus zeitgleichmäßigen Stützpunkten gebaut (≈ 240 Punkte).
- **Darstellung** als `UIView` mit Layern (Muster `PursuitTargetView`), kein SwiftUI-Neuaufbau pro Frame:
  `trackLayer` (ganze Kurve, Gold gedämpft), `progressLayer` (zurückgelegter Teil des laufenden Zyklus, Gold voll),
  `dotLayer` + `glowLayer` (leuchtender Punkt, radialer Verlauf). Pro Frame nur `dot.position` und der
  `progressLayer`-Pfad (Stützpunkte bis t) in einer `CATransaction` ohne implizite Animationen.
- **Gold**: vorhandenes Token `FocusColor.warmGold` (#C9A66B) als Basis; feine Abstufung (Track 30 %, Glow 25 %)
  nach Referenzgrafik – die Grafik muss dafür ins Repo (`docs/design/reference/`).
- **Zyklusübergang**: Der Punkt springt nicht – das Ausatmen endet bei Level 0 genau dort, wo das nächste Einatmen
  beginnt; der Fortschrittspfad wird am Zyklusende geleert (sanfter 150-ms-Fade, abgeleitet aus derselben Zeit).
- **Reduzierte Bewegung**: Punkt bewegt sich weiter (er ist die Anleitung), aber ohne Glow-Pulsieren und ohne Fade;
  zusätzlich größeres Phasenwort. Kein Auto-Scrollen der Kurve.
- **Kein Messwert**: Hinweis „modellierter Verlauf“ einmal auf dem Bereit-Bildschirm, nicht in der Session.

## C4. Timing und Synchronisation

- **Eine Zeitquelle**: `SessionClock` (monoton, `CACurrentMediaTime`) → `BreathSessionEngine` (`PausableTimeline`).
  Countdown, Phase, Punktposition, Fortschritt, Zyklenzahl, Ende, Haptik, VoiceOver-Ansage und Endton werden
  **alle** aus `engine.tick/frame(atMs:)` desselben Frames abgeleitet – kein Timer, keine SwiftUI-Animation.
- **Frame-Zeit**: `CADisplayLink`, `preferredFrameRateRange(min 60, max 120, preferred 120)`
  (`CADisableMinimumFrameDurationOnPhone` ist bereits gesetzt). Gerechnet wird mit `link.targetTimestamp`
  (vorhergesagter Anzeigezeitpunkt), wie bei Pursuit.
- **Phasenwechsel** werden dreifach gespeichert (`BreathPhaseTransition`): geplant (`plannedTrainingMs` aus dem
  Muster), erkannt (`detectedTrainingMs` des ersten Frames ab dem Wechsel), dargestellt (`PresentationTiming` aus
  Callback-Zeit, `targetTimestamp`, Frame-Dauer). Nie „actual“.
- **Render-Statistik** wie Pursuit (`PursuitRenderingStats` / `PursuitFrameRecorder` unverändert wiederverwendet;
  Umbenennung in einen gemeinsamen Typ wäre eine Änderung an Pursuit – nur auf Wunsch).
- **Pause / Hintergrund / Unterbrechung**: `scenePhase != .active`, Audio-Unterbrechung, Systemdialog → `pause`
  mit Grund (`InterruptionReason`), Pausen-Overlay; Fortsetzen nur durch den Nutzer. Die Kurve steht während der
  Pause exakt still (aktive Zeit eingefroren). Prozessende während der Session → bestehende Session-Recovery
  (Autosave bei Start und bei jeder Pause).
- **Ende**: Quick Reset nach n Zyklen; Daily nach dem Zyklus, der 300 s überschreitet (35 × 8,8 s = 308 s). Nie
  mitten im Ausatmen.
- **Haptik** (aus, optional): `UIImpactFeedbackGenerator(.soft)` pro Phasenbeginn, vorbereitet eine Phase vorher.
- **Audio** (aus, optional): nur der vorhandene Endton (`CompletionGongPlayer`). Phasentöne erst mit geprüftem Asset.
- **VoiceOver**: `UIAccessibility.post(.announcement)` pro Phase. Risiko: Nachatmen dauert nur 0,8 s – kurze
  Ansagen („Einatmen“, „Nachatmen“, „Ausatmen“) statt der langen Texte, laufende Ansage wird nicht unterbrochen.
  Die Phase ist zusätzlich als Text mit `.updatesFrequently` lesbar.

## C5. Speicherung

- `SessionRecord(kind: .training, drill: DrillReference(PhysiologicalSigh.drillId, v1))` mit `breathwork:
  BreathRecord` – Datenformat bleibt **v3** (optionale Felder, rückwärtskompatibel). Neu nur `feedback:
  BreathFeedback?` und `rendering: PursuitRenderingStats?` im `BreathRecord` (optional).
- Status: `completed` (regulär), `aborted` (vorzeitig, aktive Zeit und vollständige Zyklen bleiben erhalten).
- Gespeichert: Modus, Konfiguration inkl. Atemparameter, geplante/vollständige Zyklen, aktive und tatsächliche
  Dauer, Pausen, Phasenwechsel, Audio-Cues, Haptik-/Ton-Einstellung, Render-Statistik, Selbstauskunft.
- **Rückmeldung (optional)**: „Wie fühlst du dich jetzt?“ – ruhiger / unverändert / unruhiger, plus Beschwerden
  (Schwindel, Benommenheit, Kribbeln, Atemnot, Unwohlsein). Kein Score, keine Verrechnung, unbeantwortet = nil.
  Bei Beschwerden der Sicherheitshinweis (normal weiteratmen, ggf. abklären).

## C6. Teststrategie

**Kern (swift test)**
- Recorder: Phasenwechsel vollständig und in Reihenfolge (3 pro Zyklus), geplant ≤ erkannt, dargestellte Zeit
  übernommen; lange Frames; Pausen (Grund, Dauer, aktive Zeit eingefroren); Abbruch mitten im Zyklus
  (vollständige Zyklen = nur fertige); regulärer Abschluss Quick 1/2/3 und Daily (35 Zyklen, 308 s).
- Simulierte 60- und 120-Hz-Frame-Folgen (16,67 / 8,33 ms) inkl. Jitter und ausgelassener Frames: gleiche
  Zyklen- und Phasenfolge, Erkennungsverzug ≤ 1 Frame (ohne Ausreißer).
- Kein zweiter Zeitgeber: Quelltext-Test (kein `Timer`, kein `withAnimation`/`.animation` im Session-Code).
- Record: Codable-Rundreise, alte Sessions ohne neue Felder, Verlauf pro Modus getrennt, Journal/Detail-Texte.
- Haptik/Ton standardmäßig aus; Endton nur bei Einstellung und nur bei regulärem Ende.

**UI (Simulator)**: iPhone 17e (390 pt) und 18 Pro; Accessibility-Größen (AX XL); VoiceOver-Ansagen; Reduce
Motion; Hintergrund/zurück, Kontrollzentrum, Anruf-Simulation; Pause/Fortsetzen/Abbruch; Screenshots aller Zustände.
**Gerät (manuell)**: 60 Hz (iPhone 17e) und 120 Hz (18 Pro, ProMotion) – beobachtete Bildrate und lange Intervalle
im Session-Detail prüfen (vgl. docs/TIMING.md).

## C7. Risiken

1. **Referenzgrafik fehlt im Repo** – ohne sie nur Annäherung an „Gold + Glow“. Bitte unter `docs/design/reference/`.
2. **VoiceOver bei 0,8 s Nachatmen** – Ansagen können sich überlappen (Mitigation siehe C4).
3. **Paralleles Arbeiten mit der Design-Werkstatt** an `SessionHistoryView`, `TabScreens`, `HomeView`, Tokens –
   Konfliktgefahr; Abstimmung vor dem Commit.
4. **120 Hz in Simulatoren nicht prüfbar** – Aussagen zur Bildrate nur am Gerät; bis dahin als vorläufig markiert.
5. **Synchronitätserwartung** – Nutzer könnten sich gedrängt fühlen, exakt mitzuatmen; Texte betonen das eigene Tempo,
   die Kurve ist Orientierung.
6. **Gold vs. Sage-Green-Designsystem** – Gold nur für die Atemkurve (Breathwork-Akzent), nicht für UI-Elemente;
   Abstimmung mit der Design-Werkstatt.
7. **Science Layer Release** bleibt bis zur Einzelfreigabe DEBUG; Inhalte sind in Release-Builds sonst nicht sichtbar.

## C8. Schnitt (jeweils Stopp)

C1 Kern (Recorder, Feedback, Verlauf, Tests) → C2 Bereit + Session + Kurve → C3 Abschluss, Verlauf, Detail,
Journal/Fortschritt → C4 QS (Simulatoren, Accessibility, Unterbrechungen) und Gerätemessung.

## C2 – Timing-Konzept und Gerätemessung (Stand 2026-10-27)

- **Eine Zeitbasis:** `SessionClock` → `BreathSessionEngine`. Jeder `CADisplayLink`-Frame liefert die Session-Zeit seines
  `targetTimestamp`; Kurve (`BreathCurvePresentation`), Beschriftung (`BreathSessionLabels`), Phasen, Zyklen, Ende,
  Haptik, VoiceOver und Endton werden aus genau diesem einen Engine-Frame abgeleitet. Kein Timer, keine SwiftUI-Animation,
  keine Layer-Animation.
- **Gespeichert pro Phasenwechsel** (`BreathPhaseTransition`): geplant (`plannedTrainingMs`), im Frame erkannt
  (`detectedTrainingMs`) und `PresentationTiming` des Frames: Callback-Zeit (gemessen), `targetTimestamp`
  (Systemvorhersage), geschätzte Anzeige (`estimatedDisplayMs` mit Methode). iOS bietet keinen messbaren
  Bildschirm-/Photonenzeitpunkt – es wird keiner gespeichert, die Vorhersage nie als Messung bezeichnet.
- **Bildraten-Statistik** (`BreathRecord.rendering`, nur technische QS): Frames, Median/p95/Max-Intervall, SD, verspätete
  Callbacks, lange Intervalle (> 1,5 × Median). Pausen unterbrechen die Intervallfolge.

**Messung auf einem echten Gerät** (iPhone 16 Pro, iPhone17,1, ProMotion; Debug-Build; isolierter QC-Fixture-Modus,
keine echten Daten berührt; Quick Reset, 1 Zyklus, regulär abgeschlossen):

| Wert | Ergebnis |
|---|---|
| Frames (Training) | 1 056 |
| Median-Intervall | 8,335 ms (≈ 120 Hz), p95 8,335 ms, Max 8,367 ms, SD 0,001 ms |
| Verspätete Callbacks / lange Intervalle | 0 / 0 |
| Erkennungsverzug Phasenwechsel (erkannt − geplant) | 0,35 / 0,70 / 0,83 ms (unter einem Frame) |
| Callback vor `targetTimestamp` | ≈ 9,3 ms |

Das sind Display-Link-Werte (Callback und Systemvorhersage), keine Messung des tatsächlichen Bildschirmbilds. 60 Hz
wurde nur simuliert (Tests); eine Gerätemessung bei 60 Hz (z. B. Stromsparmodus oder iPhone 17e) steht aus.
