# BREATH-004 – 4-7-8 Breathing: Architektur, Sicherheit und Implementierungsplan (Phase B4.1)

Stand: 2026-11-05, `main` = `0d938e1`. **Nur Analyse und Planung.** Kein produktiver Code geändert, kein Commit.
Die Übergabe an die Design-Werkstatt steht in [BREATH_004_DESIGN_HANDOFF.md](BREATH_004_DESIGN_HANDOFF.md).

Ort in der App: **Breathwork → Sleep & Recovery → 4-7-8 Breathing.** Es entsteht keine neue Hauptkarte.

---

## 1. Git- und Projektzustand

| Punkt | Befund |
|---|---|
| Branch / HEAD | `main` / `0d938e1` (BREATH-003 B3.2+B3.3, lokal, nicht gepusht; `origin/main` = `a79bcfa`) |
| Index | leer |
| Offene Änderungen (alle **Design-Werkstatt**) | `BreathworkHomeView.swift` (+11/−1), `RootView.swift` (+6, DEBUG-Glas-Materialstudie `FOCUS_QC_MATERIAL`), `HomeFinal/LiquidGlass.swift`, `HomeFinal/NeuroTrainingView.swift`, `AboutView`, `CalmGlassPreview`, `HomeView`, `ImageCreditsView`, zwei Tests, `IMAGE_CREDITS.md`; neue Dateien `GlassMaterialPreview.swift`, `CalmGlassScreens.swift`, `V9DesignPreview.swift`, `GlassUnificationTests.swift`, `LiquidGlassBackdropTests.swift`, Bilder und Referenzen |
| Worktrees | 9 Neuro-Branches; relevant ist `feat/neuro-visual-catalog` (`5b3d2f4`). Mit `main` laut der Neuro-Session konfliktfrei mergebar; der Branch ändert `AppRouter`, `RootView`, `TrainingOverview`, `SessionRecord`, `NeuroResetTests`, `NeuroLibrary` und `AdaptiveTraining` |
| BREATH-001 | produktiv (Quick Reset, Daily Regulation), Golden-Tests bit-identisch |
| BREATH-002 | produktiv (Classic, Custom), Gerät abgenommen |
| BREATH-003 | Core und UI committet (`0d938e1`), noch ohne Karte und Katalog (B3.4 offen) |

**Konflikte, die BREATH-004 berühren würde:**

| Datei | Besitz | Risiko | Umgang |
|---|---|---|---|
| `FocusUI/Breathwork/BreathworkHomeView.swift` (enthält `BreathworkStart.route(mode)`) | Werkstatt, **gerade offen geändert** | **hoch** | in B4.4 nur nach Abstimmung; ggf. `BreathworkStart` in eine eigene Datei auslagern (Vorschlag an die Werkstatt) |
| `FocusUI/Navigation/RootView.swift`, `AppRouter.swift` | geteilt; Werkstatt offen, Neuro-Branch | mittel | additive Zeilen auf eigenen Zeilen, vorher abstimmen |
| `FocusCore/Breath/BreathworkLibrary.swift` (`sleepRecovery.modes`) | BREATH-Sessions | gering | B4.4 |
| `NeuroResetTests` (Registry-Liste) | geteilt mit Neuro-Branch | mittel | vorher abstimmen (Neuro-Branch ergänzt `NearFarFocus`) |
| `DisplayNames.swift`, `SessionHistoryView.swift` | Werkstatt / geteilt | gering bis mittel | B4.4, abstimmen |

---

## 2. Architekturentscheidung

**BREATH-004 wird als dritter phasenbasierter Breathwork-Drill auf der bestehenden Engine gebaut.** Das ist genau das
BREATH-002-Muster: ein neuer `BreathMode` und ein neuer Fall von `BreathModeConfiguration`. Es entsteht **keine zweite
Atemphasen-Engine**.

Begründung (Codebefund):
- `BreathSessionEngine` und `BreathSessionRun` sind generisch. Sie lesen nur `configuration.sequence` (eine geordnete
  Liste von `BreathSegment`s) und `configuration.plannedCycles`. Alles Übrige ergibt sich aus einer `PausableTimeline`:
  Phasenstarts, Zyklen, Ende, Pausen, Hintergrund und Endton.
- 4-7-8 ist ohne neue Phasen abbildbar: `inhale` 4 s (Pegel 0 → 1), `holdFull` 7 s (1 → 1), `exhale` 8 s (1 → 0). Die
  Phase `holdFull` gibt es seit BREATH-002, ebenso die drillabhängigen Ansagen (`spokenCue`), die Haptik pro Phasenstart
  und die zyklusgenaue Session mit `plannedCycles`, wie bei Quick Reset.
- **Nicht** über Box Breathing Custom: `BoxPattern` erlaubt Haltephasen von höchstens 6 s (BREATH-002 Sicherheitsgrenze).
  4-7-8 braucht 7 s, und diese Grenze wird nicht aufgeweicht.
- **Nicht** über BREATH-003: Dort gibt es bewusst keine Phasen (`PausableTimeline` ohne Sequenz). Die beiden Familien
  bleiben getrennt.

**Preis:** `BreathMode` und `BreathModeConfiguration` werden in **9 Dateien** erschöpfend per `switch` behandelt (rund
41 Stellen).
- Ein neuer Fall erzwingt dort jeweils einen **zusätzlichen Zweig**. Der Compiler stellt sicher, dass keiner fehlt.
- Bestehende Zweige ändern sich nicht. BREATH-001/-002 bleiben bitgleich; das sichern Golden-Tests und Regression ab.
- Genau so wurde BREATH-002 eingeführt (B1 „generalize breathwork engine“).

**Eigene Figur:** Die Session-Ansicht nimmt eine Figur über das Protokoll `BreathFigureView` auf (wie Kurve und
Quadrat). Für 4-7-8 kommt eine eigene, ruhige Figur hinzu. Die Gestaltung entwirft die Design-Werkstatt in Varianten;
die Daten liefert eine kleine Presentation-Struktur aus `BreathFrame`. Gold bleibt die Ausnahme von BREATH-001 (siehe
Übergabe).

---

## 3. Wiederverwendbare Komponenten

| Komponente | Wiederverwendung |
|---|---|
| `BreathSegment` / `BreathSequence` | unverändert: Sequenz `[inhale 4000, holdFull 7000, exhale 8000]` |
| `BreathSessionEngine` | unverändert (Vorbereitung, Countdown, Phasenstarts, Zyklen, Ende, `audioCues`) |
| `BreathSessionRun` | unverändert (Lebenszyklus, Pausen, Hintergrund, Datensatz, Rendering-Statistik) |
| `PausableTimeline`, `SessionClock`, `PresentationTiming` | unverändert (monotone Zeit, Display-Link-Zeitstempel) |
| `BreathRecord` | unverändert (Modus, Konfiguration, Zyklen, Phasenwechsel, Pausen, Audio-Cues, Rendering) |
| `BreathHistory`, `BreathworkActivity`, `ProgressAnalytics` | unverändert; zählen automatisch über `isBreathwork` und `BreathMode` |
| `BreathworkSessionController` / `BreathSessionView` | Figur-Auswahl und Layout um einen Zweig für 4-7-8 ergänzen |
| `CompletionGongPlayer` (über `completionSound`), Phasen-Haptik (über `hapticCues`) | unverändert |
| `TrainingPausedOverlay`, `DrillIntroComponents` (DISCOVER, Anleitung, Bereit), `InstructionStatusStore` v2 | unverändert |
| `SessionRecoveryPolicy` | unverändert (unfertige Session → `aborted(appTerminated)`) |

**Neu (klein):**
- `FocusCore/Breath/FourSevenEight.swift`: Drill-Definition, Konfiguration, Texte, Phasen-Presentation.
- Ein Fall in `BreathMode` und einer in `BreathModeConfiguration`, plus die Zweige in den `switch`es.
- `FocusUI/Breathwork/FourSevenEightViews.swift`: Einführung, Anleitung, Bereit, Session-Layout.
- Eine Figur `FourSevenEightFigureView` nach der Design-Entscheidung.

---

## 4. Datenmodell (Vorschlag für B4.2)

```swift
public enum FourSevenEight {                       // BREATH-004
    static let drillId = "breath-four-seven-eight"
    static let version = 1
    static let code = "BREATH-004"
    static let name = "4-7-8 Breathing"
    static let drill: DrillDefinition              // category .breathRegulation, paradigm .pacedBreathing,
                                                   // E1, scoring nil, progression leer
}

extension BreathMode { case fourSevenEight = "four-seven-eight" }          // drillId → FourSevenEight.drillId

public struct FourSevenEightConfiguration: Codable, Sendable, Hashable {
    static let defaultCycles = 4
    static let allowedCycles = 4...4               // v1: fest 4 (offene Entscheidung D1)
    private(set) var cycles: Int
    var preparationSeconds: Int                    // 3
    let inhaleMs = 4000, holdMs = 7000, exhaleMs = 8000   // versioniert über `protocolVersion`
    var protocolVersion: Int                       // 1
    var hapticCues: Bool                           // Standard aus (wie BREATH-001/-002)
    var completionSound: Bool                      // Standard aus
}

extension BreathModeConfiguration { case fourSevenEight(FourSevenEightConfiguration) }
//   .sequence      → [inhale 4000 (0→1), holdFull 7000 (1→1), exhale 8000 (1→0)]
//   .plannedCycles → cycles (4) → 76 000 ms aktive Trainingszeit
```

- **Identifikation:** `DrillReference.drillId = "breath-four-seven-eight"` und `BreathRecord.modeId =
  .fourSevenEight`.
- **Rhythmus:** steckt im gespeicherten `configuration` (Phasendauern und `protocolVersion`). Damit bleiben Sessions
  vergleichbar, wenn sich der Rhythmus später ändert (`comparabilityKey`).
- **Zyklen:** `plannedCycles` und `completedCycles`; jeder Phasenstart steht in `phaseTransitions`, geplant und
  gemessen.
- **Pausen:** `pauses` (`ConvergencePause`: Grund, Beginn, Dauer).
- **Abbruch:** Lebenszyklus `aborted(userCancelled)` mit der tatsächlich trainierten Zeit und den vollständigen Zyklen;
  nie als abgeschlossen gezählt.
- **Reicht das bestehende Modell?** Ja. `BreathRecord` enthält alles; es gibt **kein neues Feld** in `SessionRecord`.
- **Migration:** **keine.**
  - Schema bleibt v3. Neu ist nur ein Enum-Fall, synthetisch kodiert als `{"fourSevenEight":{"_0":{…}}}`.
  - Alte Dateien (BREATH-001/-002/-003) dekodieren unverändert; der Test „alte Session ohne neuen Fall“ wird ergänzt.
  - **Hinweis:** Eine ältere App-Version kann eine BREATH-004-Session nicht dekodieren (unbekannter Fall). Das gilt
    schon für BREATH-002 und ist nur bei einem Downgrade relevant. Dokumentiert, keine Maßnahme.

