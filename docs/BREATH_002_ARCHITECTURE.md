# BREATH-002 – Box Breathing: Architektur und Designkonzept

Stand 2026-10-27 · Phase A (**nur Planung, nichts implementiert**) · Wissenschaft: `docs/BREATH_002_SCIENCE.md`.
Ersetzt den früheren Entwurf `docs/BREATHWORK_002_PLAN.md`.

## 0. Ausgangszustand

- **Git:** `main` auf `f8690cd`, dem letzten BREATH-001-Commit. Die Design-Werkstatt arbeitet parallel.
  - Ungespeichert geändert hat sie: `TrainingOverview.swift`, `QCFixture.swift`, `FocusComponents.swift`,
    `FocusTheme.swift`, `HomeView.swift`, `TodaysFocusCard.swift`, `DisplayNames.swift`.
  - Dazu 7 Testdateien (u. a. `NeuroDesignV3Tests.swift`, `NeuroResetTests.swift`).
  - Neu und ungetrackt: `HomeSections.swift`, `HomeV6Tests.swift` sowie Dokumente und Screenshots unter
    `docs/design/`.
  - Keine dieser Dateien wurde in Phase A angefasst.
- **Tests:** `swift test` im Arbeitsverzeichnis (inklusive der Werkstatt-Änderungen): **522/522 grün**.
  - Davon sind 514 Tests BREATH-001-Stand `f8690cd` (geprüft beim C4-Abschluss).
  - Die übrigen 8 kommen aus der ungespeicherten Werkstatt-Arbeit.
- **Datenformat:** `focusSchemaVersion = 3`. `SessionRecord.breathwork: BreathRecord?` ist optional.

## 1. Wiederverwendbar ohne Änderung

| Komponente | Datei | Warum unverändert |
|---|---|---|
| `SessionClock`, `PausableTimeline`, CADisplayLink-Taktung, `PresentationTiming` | Runtime / Controller | eine Zeitquelle für alle Atemtechniken |
| `BreathSessionRun`-Lebenszyklus (Start, Pause, Unterbrechung, Abschluss, Abbruch, Zwischenspeichern je Zyklus aus C4) | `BreathSessionRun.swift` | unabhängig von der Technik, sobald die Engine die Phasenfolge liefert |
| `BreathRecord` (Felder) | `PhysiologicalSigh.swift` | Modus, Konfiguration, Zyklen, aktive Zeit, Pausen, Phasenwechsel, Rendering-Werte – alles passt auch für vier Phasen |
| `PursuitRenderingStats` | – | technische Kontrolle |
| `BreathworkActivity` (Fortschritt, Verlauf, Home-Zeile) | `BreathworkActivity.swift` | arbeitet schon mit `DrillCatalog.breathworkDrillIds` und `TrainingActivity` |
| `DrillRegistry.drill(for:)`, `AppModel.breathworkDrills` | Core / App | zentrale Auflösung, Breathwork bleibt aus `AppModel.drills` heraus |
| `InstructionGate` / `DrillInstructionsView(allowsSkip:)` | `InstructionGate.swift` | „beim ersten Mal Pflicht“ je `InstructionProtocol(drillId, mode)` |
| Fortschrittskarte „Breathwork“ | `BreathworkProgressViews.swift` | summiert alle Breathwork-Drills |
| `FileSessionRepository.allSessions` | Persistence | Eine nicht lesbare Datei landet in `unreadable` und blockiert die übrigen Sessions nicht. Das ist bereits so gebaut. |

## 2. Auf den Seufzer zugeschnitten – braucht Umbau

| Stelle | Problem für vier Phasen |
|---|---|
| `BreathPhase` (3 Fälle) | `holdFull` und `holdEmpty` fehlen |
| `BreathSessionEngine.mark(_:)`, `tick` | `allCases[index % 3]`, `plannedCycles * 3` – fest drei Phasen pro Zyklus |
| `BreathPattern` / `BreathCurve` | feste Felder und eine festgelegte Seufzer-Form |
| `BreathMode`, `BreathModeConfiguration` | nur `quickReset` und `dailyRegulation`; `.pattern` liefert ein Seufzer-Muster |
| `BreathRecord.comparabilityKey` | Präfix `PhysiologicalSigh.drillId`/`.version` fest eingebaut |
| `BreathSessionRun.init` | `DrillReference(PhysiologicalSigh…)` fest eingebaut |
| `BreathHistory` | Filter und Titel über `PhysiologicalSigh` |
| `BreathInstructions`, `BreathTexts`, `BreathSessionLabels` | Seufzer-Texte |
| `BreathworkSessionController.announce` | `BreathTexts.spokenCue` |
| `SessionDetailView` Breath-Zweig | `BreathTexts.modeTitle`, `BreathTexts.timing(r.configuration.pattern)`, Seufzer-Sicherheitstext |
| Views (Intro, Bereit, Session, Abschluss, Verlauf), `RootView`-Routen und QC-Pfade | `PhysiologicalSigh.name`/`.drillId`, `BreathMode.allCases` |
| `DisplayNames` (`visual`, `modeCount`), `BreathworkViews` (Karten-Metadaten), `NeuroLineArt` | Fallunterscheidung nur für den Seufzer; `BreathPhase.allCases` |

**Regressionsfallen:**
- `BreathMode.allCases` wächst durch neue Fälle. Ohne Umbau zeigt der Seufzer dann „4 Modi“ (`modeCount`), und die
  Modusauswahl listet Box-Modi.
- `BreathPhase.allCases` wächst ebenso. Ohne Umbau erscheint „Halten“ in der Seufzer-Einführung und in seiner
  Strichgrafik.
- **Gold:** Die Ausnahme in `NeuroDesignV3Tests` gilt **pro Datei**: `BreathCurveView.swift`,
  `BreathworkSessionViews.swift`. Teilen sich beide Übungen `BreathworkSessionViews.swift`, könnte Gold unbemerkt
  bei BREATH-002 landen. Gegenmaßnahme in §3.7.

