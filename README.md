# Focus App — v0.1 Sustained Attention Lab

Eigenständige iOS-App für bewusste Aufmerksamkeitssteuerung. Leitsatz:
*„Erfolg ist, wenn der Nutzer unsere App schließt und sich auf das Leben konzentriert."*

Produktvorgabe: [docs/PROJECT_BRIEF.md](docs/PROJECT_BRIEF.md) · Arbeitsregeln: [CLAUDE.md](CLAUDE.md)

## Architektur

```
App/FocusApp/          @main-Einstieg (iOS), hält AppModel + AppRouter
Sources/FocusUI/       SwiftUI-Shell: Navigation, Home, Verlauf, Session-Detail, Über & Sicherheit
Sources/FocusCore/     reine Domäne, ohne UI-Imports
  Taxonomy/            Fähigkeiten, Trainingsphasen, Drill-Kategorien, Session-Arten
  Drills/              DrillDefinition, DifficultyConfiguration, EvidenceMetadata, SafetyMetadata,
                       ProgressionRules, Validierung + DrillRegistry
  Records/             TrialRecord (Rohdaten), SessionRecord
  Readiness/           ReadinessModel (versionierte Items, nur Rohantworten)
  Session/             SessionLifecycle (Zustandsmaschine mit Event-Log)
  Metrics/             Statistics, MetricConfiguration, MetricCalculator
  Persistence/         SessionRepository (Protokoll), FileSessionRepository (JSON)
Tests/FocusCoreTests/  Unit-Tests für Modelle, Lifecycle, Metriken, Persistenz
Drafts/                nicht kompilierte Entwürfe (Phase 2) und ersetzte Dateien
```

Abhängigkeiten: keine externen. `FocusUI` → `FocusCore`, nie umgekehrt.

## Bauen & Testen

```bash
swift build
swift test
```

Läuft mit den Xcode Command Line Tools (gegen das macOS-SDK). Für das iOS-App-Target und den
Simulator wird Xcode benötigt (siehe Phase-2-Voraussetzungen).

## Phasen

- [x] **Phase 1 — Foundation:** App-Shell, Navigation, Domänenmodelle, Session-Lifecycle,
      MetricCalculator-Grundlage, lokale Persistenz, Unit-Tests
- [ ] Phase 2 — erste Drills (nach Freigabe)