---

## 5. Session-State-Machine

Unverändert die von `BreathSessionRun`:

```
ready ─start─▶ running(Vorbereitung 3 s) ─▶ running(Zyklus 1: Einatmen → Halten → Ausatmen) ─▶ … Zyklus 4 ─▶ completed
                 │  ▲                                      │  ▲
                 ▼  │ resume (nur durch den Nutzer)        ▼  │
               paused(userPaused | appBackgrounded | systemAlert)
running/paused ─abort─▶ aborted
```

| Schritt | Umsetzung |
|---|---|
| 1 Einführung | DISCOVER (`DrillDiscoverView`), Sicherheitskarte |
| 2 Pflichtanleitung | Schritte (§6), Pflicht vor der ersten Session; **v2-Store mit expliziter `instructionVersion`** (Lehre aus BREATH-003 §12.3) |
| 3 Vorbereitung | 3-s-Countdown (Engine `preparationCountdown`), zählt nicht als Training |
| 4–6 Phasen | Engine-Phasenstarts `phaseStarted(cycle, phase)`. Countdown pro Phase aus der aktiven Zeit (`phaseSecondsLeft`); **Halten zählt sichtbar 7 → 1**, ruhig |
| 7 Zykluswechsel | `cycleCompleted(n)`; nach dem Ausatmen folgt das Einatmen ohne Pause; Autosave pro Zyklus |
| 8 Pause | `pause(atMs:reason:)`; die Figur bleibt exakt stehen (gedimmt) |
| 9 Fortsetzen | nur durch den Nutzer, an derselben Stelle **innerhalb der Phase** |
| 10 Abschluss | nach dem 4. Ausatmen: `finished`; Endton höchstens einmal (`audioCues`) |
| 11 Abbruch | ✕ → „Training beenden“: `aborted`, ohne Endton |
| 12 Verlauf | `BreathHistory.entries(sessions, mode: .fourSevenEight)` |

**Robustheit:**
- Bildraten und verspätete UI-Updates: Phase und Ende kommen aus der aktiven Zeit, nicht aus Frames. Zwischen zwei
  Frames verpasste Phasenstarts werden nachgeholt und einzeln gemeldet (`nextMark`).
- Hintergrund: Die App pausiert mit `appBackgrounded`; die Zeit im Hintergrund zählt nicht.
- Wiederholte Completion: `isFinished`-Sperre; der Endton wird genau einmal angefordert.
- App-Neustart: `SessionRecoveryPolicy` beendet die Session ehrlich als abgebrochen.
- Fehlerhafte Übergänge: `SessionLifecycle` wirft bei ungültigen Übergängen, und der Run prüft den Zustand.
- **Besonderheit Halten:** Unterbricht ein Hintergrundwechsel das Halten, setzt „Fortsetzen“ mitten im Halten fort. Da das
  Weiterhalten nach einer Unterbrechung unangenehm sein kann, schlage ich vor:
  **Fortsetzen nach einer Pause im Halten** startet mit einem ruhigen Hinweis „Atme kurz normal und setze beim nächsten
  Einatmen ein“ und springt zum nächsten Zyklusbeginn.
  - Das ist eine Engine-Option (`resumeAtNextCycle`), die nur 4-7-8 nutzt.
  - Offene Entscheidung D4; als Alternative bleibt das bisherige exakte Fortsetzen.

---

## 6. Sicherheitskonzept

**Grundsatz:** Der Rhythmus ist ein Angebot, keine Leistung. Wer sich unwohl fühlt, atmet normal weiter; das ist kein
Fehler. Die Texte sind ruhig und nicht alarmierend.

| Regel | In der App |
|---|---|
| Keine maximale Einatmung | Anleitung: „Ruhig durch die Nase einatmen – nicht bis zum Maximum.“ Die Figur füllt sich nie „bis zum Rand“ (Übergabe) |
| Kein erzwungenes Halten | „Halte den Atem nur locker, ohne Druck in Brust oder Hals. Wenn es unangenehm wird, atme einfach aus.“ Während des Haltens erscheint der Hinweis „Locker halten · Nicht pressen“ (wie BREATH-002) |
| Keine gewaltsame Ausatmung | „Lass die Luft langsam ausströmen – ohne zu pressen.“ |
| Jederzeit pausieren oder abbrechen | Pausentaste, ✕, Magic Tap; Hinweis vor dem Start |
| Beenden bei Beschwerden | „Bei Schwindel, Luftnot, Angst oder Unwohlsein: normal weiteratmen und die Übung beenden.“ |
| Nicht in Gefahrensituationen | „Nicht beim Autofahren, im oder am Wasser oder bei anderen Tätigkeiten, die Aufmerksamkeit brauchen.“ Da die Übung abends im Liegen genutzt wird: „Im Sitzen oder Liegen üben.“ |
| Vorerkrankungen | „Bei Atemwegs- oder Herz-Kreislauf-Erkrankungen, in der Schwangerschaft oder bei Unsicherheit vorher ärztlichen Rat einholen.“ (keine Diagnose, kein Versprechen) |
| Nicht unbedingt durchhalten | Kernsatz der Anleitung: **„Du musst den Rhythmus nicht schaffen. Ist das Halten zu lang, verkürze es oder atme normal – das ist in Ordnung.“** |

**Gewöhnung und Alternative (offene Entscheidung D2):**
- Die klassische Anleitung zählt Zählzeiten, keine Sekunden, und betont das **Verhältnis 4:7:8**. Wem das Halten schwer
  fällt, der darf schneller zählen (siehe §7).
- Sekundengenau sind es 19 s pro Zyklus, also rund 3,2 Atemzüge pro Minute; die Gesamtzeit beträgt 76 s.
- **Vorschlag v1:** ein zweites, fest definiertes **Tempo „Ruhiger Einstieg“**.
  - Dasselbe Verhältnis, 0,75 s pro Zählzeit: 3 / 5,25 / 6 s, also 14,25 s pro Zyklus und 57 s für 4 Zyklen.
  - Kein freier Regler, keine automatische Progression; beide Tempi werden getrennt geführt.
  - Alternativ nur „Standard“ in v1 und die Einstiegsvariante später. Beides ist fachlich vertretbar; ich empfehle das
    zweite Tempo wegen der 7-s-Haltephase.
- **Zyklusanzahl:** v1 **nur 4 Zyklen** (verbreitete Empfehlung „bis zu 4 Zyklen“). Keine Option für mehr
  (offene Entscheidung D1).
- Die Zungenposition aus der klassischen Anleitung (Zungenspitze hinter den oberen Schneidezähnen) und die hörbare
  Mund-Ausatmung („whoosh“) sind **optional** und werden nicht verlangt. Entscheidung D3; Vorschlag: als „kann“-Hinweis
  in der Einführung.

---

## 7. Wissenschaftliche Einordnung (Prüfstatus: Abstract-Ebene, Volltexte nicht gelesen)

| Quelle | Design | Aussage | Grenze |
|---|---|---|---|
| Vierra, Boonla, Prasertsri 2022, *Physiol Rep* (doi:10.14814/phy2.15389) | 43–44 junge Erwachsene, mit/ohne Schlafentzug; 3 Sets à 6 Zyklen | kurzfristig höhere HF-HRV und Blutdruckänderungen, vor allem ohne Schlafentzug | kleine Stichprobe, Kurzzeiteffekt; Randomisierung im Abstract nicht bestätigt |
| Aktaş & Eskici İlgin 2023, *Obes Surg* 33(3):920–929 (NCT05492929) | RCT, 90 Patientinnen und Patienten nach bariatrischer OP: tiefes Atmen vs. 4-7-8 vs. Kontrolle | 4-7-8: geringere Zustandsangst nach der Intervention; Lebensqualität nur im Tiefatmen-Arm verbessert | klinische Spezialpopulation; keine Schlafmessung |
| Eskici İlgin & Yayla 2023 (bariatrische OP; NCT06439121) | klinische Studie | weniger Schmerz, bessere Schlafqualität berichtet | Details nicht abrufbar → **nicht verifiziert** |
| Studie 2025, *Appl Psychophysiol Biofeedback* 50(2):261–276 (PMID 39864026), 84 Studierende | Vergleich Square, 4-7-8, 6/min (4:6, 5:5) | Hypothese: 6/min wirksamer für HRV; Ergebnisse nur über Präsentationsfolien zugänglich | **Ergebnisse nicht verifiziert**; spricht **gegen** eine Überlegenheit von 4-7-8 |
| Zaccaro et al. 2018, *Front Hum Neurosci* 12:353 (systematische Übersicht) | 15 Studien zu langsamem Atmen (< 10/min) bei Gesunden | höhere HRV und RSA; mehr Entspannung, weniger Angst (subjektiv) | wenige, heterogene Studien; nicht 4-7-8-spezifisch |
| Weil (klassische Anleitung, Patientenhandout) | Praxisanleitung | Zählzeiten 4:7:8, **Verhältnis wichtiger als absolute Zeit**, Tempo darf schneller sein; bis zu 4 Zyklen | keine Studie; Primärhandout nicht im Wortlaut geprüft |

**Folgerungen:**
- 4-7-8 ist eine langsame, strukturierte Atemtechnik **zur möglichen Unterstützung von Entspannung und Schlafvorbereitung**.
- Evidenzstufe **E1**: wenige kleine Studien, Kurzzeiteffekte, keine 4-7-8-spezifische Schlafwirkung belegt.
- **Nicht** behaupten:
  - garantierte oder schnellere Einschlafwirkung;
  - Überlegenheit gegenüber anderen Rhythmen (die 2025-Studie deutet eher auf das Gegenteil);
  - dass 7 s Halten physiologisch optimal sind;
  - „Nervensystem-Reset“, CO₂-, Vagus- oder Gehirn-Aussagen;
  - Leistungs- oder Fokuswerte.
- **Zählzeiten vs. Sekunden:** Die App setzt eine **Zählzeit = 1 s** als Standard (sekundengenau, 19 s pro Zyklus). Das
  ist ein Designparameter. Der Text sagt ehrlich: „In der ursprünglichen Anleitung zählt man; entscheidend ist das
  Verhältnis 4 : 7 : 8, nicht die exakten Sekunden.“
- Alle wissenschaftlichen Nutzertexte sind **vorläufig** bis zur Volltextprüfung (B4.3).

---

## 8. Accessibility-Konzept