## 3. Architekturvorschlag

Grundsatz: **eine Engine, ein Controller, ein Run, ein Record.** Unterschiedlich sind nur die Daten: Phasenfolge,
Texte, Darstellung.

### 3.1 Phasenfolge als Daten (FocusCore, rein)

```swift
public enum BreathPhase: String, Codable, Sendable, CaseIterable {
    case inhale, topUp = "top-up", exhale          // unchanged raw values (BREATH-001 records)
    case holdFull = "hold-full", holdEmpty = "hold-empty"   // new, additive
}

public struct BreathSegment: Sendable, Hashable {
    public var phase: BreathPhase
    public var durationMs: Double
    public var fromLevel: Double   // modelled lung level 0…1
    public var toLevel: Double     // equal to fromLevel for holds
}

public struct BreathSequence: Sendable, Hashable {
    public let segments: [BreathSegment]   // zero-length segments are dropped
    public var cycleMs: Double
    public func sample(atCycleMs:) -> BreathCurveSample   // phase, phaseProgress, level
    public func startMs(ofSegment:) -> Double
}
```

- `BreathPattern` (Seufzer) behält Felder, Codable-Form und Prüfregeln **unverändert** und liefert nur zusätzlich
  `var sequence`. `BreathCurve` wird eine dünne Hülle um `BreathSequence`. Die Kurvenwerte des Seufzers bleiben
  gleich; das prüfen Goldwert-Tests an festen Zeitpunkten.
- **`BoxPattern`** (neu, Codable, versioniert): `inhaleMs`, `holdFullMs`, `exhaleMs`, `holdEmptyMs`.
  - Prüfregeln aus der Wissenschafts-Doku §8: Einatmen 3–6 s, beide Haltephasen 0–6 s, Ausatmen 3–8 s, ganze
    Sekunden.
  - `isEqualSided` ist wahr, wenn alle vier Phasen gleich lang sind.
  - `sequence` ist das Trapez 0→1, 1, 1→0, 0. Haltephasen mit 0 s entfallen.

### 3.2 Engine verallgemeinern

- `BreathSessionEngine` nimmt eine `BreathSequence` statt einer `BreathCurve`. Die feste `3` wird zu
  `sequence.segments.count`.
- `mark(_:)`, `tick`, `frame`, `completedCycles` und `trainingActiveMs` bleiben sonst unverändert.
- **Ein Zyklus** ist die vollständige Folge, beim Box Breathing einschließlich `holdEmpty`. `cycleCompleted` kommt beim
  Start der nächsten Einatmung bzw. am Ende.
- **Ende nach vollem Zyklus:** Das bestehende `plannedCycles = ceil(Ziel / Zyklus)` gilt auch hier.
- **Keine zweite Zeitquelle:** Der Controller bleibt der einzige Taktgeber.

### 3.3 Modi und Konfiguration (additiv)

```swift
public enum BreathMode: String, Codable, Sendable, CaseIterable {
    case quickReset = "quick-reset", dailyRegulation = "daily-regulation"   // unchanged
    case classicBox = "classic-box", customBox = "custom-box"               // new
    public static func modes(forDrill id: String) -> [BreathMode]           // replaces allCases in the UI
}

public enum BreathModeConfiguration: Codable, Sendable, Hashable {
    case quickReset(BreathQuickResetConfiguration)    // encoding unchanged
    case dailyRegulation(BreathDailyConfiguration)    // encoding unchanged
    case classicBox(BoxBreathingConfiguration)        // new
    case customBox(BoxBreathingConfiguration)         // new
    public var drillId: String, drillVersion: Int     // from the case
    public var sequence: BreathSequence               // for engine, curve/square, labels
}

public struct BoxBreathingConfiguration: Codable, Sendable, Hashable {
    public var pattern: BoxPattern              // classic: fixed at 4-4-4-4
    public var targetDurationSeconds: Double    // classic 180; custom 60…300
    public var preparationSeconds: Int          // 3
    public var hapticCues: Bool                 // false
    public var completionSound: Bool            // false
}
```

- `pattern` auf `BreathModeConfiguration` bleibt als Seufzer-Zugriff für die bestehenden Aufrufer bestehen. Neue
  Aufrufer nehmen `sequence`.
- **Modi getrennt gespeichert:** Classic und Custom haben je einen eigenen Verlauf, wie Quick Reset und Daily
  Regulation. Vergleichbar sind nur Sessions mit derselben Konfiguration (`comparabilityKey`).

### 3.4 Datenmodell und Rückwärtskompatibilität

- **`focusSchemaVersion` bleibt 3.**
  - Neu sind nur Enum-Fälle (`BreathPhase`, `BreathMode`, `BreathModeConfiguration`) und ein neuer Codable-Typ in
    einem neuen Fall.
  - Die synthetische Codable-Form bestehender Fälle ändert sich dadurch nicht.
  - Kein Feld wird umbenannt oder Pflicht.
- **Bestehende Daten:** Jede gespeicherte BREATH-001-Session liest sich ein und wird **bitgleich** geschrieben.
  `comparabilityKey` ergibt für Seufzer-Sessions denselben String wie heute.
- **Bekannte Einschränkung:** Eine ältere App-Version kann neue Box-Sessions nicht lesen, weil sie die Enum-Fälle nicht
  kennt. Das ist hingenommen, denn es gibt keine Synchronisation und keine Rückwärtsinstallation.
  `FileSessionRepository` meldet solche Dateien als `unreadable` und lädt die übrigen Sessions; die Rohdaten bleiben
  erhalten. Ein Test in Phase B sichert das für eine Box-Session ab.
