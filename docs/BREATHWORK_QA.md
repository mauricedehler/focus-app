# BREATH-001 – Qualitätsbericht (C4, final)

**Status: Technisch für interne Tests freigegeben – abschließende Geräte- und Accessibility-Abnahme offen.**

Stand 2026-10-27. Geprüfter Code: Phase A `2315d91`, B `eac31be`, C1 `6192edf`, C2 `d70b8fc`, C3 `1bc5e15` und der C4-Fix
„Zwischenspeicherung nach jedem vollständigen Atemzyklus“ (dieser Commit). Prüfumgebung: eigene Simulatoren
„Breath QC iPhone 17e“ (390 pt) und „Breath QC iPhone 18 Pro“ (iOS 27); physisches iPhone 16 Pro (iPhone17,1), Debug-Build,
isolierter QC-Fixture-Modus (`FOCUS_QC_FIXTURE`) – echte Nutzerdaten wurden weder gelesen noch geschrieben.

Kennzeichnung: **[A]** automatisch geprüft · **[S]** Sichtprüfung im Simulator · **[G]** Messung auf dem Gerät ·
**[M]** manuell/subjektiv – noch offen.

## 1. Nutzerablauf

| Prüfpunkt | Ergebnis | Art |
|---|---|---|
| Breathwork-Tab → Karte → DISCOVER | korrekt | S |
| Erste Durchführung: Anleitung verpflichtend (kein „Überspringen“ in allen 5 Schritten) | korrekt | S, A |
| Erneute Durchführung: Moduswahl führt direkt zu „Bereit“ | korrekt | S, A |
| Bereit: Sicherheitshinweise zuerst, 1/2/3 Zyklen, Haptik und Endton standardmäßig aus | korrekt; Ablauf/Dauer aktualisieren sich (3 Zyklen → 26 s) | S |
| Quick Reset 1 / 2 / 3 Zyklen | exakt die gewählte Zahl vollständiger Zyklen (Sim: 1 → 9 s, 3 → 26 s) | S, A |
| Daily Regulation | Ziel 5:00 Min, Ende nach vollständiger Ausatmung: 35/35 Zyklen, 308 000 ms, 105 Phasenwechsel | S, A, G |
| Pause / Fortsetzen | Darstellung steht still; Fortsetzen an derselben Stelle (3 Zyklen, 26 s aktiv, 31 s mit Pause) | S, A |
| Vorzeitiger Abbruch | „Atemübung beendet“, „x von y“ Zyklen, nie „abgeschlossen“ | S, A |
| Hintergrundwechsel | Pause mit Hinweis „App war im Hintergrund“; auf dem Gerät 1 × 7,9 s, korrekt fortgesetzt | S, A, G |
| Wiederherstellung offener Sessions | Hinweis auf Home → „Beenden und speichern“ → „Nach App-Ende beendet – nicht regulär abgeschlossen“ | S |
| Home, Verlauf, Fortschritt | Name, Wind-Symbol, „Breathwork · Modus · Status“, tatsächliche Dauer, Zyklen; Today's Focus ohne Breathwork | S, A |

## 2. Unterbrechungen und Wiederherstellung (C4-Fix)

**Fehler:** Nach einem harten App-Ende (Prozess beendet) zeigte die wiederhergestellte Session „keine Trainingszeit“,
obwohl bereits geatmet wurde – zwischengespeichert wurde nur bei Start, Trainingsbeginn und Pause.

**Behebung:** Nach jedem vollständigen Atemzyklus werden vollständige Zyklen und aktive Zeit in den `BreathRecord`
übernommen und autogespeichert (≈ alle 8,8 s, nie pro Frame). Kein neues Datenfeld, Format v3 unverändert.

**Nachweis:**
- Simulator: harter Abbruch nach ~10 s → wiederhergestellte Session behält 0:09 und 1 vollständigen Zyklus; nach
  „Beenden und speichern“ ein einziger Eintrag „Nach App-Ende beendet – nicht regulär abgeschlossen“. [S]
- Tests: Record nach jedem Zyklus aktuell; mehrfache Autosaves + Abschluss im Datei-Repository ergeben genau **einen**
  Eintrag (gleiche Session-ID); offene Session nach Zyklus 1 behält Zyklus und Zeit; v3-Dekodierung ohne optionale
  Felder. [A]

Nicht abgedeckt (unverändertes Verhalten): Zeit eines angefangenen, noch nicht vollständigen Zyklus geht bei einem harten
App-Ende verloren (höchstens ~8,8 s). Bei Pause/Hintergrund wird der genaue Stand gespeichert.

## 3. Automatisierte Tests [A]