- **VoiceOver:**
  - Kurze Phasenansagen „Einatmen“, „Halten“, „Ausatmen“ über den bestehenden Mechanismus (`spokenCue`, eine Ansage
    pro Phasenstart, ohne Warteschlange).
  - Keine Sekundenansagen.
  - Countdown und Phase stehen als **ein** Element mit Beschriftung und Wert, z. B. „Halten, noch 5 Sekunden“, ohne
    `updatesFrequently`.
  - Eine eigene App-Stimme kommt erst ganz am Ende des Projekts (Produktentscheidung); bis dahin keine weitere
    Sprachentwicklung.
- **Halten ohne Stress:**
  - Die Ansage zum Halten ist ein einziges ruhiges Wort.
  - Die Haptik (falls eingeschaltet) markiert nur die Phasenwechsel, nicht die Sekunden.
  - Der Sicherheitshinweis „Locker halten · Nicht pressen“ steht sichtbar unter der Figur.
  - Kein tickender Ton, kein Fortschrittsdruck, keine rote Farbe.
- **Optionale Signale:**
  - Haptik pro Phasenwechsel (Standard aus; Variante A wie bei BREATH-002).
  - Endton (Standard aus, folgt dem Stummschalter).
  - Für geschlossene Augen: Haptik und VoiceOver machen die Phasen wahrnehmbar. Der Bereit-Screen sagt ehrlich, dass
    das nur mit eingeschalteter Haptik oder Ansage funktioniert.
- **Dynamic Type:** `focusFont` überall, Session scrollbar, nur der große Countdown darf verkleinern; Tippflächen
  mindestens 44 pt.
- **Reduce Motion:**
  - Statische Figur, nur die aktuelle Phase hervorgehoben (wie BREATH-002), kein bewegtes Element.
  - Countdown und Phasenwort bleiben.
- **Magic Tap:** pausiert bzw. setzt fort; die Escape-Geste pausiert (wie BREATH-003).
- **Bildschirm:** bleibt nur während der aktiven Session an, danach der vorherige Wert (Muster BREATH-003).

---

## 9. Testmatrix (deterministisch: Engine mit injizierten Millisekunden, keine Wartezeiten)

| # | Bereich | Test |
|---|---|---|
| 1 | Phasendauern | Sequenz exakt 4000 / 7000 / 8000 ms; Phasenstarts bei 0, 4000, 11 000 ms je Zyklus; `cycleMs` = 19 000 |
| 2 | Vier Zyklen | 12 Phasenstarts, 4 `cycleCompleted`, Ende bei Vorbereitung + 76 000 ms; keine 5. Phase |
| 3 | Tick-Unabhängigkeit | 60/120 Hz und unregelmäßige Frames → gleiche Phasenstarts; verpasste Starts werden nachgeholt |
| 4 | Pause / Fortsetzen | Zeit steht; Fortsetzen in derselben Phase (bzw. D4: nächster Zyklus); keine doppelte Phase |
| 5 | Hintergrund | `appBackgrounded`, zählt nicht, kein Auto-Resume |
| 6 | App-Neustart | `SessionRecoveryPolicy` → `aborted(appTerminated)`, Daten erhalten |
| 7 | Abbruch | `aborted`, vollständige Zyklen, kein Endton |
| 8 | Abschluss | genau ein `finished`, Endton höchstens einmal; späte Ticks ändern nichts |
| 9 | Persistenz | Round-Trip; alte BREATH-001/-002/-003-Sessions dekodieren unverändert; Schema v3 |
| 10 | Verlauf | getrennt nach Modus (und Tempo, falls D2); keine Mischung mit Box/Seufzer |
| 11 | Fortschritt | Breathwork-Minuten und -Zyklen zählen; kein Score; `isBreathwork` |
| 12 | Gong / Haptik | Cues nur wenn eingeschaltet und im Vordergrund; nie im Hintergrund oder doppelt |
| 13 | VoiceOver | genau eine Ansage pro Phasenstart; Timer-Wert ohne Sekundenansage (Quelltext); Gerät manuell |
| 14 | Dynamic Type / Reduce Motion | Quelltext und Simulator AX5; statische Figur bei Reduce Motion |
| 15 | Texte | keine verbotenen Aussagen (Einschlafgarantie, optimal, Nervensystem, CO₂); Sicherheitstexte vollständig |
| 16 | Grenzen | 7-s-Halten gilt nur für 4-7-8 – `BoxPattern` bleibt auf 6 s begrenzt |
| 17 | Debug / Release | Builds grün; Release ohne QC und Science-Layer-Daten |
| 18 | Regression | BREATH-001 Golden bit-identisch; alle BoxBreathing-Suiten; BREATH-003 unverändert |

---

## 10. Entwicklungsfahrplan

| Phase | Inhalt | Dateien |
|---|---|---|
| **B4.2** Core | `FourSevenEight.swift` (Drill, Konfiguration, Sequenz, Texte-Grundgerüst, Presentation); `BreathMode.fourSevenEight` und `BreathModeConfiguration.fourSevenEight` mit allen Zweigen; Unit-Tests 1–12, 15, 16, 18 | `FocusCore/Breath/FourSevenEight.swift` (neu), `PhysiologicalSigh.swift`, `BreathCurvePresentation.swift`, `BoxSquarePresentation.swift` (Zweige), `BreathworkLibrary.swift` (nur `durationText`/`modeTitle`; **noch nicht** in `sleepRecovery.modes`), Tests neu |
| **B4.3** UI | Einführung, Pflichtanleitung (v2-Store), Bereit (Tempo nach D2, Haptik, Endton), Session-Layout mit **funktionaler** Figur, Abschluss; Accessibility; Quellen im Volltext | `FocusUI/Breathwork/FourSevenEightViews.swift` (neu), `BreathworkSessionViews.swift` (Figur- und Layout-Zweig), Routen in `AppRouter`/`RootView` **nach Abstimmung**, QC-Pfade |
| **B4.4** Integration | `sleepRecovery.modes = [.fourSevenEight]`, Leerzustand entfällt; Start über `BreathworkStart`; finale Figur der Design-Werkstatt; Katalog (`DrillCatalog.breathwork`), `DisplayNames`, Verlaufssymbol | `BreathworkLibrary.swift`, `DrillCatalog.swift`, **Werkstatt**: `BreathworkHomeView.swift`/Bereichsseite und Figur; Registrierungstests nach Abstimmung mit dem Neuro-Branch |
| **B4.5** QA | alle Tests, Regression, Builds, Simulator, **iPhone** (Gong, Haptik, VoiceOver, Magic Tap, Sperre, AX, Reduce Motion), Installation abgestimmt | `docs/BREATH_004_QA.md` |

---

## 11. Risiken und offene Entscheidungen

**Risiken:**
1. **7 s Halten** ist die längste Haltephase der App. Gegenmaßnahmen: Sicherheitstexte, Hinweis während des Haltens,
   „Ruhiger Einstieg“ (D2), Fortsetzen nach dem Halten (D4), keine Progression.
2. **Breite `switch`-Erweiterung** (9 Dateien) berührt BREATH-001/-002-Dateien. Nur neue Zweige; Golden- und
   Regressionstests müssen bit-identisch bleiben.
3. **`BreathworkHomeView.swift`** (`BreathworkStart`) ist eine Werkstatt-Datei mit offenen Änderungen. Ohne Abstimmung
   nicht anfassen; Vorschlag: `BreathworkStart` in eine eigene Datei verschieben.
4. **Downgrade:** Ältere App-Versionen können BREATH-004-Sessions nicht lesen (wie bei BREATH-002).
5. **Evidenz dünn und teils gegenläufig** (Studie 2025). Texte vorsichtig, E1.
6. **Geschlossene Augen:** Ohne Haptik und Ton gibt es keine Phasenwahrnehmung. Ehrlicher Hinweis; Haptik ist eine
   Empfehlung, aber nicht Standard.

**Offene Entscheidungen:**

| # | Frage | Empfehlung |
|---|---|---|
| D1 | Nur 4 Zyklen in v1? | **ja**, fest 4 |
| D2 | Zweites Tempo „Ruhiger Einstieg“ (0,75 s je Zählzeit)? | **ja**, wegen 7 s Halten; getrennt geführt |
| D3 | Zungenposition und Mund-Ausatmung? | optionaler Hinweis in der Einführung, nicht verlangt |
| D4 | Fortsetzen nach einer Pause im Halten | **beim nächsten Zyklus** (mit Hinweis „Atme kurz normal“) |
| D5 | Haptik / Endton standardmäßig? | beide aus (wie BREATH-001/-002); Bereit-Screen empfiehlt Haptik für geschlossene Augen |
| D6 | Figur | Varianten durch die Design-Werkstatt (Übergabe); Entscheidung durch dich |

---

## 12. Empfehlung für B4.2

1. Zuerst D1, D2 und D4 entscheiden. D2 und D4 beeinflussen Konfiguration und Engine-Option.
2. B4.2 strikt im Core:
   - `FourSevenEight.swift` und die neuen Enum-Fälle mit allen Zweigen;
   - Unit-Tests der Matrix (1–12, 15, 16, 18), Regression bit-identisch.
3. Noch **kein** Eintrag in `sleepRecovery.modes` und im Katalog, keine UI. Damit bleibt BREATH-004 unsichtbar, bis B4.4
   mit der Werkstatt abgestimmt ist.
4. Parallel: Die Design-Werkstatt erhält die Übergabe und entwirft Figur-Varianten (Mockups, kein Code), damit B4.3 die
   Figur funktional und B4.4 final umsetzen kann.

---

## 13. Stand nach B4.2 – Core, Datenmodell, deterministische Tests (2026-11-05, nicht committet)

### 13.1 Arbeitsort

B4.2 entsteht in einem **eigenen Worktree** `../focus-app-breath004` (Branch `wip/breath-004` auf `0d938e1`, kein
Commit).

Grund: Der neue Fall `BreathMode.fourSevenEight` erzwingt einen Zweig im erschöpfenden `switch` von
`BreathworkStart.route(_:)` in `FocusUI/Breathwork/BreathworkHomeView.swift`.
- Das ist eine **Datei der Design-Werkstatt** mit offenen Änderungen (Zeilen 38/72/335).
- Der Auftrag lautet „keine Änderungen an Dateien der Design-Werkstatt“.
- Im gemeinsamen Arbeitsbaum hätte der neue Fall deshalb den iOS-Build der Werkstatt gebrochen.

Ergebnis: Der gemeinsame Arbeitsbaum bleibt unverändert.

Der fehlende Zweig steht für die Builds **nur in temporären Kopien**:

```swift
case .fourSevenEight:
    return .breathworkCategory(BreathworkCategory.sleepRecovery.rawValue)   // vorläufig, bis B4.3/B4.4
```

Die Werkstatt hat angeboten, dass dieser Zweig als eigener Hunk mitgeht. Die Entscheidung liegt beim Nutzer, siehe
§13.9.