- **Kein Score, keine kognitiven Werte:** Box-Sessions zählen wie BREATH-001 nur als Trainingsvolumen.
- **Keine Änderung der bestehenden History:** `BreathHistory.entries(_:mode:)` filtert künftig nach Drill und Modus. Für
  Seufzer-Sessions ändert sich die Ergebnismenge nicht.

### 3.5 Session-Lebenszyklus (unverändert, nur verallgemeinert)

```
Detail → Anleitung (erstes Mal Pflicht) → Bereit (Modus, bei Custom die Werte) → Vorbereitung 3 s
  → Training [Phasenstart: Protokoll, Haptik (aus), VoiceOver-Ansage]
      ↔ Pause (Nutzer, App im Hintergrund, Systemhinweis) – Zeit läuft nicht weiter
      → je voller Zyklus: Zwischenspeichern (Fix aus C4)
  → Ende nach vollem Zyklus ≥ Ziel → Abschluss → Verlauf
  ↘ Beenden jederzeit → „Atemübung beendet“ (zählt mit Zeit und vollen Zyklen, nie als abgeschlossen)
  ↘ App beendet → offene Session bleibt mit den vollen Zyklen erhalten („nicht regulär abgeschlossen“)
```

### 3.6 Texte je Übung

`BreathTexts` (Seufzer) bleibt erhalten. Neu ist ein kleines Protokoll `BreathDrillTexts`, über das Controller, Labels,
Detail- und Verlaufsansicht die Texte beziehen:

| Bedarf | Seufzer | Box Breathing |
|---|---|---|
| Phasenwort | `BreathTexts.phaseTitle` | `BoxBreathingTexts` |
| Ansage | „Einatmen“ / „Noch einmal kurz einatmen“ / „Ausatmen“ | „Einatmen“ / „Halten“ / „Ausatmen“ / „Halten“ |
| Modustitel | „Quick Reset“ / „Daily Regulation“ | „Classic Box“ / „Eigener Rhythmus“ bzw. „Custom Box“ bei gleich langen Phasen |
| Sicherheit | BREATH-001 | drillspezifisch (Wissenschafts-Doku §7) |
| Prüfung auf Verbotenes | `allUserFacing` | eigenes `allUserFacing`, gleicher Test |

`BreathInstructions.steps(_:)` wählt die Schritte nach Modus; das `InstructionProtocol` führt die Drill-ID aus der
Konfiguration.

### 3.7 UI-Struktur (geplant, noch nicht gebaut)

- **Gemeinsam:** Bereit-, Session- und Abschluss-Gerüst. Sie bekommen `drillId` und Modus und eine **Atemfigur als
  Parameter**: Kurve für den Seufzer, Quadrat bzw. Ring für Box Breathing.
- **Neue Datei `Breathwork/BoxBreathingFigureView.swift`:** Quadrat und Ring, **ohne Gold**. Weil die Datei nicht in
  der Ausnahmeliste steht, erzwingt der bestehende Test automatisch, dass sie kein Gold enthält.
- **Phasenwort in `BreathworkSessionViews.swift`:**
  - Die Farbe kommt aus der Atemfigur und nicht fest aus `warmGold`.
  - Ein zusätzlicher Quelltext-Test prüft: `warmGold` steht dort nur im Seufzer-Zweig.
  - So bleibt die Gold-Ausnahme auf BREATH-001 beschränkt.
- **Routen:** `RootView` verteilt `.neuroDrill(id)` und `.neuroDrillHistory(id)` über `DrillCatalog.breathworkDrillIds`.
  Die Modusauswahl bekommt die Drill-ID.
- **QC-Pfade** werden erweitert: `bstart:classic-box`, `bstart:custom-box`, `bmodes:breath-box-breathing`. Der
  isolierte QC-Fixture-Modus für Gerätetests bleibt.

## 4. Drill-Definition (Daten)

| Feld | Wert |
|---|---|
| id / Code / Version | `breath-box-breathing` / BREATH-002 / 1 |
| Name | „Box Breathing“ (Untertitel offen, §8 E9) |
| Kategorie / Fähigkeit / Phase / Paradigma | `.breathRegulation` / `.arousalControl` / `.regulate` / `.pacedBreathing` |
| Evidenz | **E1**, `cognitiveCore` (Begründung in der Wissenschafts-Doku §4); Quellen Q1, Q4, Q5 |
| Sicherheit | wie BREATH-001 plus drillspezifische `notes` (Wissenschafts-Doku §7); `SafetyStopCriterion` unverändert |
| Dauer / Scoring / Progression | 180 s nominal / `nil` / keine |
| Katalog | `DrillCatalog.breathwork` (nicht `DrillCatalog.all`) |

## 5. Animationskonzept: das Atemquadrat (noch keine UI)

**Bedeutung der Geometrie:** Die Höhe zeigt den modellierten Atemfüllstand, wie bei der Seufzer-Kurve.

```
   Halten (voll) →
  ┌───────────────┐
  │               │
 ↑│  Einatmen     │↓ Ausatmen
  │   (Wort)      │
  │    3          │      Start unten links
  └───────────────┘
   ← Halten (leer)
```

- Links nach oben steht für Einatmen, oben nach rechts für Halten bei voller Lunge, rechts nach unten für Ausatmen
  und unten nach links für Halten bei leerer Lunge.
- Die Ecken sind die Phasenwechsel.

**Classic (alle Phasen gleich lang):**
- **Form:** abgerundetes Quadrat, etwa 60 % der Breite, mittig auf der Bühne.
- **Bahn:** Haarlinie `FocusColor.hairline` bzw. `track`.
- **Punkt:** Er bewegt sich gleichmäßig. Auf der Einatem- und der Ausatemseite gibt es ein leichtes Ein- und
  Ausschwingen (Easing wie die Seufzer-Kurve); auf den Halteseiten bewegt er sich linear und ruhig.
