# Focus App — v0.1 Sustained Attention Lab

Eigenständige iOS-App für bewusste Aufmerksamkeitssteuerung. Leitsatz:
*„Erfolg ist, wenn der Nutzer unsere App schließt und sich auf das Leben konzentriert."*

Produktvorgabe: [docs/PROJECT_BRIEF.md](docs/PROJECT_BRIEF.md) · Arbeitsregeln: [CLAUDE.md](CLAUDE.md)

## Architektur

```
App/FocusApp.xcodeproj iOS-App-Projekt (bindet das lokale Package ein)
App/FocusApp/          @main-Einstieg (iOS), hält AppModel + AppRouter
Sources/FocusUI/       SwiftUI-Shell: Navigation, Home, Verlauf, Session-Detail, Über & Sicherheit
  Drills/              TrialDrillController + TrialDrillView (Session-Ablauf), DrillResultView (+ DEBUG-Details)
  Diagnostics/         Timing-Diagnose (nur DEBUG)
  Runtime/             iOS-Timing: DisplayLinkTrialRunner, StimulusCanvasView (UIKit)
Sources/FocusCore/     reine Domäne, ohne UI-Imports
  Taxonomy/            Fähigkeiten, Trainingsphasen, Drill-Kategorien, Session-Arten
  Drills/              DrillDefinition, DifficultyConfiguration, EvidenceMetadata, SafetyMetadata,
                       ProgressionRules, Validierung + DrillRegistry, DrillCatalog (3 Drills)
  Records/             TrialRecord (Rohdaten), SessionRecord
  Readiness/           ReadinessModel (versionierte Items, nur Rohantworten)
  Session/             SessionLifecycle (Zustandsmaschine mit Event-Log)
  Metrics/             Statistics, MetricConfiguration, MetricCalculator
  Persistence/         SessionRepository (Protokoll), FileSessionRepository (JSON)
  Runtime/             SessionClock, TrialScheduler (Seed), TrialStateMachine (uhrfrei)
Tests/FocusCoreTests/  Unit-Tests für Modelle, Lifecycle, Metriken, Persistenz
docs/TIMING.md         Timing-Architektur, Zeitstempel-Bedeutung, Fehlerquellen, Gerätemessplan
docs/STABLE_RESPONSE.md  Stable Response: Ablauf, Metriken, Datenqualität, Grenzen
```

Abhängigkeiten: keine externen. `FocusUI` → `FocusCore`, nie umgekehrt.

## Bauen & Testen

```bash
swift test
```

```bash
cd App && xcodebuild build -project FocusApp.xcodeproj -scheme FocusApp -destination 'generic/platform=iOS Simulator'
```

Falls `xcode-select -p` noch auf die Command Line Tools zeigt, `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` voranstellen.

## Phasen

- [x] **Phase 1 — Foundation:** App-Shell, Navigation, Domänenmodelle, Session-Lifecycle,
      MetricCalculator-Grundlage, lokale Persistenz, Unit-Tests
- [x] **Phase 2 Foundation:** iOS-Projekt, Trial-Laufzeit + Timing, Metrik-Entscheidungen, 3 Drill-Definitionen
- [x] **Phase 3 — Timing-Diagnose** (DEBUG), Datenformat v2 → [docs/TIMING.md](docs/TIMING.md)
- [x] **Phase 4 — Stable Response**: vollständiger Session-Ablauf, Analyse, Datenqualität, Ergebnisanzeige,
      Datenformat v3 → [docs/STABLE_RESPONSE.md](docs/STABLE_RESPONSE.md)
- [ ] Gerätemessungen 60/120 Hz (RTs bis dahin vorläufig)
- [ ] Weitere Drills (Continuous Shapes, Central Fixation), F-CPT — nur nach Freigabe