### 13.2 Geänderte Dateien (alle im Worktree)

| Datei | Art | Inhalt |
|---|---|---|
| `Sources/FocusCore/Breath/FourSevenEight.swift` | neu | Drill (E1, kein Score), `FourSevenEightVariant` (Klassisch, Ruhiger Einstieg), `FourSevenEightConfiguration` (4 Zyklen fest, Haptik und Gong aus), `BreathInterruptedCycle`, `FourSevenEightTexts` (Kern-Texte) |
| `Sources/FocusCore/Breath/PhysiologicalSigh.swift` | additiv | `BreathMode.fourSevenEight`; `BreathModeConfiguration.fourSevenEight` mit allen Zweigen; `restartsInterruptedCycle`; Engine: `discardedMs`, `interruptedCycles`, `guidedTrainingMs`, Neustart beim Fortsetzen, keine doppelten `cycleCompleted`; `BreathRecord.interruptedCycles?` und `interruptedGuidedMs`; Textzweige |
| `Sources/FocusCore/Breath/BreathSessionRun.swift` | additiv | beim Fortsetzen die unterbrochenen Zyklen übernehmen; `activeTrainingMs` = angeleitete Zeit |
| `BoxBreathing.swift`, `BoxBreathingContent.swift`, `BoxSquarePresentation.swift`, `BreathCurvePresentation.swift`, `BreathworkLibrary.swift` (`durationText`/`modeTitle`, **nicht** `modes`) | je 1 Zweig | Pflichtzweige des neuen Falls; Sprachsignal und Phasen-Countdown für 4-7-8 |
| `Sources/FocusUI/Breathwork/BreathworkSessionViews.swift`, `BoxBreathingViews.swift` | je 1 Zweig | Pflichtzweige (BREATH-Dateien, keine Werkstatt-Dateien) |
| `Tests/FocusCoreTests/FourSevenEightTests.swift` | neu | 16 Tests |
| `Tests/FocusCoreTests/BoxBreathingQualityTests.swift`, `BreathFocusTests.swift` | je 1 Zeile | erwartete Modusliste um `.fourSevenEight` ergänzt |
| `docs/BREATH_004_*.md` | verschoben | aus dem gemeinsamen Arbeitsbaum (dort waren sie nicht getrackt) |

### 13.3 Architektur der beiden Varianten

- **Ein Modus**, `BreathMode.fourSevenEight`. Die Variante steckt in der Konfiguration (`FourSevenEightVariant`).
- Beide Varianten nutzen **dieselben Zählzeiten** 4 / 7 / 8 und unterscheiden sich nur in der Zeit je Zählzeit:
  - **Klassisch:** 1 s je Zählzeit, also 4 / 7 / 8 s, 19 s je Zyklus, 76 s geplant.
  - **Ruhiger Einstieg:** 0,75 s je Zählzeit, also 3 / 5,25 / 6 s, 14,25 s je Zyklus, 57 s geplant.
  - Das prüfen die Tests: Dauer geteilt durch die Zeit je Zählzeit ergibt 4 / 7 / 8.
  - Weitere Varianten gibt es nicht, ebenso keine Progression.
- **Sequenz** `[inhale 0→1, holdFull 1→1, exhale 1→0]` auf der bestehenden Engine. Es gibt keine zweite Timer-Engine und
  keine Wiederverwendung der BREATH-003-Engine.
- **Box Custom unverändert:** `BoxPattern.holdFullSeconds == 0…6`, und ein Wunsch von 7 s wird auf 6 s geklemmt (Test).
  7 s gibt es nur im expliziten 4-7-8-Modus.

### 13.4 Pausen und Unterbrechungen

- **Gilt für alle Phasen von BREATH-004** (Einatmen, Halten, Ausatmen) und für **jeden Pausengrund** (Nutzer,
  Hintergrund, Systemdialog).
- **Pause:**
  - Die Engine stoppt sofort; es gibt keinen weiteren Phasenstart und damit keine Aufforderung zum Halten.
  - Der UI-Hinweis „Atme zunächst ganz normal …“ liegt bereit (`FourSevenEightTexts.pauseNote`, wird in B4.3
    angezeigt).
- **Fortsetzen (`BreathSessionEngine.resume`):**
  - Lag die Pause innerhalb eines Zyklus, wird die Programmposition auf den Beginn dieses Zyklus zurückgesetzt.
  - Der Zyklus beginnt **vollständig neu ab dem Einatmen**, nie mitten im Halten.
  - Bereits vollständige Zyklen bleiben erhalten.
  - Der unterbrochene Zyklus wird **nie** als abgeschlossen gezählt.
  - Er wird als `BreathInterruptedCycle` gespeichert: Zyklus, Phase, angeleitete Zeit und Zeitpunkt der Pause.
- Pause genau auf einer Zyklusgrenze: Es gibt nichts Unterbrochenes, aber der nächste Zyklus beginnt wieder mit dem
  Einatmen-Signal.
- Pause in der Vorbereitung: Die Vorbereitung läuft unverändert weiter.
- **BREATH-001/-002:** `restartsInterruptedCycle == false`. `resume` verhält sich wie bisher (exaktes Fortsetzen),
  `discardedMs` bleibt 0. Getestet für alle vier Modi; die Golden-Tests sind bit-identisch.

### 13.5 Zeit- und Datenmodell (`BreathRecord`, Schema v3)

| Größe | Feld |
|---|---|
| geplante Atemzeit | `plannedTrainingMs` (76 000 bzw. 57 000) |
| tatsächlich angeleitete Atemzeit | `activeTrainingMs` = Programmposition + angeleitete Zeit unterbrochener Zyklen (`engine.guidedTrainingMs`). Bei wiederholten Zyklen geht sie nicht verloren; für BREATH-001/-002 ist sie identisch mit dem bisherigen Wert |
| vollständig abgeschlossene Zyklen | `completedCycles` (nie ein unterbrochener) |
| unterbrochene Zyklen | `interruptedCycles` (`[BreathInterruptedCycle]`; nur bei 4-7-8, sonst `nil`) und `interruptedGuidedMs` |
| Pausendauer | `pauses` (Grund, Beginn, Dauer) |
| Endstatus | `SessionLifecycle` (`completed` / `aborted(userCancelled \| appTerminated)`) |

Eine Session mit Pause erscheint **nie** als ununterbrochene 76- oder 57-s-Session: `pauses` ist nicht leer,
`interruptedCycles` ist gefüllt, und `activeTrainingMs` ist größer als `plannedTrainingMs` (Test). Es gibt keinen
Score.

### 13.6 Rückwärtskompatibilität

- **Alte Datensätze:**
  - BREATH-001/-002 schreiben `interruptedCycles` gar nicht (nil wird nicht kodiert) und dekodieren unverändert.
  - BREATH-003 hat seinen eigenen Block und ist unberührt (Tests).
  - Das Schema bleibt v3; eine Migration ist nicht nötig.
- **Neue Sessions sind eindeutig:** `drillId = "breath-four-seven-eight"`, `modeId = "four-seven-eight"` und die
  Konfiguration `{"fourSevenEight": …}`.
- **Unbekannte Modi:**
  - `FileSessionRepository.allSessions()` dekodiert jede Datei einzeln. Eine Datei mit unbekanntem Modus landet in
    `unreadable`, wird **nicht gelöscht** und **nicht umgedeutet**, und alle anderen Sessions laden normal (Test mit
    manipulierter Datei).
  - Eine **ältere App-Version** sieht eine BREATH-004-Session daher als „nicht lesbar“. Andere Sessions verliert sie
    nicht, aber die 4-7-8-Session fehlt dort im Verlauf.
  - Relevant ist das nur bei einem Downgrade; es gilt genauso schon für BREATH-002.

### 13.7 Testergebnisse

- **`FourSevenEightTests`: 16 Tests grün.** Abgedeckt sind:
  - Drill und Sichtbarkeit; beide Varianten mit Verhältnis; Endsignal-Konfiguration;
  - exakte Phasenstarts und vier Zyklen für beide Varianten; Zyklusgrenzen und Phasen-Countdown;
  - Pause in Einatmen, Halten und Ausatmen mit Neustart; Pause in der Vorbereitung und auf der Grenze; mehrfache
    Unterbrechungen;
  - Hintergrund; Abbruch; doppelte Completion; Persistenz und Recovery;
  - alte Datensätze; unbekannter Modus; Box-Haltegrenze; BREATH-001/-002 mit exaktem Fortsetzen.

| Stand | `swift test` |
|---|---|
| **Isoliert** (Worktree = `0d938e1` + nur B4.2) | **962 von 963 grün**. BREATH-001-Golden bit-identisch; BoxBreathing-, BreathSequence-, BreathSessionRun-, PhysiologicalSigh-, BreathFocus- und FourSevenEight-Suiten grün |
| **Gemeinsamer Arbeitsbaum + B4.2** (temporäre Kopie inkl. offener Werkstatt-Änderungen) | **971 von 972 grün** |

**Der eine rote Test** ist in beiden Ständen derselbe: `BreathworkLibraryTests.theAreasHoldTheApprovedModes`. Er
stammt aus den Werkstatt-Commits `60612bb`/`785cb34` und verlangt, dass jeder `BreathMode` in genau einem
Breathwork-Bereich angeboten wird.
- 4-7-8 darf laut Auftrag aber erst in B4.4 in Sleep & Recovery erscheinen.
- Das ist kein Fehler im Code, sondern eine absichtliche Invariante, die mit B4.4 wieder erfüllt ist.
- Die Datei ist nicht angefasst (Werkstatt-Datei); Entscheidung in §13.9.

### 13.8 Build-Ergebnisse

| Stand | Debug | Release |
|---|---|---|
| Isoliert (+ temporärer `BreathworkStart`-Zweig nur in der Kopie) | `BUILD SUCCEEDED`, 0 Warnungen | `BUILD SUCCEEDED`, 0 Warnungen |
| Gemeinsamer Arbeitsbaum + B4.2 (+ temporärer Zweig) | `BUILD SUCCEEDED` | – |

Im Release-Binary gibt es 0 Treffer für QC, Fixture, Science-Layer-Daten und Colzato.

### 13.9 Offene Risiken und Entscheidungen

1. **`BreathworkStart`-Zweig in der Werkstatt-Datei:** Ohne ihn baut die iOS-App mit B4.2 nicht. Optionen:
   - (a) Der Nutzer erlaubt den einen Hunk in `BreathworkHomeView.swift`, gestaged einzeln, die Werkstatt-Hunks
     bleiben ungestaged. Die Werkstatt hat zugestimmt.
   - (b) Die Werkstatt lagert `BreathworkStart` später in eine eigene Datei aus.
   - (c) B4.2 bleibt bis B4.4 im Worktree.