- **Spur:** Der zurückgelegte Teil der **aktuellen Seite** ist hervorgehoben. Abgeschlossene Seiten des Zyklus bleiben
  dezent sichtbar, und mit jeder neuen Einatmung beginnt die Spur von vorn.
- **Farbe:** Vorschlag **Sage Green** (`accentPrimary`, Trainingsrolle) für Punkt und Spur, **kein Gold**. Ein sanfter,
  **statischer** Schein ohne Pulsieren, nicht stärker als bei der Seufzer-Kurve. Freigabe durch die Design-Werkstatt.
- **Mitte:** Phasenwort (`textPrimary`) und darunter die verbleibenden Sekunden der Phase (`textSecondary`, kleine
  Ziffern, kein Rot, kein Hochzählen). Darunter „Zyklus n von m“ sowie Ziel und Fortschritt wie beim Seufzer.
- **Keine hektischen Effekte:** kein Pulsieren, keine Partikel, kein Zoom, keine Farbwechsel und kein Aufblitzen beim
  Phasenwechsel.

**Custom mit ungleichen Phasen** (Entscheidung E5): Das Quadrat behauptet gleich lange Seiten, darf hier also nicht
erscheinen.
- **Vorschlag: „Rhythmusring“.** Ein Kreis, aufgeteilt in vier Bögen, deren Länge der Phasendauer entspricht. Eine
  Phase mit 0 s hat keinen Bogen. Der Punkt läuft mit konstanter Geschwindigkeit; Titel „Eigener Rhythmus“; die
  Sekunden stehen an den Bögen.
  - Vorteil: zeitlich ehrlich, ruhig, keine falsche Box-Behauptung.
  - Nachteil: eine zweite Figur.
- **Alternative: Quadrat mit unterschiedlichem Tempo je Seite** und dem Hinweis „keine gleichseitige Box“. Einfacher,
  aber die Form täuscht Gleichheit vor. Nicht empfohlen.
- **Custom mit gleich langen Phasen** (z. B. 5-5-5-5) zeigt das Quadrat.

**Reduce Motion:**
- Statische Figur ohne laufenden Punkt; die aktuelle Seite bzw. der aktuelle Bogen ist hervorgehoben. Beim
  Phasenwechsel springt die Hervorhebung um, ohne Überblendung.
- Phasenwort und Sekunden laufen weiter als Text. Das entspricht `BreathCurvePresentation.Style.reducedMotion`.

**VoiceOver:**
- Zu jedem Phasenstart eine kurze Ansage („Einatmen“, „Halten“, „Ausatmen“, „Halten“), die eine laufende Ansage
  unterbricht (`accessibilitySpeechQueueAnnouncement: false`). Keine Ansage je Sekunde. Phasen mit 0 s entfallen.
- Die Figur ist **ein** Element: Label „Atemquadrat“ bzw. „Rhythmusring“, Wert z. B. „Halten nach dem Einatmen,
  Zyklus 3 von 12“.
- Bedienelemente (Pause, Beenden) bleiben mindestens 44 pt groß und haben eigene Labels.
- **Risiko:** Bei 3-s-Phasen sind Ansagen knapp. Das ist bei BREATH-001 bisher nur mit Daten geprüft, nicht mit echter
  Sprachausgabe (Punkt offen).

**Technik:** Das Quadrat ist eine `CAShapeLayer`-Bahn mit einer Position aus `BreathSequence.sample` (Phase,
Fortschritt in der Phase). Es läuft am selben Display-Link mit 60/120 Hz und `PresentationTiming`, ohne
SwiftUI-Animationen oder Layer-Animationen, genau wie die Kurve.

## 6. Risiken

| Risiko | Gegenmaßnahme |
|---|---|
| Der Umbau verändert unbemerkt das Verhalten von BREATH-001 (Kurve, Zyklen, Zeiten, Schlüssel) | erster Schritt **reiner Umbau** mit Goldwert-Tests: JSON einer gespeicherten Session, `comparabilityKey`, Kurvenwerte und Phasenwechsel an festen Zeitpunkten; alle Tests grün |
| Neue Enum-Fälle tauchen in Seufzer-Listen auf (`allCases`) | `modes(forDrill:)` und Phasen aus der Folge; Regressionstests (2 Modi, 3 Phasen beim Seufzer) |
| Gold rutscht über gemeinsame Views in BREATH-002 | eigene Figurdatei ohne Gold, Quelltext-Test für den Seufzer-Zweig |
| Haltephasen mit 0 s (Custom) | Abschnitte mit 0 s entfallen in der Folge, es gibt weder Ansage noch Protokolleintrag; Tests |
| Ältere App-Versionen und nicht lesbare Dateien | Das Repository behandelt das schon (`unreadable`); Test in Phase B |
| Werkstatt-Konflikt: `DisplayNames.swift`, `NeuroResetTests.swift`, ggf. `NeuroDesignV3Tests.swift` sind ungespeichert geändert | Diese Dateien erst nach dem Werkstatt-Commit anfassen; vor jedem Schritt `git status`, bei Konflikt dokumentieren und stoppen. Der Umbau (B1) kommt ohne sie aus. |
| Zu kurze VoiceOver-Ansagen bei kurzen Phasen | Gerätetest mit Sprachausgabe (offen seit BREATH-001) |
| Wirkung wird überschätzt | E1, Formulierungsregeln, Test auf verbotene Begriffe |

## 7. Geplanter Ablauf (jeweils Stopp und Freigabe, kein Commit ohne Freigabe)

- **B1 – Umbau der Engine:**
  - `BreathPhase`-Fälle, `BreathSequence`/`BreathSegment`, Engine mit `segments.count`;
  - Drill-Kennung aus der Konfiguration (`BreathSessionRun`, `BreathHistory`, `comparabilityKey`, `BreathInstructions`);
  - Phasenlisten über die Folge;
  - BREATH-001 bitgleich, keine Werkstatt-Datei, keine Box-Übung sichtbar.