- `swift test`: **514/514** grün (inkl. paralleler Tests der Design-Werkstatt).
- iOS-Build Debug (Simulator 17e/18 Pro, iPhone 16 Pro) und **Release** (Simulator): erfolgreich.
- Release-Binary: Science Layer („Die Wissenschaft hinter der Übung“), Quellenangaben und QC-Schalter **nicht enthalten**.
- Abgedeckt u. a.: Atemkurve (drei Phasen, kein Sinus, stetig), Engine (Phasenfolge, Zyklen, Daily-Ende, Pause, Abbruch),
  60/120-Hz-Simulation mit Jitter und ausgelassenen Frames, Reduce Motion, Timing-Aufzeichnung, InstructionGate,
  Verlauf/Fortschritt/Home, keine Scores, Text-Audit, Rückwärtskompatibilität.

## 4. Gerätemessung 60 Hz [G]

iPhone 16 Pro, **Stromsparmodus an** (laut Session-Protokoll zu Beginn und Ende), Thermik nominal. Daily Regulation,
regulär abgeschlossen, 35/35 Zyklen, 308 000 ms aktiv.

| Wert | Ergebnis |
|---|---|
| Angefordert / beobachtet | 120 Hz angefordert, **60,0 Hz beobachtet** (Median 16,669 ms) – gemessen, nicht aus der Einstellung abgeleitet |
| Frames | 18 440 |
| p95 / Max / SD | 16,670 ms / 66,7 ms / 0,96 ms |
| Verspätete Callbacks | 0 |
| Lange Intervalle (> 1,5 × Median) | 20 (0,11 %) |
| Phasenwechsel | 105, Reihenfolge korrekt |
| Erkennungsverzug (erkannt − geplant) | 0,00 / 8,56 / 16,66 ms (min/median/max) – stets innerhalb eines Frames |
| Callback vor `targetTimestamp` | median 17,6 ms |
| Unterbrechung | 1 × App im Hintergrund nach 4:29 min, 7,9 s; pausiert, fortgesetzt, nicht in der aktiven Zeit |

## 5. Gerätemessung 120 Hz [G]

Gleiches Gerät, Stromsparmodus aus, Thermik nominal. Daily Regulation, regulär abgeschlossen, 35/35, 308 000 ms.

| Wert | Ergebnis |
|---|---|
| Angefordert / beobachtet | 120 Hz / **120,0 Hz** (Median 8,335 ms) |
| Frames | 36 772 |
| p95 / Max / SD | 8,335 ms / 79,9 ms / 1,42 ms |
| Verspätete Callbacks | 0 |
| Lange Intervalle | 42 (0,11 %) – einzelne kurze Hänger, größter ≈ 80 ms |
| Phasenwechsel | 105, Reihenfolge korrekt |
| Erkennungsverzug | 0,14 / 4,05 / 8,32 ms – stets innerhalb eines Frames |
| Callback vor `targetTimestamp` | median 9,25 ms |

Frühere Kurzmessung (C2, 1 Zyklus, 120 Hz): 1 056 Frames, Median 8,335 ms, 0 verspätet, 0 lange Intervalle.

### Einschränkungen der Display-Link-Messungen

- Gemessen werden **Display-Link-Zeitpunkte**: Callback-Zeit (gemessen), `targetTimestamp` (Systemvorhersage) und eine
  daraus abgeleitete Anzeigeschätzung. iOS liefert keinen gemessenen Pixel-/Photonenzeitpunkt – die tatsächliche
  Bildschirmdarstellung ist **nicht** gemessen und wird nirgends so bezeichnet.
- Pro Session wird nur eine Zusammenfassung gespeichert (keine Einzelframes); „lange Intervalle“ sind relativ zum
  Median definiert.
- Simulatorwerte (z. B. 60 Hz und viele verspätete Callbacks) sind keine Gerätewerte und gehen nicht in die Bewertung ein.
- Gemessen auf einem Gerät (iPhone 16 Pro) mit Debug-Build; iPhone 17e / Release-Build nicht auf Hardware gemessen.

## 6. VoiceOver – **noch nicht durchgeführt [M]**

Umgesetzt und per Code-Test abgesichert: genau ein Wort pro Phase („Einatmen“, „Nachatmen“, „Ausatmen“); jede neue
Ansage unterbricht eine laufende (`accessibilitySpeechQueueAnnouncement: false`); Kurve für VoiceOver ausgeblendet,
Phasenwort als sich häufig ändernd gekennzeichnet. **Offen:** echte Sprachausgabe auf dem iPhone, insbesondere der
Übergang Nachatmen (0,8 s) → Ausatmen, Überlagerungen, Nutzbarkeit ohne Blick auf den Bildschirm.