2. **`BreathworkLibraryTests`-Invariante** (§13.7): Bis B4.4 bleibt sie rot, oder sie wird angepasst, etwa so: „jeder in
   einem Bereich angebotene Modus …, plus `.fourSevenEight` erst ab B4.4“. Das ist eine Werkstatt-Datei, also Abstimmung
   nötig.
3. **Breite `switch`-Erweiterung:** Nur neue Zweige; BREATH-001/-002 sind durch Golden- und Regressionstests
   abgesichert.
4. **Gerät, Gong, Haptik, VoiceOver:** erst in B4.3 und B4.5.
5. **Quellen nur auf Abstract-Ebene;** die 2025er-Vergleichsstudie ist nicht verifiziert.
6. **Downgrade** (§13.6).

### 13.10 Voraussetzungen für B4.3

1. Entscheidung zu §13.9 Punkt 1 und Punkt 2. Ohne Lösung lässt sich nicht auf `main` committen.
2. Funktionale Screens in `FocusUI/Breathwork/FourSevenEightViews.swift`:
   - Einführung, Pflichtanleitung (v2-Store, `instructionVersion`), Bereit mit Variantenwahl, Haptik und Endton;
   - Session-Layout mit **funktionaler** Figur (`BreathFigureView`), Pause-Overlay mit `pauseNote`, Abschluss.
3. Routen in `AppRouter`/`RootView` nach Abstimmung (die Werkstatt hat dort offene Änderungen).
4. VoiceOver-Ansagen „Einatmen / Halten / Ausatmen“ (vorhanden: `spokenCue`), Halte-Hinweis, Magic Tap, Dynamic Type,
   Reduce Motion.
5. Volltextprüfung der Quellen; die endgültigen Sicherheits- und Anleitungstexte.
6. Die Figur-Varianten der Werkstatt (Mockups) gemäß `BREATH_004_DESIGN_HANDOFF.md`.

---

## 14. Stand nach B4.3 – funktionale Screens (2026-11-05, nicht committet)

### 14.1 Ausgangslage und Entscheidungen

- **Risiko 1 = Option C:** BREATH-004 bleibt im Worktree `wip/breath-004` (auf `0d938e1`). Es gibt keine Änderung an
  Dateien der Werkstatt.
- **Risiko 2:** `BreathworkLibraryTests.theAreasHoldTheApprovedModes` bleibt unverändert und rot, bis B4.4 4-7-8 in
  Sleep & Recovery einordnet. Das ist eine bekannte Blockade.
- Vorprüfung:
  - `main` und der Worktree standen auf `0d938e1`.
  - Kein Neuro-Branch berührt Breath-Dateien.
  - Die Werkstatt-Änderungen lagen wie in §13 beschrieben.
  - Während B4.3 hat die Werkstatt auf `main` den Commit `86294e0` erstellt (ihre 8 Dateien, kein Push). Der Zweig
    `BreathworkStart` ist darin strukturell unverändert. Der Worktree basiert weiter auf `0d938e1`; bei der Integration
    muss er auf den neuen Stand von `main` gebracht werden.

### 14.2 Core-Abnahme (Zeit und Zyklen)

| Größe | Bedeutung | geprüft |
|---|---|---|
| `plannedTrainingMs` | 76 000 / 57 000 ms (4 Zyklen) | ja |
| `activeTrainingMs` | tatsächlich angeleitete Atemzeit = vollständige Zyklen + angeleitete Teile unterbrochener Zyklen + der beim Abbruch laufende Teilzyklus | ja, nach drei Unterbrechungen (eine pro Phase) in beiden Tempi |
| `completedCycles` | nur vollständig angeleitete Zyklen; zu keinem Frame größer als die vollständig geführten Programmzyklen | ja, frameweise |
| `interruptedCycles` / `interruptedGuidedMs` | ein Eintrag je Neustart (Zyklus, Phase, angeleitete Zeit, Pausenzeitpunkt) | ja |
| `pauses` | Grund, Beginn, Dauer (auch eine durch Abbruch beendete Pause wird geschlossen) | ja |
| Endstatus | `completed` / `aborted`; ein Abbruch sieht nie abgeschlossen aus | ja |

**Mindestdauer und angeleitete Zeit:**
- Die erwartete Mindestdauer der Atemzeit ist genau `plannedTrainingMs` (76 bzw. 57 s), dazu kommen 3 s Vorbereitung.
- Sie wird nur ohne Pause innerhalb eines Zyklus erreicht.
- Jede Unterbrechung innerhalb eines Zyklus verlängert die angeleitete Zeit um den bereits geführten Teil dieses
  Zyklus: angeleitet = geplant + `interruptedGuidedMs` (Test).
- Die Wandzeit des Trainings (`sessionDurationMs`) ist angeleitet + Pausen (Test).

**Bekannte Eigenschaft (nicht neu):** Alle Zeiten kommen von der monotonen Uhr (`CACurrentMediaTime`), die während
eines Geräteschlafs steht. Eine Pause, in der das Gerät schläft, erscheint daher kürzer als die Uhrzeit. Das gilt für
alle Drills und betrifft nur `pauses.durationMs`, nicht die angeleitete Zeit.

### 14.3 Implementierte Screens (isoliert, ohne Route)

Der Einstieg für B4.4 ist `FourSevenEightFlowView()` in `FocusUI/Breathwork/FourSevenEightViews.swift`. Der Ablauf ist
ein Werttyp in FocusCore (`FourSevenEightFlow`); die Screens wechseln intern, es braucht keine neue `AppRoute`.

| Screen | Inhalt |
|---|---|
| Einführung | Kategorie, Name, Untertitel, statischer Phasenstreifen 4 : 7 : 8, Ziel / Dauer / Haltung, Kernsatz, Ablauf, „Das Verhältnis zählt“, optionale Zungenposition, „Was du erwarten kannst“ (keine Einschlafgarantie), Evidenz, kein Score, Sicherheitskarte, Anleitung, „Training vorbereiten“ |
| Pflichtanleitung | 6 Schritte: Haltung, ruhig einatmen (nicht maximal), locker halten (nicht pressen, bei Atemdrang normal weiteratmen), sanft ausatmen, „Pausieren ist jederzeit in Ordnung“ (Kernsatz, Neustart ohne Nachholen), Sicherheit. Pflicht vor der ersten Session; „Überspringen“ nur, wenn die Anleitung bereits abgeschlossen ist |
| Bereit | Sicherheitskarte, Checkliste, Tempo (Klassisch 4 / 7 / 8 s, Ruhiger Einstieg 3 / 5,25 / 6 s, je 4 Zyklen), Haptik und Endton (beide aus), Hinweis zu geschlossenen Augen, Fakten, „4-7-8 starten“ |
| Session | funktionale Figur, Phasenwort, kleiner Phasen-Countdown, Halte-Hinweis, „Zyklus x von 4“, Restzeit, Hinweis „wird nicht gemessen“, Pause, ✕ (pausiert) |
| Pause | „Atme zunächst ganz normal. Beim Fortsetzen beginnt ein neuer, vollständiger Zyklus.“ / „Neuen Zyklus beginnen“ / „Übung beenden“; in der Vorbereitung „Fortsetzen“ |
| Abschluss | „Atemübung abgeschlossen / beendet“, Tempo, vollständige Zyklen, geplante und angeleitete Atemzeit, unterbrochene Zyklen, Pausen, Hinweis zu Zeitunterschieden, „Atme jetzt einfach normal weiter“. Kein Score, keine Progression, kein automatischer Neustart |

**Anleitungsversion:**
- `FourSevenEightInstructions.version = 1` im v2-Store (`InstructionStatusStore`, `drillId` × `four-seven-eight`).
- Ein Test pinnt den Fingerprint der Texte. Jede Textänderung lässt ihn scheitern, bis entschieden ist: sicherheitsrelevant
  → `version` erhöhen; rein redaktionell → Fingerprint neu pinnen.

### 14.4 Session-Steuerung

- Die Session nutzt den gemeinsamen `BreathworkSessionController` und `BreathSessionRun`: Display-Link, eine
  `SessionClock`, Autosave pro Zyklus, Endton höchstens einmal (`audioCues`, `.ambient` folgt dem Stummschalter) und
  Haptik pro Phasenstart (nur wenn eingeschaltet und im Vordergrund). Es gibt keine zweite Uhr.
- Die Figur `FourSevenEightFigureView` (`BreathFigureView`) wird pro Frame aus `FourSevenEightPresentation` gezeichnet.
  Die Textwerte (`Labels`) gehen nur bei Änderung an SwiftUI, also wenige Male pro Sekunde.
- **Pause:** Engine und Figur stehen sofort, die Figur ist gedimmt. Es erscheint kein Phasenwort und keine
  Halte-Aufforderung.
- **Fortsetzen:** nur durch den Nutzer. Der unterbrochene Zyklus beginnt beim Einatmen neu (§13.4).
- Hintergrund pausiert; Bildschirm verlassen pausiert; ✕ pausiert; „Übung beenden“ bricht ab (`aborted`, ohne Endton).
- **Simulator-QA:** Ablauf Einführung → Anleitung → Bereit → Session → Pause im Halten → Neustart (Zyklus 1 neu,
  Restzeit wieder 1:16) → Abbruch → Abschluss geprüft, auch bei AX5. Vollständige Session bis „4 von 4“ und „Fertig“ → Einführung ebenfalls geprüft. Gefunden und behoben wurden:
  - „Fertig“ hing allein vom Stage-Wechsel ab und schließt jetzt selbst ab;
  - Pause-Buttons bei AX5 zu klein;
  - Phasenstreifen abgeschnitten;
  - durchscheinender Pause-Hintergrund.

### 14.5 Accessibility

- **VoiceOver:**
  - Genau eine Ansage pro Phasenstart („Einatmen“ / „Halten“ / „Ausatmen“), ohne Warteschlange.
  - Keine Ansagen in Pause und Hintergrund, keine Countdown- oder Sekundenansagen.
  - Ansagen liegen mindestens 3 s auseinander (Test).
  - Phase und Countdown bilden ein Element („Halten, noch 5 Sekunden“), Zyklus und Restzeit ein zweites; beide ohne
    `updatesFrequently`. Die Figur ist verborgen.
- **Gesten:** Magic Tap (Zwei-Finger-Doppeltipp) pausiert und setzt fort; die Escape-Geste pausiert.
- **Dynamic Type:** Alle Screens scrollen (AX5 im Simulator geprüft). Nur Countdown und Phasenwort dürfen verkleinern;
  der dekorative Phasenstreifen ist auf `xLarge` begrenzt.
- **Bedienung:** Pause-Taste 86 pt, alle anderen Tippflächen mindestens 44 pt. Die Phase ist nie nur an der Farbe
  erkennbar (Wort, Position im Ring).
