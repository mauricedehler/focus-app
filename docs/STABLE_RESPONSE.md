# Stable Response (Phase 4)

Erster vollständiger Cognitive-Core-Drill für Sustained Attention.
**Ziel ist nicht maximale Geschwindigkeit**, sondern: schnell genug + genau + gleichmäßig.

| | |
|---|---|
| Fähigkeit | Sustained Attention |
| Primäres Ziel | Attention Stability |
| Sekundäres Ziel | Response Control |
| Neuro-Rolle | Cognitive Core |
| Evidenz | E2 (research-supported, PVT-artig) — diese Implementierung ist nicht validiert |
| Drill-Version | 2 |

## Ablauf

```
Anleitung → Übung (5 Trials, block 0, isPractice) → Halt → „Hauptteil starten“
→ Hauptteil (3 × 20 Trials, durchgehend) → Abschluss → Analyse → Speichern → Ergebnis
Hintergrund/Unterbrechung → aktiver Trial invalid (interrupted) → „Fortsetzen / Beenden“
Beenden → aktiver Trial invalid (sessionCancelled) → Session aborted, trotzdem gespeichert
```

Ein Reiz (Punkt, Systemfarbe), keine Animation, kein Feedback während der Aufgabe, keine Belohnungseffekte.

## Parameter (Level 1, vorläufige Pilotwerte)

| Parameter | Wert |
|---|---|
| Foreperiod (Teil des Inter-Stimulus-Intervalls) | gleichverteilt 1 000–4 000 ms, pro Trial als `plannedForeperiodMs` gespeichert |
| Antwortfenster | 1 500 ms ab geschätztem Onset → danach Auslassung |
| Antizipationsschwelle | 100 ms |
| Antwort beendet Trial | ja; nächste Foreperiod startet ab Antwort |
| Übung / Blöcke | 5 / 3 × 20 |

Konfigurierbar über `DifficultyConfiguration`; die verwendete Konfiguration wird pro Session in
`DrillReference.difficulty` gespeichert.

## Antwortklassifikation

Siehe docs/TIMING.md. Kurz: gültig (Treffer, RT = gemessene Touch-Zeit − **geschätzter** Onset),
vorzeitig, Auslassung (Timeout), doppelt (extra), zu spät, vor Trial-Start, ungültig mit Grund
(`interrupted`, `sessionCancelled`, `stimulusNotPresented`). Rohzeitstempel bleiben unverändert.

## Metriken (`SessionAnalysis`, Definitionen v3)

Nur gültige, gewertete Trials (keine Übung, keine ungültigen), RT-Basis nur Treffer (keine vorzeitigen):
Anzahl, Median, Mittel, SD, CV, IQR, Min, Max, MAD; Auslassungen, vorzeitige Reaktionen, ungültige Trials;
vorläufige Lapse-Schwelle `max(500 ms, Median + 2,5 × MAD)` (MAD unskaliert), Lapse-Anzahl und -Rate
(Auslassungen zählen mit); Schwelle samt Basis (Median, MAD, n) wird gespeichert, `isProvisional = true`.

### Fokus über Zeit (Time-on-Task)

Methode `equalThirdsByScoredTrialOrder`: gewertete Trials nach `trialIndex` in drei gleich große Abschnitte
(Rest auf frühe Abschnitte, 61 → 21/20/20; ungültige Trials behalten ihren Platz). Pro Abschnitt: n, gültig,
Treffer, Auslassungen, vorzeitig, Lapses (Session-Schwelle), RT-Verteilung. Dazu OLS-Steigung der RT über die Zeit
und Median-Differenz Ende − Anfang. **Rein beschreibend, kein Ermüdungs-Score.**

## Datenqualität (vorläufige Regeln, `DataQualityPolicy.provisional`)

| Status | Gründe |
|---|---|
| ungültig | nicht abgeschlossen · < 50 % gültige gewertete Trials · < 10 Reaktionszeiten |
| mit Vorbehalt | Unterbrechung · einzelne ungültige Trials · Simulator · synthetische Antworten · > 10 % späte Callbacks · nicht korrigierbare späte Callbacks · > 5 % Onsets > 1 Frame |
| verwendbar | keiner der Gründe |

Die Schwellen sind Engineering-Entscheidungen, keine validierten Grenzwerte; sie werden mit jeder Bewertung
gespeichert. Schlechte Sessions werden **nie verworfen**, nur gekennzeichnet.

Unabhängig davon gilt `reactionTimesProvisional = true`, bis die Gerätemessungen aus docs/TIMING.md vorliegen.

## Ergebnisanzeige

Deutsch, neutral, verhaltensbezogen: Datenqualität, Reaktionszeit, Reaktionsstabilität (SD, CV, IQR),
Auslassungen & vorzeitige Reaktionen, deutlich verzögerte/ausgelassene Reaktionen (vorläufige Schwelle),
Fokus über Zeit. Keine Normen, kein 0–100-Score, keine Neuro-Aussagen.

## DEBUG

- Entwickler-Details (nur DEBUG): Rohzeitstempel pro Trial, geschätzter Onset-Fehler, Schätzmethode,
  Callback-nach-Target, ISI, Klassifikation, Lapse-Basis, Metrik-Eingaben, Frame-Statistik des Live-Laufs.
- Testmodus „synthetische Antworten“ (nur DEBUG): Software-Antworten über denselben Antwortpfad
  (`handleResponse`), Session mit `inputMethod = synthetic` gekennzeichnet → Datenqualität „mit Vorbehalt“.
  Simulator-Automatisierung: `SIMCTL_CHILD_FOCUS_SYNTHETIC_RESPONSES=1 xcrun simctl launch …`.
  Synthetische Daten sind **nie** echte Probandendaten.

## Offene Punkte / Grenzen

- RTs sind vorläufig: keine Gerätevalidierung (60/120 Hz), kein Pixel-Onset, keine Touch-Latenz-Messung.
- Frame-Samples werden nicht in der Session gespeichert (nur DEBUG-Anzeige des Live-Laufs).
- Qualitätsschwellen, Lapse-Strategie und Drill-Parameter sind vorläufig.
- Der Touch-Pfad mit echten Fingertipps wurde im Simulator nur stichprobenartig geprüft (Tool-Taps).