## 7. Haptik – **noch nicht durchgeführt [M]**

Umgesetzt: `UIImpactFeedbackGenerator(.soft)` zu Beginn jeder Phase, standardmäßig aus; in der Pause läuft kein Frame →
keine Haptik. Schalterübernahme im Simulator geprüft. **Offen:** Wahrnehmbarkeit, Intensität und subjektive
Synchronität auf dem Gerät.

## 8. Animation, Design, Accessibility

- Kurve: zwei klar unterscheidbare Anstiege, verlängerte Ausatmung, gleichmäßiger Punkt, keine Sprünge an Zyklusgrenzen [S];
  auf dem Gerät messtechnisch stabil [G]; subjektive Sichtprüfung am Gerät offen [M].
- Gold (`warmGold`) ausschließlich in Kurve, Lichtpunkt, Lichtschein und Phasenwort (genehmigte Ausnahme, Regeltest
  `NeuroDesignV3Tests`); alle übrigen Elemente im V5-Designsystem.
- Kontraste [A]: Phasenwort Gold/Schwarz 9,15 : 1 · textSecondary 13,6 : 1 · textMuted 7,5 : 1 · Kurvenspur (Deko) 2,1 : 1.
- Reduce Motion: statische Kurve, aktuelle Phase hervorgehoben, kein bewegter Punkt, kein Leuchten [S, A].
- Große Schrift bis AX3, Hochformat, 390 pt: Session und Ergebnis gut lesbar [S]; Touch-Ziele ≥ 44 pt.

## 9. Wissenschaft und Sicherheit [A]

- Text-Audit aller nutzersichtbaren Breathwork-Texte und Science-Inhalte: „maximal“, „optimal“, „Konzentration“ nur
  verneinend oder als offene Frage; keine Parasympathikus-, Nervensystem-, Hormon- oder Heilsaussagen.
- Sicherheitshinweise vor der Durchführung (Pflicht-Anleitung, Bereit-Bildschirm), inkl. Abbruch bei Schwindel,
  Benommenheit, Kribbeln, Atemnot oder Unwohlsein.
- **Bleibende Einschränkungen:**
  - Die Stanford-Studie (Balban et al. 2023) untersucht **tägliches** Cyclic Sighing (5 Minuten, ca. 1 Monat).
  - **Quick Reset** (1–3 Zyklen) besitzt eine schwächere direkte Evidenzgrundlage – nicht direkt untersucht.
  - Die Atemzeiten 2,0 / 0,8 / 6,0 s sind **Designparameter**, keine validierte optimale Atemfrequenz.
  - **Keine nachgewiesene unmittelbare Verbesserung der Konzentrationsleistung.**
- Der Science Layer bleibt in Release-Builds gesperrt (Binary geprüft).

## 10. Datenintegrität [A]

- Keine BREATH-Änderung an anderen Drills, Assessments oder Metriken (Dateiprüfung aller BREATH-Commits).
- Datenformat **v3**, rückwärtskompatibel (optionale Felder; ältere Sessions dekodieren unverändert).
- Abgebrochene und offene Sessions zählen nie als regulär abgeschlossen; sie werden getrennt ausgewiesen.
- Keine doppelten Session-Einträge (eine Datei je Session-ID, Autosave und Abschluss überschreiben denselben Eintrag).
- Gerätetests nur im isolierten QC-Modus; keine unbeabsichtigten Änderungen an echten Nutzerdaten.

## 11. Offene Punkte (nicht abgeschlossen)

1. **VoiceOver:** echte Sprachausgabe auf dem iPhone testen; Übergang Nachatmen → Ausatmen prüfen.
   Protokoll: VoiceOver an (Einstellungen › Bedienungshilfen), Breathwork › Physiologischer Seufzer › Quick Reset ›
   Bereit: 3 Zyklen, starten, Augen schließen; Verständlichkeit, Rechtzeitigkeit, Überlagerungen, Unterbrechung älterer
   Ansagen und Nutzbarkeit ohne Bildschirm beurteilen.
2. **Haptik:** Wahrnehmbarkeit und Intensität der Phasenwechsel prüfen; Synchronisierung subjektiv beurteilen
   (Bereit: „Haptik bei Phasenwechsel“ an).
3. **Design-Werkstatt:** Worttrennung in der geteilten Sicherheitskarte (`SafetyStepCard`) bei Accessibility-Schrift-
   größen („GRUNDREGELN“ → „GRUNDREGEL / N“) – betrifft alle Drills.
4. **Globales UI:** weißen Startbildschirm vor dem dunklen UI separat untersuchen (im Simulator beobachtet).
5. Subjektive Sichtprüfung der Animation auf dem Gerät.