- **Reduce Motion:** Die Scheibe steht still (konstante Füllung); nur die aktuelle Phase ist im Ring hervorgehoben, ohne
  laufenden Fortschritt (Test). Eine Prüfung auf dem Gerät steht aus (B4.5).

### 14.6 Wissenschaftliche Prüfung der Nutzertexte

| Quelle | Geprüft | Belastbare Aussage | Folgen für die Texte |
|---|---|---|---|
| Vierra, Boonla, Prasertsri 2022, *Physiol Rep* | **Volltext** (Europe PMC, Open Access) | 43 junge Gesunde, Gruppen nach Schlafdauer eingeteilt (nicht randomisiert); 3 × 6 Zyklen mit je 1 min Normalatmung; Messung unmittelbar danach. Vorher-nachher: niedrigere HF und systolischer Blutdruck in beiden Gruppen, HF-HRV nur in der Kontrollgruppe höher. Keine Kontrollbedingung ohne Atemübung, Schlaf nicht als Ergebnis. Eigene Grenzen: wenige Männer | nur „wenige kleine Studien, Messungen direkt nach dem Üben“; **keine** HRV-, Blutdruck- oder Parasympathikus-Aussage im Nutzertext |
| Aktaş & Eskici İlgin 2023, *Obes Surg* (PMID 36480101) | **Abstract** | RCT, 90 Patientinnen und Patienten nach bariatrischer OP; 4-7-8 senkte die Zustandsangst stärker als Tiefatmen und Kontrolle; Lebensqualität nur im Tiefatmen-Arm | Spezialpopulation, nicht in den Nutzertexten verwendet |
| Marchant, Khazan, Cressman, Steffen 2025, *Appl Psychophysiol Biofeedback* 50(2):261–276 | **Abstract** (zuvor nicht verifiziert) | 84 Studierende; 6 Atemzüge/min erhöhte die HRV stärker als Square oder 4-7-8 (kleine bis mittlere Effekte); keine relevanten Änderungen von Blutdruck oder Stimmung | Grundlage für „In einem Vergleich schnitt ruhiges Atmen mit etwa sechs Atemzügen pro Minute mindestens ebenso gut ab“ |
| Zaccaro et al. 2018, *Front Hum Neurosci* | **Volltext** | 15 Studien, langsames Atmen < 10/min, Gesunde; HRV, RSA, Entspannung, weniger Angst; heterogen, nicht 4-7-8-spezifisch | Hintergrund; keine Nutzeraussage |
| Eskici İlgin & Yayla 2023 (Schlafqualität) | nicht verifiziert | – | nicht verwendet |
| Klassische Anleitung (Weil) | nicht im Wortlaut geprüft | Verhältnis vor exakter Zeit, bis zu 4 Zyklen, Zungenposition, hörbares Ausatmen | als „In der ursprünglichen Anleitung zählt man“ und optionaler „Kann, muss nicht“-Hinweis |

**Nutzertexte:**
- Sie enthalten keine Aussage zu Parasympathikus, Vagusnerv, Schlafqualität als Wirkung, Cortisol, Einschlafdauer,
  CO₂ oder Gehirn (Test mit Wortliste).
- Schlaf kommt nur als Ziel („Schlaf vorbereiten“) und als Grenze vor („garantiert kein schnelleres Einschlafen“, „nicht
  nachgewiesen“).
- **Die wissenschaftliche Freigabe bleibt offen:**
  - Aktaş 2023 und Marchant 2025 sind nur als Abstract geprüft.
  - Die klassische Anleitung ist nicht im Original geprüft.
  - Die Texte stützen sich bewusst nur auf Aussagen, die alle geprüften Quellen tragen.

### 14.7 Geänderte Dateien in B4.3 (alle im Worktree)

| Datei | Art |
|---|---|
| `Sources/FocusCore/Breath/FourSevenEightContent.swift` | neu: Texte, `FourSevenEightInstructions` (Version 1 + gepinnter Fingerprint), `FourSevenEightFlow`, `FourSevenEightPresentation` (+ `Labels`, Ringsegmente), `FourSevenEightSummary` |
| `Sources/FocusUI/Breathwork/FourSevenEightViews.swift` | neu: `FourSevenEightFlowView` und die sechs Screens, Pause-Overlay, `FourSevenEightPhaseStrip`, `FourSevenEightFigureView` |
| `Tests/FocusCoreTests/FourSevenEightExperienceTests.swift` | neu: 13 Tests |
| `docs/BREATH_004_ARCHITECTURE.md` | §14 |

Es gibt keine Änderungen an B4.2-Dateien, gemeinsamen Komponenten, Navigation, Katalog oder Werkstatt-Dateien.

### 14.8 Tests und Builds

| Stand | Ergebnis |
|---|---|
| Neue BREATH-004-Tests (`FourSevenEight*`) | 29 von 29 grün (16 aus B4.2 + 13 neu) |
| `swift test`, unveränderter Worktree | **975 von 976 grün**; rot nur `BreathworkLibraryTests.theAreasHoldTheApprovedModes` (bekannt, §14.1) |
| BREATH-001/-002/-003-Regression | grün (Golden bit-identisch; BoxBreathing-, BreathSequence-, BreathSessionRun-, PhysiologicalSigh-, BreathFocus-Suiten) |
| iOS-Build, **unveränderter Worktree** | **`BUILD FAILED`**, einziger Fehler: `BreathworkHomeView.swift:147: switch must be exhaustive` (fehlender `BreathworkStart`-Zweig, Werkstatt-Datei) |
| iOS Debug, **temporäre Build-Kopie** (+ 2 Zeilen `BreathworkStart`) | `BUILD SUCCEEDED`, 0 Warnungen |
| iOS Release, temporäre Build-Kopie | `BUILD SUCCEEDED`, 0 Warnungen; 0 Treffer für QC, Fixture, Science-Layer und Colzato |
| QC-Kopie (zusätzlich `RootView`: `.trash` → `FourSevenEightFlowView()`) | nur für Simulator-QA auf eigenem Gerät „BREATH-004 QC“ |

Die temporären Kopien liegen ausschließlich im Scratchpad. Ein grüner Build dort ist **kein** integrierter Build.

### 14.9 Blockierte Integrationspunkte

1. **`BreathworkStart.route`** in `BreathworkHomeView.swift` (Werkstatt): Ohne den Zweig für `.fourSevenEight` baut die
   iOS-App nicht.
2. **Route** (B4.4): ein Fall in `AppRouter` (z. B. `.fourSevenEight`) und ein Ziel in `RootView` →
   `FourSevenEightFlowView()`. Beides sind gemeinsame Navigationsdateien.
3. **Sleep & Recovery:** `BreathworkCategory.sleepRecovery.modes` und `upcoming`; damit wird
   `theAreasHoldTheApprovedModes` wieder grün.
4. **Katalog und Verlauf:** `DrillCatalog.breathwork`, Verlaufsansicht `BreathHistoryView(drillId:)`, Bereichs-Card.
5. **Basis:** Der Worktree muss auf den aktuellen Stand von `main` (inklusive `86294e0`) gebracht werden.

### 14.10 Schnittstellen für die Design-Werkstatt

- **Figur:** Das Protokoll `BreathFigureView` (`render(frame, style)`) bleibt. Die Werkstatt ersetzt
  `FourSevenEightFigureView` und nutzt dafür `FourSevenEightPresentation`:
  - Werte: `phase`, `phaseProgress`, `level`, `fill` (0,3 … 0,8), `style` (`animated` / `reducedMotion` / `paused`),
    `cycle`, `phaseSecondsLeft`;
  - Ringsegmente: `FourSevenEightPresentation.segments()` (Längen 4 : 7 : 8).
  - Pflichtregeln aus der Übergabe §3: nie bis zum Rand, kein Pulsieren, Pause steht still und gedimmt.
- **Texte:** Die Session-Texte kommen aus `FourSevenEightPresentation.Labels`, die Optik ist frei. Der Abschluss nutzt
  `FourSevenEightSummary.facts`.
- **Gemeinsame Komponente:** `ResultHeader` trennt bei AX5 „abgeschlos-sen“ mitten im Wort (betrifft alle Drills, nicht
  geändert).
- **Screens:** Aufbau und Optik der sechs Screens dürfen frei gestaltet werden. Die Abfolge (`FourSevenEightFlow`) und
  die Sicherheitstexte bleiben.

### 14.11 Anforderungen für B4.4

1. Freigabe des Nutzers für den `BreathworkStart`-Zweig und die Route (Abstimmung mit der Werkstatt).
2. Worktree auf `main` bringen, Konflikte prüfen.
3. 4-7-8 in `BreathworkCategory.sleepRecovery` aufnehmen; `theAreasHoldTheApprovedModes` muss dann ohne Änderung am Test
   grün sein.
4. `DrillCatalog`-Eintrag und Verlauf; QC-Pfade (DEBUG) für Einführung, Bereit und Session.
5. Volltexte von Aktaş 2023 und Marchant 2025 prüfen, die wissenschaftliche Freigabe entscheiden.
6. Danach B4.5: Geräte-QA (Gong, Haptik, VoiceOver, Magic Tap, Sperre, Reduce Motion), Installation abgestimmt.

---

## 15. Stand nach B4.4 – Integration in Sleep & Recovery (2026-11-06, nicht committet)

### 15.1 Ausgangslage und Strategie

- **Ausgangslage (selbst geprüft):**
  - `main` = `origin/main` = `86294e0` (Werkstatt-Commit, gepusht; enthält BREATH-003 `0d938e1`).
  - `wip/breath-004` liegt unverändert auf `0d938e1` (B4.2 + B4.3 ungestaged, 18 Dateien).
  - Im Haupt-Worktree liegen offene Werkstatt-Änderungen in `Screens/*`, Tests, Bildern und Doku – keine
    BREATH-Datei.
  - Die Neuro-Branches berühren keine Breath-Datei.
  - Zwischen `0d938e1` und `86294e0` gibt es keine Überschneidung mit BREATH-004-Dateien.
- **Inventar und Sicherung:** Patch der getrackten Änderungen plus Archiv der neuen Dateien in
  `../focus-app-breath004-backup/` (mit Prüfsummen). Der Worktree `wip/breath-004` bleibt unverändert (Rückfallebene).
- **Integrations-Worktree:**
  - `../focus-app-breath004-int`, Branch `wip/breath-004-int` von `86294e0`.
  - Der Patch ließ sich konfliktfrei anwenden (`git apply --check`), Inhalt danach dateiweise identisch geprüft.
  - Kein Rebase, kein Merge, kein Commit, kein Push; kein fremder Commit verändert.
- **Ausgangstest auf `86294e0` + B4.2/B4.3:** 983 von 984 grün (nur der bekannte Bibliothekstest rot).

