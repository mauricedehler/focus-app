# Focus App — Arbeitsregeln für Claude

Eigenständige iOS-App für Aufmerksamkeits-/Fokustraining. **Komplett getrennt von der
"Performance App" (`~/projekte/performance-lab`)** — keine Architektur, Marke, Features oder Konzepte mischen.

Vollständiger Produkt-Brief: [docs/PROJECT_BRIEF.md](docs/PROJECT_BRIEF.md). Bei Zweifeln dort nachlesen.

## Aktueller Stand
- v0.1 = **Sustained Attention Lab** (vertikaler Slice: ASSESS → PRIME → TRAIN → TRANSFER → MEASURE).
  Nicht alle sieben Fähigkeiten auf einmal bauen.
- Umsetzung in **kontrollierten Phasen**; nach jeder Phase stoppen und auf Freigabe warten.
  Phase 1 (Foundation) und Phase-2-Foundation (Laufzeit, Timing, Drill-Definitionen) sind umgesetzt.
  Noch **keine Drill-Bildschirme, kein F-CPT**.
- Schichten: `FocusCore` (reine Domäne, kein SwiftUI/UIKit) ← `FocusUI` (SwiftUI + UIKit-Laufzeit)
  ← `App/FocusApp.xcodeproj` (iOS-Target, bindet das lokale Package ein, keine eigenen Modelle).
- Bauen/Testen: `swift test` (Package) und `xcodebuild … -scheme FocusApp` (iOS). `xcode-select` zeigt
  ggf. noch auf die CLT → `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` voranstellen.
  Im Package kein `@State` (Makro-Plugin fehlt bei reinem CLT-Build); App-State gehört in `App/`.
- Phase 3 (Timing-Diagnose, DEBUG-only) abgeschlossen; Datenformat **v2**. Zeitfelder strikt getrennt:
  geplant / gemessen / vom System vorhergesagt / geschätzt (`PresentationTiming`). Nie „actual“ für
  Darstellungszeiten verwenden. Gerätemessungen (60/120 Hz) stehen aus → docs/TIMING.md.
- Phase 4 (Stable Response) umgesetzt; Datenformat **v3**; Metrik-Definitionen v3. RTs bleiben
  **vorläufig**, bis die Gerätemessungen vorliegen (`SessionAnalysis.reactionTimesProvisional`).
  Nächste Drills / F-CPT / adaptives Training / Scoring nur nach Freigabe → docs/STABLE_RESPONSE.md.
- Timing: siehe [docs/TIMING.md](docs/TIMING.md). Logik (`TrialStateMachine`) ist uhrfrei,
  Zeit kommt vom `DisplayLinkTrialRunner`; Rendering nur über `StimulusPresenter`.
- Metrik-Entscheidungen (freigegeben, vorläufig): Lapse-Schwelle `max(500 ms, Median + 2,5 × MAD)`
  (MAD unskaliert, nur gültige gewertete Nicht-Übungs-RTs, nicht-klinisch); d′/c mit log-linearer
  Korrektur (Hautus), Roh- und korrigierte Raten werden mitgespeichert.
- Formel-Parameter sind pro Drill **explizit** in `MetricConfiguration` zu setzen — keine stillen Defaults.
- `Drafts/superseded/`: ersetzte Vor-Phase-1-Dateien (nicht im Repo, kann gelöscht werden).

## Prioritäten (in dieser Reihenfolge)
1. korrekte Task-Logik 2. zuverlässiges Event-Logging 3. saubere Datenmodelle
4. reproduzierbare Sessions (Seed) 5. Metriken 6. sichere Progression 7. UX 8. Optik

## Harte Regeln
- **Keine erfundenen Neuro-Claims** („aktiviert den Frontallappen", „Dopamin-Reset", Diagnosen).
  Funktional formulieren: „trainiert visuelle Zielstabilität", „Reaktionszeiten heute weniger stabil".
- Keine Diagnose (kein ADHS-Tool, keine Medizin). Green-Zone-Sicherheit, Stopp-Kriterien beachten.
- **Trial-Rohdaten immer erhalten**; Metriken werden aus Rohdaten neu berechnet, nie nur Aggregate speichern.
- Geplanter **und** tatsächlicher Stimulus-Onset speichern; Zeitfehler sichtbar machen, nicht verstecken.
- Keine finalen Gewichtungs-/Score-Formeln erfinden — erst empirisch validieren.
- Capacity ≠ Today's Performance ≠ Readiness.
- Ein-Variablen-Progression, Mastery-basiert, blockweise (nicht trial-weise).
- Kein Gamification/Social/Leaderboard/Streak-Druck/Slot-Machine-Rewards. Ruhiges, minimales UI;
  während Fokus-Sessions keine Interaktion.
- Privacy by design: Verhaltens-Metadaten statt Inhalte; App muss ohne Kamera funktionieren.
- Drills als Daten (`DrillDefinition`) hinzufügen, nicht als hart codierte Einzel-Screens.
- **Vor größeren Produkt-/Architekturänderungen fragen.**

Prüffrage für jedes Feature: *„Hilft das dem Nutzer, Aufmerksamkeit in der echten Welt bewusster zu steuern?"*

## Konventionen
- Code/Identifier Englisch, Doku Deutsch. Commit-Messages Deutsch mit `feat:`/`fix:`-Prefix.
- Swift 6, strict concurrency; Typen `Sendable`/`Codable`.
- Zeiten in der Engine: Millisekunden seit Session-Start aus monotoner Uhr
  (`CACurrentMediaTime` / `UITouch.timestamp`), nie `Date()` für RT.