- **B2 – BREATH-002 Kern:**
  - `BoxPattern`, `BoxBreathingConfiguration`, `BreathMode.classicBox`/`.customBox` mit `modes(forDrill:)`;
  - Drill-Definition, `BoxBreathingTexts`, Anleitung, Sicherheit;
  - Tests zu Daten und Engine (Zyklen, Ende, Haltephasen mit 0 s, Zwischenspeichern);
  - erst nach dem Werkstatt-Commit von `DisplayNames.swift`/`NeuroResetTests.swift`.
- **C1 – Einstieg:** Karte im Breathwork-Tab, Detailseite, Modusauswahl, Custom-Einstellungen (Stepper in
  1-s-Schritten mit Grenzen), Science Layer (nur DEBUG, in Release gesperrt).
- **C2 – Session:** Atemquadrat bzw. Rhythmusring, Reduce Motion, VoiceOver, Phasenwort ohne Gold.
- **C3 – Verlauf und Fortschritt:** getrennter Verlauf je Modus, Verteilung „Breathwork · Box Breathing“, Home-Zeile.
- **C4 – QA:**
  - Tests, Debug- und Release-Build (Release ohne Science Layer und QC);
  - Gerätemessung bei 60/120 Hz im isolierten QC-Modus;
  - VoiceOver und Haptik am Gerät nur nach Freigabe.

## 8. Offene Entscheidungen

| # | Frage | Empfehlung |
|---|---|---|
| E1 | Umbau der Engine (B1) statt eigener Box-Engine | Umbau |
| E2 | Evidenzstufe | E1 (E2 nur, wenn nur gegen passive Kontrollen gewertet wird) |
| E3 | CO₂-Toleranztest | nicht implementieren |
| E4 | Custom-Grenzen: Einatmen 3–6 s, Halten 0–6 s, Ausatmen 3–8 s, Dauer 1–5 min | wie vorgeschlagen |
| E5 | Darstellung bei ungleichen Phasen | Rhythmusring statt Quadrat |
| E6 | Farbe des Quadrats | Sage Green ohne Gold, Freigabe durch die Werkstatt |
| E7 | Sekundenzähler in der Mitte | ja, dezent, ohne Ansage je Sekunde |
| E8 | Medizinischer Hinweis (Herz, Lunge, Schwangerschaft, Panik) in der Anleitung | ja, als einmaliger Hinweis im Sicherheitsschritt |
| E9 | Name und Untertitel | „Box Breathing“, Untertitel z. B. „Atmen im Quadrat“ |
| E10 | Start von B2 | erst nach dem Werkstatt-Commit der betroffenen Dateien |

## 9. Stand nach B1 (2026-10-27, nicht committet)

**Umgesetzt** (nur Kern und Daten, keine neue Oberfläche, keine Box-Session erreichbar):
- **`BreathSequence`/`BreathSegment`** (`Breath/BreathSequence.swift`): Phasenfolge als Daten. Die Engine taktet jede
  Technik daraus; `phasesPerCycle` ersetzt die feste 3.
- **`BreathPhase`:** neu `holdFull` und `holdEmpty`. Die Seufzer-Phasen stehen in `PhysiologicalSigh.phases`.
- **`BreathMode`:** neu `classicBox` und `customBox`, dazu `drillId` und `modes(forDrill:)`.
- **`BreathModeConfiguration`:** neu `.classicBox`/`.customBox`, dazu `drillId`, `drillVersion` und `sequence`.
  `pattern` ist jetzt optional (nil bei Box).
- **Neue Datei `Breath/BoxBreathing.swift`:** Drill-Definition (E1), `BoxPattern` mit Grenzen und Begrenzung auf die
  Grenzen, `BoxBreathingConfiguration` (`classic()`/`custom(…)`) und `BoxBreathingTexts` (Phasenwörter, Modi,
  Sicherheit).
- **Aus der Konfiguration statt fest eingebaut:** `DrillReference`, `comparabilityKey`, `BreathHistory`,
  `InstructionProtocol`.
- **UI-Listen** (Modusauswahl, Verlauf, Einführung, Strichgrafik, QC-Pfade) zeigen weiterhin nur die Seufzer-Modi und
  -Phasen.

**Nachweis, dass BREATH-001 unverändert ist:** Goldwerte aus dem unveränderten Code `f8690cd` (separate Kopie, kein
Checkout), geprüft in `BreathSequenceTests`.
- Für vier Seufzer-Sessions (Quick Reset, Daily mit Unterbrechung, Daily abgebrochen, eigenes Muster) sind bitgleich:
  Record, Vergleichsschlüssel, Phasenstarts, Kurvenwerte, Labels, Verlaufstitel, Zeit- und Ablauftexte.
- Ebenso bitgleich: alle Seufzer-Texte und die Anleitungs-Fingerprints, d. h. keine erneute Pflichtanleitung.
- Zwei gespeicherte Sessions von `f8690cd` werden genau so gelesen und geschrieben wie von `f8690cd`.

**Dokumentierter Konflikt mit der Werkstatt** (Dateien nicht angefasst):
- `NeuroResetTests.swift`: Die Registry-Liste müsste um BREATH-002 ergänzt werden. Deshalb steht BREATH-002 noch
  **nicht** in `DrillCatalog.breathwork`/`registry()`; ein Test zeigt, dass die Definition gültig und registrierbar
  ist.
- `DisplayNames.swift`: `modeCount` zählt `BreathMode.allCases` und ergibt für den Seufzer jetzt 4 statt 2.
  **Derzeit nirgends sichtbar**, denn die Trainingsbibliothek zeigt nur `model.drills`, und das enthält kein
  Breathwork. Die Änderung ist eine Zeile (`BreathMode.modes(forDrill:).count`) und folgt nach dem Werkstatt-Commit.