### 15.2 Abstimmung mit der Design-Werkstatt

- Bei Beginn von B4.4 lief keine Werkstatt-Session (`ListAgents`: keine erreichbare Session); meine Nachricht mit der
  Dateiliste konnte nicht zugestellt werden.
- Es gibt keine parallele Änderung derselben Datei: Alle Änderungen liegen nur im Integrations-Worktree; der
  Haupt-Worktree und die offenen Werkstatt-Dateien sind unberührt.
- Vor einem Merge nach `main` muss die Werkstatt diese Hunks bestätigen (Liste §15.3, Markierung „W“).
- `ResultHeader` wurde **nicht** geändert (§15.8).

### 15.3 Geänderte Dateien (Integrations-Worktree, zusätzlich zu B4.2/B4.3)

| Datei | Eigentum | Änderung |
|---|---|---|
| `FocusCore/Drills/DrillCatalog.swift` | gemeinsam | `breathwork` += `FourSevenEight.drill` (eindeutiger Katalogeintrag) |
| `FocusCore/Breath/BreathworkLibrary.swift` | W | `sleepRecovery.modes = [.fourSevenEight]`, `sleepRecovery.upcoming = nil`; `performanceActivation` unverändert leer |
| `FocusCore/Breath/BoxSquarePresentation.swift` | BREATH | **Fix:** `BreathMode.drillName` lieferte für 4-7-8 „Physiologischer Seufzer“ |
| `FocusCore/Breath/BreathSessionRun.swift` | BREATH | Verlaufseintrag: Tempo und neu begonnene Zyklen; Titel ohne Doppelung |
| `FocusCore/Breath/FourSevenEight.swift`, `FourSevenEightContent.swift` | BREATH | Kommentare; `historyNote`, `recordFacts`; vorsichtigere Formulierung „verbreiteten Anleitung“ |
| `FocusUI/Breathwork/BreathworkHomeView.swift` | W | nur `BreathworkStart.route`: `.fourSevenEight` → `.neuroDrill(FourSevenEight.drillId)` |
| `FocusUI/Breathwork/BreathworkLibraryView.swift` | W | nur `aboutRow`: Übungsname über `BreathMode.drillName` (vorher nur Box/Seufzer) |
| `FocusUI/Navigation/RootView.swift` | W | 2 Ziele (`.neuroDrill`/`.neuroDrillHistory` für 4-7-8) vor dem Fallback; DEBUG-QC-Pfad `x478` |
| `FocusUI/Breathwork/BreathworkViews.swift` | BREATH | Symbol `moon` (Sitzungsliste), Untertitel/Meta |
| `FocusUI/Support/DisplayNames.swift` | gemeinsam | `modeCount` (2 Tempi), `equipment` |
| `FocusUI/Breathwork/BreathworkSessionViews.swift` | BREATH | Session-Detail-Fakten für 4-7-8; Verlaufshinweis |
| `FocusUI/Breathwork/FourSevenEightViews.swift` | BREATH | „Verlauf“ in der Einführung; Kommentar |
| Tests | – | neu `FourSevenEightIntegrationTests` (6); Erwartungen an die neue, freigegebene Katalog-/Bereichsliste in `BreathworkLibraryTests` (W), `BoxBreathingIntegrationTests`, `BoxBreathingIntroTests`, `BreathFocusTests`, `PhysiologicalSighTests`, `NeuroResetTests`, `HomeV75Tests`, `FourSevenEightTests` |

`AppRouter.swift` ist unverändert; es gibt keinen neuen Navigationstyp.

### 15.4 Katalog und Navigation

- Ein Katalogeintrag (`DrillCatalog.breathwork`); nicht in `DrillCatalog.all`, nicht in der Neuro-Bibliothek, nicht
  im Training-Tab oder in Today's Focus.
- **Breathwork → Sleep & Recovery:** Die Karte zeigt „1 Übung“ (vorher „In Vorbereitung“). Die Bereichsseite zeigt die
  Übungskarte „4-7-8 Breathing · 4 Zyklen · ca. 1 Min“ und unter „Über die Übungen“ die Einträge „Einführung“ und
  „Verlauf“.
- Der Start läuft über `BreathworkStart.route` → `.neuroDrill(FourSevenEight.drillId)` → `FourSevenEightFlowView()`,
  die Einführung über dieselbe Route, der Verlauf über `.neuroDrillHistory` → `BreathHistoryView(drillId:)`.
- Keine weitere Kategorie, keine neue Hauptkarte. Performance & Activation bleibt leer.
- `BreathworkLibraryTests.theAreasHoldTheApprovedModes` ist durch die echte Zuordnung grün. Der Test bleibt streng:
  Er prüft jetzt exakt `sleepRecovery.modes == [.fourSevenEight]`, dass jeder Modus genau einmal vorkommt, und die
  Übungs-IDs.

### 15.5 Verlauf und Fortschritt

- **Klassifikation:** `BreathworkActivity.isBreathwork`, Kategorie „Breathwork“, Name aus dem Register
  „4-7-8 Breathing“, Symbol Mond.
- **Verlaufszeile:** „Klassisch · 4 von 4 Zyklen · 1:16 min“ / „Ruhiger Einstieg · 4 von 4 Zyklen · 1 neu begonnen ·
  1:03 min“ / „Klassisch · 1 von 4 Zyklen · 1 neu begonnen · 38 Sekunden“ (nicht abgeschlossen markiert).
  - Das Tempo bleibt erhalten.
  - Unterbrochene Zyklen werden nie als vollständig gezählt.
  - Die beiden Tempi werden nicht verglichen (Hinweis unter der Liste).
- **Session-Detail:** Tempo, vollständige von geplanten Zyklen, geplante und angeleitete Atemzeit, unterbrochene
  Zyklen, Pausen, Unterbrechungen, Haptik/Endton.
- **Fortschritt** (`BreathworkActivity.summary`, Breathwork-Verlaufskarte):
  - Sessions, abgeschlossene / nicht abgeschlossene;
  - vollständige Zyklen (ohne unterbrochene);
  - angeleitete Zeit ohne Pausen.
  - Kein Score, keine Progression.

### 15.6 Wissenschaftlicher Prüfstatus (B4.4)

| Quelle | Zugriff | Ergebnis |
|---|---|---|
| Vierra et al. 2022 | Volltext (B4.3) | unverändert, §14.6 |
| Zaccaro et al. 2018 | Volltext (B4.3) | unverändert |
| Aktaş & Eskici İlgin 2023 (doi:10.1007/s11695-022-06405-1, PMID 36480101) | **nur Abstract**; Volltext kostenpflichtig (Europe PMC: „Subscription required“) | RCT, 90 Patientinnen und Patienten nach bariatrischer OP; Zustandsangst nach 4-7-8 niedriger. Keine Nutzeraussage stützt sich darauf |
| Marchant, Khazan, Cressman, Steffen 2025 (doi:10.1007/s10484-025-09688-z) | **nur Abstract**; Zeitschrift kostenpflichtig; die BYU-Masterarbeit (scholarsarchive.byu.edu/etd/10696) liegt hinter einer Bot-Prüfung, die **nicht** umgangen wurde | 6/min erhöhte die HRV stärker als Square und 4-7-8; keine bedeutsamen Änderungen von Blutdruck oder Stimmung. Stützt die Aussage „mindestens ebenso gut“ (Abstract-Ebene) |
| Klassische Anleitung (Weil) | Original nicht zugänglich; das Handout des Arizona Center for Integrative Medicine liefert 403; nur Sekundär-Handouts | Zählen, Verhältnis vor Sekunden, schnelleres Zählen erlaubt, 4 Atemzüge zu Beginn, Zungenposition, hörbares Ausatmen. Der Nutzertext sagt deshalb „In der **verbreiteten** Anleitung zählt man“ statt „ursprünglichen“ |

**Zuordnung der Nutzeraussagen:**
- „wenige kleine Studien, Messungen direkt nach dem Üben“: Vierra (Volltext), Aktaş (Abstract).
- „Wirkung auf Einschlafen oder Schlafqualität nicht nachgewiesen“: keine der geprüften Arbeiten misst Schlaf (Vierra
  Volltext, Aktaş und Marchant Abstract).
- „ruhiges Atmen mit etwa sechs Atemzügen pro Minute mindestens ebenso gut“: Marchant (Abstract).
- Zungenposition und hörbares Ausatmen als „kann“: Sekundär-Handouts der klassischen Anleitung; als freiwillig
  formuliert.

**Ergebnis:**
- Keine Aussage zu garantiertem Einschlafen, optimalen 7 s, Überlegenheit, dauerhaften autonomen Veränderungen,
  Behandlung von Schlafstörungen, Cortisol, Vagus oder Parasympathikus (Wortlisten-Test).
- **Die wissenschaftliche Freigabe bleibt offen**, solange die Volltexte von Aktaş 2023 und Marchant 2025 sowie die
  Originalanleitung nicht vorliegen. Die Texte sind entsprechend zurückhaltend.

### 15.7 Tests, Builds, Simulator

| Stand | Ergebnis |
|---|---|
| `swift test`, Integrations-Worktree | **990 von 990 grün** (inkl. 6 neuer Integrationstests, 35 BREATH-004-Tests gesamt, BREATH-001/-002/-003, Bibliothekstest) |
| iOS Debug, Integrations-Worktree **ohne** temporäre Änderung | `BUILD SUCCEEDED` |
| iOS Release, Integrations-Worktree | `BUILD SUCCEEDED`; 0 Treffer für QC-Pfade, QC-Fixture, Science-Layer, `x478` |
| Warnungen | nur 2 (je doppelt gemeldet) in `HomeFinal/LiquidGlass.swift:317` aus Werkstatt-Commit `86294e0` – nicht BREATH-004 |
| Simulator (eigenes Gerät „BREATH-004 QC“, frisch installiert) | siehe §15.9 im Abschlussbericht |

### 15.8 `ResultHeader` bei AX5

- **Ursache:** `compactLayout` setzt das 48-pt-Symbol mit 16 pt Abstand neben den Titel in einem `HStack`. Bei AX5
  ist ein einzelnes langes Wort in `.trainingTitle` („abgeschlossen“) breiter als die Restbreite; SwiftUI bricht dann
  zeichenweise um.
- **Minimaler Vorschlag** (`../focus-app-breath004-backup/resultheader-ax5-proposal.patch`): nur bei
  Accessibility-Schriftgrößen `AnyLayout(VStackLayout)` statt `HStack`, also das Symbol über dem Titel; normale Größen
  bleiben unverändert.
- Getestet nur in einer separaten Scratch-Kopie; **nicht** im Integrations-Worktree. Übernahme erst nach Zustimmung
  der Werkstatt (gemeinsame Komponente aller Drills).

---

## 16. B4.4-Abschluss – Review, Wissenschaft, Gerätetestplan (2026-11-06)

### 16.1 Review der Design-Werkstatt

Die Werkstatt hat am 2026-11-06 die Diffs der fünf Dateien gesehen
(`../focus-app-breath004-backup/werkstatt-review-5-files.diff`, 40 geänderte Zeilen).
- `BreathworkHomeView.swift` (nur `BreathworkStart`), `BreathworkLibraryView.swift` (nur `aboutRow`), `RootView.swift`,
  `BreathworkLibrary.swift`, `BreathworkLibraryTests.swift`: **technisch bestätigt, keine Änderungswünsche**, keine
  abgeschwächten Erwartungen.
- **Überschneidung:** Die Werkstatt ändert gerade (uncommittet, Haupt-Worktree) nur den Hintergrundblock von
  `BreathworkHomeView.swift`, etwa Zeilen 37–80 (Naturfoto). Er überlappt textlich nicht mit dem `BreathworkStart`-Hunk
  (etwa Zeile 160). Die übrigen vier Dateien fasst sie nicht an.
- Die Breathwork-Startseite sieht nach dem Werkstatt-Stand anders aus (Foto); bei späterer Screenshot-QA beachten.
- **Atemfigur:** Die Werkstatt arbeitet an keiner finalen 4-7-8-Figur. Die funktionale `FourSevenEightFigureView`
  bleibt; die **visuelle Freigabe der Figur ist offen**.
- **`ResultHeader`:** Die Werkstatt ist nicht zuständig (gemeinsame Komponente aller Drills) und hält die Idee für
  sinnvoll. Die Entscheidung liegt beim Nutzer; bis dahin ist der Patch nicht übernommen.

### 16.2 Sichtbare wissenschaftliche Aussagen und Sicherheitshinweise

Evidenzgrad der Übung: **E1** (wenige kleine Studien, kurzfristig, nicht 4-7-8-spezifisch für Schlaf).

| # | Wortlaut (Ort) | Quelle | Geprüfter Typ | Einschränkung | Empfehlung |
|---|---|---|---|---|---|
| 1 | „Eine ruhige, strukturierte Atemübung zum Herunterfahren …“ (Einführung) | Beschreibung, keine Wirkungsaussage | – | – | freigeben |
| 2 | Ziel „Zur Ruhe kommen, Schlaf vorbereiten“; Bereich „Abendliche Entspannung und Vorbereitung auf den Schlaf“ | Nutzungszweck, keine Wirkungsaussage; Zaccaro 2018 (langsames Atmen ↔ subjektive Entspannung) | Volltext | nicht 4-7-8-spezifisch | freigeben (als Zweck, nicht als Effekt) |
| 3 | „Die Übung kann ein ruhiger Teil deiner Abendroutine sein. Sie garantiert kein schnelleres Einschlafen.“ | Grenze; keine Studie misst Einschlafen | Vierra Volltext, Aktaş/Marchant Abstract | – | freigeben |
| 4 | „… nur in wenigen kleinen Studien untersucht, die kurzfristige Veränderungen gemessen haben.“ | Vierra 2022 (43 Personen, Messung direkt danach); Aktaş 2023 (90 Personen, Post-Test) | Volltext / Abstract | Aktaş: Spezialpopulation (bariatrische OP) | freigeben |
| 5 | „Eine Wirkung auf das Einschlafen oder die Schlafqualität ist für 4-7-8 nicht nachgewiesen.“ (auch Kurzfassung „…Einschlafen ist nicht belegt.“) | keine der geprüften Arbeiten misst Schlaf | Vierra Volltext, Aktaş/Marchant Abstract | eine nicht verifizierte Arbeit (Eskici İlgin & Yayla 2023) berichtet Schlafqualität – nicht verwendet | freigeben |
| 6 | „In einem Vergleich schnitt ruhiges Atmen mit etwa sechs Atemzügen pro Minute mindestens ebenso gut ab.“ | Marchant et al. 2025 (84 Studierende; 6/min erhöhte HRV stärker; keine Stimmungsänderung) | **nur Abstract** | Endpunkt HRV, nicht Schlaf; Volltext kostenpflichtig | freigeben (vorsichtig formuliert, „mindestens ebenso“) |
| 7 | „In der verbreiteten Anleitung zählt man. Entscheidend ist das Verhältnis …“ | Sekundär-Handouts der klassischen Anleitung (Weil) | Sekundärquelle | Original nicht zugänglich | freigeben (als „verbreitet“, nicht als Originalzitat) |
| 8 | Zungenposition, hörbares Ausatmen „freiwillig“ | dieselben Handouts | Sekundärquelle | – | freigeben (optional) |
| 9 | „Es wird nichts gemessen und nichts bewertet …“ / „Die Figur zeigt den Rhythmus. Deine Atmung wird nicht gemessen.“ | technische Tatsache | Code | – | freigeben |

**Sicherheitshinweise zum Atemanhalten** (Anleitung, Bereit, Session):
- „Halte die Luft 7 Zählzeiten locker an – ohne Druck in Brust oder Hals.“ / „Nicht pressen.“ – verhindert
  Pressatmung.
- „Wird der Atemdrang unangenehm, atme einfach aus und normal weiter.“ / „Du musst den Rhythmus nicht schaffen …“ –
  kein Durchhalten.
- Phasenhinweis beim Halten „Locker halten · Nicht pressen“, beim Einatmen „Ruhig, nicht bis zum Maximum“; die Figur
  füllt sich höchstens auf 80 %.
- Nach einer Pause wird kein Halten nachgeholt (neuer Zyklus).
- Abbruchkriterien: unangenehmer Atemdrang, Schwindel, Unruhe, Unwohlsein → normal weiteratmen und beenden.
- Kontext: nur Sitzen oder Liegen; nicht beim Autofahren, im/am Wasser.
- Vorerkrankungen/Schwangerschaft → vorher ärztlicher Rat (keine Diagnose).
- Die Handouts erwähnen anfängliche leichte Benommenheit als harmlos. Die App wertet Schwindel bewusst vorsichtiger
  (beenden).
- 4 Zyklen fest, keine Progression, „Ruhiger Einstieg“ mit 5,25 s Halten.

**Freigabeempfehlung:** Die Texte sind zurückhaltend und durch die geprüften Quellen gedeckt. Ich empfehle die
**wissenschaftliche Freigabe mit begrenzter Studienlage (E1)**, unter dem dokumentierten Vorbehalt, dass Aktaş 2023 und
Marchant 2025 nur als Abstract und die Originalanleitung nicht vorlagen. Es gibt keine Einschlafgarantie, keine
Behandlungs- und keine Überlegenheitsaussage, keine Aussagen zu Vagus, Cortisol oder Parasympathikus (Wortlisten-Test).

### 16.3 B4.5-Gerätetestplan (iPhone, nach Abstimmung und Freigabe)

**Vorher:**
- Mit der Werkstatt abstimmen, welcher Stand installiert ist.
- App-Version und Build notieren.
- Anzahl der Sessions im Verlauf und Fortschrittswerte **vor** der Installation festhalten (Screenshot „Alle
  Sessions“, Breathwork-Verlaufskarte).
- Installation als Update über die bestehende App (nie löschen und neu installieren).

| # | Test | Einstellung | Erwartung |
|---|---|---|---|
| G1 | App-Daten erhalten | Update-Installation | gleiche Session-Anzahl und Fortschrittswerte wie vorher; frühere BREATH-001/-002/-003-Sessions öffnen fehlerfrei |
| G2 | Klassisch komplett | Haptik aus, Gong aus | 4 / 7 / 8 s, 4 Zyklen, Abschluss „abgeschlossen“, geplant 1:16, angeleitet 1:16 |
| G3 | Ruhiger Einstieg komplett | Standard | 3 / 5,25 / 6 s, geplant 57 s |
| G4 | Gong, Stummschalter **aus** | Endton an | genau ein leiser Gong nach dem letzten Ausatmen |
| G5 | Gong, Stummschalter **an** | Endton an | kein Ton; Session endet normal |
| G6 | Haptik an | Haptik an | ein leichter Impuls bei jedem Phasenwechsel, keiner pro Sekunde, keiner in der Pause |
| G7 | Haptik aus | Standard | kein Impuls |
| G8 | VoiceOver-Ansagen | VoiceOver an | genau „Einatmen“, „Halten“, „Ausatmen“ je Phasenstart, keine Sekunden, keine Überlagerung; Fokus auf Phase liest „Halten, noch n Sekunden“ |
| G9 | Zwei-Finger-Doppeltipp | VoiceOver an | pausiert; erneut → neuer Zyklus beim Einatmen |
| G10 | Escape-Geste (Z-Geste) | VoiceOver an | pausiert |
| G11 | Reduce Motion | Einstellung an | Scheibe steht still, nur die aktive Phase im Ring markiert |
| G12 | Dynamic Type AX5 | größte Schrift | alle Screens scrollen, Pause-Taste erreichbar, kein Abschneiden (`ResultHeader` siehe §16.1) |
| G13 | Sperrbildschirm | während Halten sperren | Pause „App war im Hintergrund“; nach Entsperren kein automatisches Weiterlaufen |
| G14 | Hintergrundwechsel | App-Wechsel im Ausatmen | wie G13; Hintergrundzeit zählt nicht |
| G15 | Pause im Halten | Pause-Taste | kein Halte-Wort im Pausenzustand; „Atme zunächst ganz normal …“ |
| G16 | Fortsetzen | nach G15 | „Neuen Zyklus beginnen“ → derselbe Zyklus ab Einatmen, Restzeit wieder auf Zyklusbeginn |
| G17 | Abbruch | „Übung beenden“ | „Atemübung beendet“, vollständige Zyklen x von 4, kein Gong |
| G18 | Completion einmalig | Gong an | genau ein Gong, ein Abschluss-Screen, ein Verlaufseintrag |
| G19 | Speicherung | App nach G17 beenden und neu starten | Session vorhanden, Werte unverändert |
| G20 | App-Ende während der Session | App im App-Umschalter schließen | beim Neustart als beendet gespeichert, nichts als abgeschlossen |
| G21 | Verlauf | Sleep & Recovery → Verlauf | Tempo, „x von 4 Zyklen“, „n neu begonnen“, angeleitete Zeit; Detail mit allen Feldern |
| G22 | Fortschritt | Breathwork-Karte, Fortschritt-Tab | Session gezählt, Zeit ohne Pausen, nur vollständige Zyklen |
| G23 | Bildschirm bleibt an | Session ohne Berührung | kein Auto-Lock während der Session; nach Ende wieder normal |

Bestanden heißt: alle Erwartungen erfüllt. Abweichungen werden mit Screenshot in `docs/BREATH_004_QA.md`
dokumentiert.