**Designentscheidung (freigegeben):** Classic und Custom nutzen dasselbe Atemquadrat.
- Unterschiedliche Phasendauern ändern nur die Geschwindigkeit entlang der Seite. Die Seitenlängen bedeuten keine
  Dauer, und die Sekunden stehen als Text dabei.
- Sage Green, keine Gold-Ausnahme. Damit ist der „Rhythmusring“ aus §5 (Entscheidung E5) verworfen.
- Umsetzung in C2.

**Beobachtung außerhalb von B1:** Das Datumsformat des Repositorys kann beim wiederholten Lesen und Schreiben einer
Session bis zu 2 ms abrunden. Das ist so schon in `f8690cd` und ist als eigene Aufgabe vorgeschlagen.

## 10. Stand nach B2 (2026-10-27, nicht committet)

B1 ist als `2ebd0df` committet. Die Werkstatt hat `DisplayNames.swift` und `NeuroResetTests.swift` noch nicht committet.
Deshalb bleibt BREATH-002 weiter **außerhalb** von Katalog und Registry, und `modeCount` ist nicht korrigiert.

**Umgesetzt:**
- **Kern** (`Breath/BoxBreathingContent.swift`, testbar):
  - DISCOVER-, Modus- und Konfigurationstexte;
  - `BoxBreathingInstructions`: Die Anleitung folgt dem Muster. Haltephasen mit 0 s haben keinen Schritt. Die Texte
    enthalten keine Sekunden; nur das Ein- oder Ausschalten einer Haltephase macht die Anleitung erneut verpflichtend.
  - `BoxBreathingScience`: 6 Themen in den Stufen untersucht, plausibel und nicht ausreichend belegt.
- **Screens** (`Breathwork/BoxBreathingViews.swift`, **nur DEBUG**, über QC-Pfade erreichbar):
  - DISCOVER, Moduswahl mit vollständigem Classic-Protokoll;
  - Custom-Einstellung mit Steppern in den Grenzen, Zyklus- und Gesamtdauer;
  - Pflichtanleitung je Muster;
  - Bereit-Screen mit **deaktiviertem Start**, weil die Session in B3 folgt;
  - Science-Layer-Inhalt.
- **Gemeinsame Bausteine, abwärtskompatibel:**
  - `DrillDiscoverView.subtitle` und `DrillReadyLayout.startUnavailableNote`, beide standardmäßig nil;
  - `InstructionStep.Visual.boxSquare` und `BoxSquareFigure`, als statisches Quadrat in Sage Green ohne Gold;
  - `BreathHistoryView(drillId:)`;
  - Detail-Texte je Drill (`figureNote`, `stopRule`).

**Offen für die Werkstatt:** Im Hero des Science Layers überdeckt das mittige Quadrat den Titel (nur DEBUG-Vorschau).

## 11. Stand nach B3 (2026-10-27, nicht committet)

B2 ist als `3cff537` committet. Die Werkstatt hat `DisplayNames.swift` und `NeuroResetTests.swift` weiterhin nicht
committet. BREATH-002 bleibt deshalb außerhalb des Katalogs; alle Box-Screens kompilieren nur in DEBUG.

**Animation:**
- **Kern** (`Breath/BoxSquarePresentation.swift`, rein und getestet): Aus dem Engine-Frame entstehen Punkt, Füllstand,
  Countdown sowie die aktuelle, erledigte und übersprungene Seite.
  - Auf den senkrechten Seiten liegt der Punkt auf der Höhe des Füllstands (gleicher geglätteter Pegel), auf den
    Halteseiten bewegt er sich gleichmäßig.
  - Alle Seiten sind gleich lang; die Phasendauer bestimmt nur das Tempo.
- **Figur** (`Breathwork/BoxSquareView.swift`, nur DEBUG): Layer werden einmal pro Display-Link-Frame vom gemeinsamen
  Controller gesetzt, ohne implizite Animationen, in Sage Green und ohne Gold.
- **Gemeinsamer Controller:** neues Protokoll `BreathFigureView` (die Kurve von BREATH-001 erfüllt es) und `cues(for:)`
  für Haptik und Ansagen. Dazu kommt `phaseSeconds` für den Countdown. Uhr, Display-Link, Pausen und Speichern sind
  unverändert.

**Bekannte Eigenheit:** Fehlt die Haltephase nach dem Einatmen (0 s), springt der Punkt von oben links nach oben rechts.
Die Seite wird übersprungen, ohne Zeit und ohne einen künstlichen Übergang. Das ist bei der Geräteabnahme subjektiv zu
bewerten.

**Bekannter Designpunkt (unverändert, nur DEBUG):** Im Hero des Science Layers überdeckt das Quadrat den Titel. Eine
Änderung an der gemeinsamen Geometrie gibt es erst nach eigener Freigabe.

**Nicht sichtbar bis zur Registrierung:** Box-Sessions erscheinen im Box-Verlauf, aber nicht in der Breathwork-Karte
des Fortschritts. `BreathworkActivity` liest `DrillCatalog.breathworkDrillIds`, und dort steht BREATH-002 noch nicht.

## 12. Stand nach B5.1 (2026-10-27, nicht committet) und Voraussetzungen für B5.2

B4 ist als `c3d84c2` committet. Die Werkstatt hat `b1c1c41` committet; `DisplayNames.swift` und
`NeuroResetTests.swift` sind frei.

**Umgesetzt in B5.1:**
- **Sicherheitstexte, nur BREATH-002:**
  - Hinweis nach dem Trainingsziel: „Der letzte Zyklus läuft noch zu Ende.“ (`BoxBreathingTexts.finishingNote`;
    BREATH-001 behält „Letzten Atemzyklus vollständig beenden.“);
  - in beiden Haltephasen „Locker bleiben · Nicht pressen“, unter dem Quadrat, mit festem Platz und für VoiceOver
    lesbar, wird aber nie angesagt.
- **Science-Hero:** kompakte Variante `boxSquareCompact` oben rechts, nur für BREATH-002. Bei Accessibility-
  Schriftgrößen tritt sie zurück. Die gemeinsame Hero-Geometrie ist unverändert.
- **Adaptives Session-Layout:**
  - Die Größen stehen in `BoxSessionGeometry` (Kern, getestet).
  - Hochformat: großes Quadrat, scrollbar bei großer Schrift. Querformat: kompaktes Quadrat links, Steuerung rechts.
  - Keine neue Ausrichtungssperre; die bestehende `OrientationLock` (Hochformat) gilt weiter.
- **`modeCount`:** BREATH-001 zählt wieder seine eigenen 2 Modi
  (`BreathMode.modes(forDrill: PhysiologicalSigh.drillId).count`).
- **QC (nur DEBUG):** `FOCUS_QC_ORIENTATION=landscape` für Screenshots des adaptiven Layouts.

**Warum BREATH-002 noch nicht registriert ist:** Jede Registrierung würde die Übung in Release sichtbar machen.
- In `DrillCatalog.registry()`, aber nicht im Breathwork-Katalog: `AppModel.drills` zeigt jeden registrierten Drill
  außerhalb von `breathworkDrillIds` im **Trainingsbereich**.
- Im Breathwork-Katalog: `AppModel.breathworkDrills` zeigt eine Karte im **Breathwork-Tab**.

**Benötigte Änderungen für B5.2 (öffentliche Freischaltung, erst nach der Abnahme):**
1. `DrillCatalog.breathwork = [PhysiologicalSigh.drill, BoxBreathing.drill]`. Damit folgen automatisch:
   - `registry()`,
   - `breathworkDrillIds`, also `BreathworkActivity` (Fortschrittskarte, Home-Zeile),
   - das Breathwork-Symbol in `SessionHistoryView`,
   - die Verteilung „Breathwork · Box Breathing“.
2. `NeuroResetTests`: die erwartete Registry-Liste um `BoxBreathing.drillId` ergänzen.
3. DEBUG-Sperren aufheben:
   - `BoxBreathingViews.swift` und `BoxSquareView.swift` ohne `#if DEBUG`;
   - in `AppRouter` die Box-Routen aus dem DEBUG-Block holen;
   - in `RootView` die Ziele `.neuroDrill(BoxBreathing.drillId)` und `.neuroDrillHistory(BoxBreathing.drillId)` sowie
     die Box-Routen aus `#if DEBUG` holen, ebenso den Zweig `#else` für Plattformen ohne UIKit;
   - in `BreathworkSessionViews` (Figur und Layout) das `#if DEBUG` entfernen.
   - Die QC-Pfade bleiben in DEBUG.
4. `DisplayNames.swift` (keine Werkstatt-Datei mehr in Arbeit):
   - `neuroVisual`: `case BoxBreathing.drillId: .boxSquare`;
   - `modeCount`: `case BoxBreathing.drillId: BreathMode.modes(forDrill: BoxBreathing.drillId).count`;
   - `equipment`: `BoxBreathingTexts.equipment`.
5. `BreathworkViews` (Kartenmetadaten): `breathworkSubtitle` „Atmen im Quadrat“, `breathworkMeta` „3 Min oder
   1–5 Min“ und die gesprochene Fassung.
6. Science Layer bleibt in Release gesperrt, wie bei BREATH-001.
7. Tests anpassen, die heute „nicht erreichbar“ festschreiben (`BoxBreathingIntroTests`, `BoxBreathingSessionTests`,
   `BoxBreathingQualityTests`): Erreichbarkeit nur über den Katalog, Release-Binary mit Box-UI, QC weiterhin ohne.
8. **Voraussetzung:** abgeschlossene Geräteabnahme (VoiceOver, Haptik, Subjektives, Pause und Fortsetzen per Tipp,
   Reduce Motion auf dem Gerät) und die Entscheidung zum Querformat.

## 13. Stand nach B5.2A (2026-10-28, nicht committet)

B5.1 ist als `36c95fe` committet.

**Integration:**
- **Katalog:** `DrillCatalog.breathwork = [PhysiologicalSigh.drill, BoxBreathing.drill]`.
  - Damit folgen `registry()` (eindeutig; eine zweite Registrierung wird abgelehnt), `breathworkDrillIds`,
    `BreathworkActivity` (Fortschritt, Verteilung „Breathwork · Box Breathing“, Home-Zeile) und das
    Breathwork-Symbol im Verlauf.
  - `AppModel.drills` filtert Breathwork weiterhin aus; die Übung erscheint also weder im Trainingsbereich noch bei
    „Today's Focus“.
- **Breathwork-Karte** (`BreathworkViews`): Untertitel „Atmen im Quadrat“, Metadaten „Classic 3 Min · Custom 1–5 Min“,
  Symbol `square`. Die Karte von BREATH-001 ist unverändert.
- **DEBUG-Sperren aufgehoben** für die produktiven Teile: `BoxBreathingViews.swift` (Einführung, Moduswahl, Custom,
  Anleitung, Bereit, Session-Layout), `BoxSquareView.swift`, die Box-Routen in `AppRouter` und `RootView` sowie Figur und
  Layout in `BreathworkSessionViews`.
- **Weiterhin nur DEBUG:** QC-Pfade (`xmodes`, `xsteps`, `xready`, `xstart`), Fixture-Modus, die QC-Schalter
  (`FOCUS_QC_BOX_HAPTICS`, `FOCUS_QC_ORIENTATION`) und der Science Layer samt seinem DISCOVER-Link.
- **Daten:** unverändert v3; `BreathSessionEngine`, `BreathSessionRun` und `BreathRecord` werden gemeinsam genutzt.
  Keine Migration.

**Nicht umgesetzt – Konflikt mit der Werkstatt:** `DisplayNames.swift` hat offene Werkstatt-Änderungen
(`homeSymbol`, V7). Deshalb fehlen dort noch die Einträge für BREATH-002: `neuroVisual` (`.boxSquare`), `modeCount`
(`BreathMode.modes(forDrill:).count`) und `equipment` (`BoxBreathingTexts.equipment`). Sie werden derzeit **nirgends
angezeigt**: Diese Felder erscheinen nur in der Trainingsbibliothek und bei „Today's Focus“, und beide zeigen kein
Breathwork. Die Modi kommen ohnehin aus `BreathMode.modes(forDrill:)`, zwei je Übung. Die Einträge folgen nach dem
Werkstatt-Commit.

**Release-Durchlauf** (Release-Build, eigener QC-Simulator, ohne QC-Route, frische App ohne Daten):
- Breathwork-Tab mit Box-Breathing-Karte → Einführung (ohne Science-Link) → Moduswahl → Custom → Bereit →
  „Training starten“ → Pflichtanleitung (6 Schritte, kein Überspringen) → Bereit → Session (Quadrat, Countdown, Hinweis)
  → ✕ → „Training beenden“.
- Ergebnis: „Atemübung beendet · Custom Box“, 1 von 12 Zyklen, 30 s aktiv, 41 s mit Pausen.
- „Fertig“ führt zur Einführung, der Verlauf zeigt Classic und Custom getrennt und den Eintrag „Abgebrochen“.
- Nach dem App-Neustart ist die Session erhalten; im Fortschritt stehen 30 s, „Breathwork · Box Breathing“,
  1 Session und 1 Atemzyklus.
- BREATH-001 ist daneben unverändert erreichbar.

## 14. Stand nach B5.2B (2026-10-28, nicht committet)

- **Keine Code-Änderung gegenüber B5.2A.** B5.2B ist reine Abnahme, siehe `BREATH_002_QA.md` §15.
  - Release-Durchlauf im Simulator: Classic vollständig (12 Zyklen, 192 000 ms) und Quick Reset (1 Zyklus).
  - Getrennter Verlauf je Modus, getrennte `drillId` und `modeId`, Fortschritt für beide Übungen, Persistenz nach
    Neustart.
  - 590 Tests grün, Debug- und Release-Build grün.
- **Release-Grenze bestätigt:**
  - Enthalten: Box-Screens.
  - Nicht enthalten: QC-Pfade, Fixture, Diagnose und die Science-Layer-Ansicht.
  - Die Science-Texte von `BoxBreathingScience` liegen als FocusCore-Daten im Binary, sind aber nicht erreichbar.
    Wenn gewünscht, lässt sich das später per `#if DEBUG` um die Daten ändern; nicht Teil dieser Phase.
- **`DisplayNames.swift`:** Die Werkstatt-Änderungen sind weiter offen, daher sind die drei BREATH-002-Einträge weiter
  zurückgestellt (§13). Sie folgen nach dem Werkstatt-Commit als kleiner eigener Commit.

## 15. Abschluss BREATH-002 (2026-10-28)

**Commits nach dem Integrations-Commit `40cd032`:**

| Commit | Inhalt |
|---|---|
| `afae4c1` fix: exclude box breathing science data from release builds | `BreathScienceItem` und `BoxBreathingScience` stehen in `#if DEBUG`, wie die Science-Layer-Vorschau selbst. Produktive Texte bleiben. |
| `2acc49b` feat: add box breathing display metadata | `DisplayNames`: `neuroVisual` `.boxSquare`, `modeCount` über `BreathMode.modes(forDrill:)`, `equipment` = `BoxBreathingTexts.equipment`. Nach dem Werkstatt-Commit `96842f1` umgesetzt; BREATH-001 unverändert. |
| `c35c84b` fix: name only active phases in box breathing ready points | `BoxBreathingTexts.readyPoints(_:)` nennt nur Phasen, die stattfinden. `readyPoints` (Classic) bleibt textgleich. |
| `9c95e67` fix: stack box breathing facts with accessibility text sizes | `BoxFactRow` (privat in `BoxBreathingViews.swift`): bei Accessibility-Größen Bezeichnung über Wert. Gemeinsame Layouts unverändert. |

**Damit erledigt:**
- Die DisplayNames-Lücke aus §13.
- Der Hinweis zu den Science-Texten im Release-Binary aus §14.

**Unverändert:**
- Datenformat v3, keine Migration.
- Engine, Timing und BREATH-001 (Golden-Tests bit-identisch).
- Hochformat-Sperre.
- QC, Fixture und Diagnose bleiben DEBUG-only.

**Prüfnachweise:** `BREATH_002_QA.md` §16, getrennt nach Unit-Tests, Simulator und Gerät. Für die externe
Veröffentlichung stehen noch die finale Geräteabnahme und die Accessibility-Abnahme auf dem Gerät aus (QA §16.5).

## 16. Geräteabnahme 2026-10-29

- **Status:** IMPLEMENTATION COMPLETE – DEVICE QA PASSED (Ausnahme: VoiceOver-Sonderfälle nach Produktentscheidung
  nicht geprüft). Details in `BREATH_002_QA.md` §17–§18.
- **Fix aus der Geräteabnahme:** `f1d22b8`. `BoxReadyView` übernimmt Haptik und Endton aus der übergebenen
  Konfiguration; vorher gingen sie auf dem Weg über die Pflichtanleitung verloren.
- **Testinstallation:** eigene Bundle-ID `de.mauricedehler.focusapp.qa`, nur als Build-Parameter gesetzt. Projektdatei und
  produktive Bundle-ID bleiben unverändert.
