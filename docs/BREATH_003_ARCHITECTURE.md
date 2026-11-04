# BREATH-003 – Breath & Focus / Interoceptive Focus: Architektur und Wissenschaft (Phase B3.1)

Stand: 2026-11-04, Code-Stand `main` = `9026cb3`. **Nur Analyse und Entwurf. Kein produktiver Code geändert, kein
Commit.** Die Übergabe an die Design-Werkstatt steht in [BREATH_003_DESIGN_HANDOFF.md](BREATH_003_DESIGN_HANDOFF.md).

Prüffrage aus `CLAUDE.md`: *„Hilft das dem Nutzer, Aufmerksamkeit in der echten Welt bewusster zu steuern?“* Das
bewusste Bemerken und Zurückführen abschweifender Aufmerksamkeit ist genau diese Fähigkeit in ihrer einfachsten Form.
Ob sich das in den Alltag überträgt, misst nicht die Übung, sondern ein Assessment (§2.7, §6).

---

## 1. Architekturbericht (Ist-Zustand)

### 1.1 Breathwork heute

| Baustein | Datei | Befund für BREATH-003 |
|---|---|---|
| Katalog | `FocusCore/Drills/DrillCatalog.swift` – `breathwork = [PhysiologicalSigh.drill, BoxBreathing.drill]` | **wiederverwendbar.** Ein dritter Eintrag macht die Übung registriert, als Breathwork erkennbar (`BreathworkActivity.isBreathwork`) und hält sie aus Training/Today's Focus heraus (`AppModel.drills` filtert `breathworkDrillIds`). |
| Bibliothek | `FocusCore/Breath/BreathworkLibrary.swift` – `BreathworkCategory` (4 Bereiche, `modes: [BreathMode]`) | **nicht direkt passend.** Die Bereiche sind Atemregulations-Protokolle und listen ausschließlich `BreathMode`s (zyklische Modi). |
| Breathwork-Startseite | `FocusUI/Breathwork/BreathworkHomeView.swift` – Abschnitt „Atem-Protokolle“ mit `BreathProtocolCard.all` (4 Karten, letzte: Performance & Activation), danach „Dein Verlauf“ | Hier kommt die neue Karte hin: direkt unter Performance & Activation, vor „Dein Verlauf“ (Design-Werkstatt). |
| Bereichsseite | `FocusUI/Breathwork/BreathworkLibraryView.swift` – `BreathworkCategoryView` | Startet über `BreathworkStart.route(mode)`; nur für `BreathMode`. |
| Zyklische Engine | `BreathSequence` → `BreathSessionEngine` → `BreathSessionRun`; `BreathMode`, `BreathModeConfiguration`, `BreathRecord` (in `PhysiologicalSigh.swift`, `BreathSessionRun.swift`) | **nicht verwenden.** Alles ist auf Segmente, Phasen, Zyklen und Phasenwechsel gebaut. `BreathMode` und `BreathModeConfiguration` haben in 11 Dateien erschöpfende `switch`es; ein neuer Fall würde BREATH-001/-002-Code berühren. |
| Session-Controller | `FocusUI/Breathwork/BreathworkSessionController.swift` (Figur, 120 Hz, Phasen-Cues) | nicht verwenden (Figur- und Phasenlogik). |
| Persistenz | `SessionRecord` (Schema v3) mit **einem optionalen Datensatz je Übungsfamilie** (`breathwork`, `thumbPinkySwitch`, `tongueCircles`, `gazeStabilization` …) | **wiederverwendbar ohne Migration:** ein neues optionales Feld wird von alten Dateien als `nil` gelesen; ältere App-Versionen ignorieren den unbekannten Schlüssel. |
| Zeitbasis | `SessionClock` (`CACurrentMediaTime`), `PausableTimeline` (`PreciseSaccades.swift`), `ConvergencePause` | **wiederverwendbar.** Genau das Muster für eine Übung ohne Phasen: aktive Zeit = Wandzeit − Pausen, monoton. |
| Vorbild ohne Phasen | Thumb–Pinky Switch: `ThumbPinkyEngine` (auf `PausableTimeline`), `ThumbPinkyRecord` (Konfiguration, Protokollversion, geplante Dauer, aktive Zeit, Pausen, Gong, Selbstauskunft), `ThumbPinkySessionController` (`CADisplayLink` 15–30 Hz, nur Text) | **Blaupause** für Engine, Datensatz und Controller. |
| Lebenszyklus | `SessionLifecycle` (created → running ⇄ interrupted → completed/aborted, Ereignisprotokoll) | wiederverwendbar. |
| Wiederherstellung | `SessionRecovery` (unfertige Session nach Neustart) | generisch, wiederverwendbar. |
| Aktivität / Fortschritt | `TrainingActivity.activeSeconds` (Kette über alle Datensätze), `PeriodActivity`, `BreathworkActivity` (Breathwork-Summen, Atemzyklen), `ProgressAnalytics` (zählt Breathwork über `isBreathwork`, **ohne Score**) | eine Zeile in `activeSeconds` genügt; Breathwork-Fortschritt und Analytics folgen automatisch. |
| Audio | `CompletionGongPlayer` (synthetisch, `.ambient`, **folgt dem Stummschalter**) | wiederverwendbar, aber **Risiko bei geschlossenen Augen** (§7). |
| Taxonomie | `AttentionSkill` (.sustainedAttention, .focusRecovery), `DrillCategory` (.focusedAttention, .breathRegulation), `SustainedAttentionTarget` (.internalFocusControl, .attentionStability, .focusRecovery), `TaskParadigm` (kein passender Fall) | ein neuer `TaskParadigm`-Fall ist nötig; es gibt keinen erschöpfenden `switch` darüber. |
| Messung („Cognitive Performance“) | `Assessment/SustainedAttention.swift` (Thought Probes, Mind-Wandering-Selbstauskunft), `FunctionalProfiles` | **strikt getrennt halten.** BREATH-003 schreibt nichts dorthin. |
| Accessibility, Reduce Motion | `TrainingPausedOverlay`, `DrillIntroComponents` (DISCOVER, Anleitung, Bereit), Dynamic Type | wiederverwendbar; Reduce Motion ist trivial, weil die Session keine Bewegung hat. |
| DisplayNames | `FocusUI/Support/DisplayNames.swift` (`neuroVisual`, `modeCount`, `equipment`) | drei Einträge, wie bei BREATH-002. |

### 1.2 Kernaussage

BREATH-003 ist **keine Atemtechnik**, sondern eine **zeitbasierte Aufmerksamkeitspraxis**. Der Code hat dafür schon
eine bewährte, phasenfreie Infrastruktur, nämlich die der zeitbasierten Neurodrills. Die zyklische Breathwork-Engine wird
nicht angefasst und nicht erweitert. BREATH-001 und BREATH-002 bleiben dadurch bitgenau unverändert.

---

## 2. Wissenschaftliche Inhaltsanforderungen

Grundsatz: Die Übung ist eine **wissenschaftlich informierte Trainingspraxis, keine nachgewiesene Therapie**.
Evidenzstufe **E1 (mechanistisch begründet)**, wie BREATH-001/-002. Quellen sind unten mit dem Prüfstatus angegeben;
vor der Veröffentlichung jedes Texts werden sie im Volltext geprüft (Phase B3.3, analog `BREATH_002_SCIENCE.md`).

| # | Bereich | Was die Literatur stützt | Erlaubte Aussage in der App | Nicht erlaubt |
|---|---|---|---|---|
| 1 | **Wiederholte Achtsamkeitsmeditation** | Über Wochen geübt: kleine bis mittlere, heterogene Effekte auf einzelne Aufmerksamkeitsmaße; mit aktiven Kontrollgruppen kleiner. Beispiel: Basso et al. 2019 (*Behav Brain Res*): 8 Wochen, **13 min täglich**, Nicht-Meditierende, Verbesserungen u. a. bei Aufmerksamkeit gegenüber einer Podcast-Kontrolle. Übersichten: Goyal et al. 2014 (*JAMA Intern Med*: für Aufmerksamkeit unzureichende Evidenz), Chiesa et al. 2011 (*Clin Psychol Rev*). | „Regelmäßiges Üben über Wochen wurde in Studien untersucht; die Ergebnisse sind gemischt und meist klein.“ | dauerhafte Verbesserung, „verdrahtet das Gehirn neu“, feste Zeiträume bis zur Wirkung |
| 2 | **Einmalige Sitzung** | Kurze Einzelinduktionen: kleine, uneinheitliche Kurzzeiteffekte, Publikationsbias möglich (Leyland, Rowse & Emerson 2019, *Emotion*, Meta-Analyse zu Selbstregulation; Norris et al. 2018, *Front Hum Neurosci*: 10 min bei Novizen). | „Eine einzelne Sitzung ist Übung, kein Nachweis einer Wirkung.“ | „Nach 17 Minuten bist du fokussierter.“ |
| 3 | **Interozeption** | Mehrdimensional: Genauigkeit, subjektive Wahrnehmung, metakognitive Einschätzung (Garfinkel et al. 2015, *Biol Psychol*). Atem-Interozeption ist messbar (Harrison et al. 2021, Filter-Detection-Task). Meditierende sind nicht zwingend genauer, z. B. beim Herzschlag (Khalsa et al. 2008). | „Du richtest die Aufmerksamkeit auf Empfindungen der Atmung – eine Form interozeptiver Aufmerksamkeit.“ | „Verbessert deine Körperwahrnehmung messbar.“ |
| 4 | **Focused Attention (FA)** | Abgrenzung FA/OM: Lutz, Slagter, Dunne & Davidson 2008 (*Trends Cogn Sci*). Zyklus bei Atemfokus: Abschweifen → Bemerken → Zurückführen → Halten (Hasenkamp et al. 2012, *NeuroImage*, erfahrene Meditierende). | „Abschweifen gehört dazu. Das Bemerken und ruhige Zurückkehren ist die eigentliche Übung.“ | Hirnareal-Aussagen („aktiviert den präfrontalen Cortex“) |
| 5 | **Open Monitoring (OM)** | Das Beobachten von Körperempfindungen enthält OM-nahe Anteile; die Kernpraxis ist FA mit der Atmung als Anker. FA- und OM-Effekte unterscheiden sich (Lippelt, Hommel & Colzato 2014, *Front Psychol*). | „Nebenbei bemerkst du andere Empfindungen und lässt sie ziehen.“ | OM-Effekte (z. B. Kreativität) als Wirkung dieser Übung |
| 6 | **Attentional Blink** | Kleinerer AB nach einem **3-monatigen Intensiv-Retreat** mit vielen Stunden täglich (Slagter et al. 2007, *PLoS Biol*). | allenfalls im Science Layer als Hintergrund, ausdrücklich nicht auf 17 min übertragbar | jede AB-Aussage in Einführung, Session oder Ergebnis |
| 7 | **Transfer in den Alltag** | Einzelbefunde, z. B. Mrazek et al. 2013 (*Psychol Sci*, 2 Wochen Kurs, kleine Stichprobe) oder MacLean et al. 2010 (Retreat); ein robuster Ferntransfer ist nicht belegt. | „Ob sich Übung in den Alltag überträgt, kann nur ein standardisiertes Assessment zeigen.“ | „Bessere Konzentration bei der Arbeit“ |

**Weitere Pflichtinhalte:**
- **17 Minuten** sind ein **Designparameter** (Vorgabe des Nutzers, nach einer von Huberman beschriebenen Praxis). Sie
  sind keine belegte optimale Dosis. Die Primärquelle der 17-Minuten-Angabe ist **nicht geprüft**; die oft zitierte Studie
  verwendet 13 Minuten (Basso 2019).
- **Keine ADHS- oder medizinischen Versprechen.** Kein Ersatz für Behandlung.
- **Sicherheit (Meditation hat Nebenwirkungen):** Ein Teil der Übenden berichtet unangenehme Erfahrungen, etwa Angst,
  Unruhe oder Dissoziation (Britton et al. 2021, *Clin Psychol Sci*; Farias et al. 2020, *Acta Psychiatr Scand*,
  Übersicht). Bei Menschen mit Panikneigung kann Aufmerksamkeit auf Körpersignale Angst verstärken. Daraus folgen die
  Pflichttexte: Augen jederzeit öffnen, Übung jederzeit beenden; bei Angst, Panik, Schwindel, Unwirklichkeitsgefühl
  aufhören; nicht beim Autofahren oder in gefährlichen Situationen; bei psychischer Erkrankung vorher fachlich abklären.
- **Atmung nicht steuern:** keine Rhythmen, Pausen oder Frequenzen, kein tiefes Atmen. Atemmanipulation passt nicht zu
  einer interozeptiven Übung.
- Die **Science-Layer-Daten** sind wie bei BREATH-002 nur DEBUG (`#if DEBUG`). Im Release bleiben nur die produktiven
  Einführungs-, Anleitungs- und Sicherheitstexte.

**Vorläufige Kerntexte** (Entwurf, wird in B3.3 geprüft):
- Ziel: „Trainiert das bewusste Lenken der Aufmerksamkeit.“ Kein Wirkungsversprechen.
- Kernsatz: „Du beobachtest deine natürliche Atmung. Schweifen die Gedanken ab, bemerkst du es und kehrst ruhig zurück.“
- Abschweifen: „Abschweifen ist kein Fehler. Jedes Bemerken und Zurückkehren ist ein Übungsschritt.“
- Evidenz: „Atemfokussierte Achtsamkeit wurde vor allem als regelmäßige Übung über Wochen untersucht. Eine
  Verbesserung der Konzentration durch eine einzelne Sitzung ist nicht nachgewiesen.“

---

## 3. Vorgeschlagenes Datenmodell (FocusCore, alle Typen `Codable`/`Sendable`)

### 3.1 Familie und Übung (statisch)

```swift
/// Breath & Focus: breath-based attention practice (a training family of its own, not a breathing protocol).
public enum BreathFocusFamily {
    public static let id = "breath-focus"          // family id (navigation, grouping)
    public static let exercises: [BreathFocusExercise] = [.interoceptiveFocus]
}

public enum BreathFocusExercise: String, Codable, Sendable, CaseIterable {
    case interoceptiveFocus = "interoceptive-focus"
    public var drillId: String          // "breath-interoceptive-focus"
    public var code: String             // "BREATH-003"
    public var drill: DrillDefinition   // see 3.2
}
```

Spätere Übungen (z. B. Atemzählen, Body Scan) kommen als weitere `BreathFocusExercise`-Fälle hinzu, mit eigener
`DrillDefinition`, eigenen Texten und einem Datensatz, der dieselbe Struktur teilt (§3.3). Die Session-Infrastruktur
bleibt dabei für alle gleich.

### 3.2 DrillDefinition `breath-interoceptive-focus` (Version 1)

| Feld | Wert |
|---|---|
| `name` | „Interoceptive Focus“ (Arbeitstitel) |
| `category` | `.focusedAttention` |
| `primarySkill` / `secondarySkills` | `.sustainedAttention` / `[.focusRecovery]` |
| `phase` | `.sustain` |
| `paradigm` | **neu** `TaskParadigm.breathFocusedAttention` (additiv, kein erschöpfender `switch` betroffen) |
| `primaryTarget` / `secondaryTargets` | `.internalFocusControl` / `[.attentionStability, .focusRecovery]` |
| `evidence.tier` | `.e1Mechanistic` |
| `nominalDurationSeconds` | 1020 (17 min) |
| `scoring` | `nil` (kein Score) |
| `progression.allowedVariables` | leer (keine automatische Progression) |
| `safety` | `neverDuring = UnsafeContext.allCases`, Hinweise zu Angst, Panik und Dissoziation (§2) |
| `transferTargets` | leer: kein Transfer behauptet |

### 3.3 Konfiguration und Session-Datensatz

```swift
public struct BreathFocusConfiguration: Codable, Sendable, Hashable {
    public var exercise: BreathFocusExercise
    public var protocolVersion: Int                 // 1
    public var durationMinutes: Int                 // default 17; allowed: BreathFocusConfiguration.durations
    public var preparationSeconds: Int              // default 10 (settle in, close the eyes)
    public var completionSound: Bool                // default true (needed with closed eyes)
    public var completionHaptic: Bool               // default true (works with the silent switch on)
    public static let durations = [5, 10, 13, 17, 20]   // open decision E2
}

/// Stored in `SessionRecord.breathFocus` (new optional field, schema stays v3, no migration).
public struct BreathFocusRecord: Codable, Sendable, Hashable {
    public var exercise: BreathFocusExercise
    public var configuration: BreathFocusConfiguration
    public var protocolVersion: Int
    public var plannedDurationSeconds: Double
    public var activeTrainingMs: Double             // excludes preparation and pauses
    public var pauses: [ConvergencePause]           // reason, start, duration (reused type)
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    public var audioCues: [BreathFocusAudioCue]     // .completionGong (exactly 1 if completed)
    public var audioUnavailable: Bool
    public var feedback: BreathFocusFeedback?       // optional, after the session
    public var pauseDurationMs: Double { … }        // derived
    public var comparabilityKey: String { … }       // exercise | version | protocol | configuration hash
}

/// Optional, short, categorical – never aggregated into a value, never a trend in percent.
public struct BreathFocusFeedback: Codable, Sendable, Hashable {
    public var returning: Returning?                // "Zurückkehren fiel mir heute …" leicht / mittel / schwer
    public var discomfort: Bool                     // unangenehme Empfindungen → Sicherheitshinweis
    public enum Returning: String, Codable, Sendable { case easy, medium, hard }
}
```

**Pflichtfelder aus dem Auftrag und ihre Abbildung:**
- **Session-Status, Startzeit, Endzeit, Abbruch, Abschluss:** in `SessionLifecycle` (Ereignisse mit Wanduhr und
  Session-ms).
- **Aktive Trainingsdauer:** `activeTrainingMs`.
- **Pausendauer:** `pauses` / `pauseDurationMs`.
- **Wissenschaftliche Beschreibung, Instruktionen, Sicherheit:** als Textdaten getrennt von der Logik
  (`BreathFocusContent.swift`), Science-Teil nur DEBUG.

**Kompatibilität:**
- Das neue Feld ist optional, das Schema bleibt v3, es gibt **keine Migration**.
- Alte Sessions und alte App-Versionen sind unberührt.
- `TrainingActivity.activeSeconds` bekommt `?? s.breathFocus?.activeTrainingMs`.
- Atemzyklen gibt es bei BREATH-003 nicht: `BreathworkActivity.completedCycles` bleibt eine Summe zyklischer Übungen. Die
  Pille „Atemzyklen“ darf BREATH-003 nie als Zyklen ausweisen.

---

## 4. Session-State-Machine

```
 idle ──start──▶ preparing ──(10 s)──▶ running ⇄ paused
   │                │  │                  │  │      │
   │                │  └─pause──▶ paused ─┘  │      │
   │                └────── cancel ──────────┴──────┴──▶ cancelled (aborted)
   │                                    running ──(active ≥ planned)──▶ completed
```

| Zustand | Abbildung | Regeln |
|---|---|---|
| `idle` | Bereit-Screen, noch keine Session | Start legt `SessionRecord` an, `lifecycle.run`, Autosave |
| `preparing` | Engine-Vorbereitung (Teil der Timeline, zählt nicht als Training) | ruhiger Countdown, kein Ton |
| `running` | `lifecycle.running` | aktive Zeit wächst; Bildschirm bleibt an (`isIdleTimerDisabled`) |
| `paused` | `lifecycle.interrupted(reason)` | Gründe: `userPaused`, `appBackgrounded`, `systemAlert`; Zeit steht |
| `completed` | `lifecycle.completed` | genau einmal; Gong und Haptik genau einmal |
| `cancelled` | `lifecycle.aborted(.userCancelled)` | gespeicherte aktive Zeit = tatsächlich geübt; kein Gong |

**Robustheit:**
- **Monotone Zeit:** `SessionClock` mit `CACurrentMediaTime` und `PausableTimeline`. Nie `Date()` für Dauern.
- **Kein Timer-Drift:** Der Anzeige-Takt (`CADisplayLink` 15 Hz, nur Text) liest nur. Ende und aktive Zeit werden
  immer aus Zeitstempeln berechnet, unabhängig von der Bildrate.
- **Doppelte Completion:** Die Engine liefert `.finished` genau einmal (`isFinished`-Sperre). `saveFinal` hat eine
  Sperre.
- **Mehrfaches Tippen:** Jeder Übergang prüft den Zustand (Muster ThumbPinky: `guard stage == …`). Doppelte Taps sind
  wirkungslos.
- **Persistenz:** Autosave beim Start, bei Pause und Fortsetzen und **einmal pro Minute**, Abschluss-Save synchron. Ein
  Fehler wird angezeigt (`saveError`), nicht verschluckt. Nach einem Abbruch des Prozesses beendet die vorhandene
  `SessionRecovery` die Session ehrlich.
- **Audio-Unterbrechung** (Anruf, Siri): `audioUnavailable` wird markiert; die Unterbrechung pausiert über
  `systemAlert`/`scenePhase`.
- **Accessibility-Interaktionen:** VoiceOver-„Magic Tap“ (Zwei-Finger-Doppeltipp) pausiert und setzt fort. Escape-Geste
  → Pause-Dialog.

### 4.1 Entscheidung: Hintergrundzeit zählt **nicht** als aktive Trainingszeit

Verlässt die App den Vordergrund (Sperrtaste, App-Wechsel, Mitteilung geöffnet), **pausiert** die Session automatisch
(`appBackgrounded`). Bei der Rückkehr steht dort „Pausiert, weil die App im Hintergrund war“ mit „Fortsetzen“ /
„Beenden“.

Begründung aus Produktsicht:
1. **Ehrliche Rohdaten** (harte Regel): Im Hintergrund weiß die App nicht, ob geübt wird.
2. **Konsistenz:** Alle Übungen der App handhaben das so; Breathwork-Fortschritt und Analytics bleiben vergleichbar.
3. **Technik:** Ohne Hintergrund-Audio-Modus kann die App im Hintergrund weder zuverlässig messen noch den Endton
   spielen. Hintergrund-Audio wäre eine neue Berechtigung und Architektur (offene Entscheidung E5, nicht v1).

Die Kehrseite: Wer mit geschlossenen Augen übt und versehentlich sperrt, merkt die Pause nicht. Gegenmaßnahmen in v1:
- Der Bildschirm bleibt während der Session an.
- Die Vorbereitung sagt „Lege das iPhone entsperrt ab.“
- Nach der Rückkehr steht der Pausengrund auf dem Bildschirm.
- Die gespeicherte Zeit bleibt korrekt.

---

## 5. Wiederverwendungsstrategie

| Wiederverwenden | Neu (klein, additiv) | Nicht anfassen |
|---|---|---|
| `SessionRecord`, `SessionLifecycle`, `SessionRecovery`, `SessionClock`, `PausableTimeline`, `ConvergencePause`, `RuntimeEnvironment`, `AppModel.autosave/save` | `BreathFocus.swift` (Familie, Übung, `DrillDefinition`) | `BreathSequence`, `BreathSessionEngine`, `BreathSessionRun`, `BreathMode`, `BreathModeConfiguration`, `BreathRecord` |
| `DrillCatalog.breathwork` (+1 Eintrag), `BreathworkActivity.isBreathwork`, `PeriodActivity`, `ProgressAnalytics` | `BreathFocusSession.swift` (Konfiguration, Engine auf `PausableTimeline`, Record, Feedback, Verlauf) | BREATH-001/-002-Screens, Figuren, Controller, Golden-Werte |
| `CompletionGongPlayer`, `TrainingPausedOverlay`, `DrillIntroComponents` (DISCOVER, Anleitung, Bereit) | `BreathFocusContent.swift` (Texte; Science nur DEBUG) | `BreathworkCategory` (4 Bereiche) und ihre Tests |
| `DisplayNames` (3 Einträge), `TrainingActivity.activeSeconds` (+1 `??`) | `SessionRecord.breathFocus` (1 optionales Feld) | Datenformat-Version (bleibt v3) |
| Muster `ThumbPinkySessionController` | `FocusUI/BreathFocus/*` (Controller, Intro, Bereit, Session, Ergebnis, Familienseite) | |

Die Engine ist bewusst eine Kopie des ThumbPinky-Musters und keine gemeinsame Abstraktion: Eine Vereinheitlichung aller
Timer-Drills wäre eine größere Umbauarbeit an funktionierendem Code. Die gemeinsame Abstraktion steckt bereits in
`PausableTimeline`.

---

## 6. Teststrategie

Alle Zeittests sind **deterministisch**: Die Engine bekommt Millisekunden injiziert, es gibt keine echten Wartezeiten.
Die UI wird wie in den bisherigen Phasen über Quelltextprüfungen abgesichert, das Gerät manuell.

| # | Bereich | Test (Unit, sofern nicht anders) |
|---|---|---|
| 1 | Initialisierung | `BreathFocusExercise.interoceptiveFocus.drill` validiert (`validationIssues().isEmpty`), E1, kein Scoring, keine Progression |
| 2 | Standarddauer | Default 17 min → `plannedDurationSeconds == 1020`; Vorbereitung 10 s zählt nicht |
| 3 | Konfigurierbare Dauer | alle erlaubten Dauern; ungültige werden abgelehnt oder geklemmt |
| 4 | Start | `start(atMs:)` zweimal → keine zweite Startzeit |
| 5 | Pause | Zeit steht während der Pause; mehrfaches `pause` ändert nichts |
| 6 | Fortsetzen | aktive Zeit = Wandzeit − Pausen (mehrere Pausen) |
| 7 | Abbruch | `aborted`, aktive Zeit exakt, kein Gong |
| 8 | Completion | genau ein `.finished`, genau ein Gong; spätes Tick (z. B. +5 s) verlängert die aktive Zeit nicht über die geplante hinaus |
| 9 | Zeitmessung | Ende unabhängig von der Tick-Frequenz (1 Hz, 15 Hz, unregelmäßig); kein Drift über 20 min |
| 10 | Hintergrund | Ereignis „inaktiv“ → Pause `appBackgrounded`; Zeit im Hintergrund zählt nicht |
| 11 | Unterbrechung | `systemAlert`, `audioUnavailable` markiert |
| 12 | Persistenz | Encode → Decode bitgleich; alte v3-Dateien (ohne `breathFocus`) laden unverändert |
| 13 | Wiederherstellung | unfertige Session → `SessionRecovery`, Zeit bis zum letzten Autosave |
| 14 | Historie | Einträge je Übung und Konfiguration; abgebrochen markiert; keine Mischung mit BREATH-001/-002 |
| 15 | Fortschritt | `activeSeconds` zählt BREATH-003; Breathwork-Atemzyklen unverändert; Analytics ohne Score |
| 16 | Kein Score | Quelltext und Texte enthalten keine Fokus-Level, Prozent oder Verbesserung (Wortliste wie `allUserFacing`) |
| 17 | Texte | keine verbotenen Aussagen (Neuro-Claims, ADHS, „verdrahtet“, „optimal 17“); Sicherheitstexte vorhanden |
| 18 | VoiceOver | Quelltext: Start-/Ende-Ansage, Timer nicht als Live-Region, Magic Tap; **Gerät manuell** |
| 19 | Dynamic Type | Quelltext und Simulator AX5; Gerät manuell |
| 20 | Reduce Motion | Session ohne Animation (Quelltext); keine Bewegung, also kein Sonderpfad nötig |
| 21 | BREATH-001-Regression | Golden-Tests bit-identisch, Katalogtests angepasst (3 Breathwork-Drills) |
| 22 | BREATH-002-Regression | alle `BoxBreathing*`-Tests grün; keine Änderung an Box-Dateien |
| 23 | Release-Grenze | Science-Daten nur DEBUG; Release-Binary ohne QC und Science (String-Scan) |

---

## 7. Risiken und offene Entscheidungen

**Risiken**

| Risiko | Bewertung | Maßnahme |
|---|---|---|
| **Endsignal bei geschlossenen Augen:** Der Gong (`.ambient`) ist bei Stummschalter **stumm**, der Nutzer sitzt weiter | hoch | Haptik am Ende (funktioniert auch stumm) und Gong; offene Entscheidung E1 |
| Versehentliches Sperren → stille Pause | mittel | §4.1; Pausengrund anzeigen; Hinweis in der Vorbereitung |
| 17 min Display an: Akku, Licht bei geschlossenen Augen | niedrig | fast schwarzer Screen, nur Restzeit, keine Bewegung; Bildrate 15 Hz |
| Missverständnis als Leistungstraining oder Diagnose | mittel | §2-Texte, kein Score, Trennung Activity vs. Performance |
| Unangenehme Erfahrungen (Angst, Dissoziation) | niedrig bis mittel | Sicherheitstexte, Feedback „unangenehm“ → Hinweis, jederzeit beenden |
| Parallele Arbeit der Design-Werkstatt an Breathwork-UI | mittel | Dateiverantwortung (§9), Abstimmung vor jeder gemeinsamen Datei |

**Offene Entscheidungen (Nutzer)**

| # | Frage | Empfehlung |
|---|---|---|
| E1 | Endsignal: Gong nur mit Ton (`.ambient`), oder für diese Übung `.playback` (auch bei Stummschalter)? | **Haptik und Gong, Kategorie `.ambient` bleibt** (respektiert den Stummschalter); Hinweis „Für den Endton Stummschalter aus“ |
| E2 | Wählbare Dauern | **5 / 10 / 13 / 17 / 20 min**, Standard 17 |
| E3 | Zurückhaltende Zwischenimpulse? | **v1: keine.** Sie unterbrechen genau die Übung, die trainiert wird; ein Bemerken soll aus sich selbst kommen. Später optional (aus, sehr leiser Ton, z. B. alle 5 min), nur mit Begründung |
| E4 | Subjektive Reflexion nach der Session | **optional, ein Tipp**: „Zurückkehren fiel mir heute leicht / mittel / schwer“ und „unangenehme Empfindungen“; nie aggregiert |
| E5 | Hintergrund-Audio (Übung läuft bei gesperrtem iPhone weiter) | **nicht in v1**: neue Berechtigung und Architektur; später prüfen |
| E6 | Endgültiger Kartenname | „Breath & Focus“ bleibt Arbeitstitel; Übung „Interoceptive Focus“ (Arbeitstitel) |
| E7 | Erscheint die Familie auch in „Alle anzeigen“ (Bibliothek der 4 Atem-Bereiche)? | **nein in v1**: eigene Familie mit eigener Seite, damit `BreathworkCategory` unverändert bleibt |
| E8 | Pflichtanleitung vor der ersten Session (wie BREATH-001/-002)? | **ja** (Sicherheit) |

---

## 8. Design-Werkstatt

Siehe [BREATH_003_DESIGN_HANDOFF.md](BREATH_003_DESIGN_HANDOFF.md) (eigenständig weitergebbar).

---

## 9. Implementierungsfahrplan und Dateiverantwortung

Jede Phase endet mit Stopp und Freigabe; Commits nur nach Freigabe, jede Datei einzeln gestaged.

| Phase | Inhalt | Dateien (Verantwortung) |
|---|---|---|
| **B3.2 Core** | Familie, Übung, DrillDefinition, Konfiguration, Engine (PausableTimeline), Record, Feedback, Verlauf, Texte (Science nur DEBUG), `TaskParadigm.breathFocusedAttention`, `SessionRecord.breathFocus`, `TrainingActivity.activeSeconds` +1 | **BREATH-003-Session:** `FocusCore/Breath/BreathFocus.swift`, `BreathFocusSession.swift`, `BreathFocusContent.swift`; kleine additive Zeilen in `Records/SessionRecord.swift`, `Drills/DrillDefinition.swift`, `Product/TrainingOverview.swift`; Tests `Tests/FocusCoreTests/BreathFocus*Tests.swift` |
| **B3.3 Session-UI** | Controller, Einführung (DISCOVER), Pflichtanleitung, Bereit, Session (Timer), Pause/Fortsetzen, Abschluss mit optionaler Reflexion; Inhalte wissenschaftlich prüfen | **BREATH-003-Session:** `FocusUI/BreathFocus/BreathFocusSessionController.swift`, `BreathFocusViews.swift` (funktional, mit `DrillIntroComponents`). **Design-Werkstatt:** visueller Feinschliff dieser Screens nach Übergabe |
| **B3.4 Integration** | Karte auf der Breathwork-Startseite, Familienseite, Routen, Katalog, Verlauf, Fortschritt, DisplayNames | **Design-Werkstatt:** Karte in `BreathworkHomeView.swift`, Familienseite (Optik). **BREATH-003-Session:** `AppRouter.swift`/`RootView.swift` (Routen), `DrillCatalog.swift` (+1), `DisplayNames.swift` (3 Einträge), `BreathFocusFamily`-Daten. Gemeinsame Dateien nur nach Abstimmung |
| **B3.5 QA** | alle Tests, Regression BREATH-001/-002, Debug-/Release-Build, Binary-Scan, Simulator, Gerät (Absprache wegen des geteilten iPhones), `docs/BREATH_003_QA.md` | BREATH-003-Session |

**Schnittstelle Core → UI:** Die UI liest ausschließlich `BreathFocusFamily.exercises`, `BreathFocusExercise` (Name,
Untertitel, Dauertext, Symbol), `BreathFocusTexts` und `BreathFocusHistory`. Sie startet mit
`router.show(.breathFocusFamily)` bzw. `.neuroDrill(drillId)`. Die Design-Werkstatt braucht keine Engine-Details.

---

## 10. Stand nach B3.2 – Core (2026-11-04, nicht committet)

Die Entscheidungen E1–E8 sind freigegeben (siehe Auftrag B3.2). Es gibt keine UI, keinen Katalog-Eintrag und keinen
Commit.

### 10.1 Dateien

| Datei | Art | Inhalt |
|---|---|---|
| `Sources/FocusCore/Breath/BreathFocus.swift` | neu | `BreathFocusFamily` (Titel, Untertitel, Übungen, `countText`), `BreathFocusExercise`, `InteroceptiveFocus` (`DrillDefinition`), `BreathFocusConfiguration` (5/10/13/17/20 min, Standard 17, Vorbereitung 10 s, Gong und Haptik an) |
| `Sources/FocusCore/Breath/BreathFocusSession.swift` | neu | `BreathFocusEndSignal`, `BreathFocusEngine` (auf `PausableTimeline`), `BreathFocusFrame`, `BreathFocusReflection`, `BreathFocusRecord`, `BreathFocusRun` (State-Machine, Lebenszyklus, Datensatz), `BreathFocusHistory` |
| `Sources/FocusCore/Drills/DrillDefinition.swift` | +4 Zeilen | `TaskParadigm.breathFocusedAttention` |
| `Sources/FocusCore/Records/SessionRecord.swift` | +3 Zeilen | optionales Feld `breathFocus: BreathFocusRecord?` |
| `Sources/FocusCore/Product/TrainingOverview.swift` | 1 Zeile | `activeSeconds`: `?? s.breathFocus?.activeTrainingMs` |
| `Tests/FocusCoreTests/BreathFocusTests.swift` | neu | 21 Tests (§10.5) |

**Unverändert:** alle BREATH-001-/BREATH-002-Dateien (`BreathSequence`, `BreathSessionEngine`, `BreathSessionRun`,
`BreathMode`, `BoxBreathing*`, `BreathworkLibrary`, …), `DrillCatalog`, alle UI- und Design-Dateien.

Eine eigene Textdatei (`BreathFocusContent.swift`) folgt in B3.3 mit den geprüften Texten. In B3.2 liegen nur Titel,
Untertitel und Dauertexte im Core.

### 10.2 Datenmodell

- **Konfiguration:** `BreathFocusConfiguration(exercise:durationMinutes:completionSound:completionHaptic:)` ist
  *failable* und gibt außerhalb von 5/10/13/17/20 min `nil` zurück; `standard` = 17 min. `validationIssues()` prüft auch
  dekodierte Werte.
- **Datensatz `BreathFocusRecord`:**
  - Übung, Konfiguration, Protokollversion, geplante Dauer;
  - `activeTrainingMs` (ohne Vorbereitung und Pausen, nie länger als geplant);
  - `pauses` (Grund, Beginn, Dauer; der bestehende Typ `ConvergencePause`);
  - Trainingsstart und -ende (Session-ms);
  - `endSignals` (einmal angefordert); `audioUnavailable`; `reflection`.
  - **Keine Phasen, keine Zyklen, kein Fokuswert** (Test prüft die Schlüssel).
- **Status, Start- und Endzeit, Abbruch, Abschluss:** im vorhandenen `SessionLifecycle` (Ereignisse mit Wanduhr und
  Session-ms, Gründe `userPaused` / `appBackgrounded` / `userCancelled` / `appTerminated`).
- **Reflexion (E4):**
  - Zwei getrennte, je optionale Antworten: `returnEase` (leicht/mittel/schwer) und `feeling`
    (angenehm/neutral/unangenehm).
  - Als Selbstauskunft gekennzeichnet. Wird nie verrechnet; eine leere Reflexion wird nicht gespeichert.
  - „Unangenehm“ → `showsSafetyNotice`.
- **Vergleichbarkeit:** `comparabilityKey` = Übung | Drill-Version | Protokoll | Dauer.

### 10.3 Session-State-Machine (`BreathFocusRun.State`)

`idle → preparing → running → completed`; `preparing/running ⇄ paused(reason)`; `preparing/running/paused → cancelled`.

- Jeder Übergang prüft den Zustand: Doppelstart, doppeltes Pausieren, Abbrechen, Hintergrund oder späte Frames nach
  dem Ende sind wirkungslos.
- **Idempotente Completion:** `.finished` und jedes Endsignal kommen höchstens einmal, auch bei beliebig späten oder
  wiederholten `advance`-Aufrufen. Der Lebenszyklus enthält genau ein `completed`.
- **Hintergrund (E5):** `appLeftForeground` pausiert mit `appBackgrounded`. Die Hintergrundzeit wird als Pause
  gespeichert, nie als Training, und die Session setzt **nie selbst** fort; erst `resume` (Nutzeraktion) setzt fort.
- **Zeit:**
  - Die einzige Zeitbasis ist `PausableTimeline` mit injizierten Session-ms. Der UI-Controller liefert sie in B3.3 aus
    `SessionClock` (`CACurrentMediaTime`).
  - Das Ende ist von der Tick-Rate unabhängig; getestet mit 1, 15 und 120 Hz und mit unregelmäßigen Frames.
  - `minuteCompleted(n)` hält die aktive Zeit einmal pro Minute aktuell (Autosave-Punkt in B3.3).
- **Endsignal (E1):** Bei Abschluss liefert die Engine `endSignal(.completionGong)` und/oder
  `endSignal(.completionHaptic)` je genau einmal, nach Konfiguration. Bei Abbruch gibt es keins. Gespeichert wird, was
  **angefordert** wurde, nicht, ob es wahrgenommen wurde.

### 10.4 Persistenzentscheidung

- **Ein neues optionales Feld `breathFocus` ist nötig.** Die vorhandenen Metadaten (Lebenszyklus, `DrillReference`)
  enthalten weder die gewählte Dauer noch die aktive Trainingszeit ohne Vorbereitung, die Pausen mit Gründen, die
  Endsignale oder die Reflexion. `BreathRecord` passt nicht (Zyklen und Phasenwechsel), und eine Zweckentfremdung
  würde die Breathwork-Zyklenstatistik verfälschen.
- **Keine Migration, Schema bleibt v3:**
  - Das synthetisierte `Codable` liest fehlende optionale Schlüssel als `nil`; `nil` wird gar nicht erst geschrieben.
  - Alte Sessions dekodieren unverändert; getestet mit einer echten BREATH-001-Session ohne den Schlüssel.
  - Ältere App-Versionen ignorieren den unbekannten Schlüssel.
  - Unbekannte künftige Schlüssel im Block werden ebenfalls ignoriert.
- **Wiederherstellung nach Neustart:**
  - Der Datensatz wird vollständig gelesen (Round-Trip über `FileSessionRepository` getestet).
  - Die vorhandene `SessionRecoveryPolicy` beendet eine unfertige Session als `aborted(appTerminated)`, mit der aktiven
    Zeit des letzten Autosaves. Ein Fortsetzen nach Prozessende gibt es nicht (wie bei allen Übungen).
  - Der Verlauf kennzeichnet solche Sessions (`recovered`).

### 10.5 Testergebnisse

- **`BreathFocusTests`: 21 Tests grün.** Abgedeckt sind:
  - Familie und Übung, Drill (E1, kein Score, keine Progression, noch nicht im Katalog), Texte ohne Claims;
  - **alle fünf Dauern** und Standard, ungültige Dauern abgelehnt, jede Dauer endet exakt;
  - Vorbereitung, Start (doppelt), Zeitmessung bei 1/15/120 Hz und unregelmäßig ohne Drift, Minuten-Autosave;
  - Pause und Fortsetzen (mehrfach), Pause in der Vorbereitung;
  - **Hintergrund:** pausiert, zählt nicht, kein Auto-Resume;
  - **idempotente Completion** mit genau einem Gong und einer Haptik, Endsignale nach Konfiguration;
  - Abbruch (aus der Pause, in der Vorbereitung, vor dem Start);
  - Session-Daten, Reflexion (optional, getrennt, kein Wert);
  - Persistenz, Recovery, **Rückwärtskompatibilität**;
  - Verlauf nach Übung, Trainingsaktivität;
  - BREATH-001-/BREATH-002-Engines und Katalog unverändert.
- **Gesamte Suite:** 931 Tests in 96 Suites grün im Arbeitsbaum, darunter BREATH-001-Golden-Tests bit-identisch und
  alle BoxBreathing-Suiten. Auf einem sauberen Export (`HEAD` `1bd1b5a` + nur B3.2-Änderungen) sind es 930 Tests; der
  Unterschied ist ein noch nicht committeter Werkstatt-Test.
- **Builds:** Debug und Release (iOS Simulator) auf dem sauberen Export: `BUILD SUCCEEDED`, keine Warnungen in
  B3.2-Dateien.

### 10.6 Bekannte Risiken

1. **Haptik-API (E1, für B3.3):**
   - Empfohlen ist `UINotificationFeedbackGenerator.notificationOccurred(.success)` mit `prepare()` kurz vor dem Ende.
   - Die Haptik funktioniert auch bei Stummschalter, aber **nicht garantiert**: Sie fehlt ohne Taptic Engine, bei
     ausgeschalteter Systemhaptik oder wenn die App nicht im Vordergrund ist. Sie kann während einer Audio- oder
     Kameraaufnahme unterdrückt werden.
   - `AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)` wäre eine lange, unruhige Vibration und widerspricht der
     ruhigen Gestaltung; Core Haptics bringt hier keinen Mehrwert.
   - Die App behauptet nirgends, dass das Signal wahrgenommen wird.
2. **Gong bei Stummschalter stumm** (`.ambient`, respektiert; E1). Mit Haptik abgemildert, aber nicht ausgeschlossen
   (s. o.).
3. **Stille Pause beim Sperren mit geschlossenen Augen** (E5). Das ist eine bewusste Entscheidung; B3.3 zeigt den
   Pausengrund an und weist in der Vorbereitung darauf hin.
4. **Fortschritt / Analytics:**
   - `TrainingActivity.activeSeconds` zählt BREATH-003 schon jetzt.
   - Als **Breathwork** zählen `BreathworkActivity` und `ProgressAnalytics` eine Session aber erst ab dem Katalog-Eintrag
     (B3.4). Vorher würde `ProgressAnalytics` sie als Neuro-Training einordnen.
   - Da es vor B3.3/B3.4 keine Möglichkeit gibt, eine Session zu starten, gibt es keine solchen Daten. B3.4 muss den
     Katalog-Eintrag und die Oberfläche zusammen liefern.
5. **Kategorie `.focusedAttention`:** Beim Katalog-Eintrag (B3.4) prüfen, dass die Übung nicht zusätzlich in der
   Neuro-Bibliothek erscheint (`NeuroLibrary` ordnet Kategorien Bereichen zu). Breathwork-Drills sind über
   `breathworkDrillIds` ausgenommen; das muss ein Test bestätigen.
6. **Quellen:** Die Referenzen in der `DrillDefinition` sind ohne DOI und aus der Fachkenntnis eingetragen. Vor jeder
   sichtbaren Verwendung erfolgt die Volltextprüfung (B3.3).

### 10.7 Offene Aufgaben für B3.3

1. `BreathFocusContent.swift`: Einführung (DISCOVER), Pflichtanleitung mit Sicherheitsschritt (E8, erneut aufrufbar),
   Vorbereitungs-, Session-, Pause- und Ergebnistexte, Reflexionsfragen und Antworttexte (E4), Sicherheitshinweis bei
   „Unangenehm“. Quellen im Volltext prüfen; Science-Layer-Daten nur DEBUG.
2. `FocusUI/BreathFocus/BreathFocusSessionController.swift`:
   - `SessionClock`, `CADisplayLink` 15 Hz (nur Text), `isIdleTimerDisabled`;
   - `scenePhase` → `appLeftForeground`;
   - Autosave bei Start, Pause, Fortsetzen und `minuteCompleted`;
   - Gong (`CompletionGongPlayer`), Haptik (`UINotificationFeedbackGenerator`), `AVAudioSession`-Unterbrechung →
     `markAudioUnavailable`; `saveError` anzeigen.
3. Funktionale Screens (Einführung, Anleitung, Bereit mit Dauerwahl, Session mit ruhigem Timer, `TrainingPausedOverlay`
   mit Hintergrundgrund, Ergebnis mit optionaler Reflexion) mit `DrillIntroComponents`. Die Optik folgt in Abstimmung mit
   der Design-Werkstatt.
4. Accessibility:
   - VoiceOver-Ansage nur bei Start und Ende; Timer nicht als Live-Region;
   - Magic Tap = Pause/Fortsetzen; Escape → Pause-Dialog;
   - Dynamic Type bis AX5; kein Bewegungsinhalt (Reduce Motion ohne Sonderpfad).
5. Quelltexttests für Controller und Screens; Simulatorprüfung.

---

## 11. Stand nach B3.3 – Session-Erlebnis, Wissenschaft, Accessibility (2026-11-04, nicht committet)

B3.2 ist vorläufig freigegeben. Es gibt keine Karte auf der Breathwork-Seite und keinen Katalog-Eintrag (B3.4). Die
Screens sind nur über ihre Routen erreichbar; im Moment geschieht das über die DEBUG-QC-Pfade `bfintro`, `bfsteps`,
`bfready:<min>` und `bfocus:<min>`.

### 11.1 Vorprüfung und Abstimmung

- Ausgangsstand: Branch `main`, HEAD `c3c8d96`.
- Offene Änderungen der Design-Werkstatt (CalmGlass, ImageCredits, AboutView, HomeView, Ressourcen) sind unberührt;
  es wurde nichts gestaged.
- **`AppRouter.swift` / `RootView.swift`** (gemeinsam genutzt):
  - Vorab mit der Design-Werkstatt abgestimmt („OK, keine offenen Änderungen“).
  - Ebenso mit der Session „Neuro-drills“, deren Branch `feat/neuro-visual-catalog` die beiden Dateien an anderen
    Stellen ändert.
  - Meine Änderungen sind rein additiv. In der Liste der Nicht-UIKit-Routen stehen sie auf einer eigenen neuen Zeile,
    damit es beim Merge keine Überschneidung gibt.

### 11.2 Breathwork-Klassifikation (Architekturkorrektur)

- **Vorher:** `BreathworkActivity.isBreathwork` hing allein am Katalog (`DrillCatalog.breathworkDrillIds`). Ohne
  Katalog-Eintrag wäre eine BREATH-003-Session in `ProgressAnalytics`, `CompletedWeek`, `PeriodActivity` und
  `WeekActivity` als **Neuro-Training** gezählt worden.
- **Kleinste robuste Lösung, nur in `BreathworkActivity.swift`:**
  - Breathwork ist eine Session dann, wenn sie einen Breathwork-Datensatz trägt (`breathwork` oder `breathFocus`) oder
    zu einem Breathwork-Drill gehört.
  - Diese Drills fasst `domainDrillIds` zusammen: Katalog plus `BreathFocusFamily.exercises`.
  - `distributionName` nutzt dieselbe fachliche Menge.
- **Getrennt sind jetzt:**
  - fachliche Kategorie (`isBreathwork` / `domainDrillIds`);
  - Auffindbarkeit (`DrillCatalog`, unverändert);
  - Navigation (Routen);
  - Aggregation: Alle Aggregationen rufen `isBreathwork` auf und sind dadurch automatisch korrekt.
- BREATH-001/-002, Neuro-Drills und Assessments werden unverändert eingeordnet (Tests).

### 11.3 Wissenschaftliche Quellenprüfung

Geprüft wurde über die Abstracts und die Bibliografie: PubMed/PMC-Einträge, Verlagsseiten und die Crossref-API.
**Die Volltexte wurden nicht gelesen**; Zahlen, die nur in Sekundärquellen standen, sind nicht übernommen.

| Quelle | Design | Was sie stützt | Grenze / Status |
|---|---|---|---|
| Lutz, Slagter, Dunne, Davidson 2008, *Trends Cogn Sci* 12(4):163–169 | Übersicht | FA: Objekt halten, Ablenkung bemerken, lösen, zurücklenken; Abgrenzung zu OM | Rahmenmodell, kein Wirksamkeitsnachweis |
| Hasenkamp et al. 2012, *NeuroImage* 59(1):750–760 | fMRI, 14 erfahrene Praktizierende, Atemfokus, Tastendruck beim Bemerken | Zyklus Abschweifen → Bemerken → Zurücklenken → Halten als Übungsstruktur | kleine Stichprobe, Erfahrene; kein Trainingseffekt bei Anfängern |
| Basso et al. 2019, *Behav Brain Res* 356:208–220 | RCT, Nicht-Meditierende, **13 min täglich, 8 Wochen**, vs. Podcast | nach 8 (nicht 4) Wochen bessere Aufmerksamkeit u. a. | 13 statt 17 min; Einzelstudie; keine Aussage zu Einzelsitzungen |
| Quek et al. 2021, *Brain Sci* 11(2):175 | 2 präregistrierte Experimente, je 15 min achtsames Atmen vs. Mind-Wandering | **eine Einzelsitzung verbesserte das Arbeitsgedächtnis nicht** | Outcome Arbeitsgedächtnis |
| Zainal & Newman 2024, *Health Psychol Rev* 18(2):369–395 | Meta-Analyse, 111 RCTs, meditationsunerfahrene Teilnehmende | kleine bis mittlere Effekte auf exekutive und anhaltende Aufmerksamkeit (Genauigkeit), gegenüber aktiven Kontrollen kleiner (g ≈ 0,19–0,39) | Programme über Wochen; keine Effekte auf Orientierung und Geschwindigkeit |
| Slagter et al. 2007, *PLoS Biol* 5(6):e138 | 17 Praktizierende, 3-monatiges Retreat mit 10–12 h täglich | kleinerer Attentional Blink nach Intensivtraining | **nicht** auf 17 min übertragbar; in der App nicht als Wirkung genannt |
| Colzato et al. 2015, *Conscious Cogn* 37:57–62 (Einzelsitzung FA/OM und Attentional Blink) | – | **nichts** | **ZURÜCKGEZOGEN**, laut Crossref „RETRACTED“, Retraction notice `10.1016/j.concog.2022.103371`. Wird nirgends als Beleg verwendet |

**Folgerungen für die Texte:**
- Wiederholtes Üben über Wochen ist untersucht, mit meist kleinen Effekten.
- Dass eine Einzelsitzung die Konzentration verbessert, ist nicht nachgewiesen.
- 17 Minuten sind eine Huberman-angelehnte Standardlänge, keine belegte optimale Dauer.
- Es gibt keine Aussagen über Gehirnveränderungen, ADHS, Therapie oder einen Attentional Blink.
- Die Quellentabelle liegt als DEBUG-only-Daten vor (`BreathFocusScience`) und ist im Release nicht enthalten.
- Die Literaturangaben der `DrillDefinition` (Katalog-Metadaten wie bei BREATH-002) enthalten Colzato nicht.

### 11.4 Screens (funktional; Optik in Abstimmung mit der Design-Werkstatt)

| Screen | Datei | Inhalt |
|---|---|---|
| Einführung | `FocusUI/BreathFocus/BreathFocusViews.swift` – `BreathFocusIntroductionView` | Titel, Untertitel, Trainingsziel, Dauer, Beschreibung, Was / Warum Atmung / Abschweifen / Was bekannt ist, 17-min-Hinweis, kein Score, Sicherheitskarte, „Anleitung ansehen“, „Verlauf“, „Training vorbereiten“ |
| Pflichtanleitung | `BreathFocusInstructionsView` | 6 Schritte im Wortlaut des Auftrags plus Sicherheitsschritt; Kernbotschaft „Abschweifen ist kein Fehler …“; kein Überspringen; erneut aufrufbar aus Einführung und Bereit |
| Bereit | `BreathFocusReadyView` (`DrillReadyLayout`) | Sicherheit, Checkliste, Dauerwahl 5/10/13/17/20 (17 = Standard), Gong- und Vibrations-Schalter mit ehrlichem Hinweis, Sperr-Hinweis, Ablauf |
| Session | `BreathFocusSessionView` / `BreathFocusTrainingLayout` | fast schwarz; Vorbereitung „Ankommen“ mit 10-s-Countdown, dann Name, ein Satz, ruhige Restzeit; ✕ und Pausentaste; Pause-Overlay mit Hintergrundgrund |
| Abschluss | `BreathFocusCompletionView` | „Übung abgeschlossen“ oder „Übung beendet“, Übungszeit, gewählte Dauer, Status; zwei freiwillige Fragen; bei „Unangenehm“ ein ruhiger Sicherheitshinweis |
| Verlauf | `BreathFocusHistoryView` | Zeitleiste: Übungszeit, gewählte Dauer, „Vorzeitig beendet“ / „Nach App-Neustart beendet“; kein Wert |

**Pflichtanleitung speichern:**
- `InstructionCompletionStore` (UserDefaults, nicht Teil der Session) mit einem `InstructionProtocol` aus den
  Anleitungstexten.
- Nur das Erreichen von „Zur Vorbereitung“ zählt. Geänderte Texte erfordern die Anleitung erneut.
- Der Bereit-Screen übernimmt nach der Anleitung Dauer und Endsignale aus der Konfiguration; das ist die Lehre aus dem
  BREATH-002-Haptikfehler.

### 11.5 Session-Steuerung, Endsignale, Display und Hintergrund

- **Controller** `BreathFocusSessionController` (dünn): Die ganze Logik liegt in `BreathFocusRun`.
  - Zeitbasis: `SessionClock`, `CADisplayLink` 10–15 Hz (nur Text).
  - Autosave bei Start, Trainingsbeginn, jeder vollen Minute, Pause, Fortsetzen und Ende. `saveError` wird angezeigt.
- **Endsignale:**
  - Bei regulärem Ende genau einmal: `CompletionGongPlayer.playOnce()` (`.ambient`, folgt Stummschalter und Lautstärke,
    keine Umgehung) und `UINotificationFeedbackGenerator.notificationOccurred(.success)`, vorbereitet beim
    Trainingsbeginn und kurz vor dem Ende.
  - Die Run-Logik liefert beide höchstens einmal. Der Ergebnis-Header läuft **ohne** Arrival-Haptik, sonst gäbe es eine
    zweite Erfolgshaptik.
  - Haptik aus oder Stummschalter an: Das Signal bleibt still bzw. ungespürt. Die App behauptet nicht, dass es
    wahrgenommen wird (Texte auf dem Bereit-Screen).
  - Eine Audio-Unterbrechung wird als `audioUnavailable` gespeichert.
- **Display:**
  - `ScreenAwakeGuard` hält `isIdleTimerDisabled` **nur in der Vorbereitung und im Training**
    (`BreathFocusRun.keepsScreenAwake`).
  - Bei Pause, Hintergrund, Abbruch, Ende, Startfehler und Verlassen des Screens stellt er **genau den vorherigen
    Wert** wieder her. Die Systemeinstellung bleibt unberührt.
- **Hintergrund (E5):**
  - Beim Wechsel in den Hintergrund (`scenePhase` ≠ aktiv) wird `appLeftForeground` aufgerufen, die Session pausiert.
  - Die Hintergrundzeit zählt nicht; weiter geht es nur über „Fortsetzen“.
  - Vor dem Start erscheint der Hinweis „Lass dein iPhone während der Übung entsperrt. …“.

### 11.6 Accessibility

- **VoiceOver:**
  - Genau zwei Ansagen, beim Beginn der Übungszeit und am Ende. Keine Ansagen im laufenden Timer.
  - Der Timer hat die Beschriftung „Verbleibende Zeit“ und als Wert nur **ganze Minuten** („Noch etwa 17 Minuten“),
    ohne `updatesFrequently`. Ein fokussierter Timer wird deshalb nicht jede Sekunde neu vorgelesen.
  - Klare Beschriftungen: „Training unterbrechen“; Dauer-Chips als „17 Minuten, Standard“.
- **Zwei-Finger-Doppeltipp (Magic Tap):** pausiert bzw. setzt fort; die Escape-Geste pausiert.
- **Mit geschlossenen Augen:** Die Übung braucht nach dem Start keine Interaktion; Ende über Gong und Haptik (siehe
  Grenzen).
- **Dynamic Type:** `focusFont` überall. Die Session-Inhalte scrollen; nur der große Timer darf verkleinern
  (`minimumScaleFactor`). Tippflächen mindestens 44 pt.
- **Reduce Motion:** Es gibt keine Bewegung, keine Animation und keinen Schrittübergang (`transaction animation = nil`);
  ein Sonderpfad ist daher nicht nötig.
- **Kontrast:** helle Schrift auf Schwarz bzw. App-Hintergrund mit den bestehenden Tokens.

### 11.7 Tests

| Stand | Ergebnis |
|---|---|
| **Gemeinsamer Arbeitsbaum** (inkl. offener Werkstatt-Änderungen) | `swift test`: **948 Tests in 97 Suites grün**; BREATH-001-Golden-Test bit-identisch |
| **Isolierter Stand** (`git archive` von `c3c8d96` + nur BREATH-003-Dateien und -Hunks) | `swift test`: **947 Tests in 97 Suites grün**; Debug- und Release-Build (iOS Simulator) `BUILD SUCCEEDED`, keine Warnungen in BREATH-003-Dateien |

- **Neu:** `BreathFocusExperienceTests` (16 Tests) mit den Bereichen Anleitung (Wortlaut, Speicherung, Pflicht,
  wiederholbar), Sicherheit und Sperr-Hinweis, Wortwahl, Dauerwahl, Bildschirm-Wachhalten, Hintergrund, Endsignale
  (einmal, keine zweite Haptik, Stummschalter), keine Figur und kein Rhythmus, Reflexion und „Unangenehm“, VoiceOver,
  Dynamic Type und Reduce Motion, Breathwork-Klassifikation ohne Katalog, Quellen und Retraction, Routen, kein
  Karten- oder Katalog-Eintrag.
- Dazu kommen die 21 Core-Tests aus B3.2.
- **Release-Binary** (isolierter Stand):
  - **0 Treffer** für `BreathFocusScience`, `BreathFocusSource`, `Colzato`, `bfocus`, `bfintro`, `FOCUS_QC_`,
    `QCFixture`, `ScienceLayerPreview`.
  - **Enthalten** sind die produktiven Texte (u. a. „Lass dein iPhone …“, „Abschweifen ist kein Fehler …“).
  - Die Literaturangaben der `DrillDefinition` (z. B. Hasenkamp) sind enthalten, wie bei BREATH-002.

### 11.8 Geänderte Dateien (B3.2 + B3.3, nicht committet)

- **Neu:**
  - `Sources/FocusCore/Breath/BreathFocus.swift`, `BreathFocusSession.swift`, `BreathFocusContent.swift`;
  - `Sources/FocusUI/BreathFocus/BreathFocusSessionController.swift`, `BreathFocusViews.swift`;
  - `Tests/FocusCoreTests/BreathFocusTests.swift`, `BreathFocusExperienceTests.swift`;
  - `docs/BREATH_003_ARCHITECTURE.md`, `docs/BREATH_003_DESIGN_HANDOFF.md`.
- **Geändert (additiv):**
  - `Sources/FocusCore/Drills/DrillDefinition.swift` (+1 Paradigma);
  - `Records/SessionRecord.swift` (+1 optionales Feld);
  - `Product/TrainingOverview.swift` (+1 `??`);
  - `Breath/BreathworkActivity.swift` (Klassifikation, `domainDrillIds`);
  - `Sources/FocusUI/Navigation/AppRouter.swift` (+3 Routen);
  - `RootView.swift` (5 Ziele, Nicht-UIKit-Liste, 4 QC-Pfade).

### 11.9 Offene Risiken

1. **Endsignal nicht garantiert:**
   - Bei aktivem Stummschalter bleibt der Gong still (bewusst).
   - Die Haptik fehlt bei ausgeschalteter Systemhaptik, auf Geräten ohne Taptic Engine oder im Hintergrund.
   - Mit geschlossenen Augen kann das Ende deshalb unbemerkt bleiben. Die Texte sagen das ehrlich.
2. **Stilles Pausieren beim Sperren** (bewusst, E5): Wer mit geschlossenen Augen versehentlich sperrt, merkt die Pause
   nicht. Hinweis vor dem Start; der Pausengrund steht nach der Rückkehr auf dem Bildschirm.
3. **Kein Gerätetest in B3.3:**
   - Gong, Haptik, VoiceOver-Ansagen, Magic Tap und das Display-Sperrverhalten sind nur im Quelltext und im Simulator
     geprüft. Der Simulator hat keine Haptik und keine VoiceOver-Sprachausgabe.
   - Die Geräteprüfung folgt in B3.5, nach Absprache wegen des geteilten iPhones.
4. **Quellen nur auf Abstract-Ebene geprüft.** Vor einer öffentlichen Veröffentlichung die Volltexte prüfen,
   insbesondere Zainal & Newman (Effektgrößen) und Basso (Stichprobe).
5. **Gemeinsame Navigationsdateien:** Ein späterer Merge von `feat/neuro-visual-catalog` berührt dieselben Dateien an
   anderen Stellen. Nach dem Commit von B3.2/B3.3 ist ein Fast-Forward nicht mehr möglich, ein normaler Merge ist nötig.
6. **Optik ist funktional**: Die Anleitung hat keine Illustration (es gibt keine passende `NeuroVisual`; bewusst keine
   Atemfigur). Die Gestaltung übernimmt die Design-Werkstatt.

### 11.10 Anforderungen für B3.4

1. Karte „Breath & Focus“ unter Performance & Activation und eine Familienseite: **Design-Werkstatt**, nach der Übergabe
   (`BREATH_003_DESIGN_HANDOFF.md`).
2. Route `breathFocusFamily` (bzw. die von der Werkstatt gewählte Seite) und der Tipp auf die Übung →
   `.neuroDrill(InteroceptiveFocus.drillId)`.
3. Katalog: `DrillCatalog.breathwork` um `InteroceptiveFocus.drill` ergänzen. Danach die Registrierungstests anpassen
   (NeuroResetTests, PhysiologicalSighTests, BoxBreathingIntegrationTests, B3.2-Test „noch nicht im Katalog“).
   Prüfen, dass die Übung **nicht** in der Neuro-Bibliothek, im Training-Tab und bei „Today's Focus“ erscheint.
4. `DisplayNames` (Symbol, Modusanzahl 1, Equipment) und das Breathwork-Symbol im Verlauf (`SessionHistoryView`,
   Datei der Werkstatt → abstimmen).
5. Verlauf und Fortschritt mit echten Sessions prüfen: Breathwork-Zeit ja, Atemzyklen nein.
6. Danach B3.5: Geräteprüfung von Gong, Haptik, VoiceOver, Magic Tap, Sperrverhalten, großer Schrift und Reduce Motion.

### 11.11 Simulator-Durchlauf (2026-11-04)

Simulator „Breath QC iPhone 18 Pro“, Debug-Build des isolierten Stands, QC-Fixture `v5-home`. Echte Nutzerdaten sind
nicht berührt.

- **Ablauf:** Einführung → Bereit (5 Minuten gewählt) → „Training starten“. Weil die Anleitung noch nicht abgeschlossen
  war, folgte die **Pflichtanleitung** (7 Schritte, kein Überspringen). Danach „Zur Vorbereitung“; die Auswahl „5 Minuten“
  blieb erhalten.
- **Session:**
  - Vorbereitung „Ankommen“ mit Countdown, dann ruhige Restzeit ohne Figur.
  - **Home-Taste** → beim Zurückkehren „Pausiert – Die App war im Hintergrund“; die Zeit stand bei 4:47.
  - „Fortsetzen“ → bis zum Ende.
- **Ergebnis:** „Übung abgeschlossen“, Übungszeit 5:00 min. Reflexion „Mittel“ und „Unangenehm“ → der Sicherheitshinweis
  erscheint.
- **Gespeichert (v3):**
  - `breath-interoceptive-focus`, `completed`, `activeTrainingMs` 300 000;
  - Pause `appBackgrounded` 18,2 s (Hintergrund plus Zeit im Pause-Dialog);
  - `endSignals` [Gong, Haptik];
  - Reflexion `returnEase: medium`, `feeling: unpleasant`, als Selbstauskunft;
  - Lebenszyklus `created → running → interrupted → running → completed`; kein `breathwork`-Block.
- **Nicht im Simulator prüfbar:** hörbarer Gong, spürbare Haptik, VoiceOver-Sprachausgabe, Magic Tap, Sperrtaste und
  Auto-Sperre. Diese Punkte folgen auf dem Gerät in B3.5.

---

## 12. Sicherung B3.2/B3.3 und Vorbereitung B3.4 (2026-11-04)

### 12.1 Zuordnung der Änderungen (Ausgangsstand `main` = `a79bcfa`, Index leer)

| Bereich | Dateien | Status |
|---|---|---|
| **BREATH-003** (dieser Commit) | neu: `FocusCore/Breath/BreathFocus.swift`, `BreathFocusSession.swift`, `BreathFocusContent.swift`; `FocusUI/BreathFocus/BreathFocusSessionController.swift`, `BreathFocusViews.swift`; `Tests/…/BreathFocusTests.swift`, `BreathFocusExperienceTests.swift`; `docs/BREATH_003_ARCHITECTURE.md`, `BREATH_003_DESIGN_HANDOFF.md`. Geändert: `BreathworkActivity.swift`, `DrillDefinition.swift`, `TrainingOverview.swift`, `SessionRecord.swift`, `AppRouter.swift`, `RootView.swift` | Alle Hunks der sechs geänderten Dateien gehören zu BREATH-003 (geprüft mit `git diff -U0`); eine Trennung auf Hunk-Ebene war nicht nötig |
| **Design-Werkstatt** (nicht angefasst) | `AboutView.swift`, `CalmGlassPreview.swift`, `HomeView.swift`, `ImageCreditsView.swift`, `CalmGlassTests.swift`, `ImageCreditsTests.swift`, `docs/IMAGE_CREDITS.md`; neu: `CalmGlassScreens.swift`, `V9DesignPreview.swift`, drei Bildressourcen, `DesignReferences/*`, `design/landscapes/*`, `docs/design/screenshots/` | bleibt offen |
| **Neuro-Branch** `feat/neuro-visual-catalog` (`5b3d2f4`, eigener Worktree) | u. a. `AppRouter.swift` (Zeilen 31, 60), `RootView.swift` (98, 149, 159, 183, 283), `TrainingOverview.swift` (13), `SessionRecord.swift` (129) | andere Zeilen als BREATH-003. Ein späterer Merge ist ein normaler Merge (kein Fast-Forward) und voraussichtlich konfliktfrei; prüfen, wenn es so weit ist |

`HEAD` hat seit `c3c8d96` keine BREATH-003-Datei verändert (`a79bcfa`: nur `ProgressDashboardView.swift` und
`ProgressAnalyticsTests.swift`).

### 12.2 Isolierte Prüfung vor dem Commit

Stand: `git archive a79bcfa` plus genau die 15 BREATH-003-Dateien.

- **Tests:** `swift test` mit 947 Tests in 97 Suites grün.
  - BREATH-001-Golden-Test (4 Fälle) bit-identisch.
  - BREATH-002: `BoxBreathingIntro`/`Session`/`Quality`/`Integration` grün.
  - Ebenfalls grün: `BreathSequence`, `BreathSessionRun`, `PhysiologicalSigh`, `BreathFocus` und `BreathFocusExperience`.
- **Builds:** Debug und Release (iOS Simulator) mit `BUILD SUCCEEDED` und 0 Compiler-Warnungen.
- **Release-Binary:**
  - 0 Treffer für `BreathFocusScience`, `Colzato`, `bfocus`, `bfintro`, `FOCUS_QC_`, `QCFixture`, `ScienceLayerPreview`.
  - Die produktiven Screens und Texte sind enthalten.

### 12.3 Pflichtanleitung: Status und Vorschlag

- **Heute:**
  - `InstructionCompletionStore` mit `InstructionProtocol`, also mit einem FNV-Fingerabdruck über **alle**
    Anleitungstexte.
  - Folge: Jede sprachliche Korrektur macht die Anleitung für alle wieder zur Pflicht. Das gilt auch für Tippfehler
    und für den geteilten Sicherheitsschritt.
- **Vorschlag (umsetzbar in B3.4, ohne Migration):** auf den bestehenden **`InstructionStatusStore` (v2)** mit
  expliziter Inhaltsversion umstellen.
  - Die Version definieren wir als `InstructionRequirement(drillId: "breath-interoceptive-focus", mode: "single", version:
    BreathFocusTexts.instructionVersion)` mit `instructionVersion = 1`.
  - Die Version wird **nur** erhöht, wenn sich Trainings- oder Sicherheitsinhalt fachlich ändert.
  - Ein Test bindet die Version an einen Fingerabdruck der Texte, mit einer bewusst gepflegten Erwartung: Eine
    Textänderung lässt den Test rot werden, und wer sie macht, entscheidet ausdrücklich zwischen „Version erhöhen“
    (Inhalt) und „Fingerabdruck aktualisieren“ (Sprache).
  - Eine Migration ist **nicht nötig**: BREATH-003 ist nicht veröffentlicht, niemand hat die Anleitung bisher
    abgeschlossen (nur QC-Fixture-Daten im Simulator).
  - Der v2-Store ist bereits produktiv im Einsatz (Neuro Library 2.0). Es entsteht keine neue Architektur.

### 12.4 Wissenschaftlicher Prüfstatus

| Quelle | Status |
|---|---|
| Lutz et al. 2008; Hasenkamp et al. 2012; Basso et al. 2019; Quek et al. 2021; Zainal & Newman 2024; Slagter et al. 2007 | **Abstract geprüft** (PubMed/PMC bzw. Verlag) – **Originalvolltext nicht geprüft** |
| Colzato et al. 2015, *Conscious Cogn* 37:57–62 | **Retraction geprüft** über die Crossref-Metadaten (Titel „RETRACTED“, Retraction notice `10.1016/j.concog.2022.103371`). Wird nicht verwendet |
| Sumantry & Stewart 2021; Norris et al. 2018 | **nur Sekundärquelle** (Suchergebnis-Zusammenfassung); in der App nicht verwendet |
| Leyland et al. 2019; Garfinkel et al. 2015; Britton et al. 2021 (Literaturangaben der `DrillDefinition`); Goyal 2014, Chiesa 2011, Farias 2020, Harrison 2021, Khalsa 2008, Mrazek 2013, MacLean 2010, Lippelt 2014 (§2) | **noch nicht verifiziert** |

**Alle wissenschaftlichen Nutzertexte gelten als vorläufig**, bis die Volltexte geprüft sind. Das sind „Was bekannt
ist“, der 17-Minuten-Hinweis und die Sicherheitsbegründung. Vor der Veröffentlichung sind die unverifizierten
Literaturangaben der `DrillDefinition` zu prüfen oder zu entfernen.

### 12.5 B3.4-Integrationsplan

| Schritt | Inhalt | Verantwortung | Konflikt-Risiko |
|---|---|---|---|
| 1 | Vorab: Pflichtanleitung auf v2 mit `instructionVersion` (§12.3) | BREATH-003 | gering (`InstructionCompletion.swift` unverändert; nur BREATH-003-Dateien) |
| 2 | Katalog: `DrillCatalog.breathwork += InteroceptiveFocus.drill`; Registrierungstests anpassen (NeuroResetTests-Registry, PhysiologicalSighTests `breathworkDrillIds`, BoxBreathingIntegrationTests, B3.2-Test „noch nicht im Katalog“). Prüfen: **nicht** in Neuro-Bibliothek, Training-Tab und Today's Focus (`AppModel.drills` filtert über `breathworkDrillIds`) | BREATH-003 | **mittel**: `NeuroResetTests` und `NeuroLibrary` ändert auch der Neuro-Branch → vorher abstimmen |
| 3 | Bereich: Karte „Breath & Focus“ **unter** Performance & Activation und eigene Bereichsseite | **Design-Werkstatt** (Optik, `BreathworkHomeView.swift`, neue Familienseite) nach `BREATH_003_DESIGN_HANDOFF.md`; Datenquelle `BreathFocusFamily` | mittel: Werkstatt-Dateien – ich ändere sie nicht |
| 4 | Navigation: Route der Familienseite (z. B. `.breathFocusFamily`) in `AppRouter`/`RootView` (+ Nicht-UIKit-Liste); Tipp auf die Übung → `.neuroDrill(InteroceptiveFocus.drillId)` | BREATH-003 nach Abstimmung mit Werkstatt und Neuro-Branch | gering (additiv, eigene Zeilen) |
| 5 | `DisplayNames`: Symbol bzw. Visual, Modusanzahl 1, Equipment „Nur du und deine Atmung“ | BREATH-003 nach Werkstatt-Check (`DisplayNames.swift` ist geteilt) | gering bis mittel |
| 6 | Breathwork-Symbol im Verlauf: `SessionHistoryView` (Zeile 195) nutzt noch `DrillCatalog.breathworkDrillIds` → auf `BreathworkActivity.domainDrillIds` umstellen; eigenes SF-Symbol für die Familie (Vorschlag: neutral, kein Atemrhythmus), Entscheidung bei der Werkstatt | Werkstatt (Datei) / BREATH-003 (Logik) | gering |
| 7 | Session-Einstieg: Bereichsseite → Einführung → Bereit (17 min) → Pflichtanleitung beim ersten Mal → Session | vorhanden (B3.3) | – |
| 8 | Verlauf: „Alle Sessions“ und Breathwork-Verlauf auf der Startseite zeigen BREATH-003 als Breathwork; Detailansicht prüfen (`SessionDetailView` kennt `breathFocus` noch nicht → Minimalanzeige ergänzen) | BREATH-003 (+ Werkstatt bei Optik) | mittel: geteilte Datei |
| 9 | Fortschritt: Breathwork-Minuten ja, Atemzyklen nein, kein Score; `ProgressAnalytics` zählt über `isBreathwork` bereits korrekt (Test vorhanden). Breathwork-Fortschrittskarte: Pille „Atemzyklen“ darf BREATH-003 nicht als Zyklen ausweisen | BREATH-003 | gering |
| 10 | QC-Pfade bleiben DEBUG; danach B3.5 (Gerät) | BREATH-003 | – |

### 12.6 Offene Risiken

1. **Gerät ungetestet:** Gong, Haptik, VoiceOver-Ansagen, Magic Tap, Sperrtaste und Auto-Sperre (B3.5; geteiltes
   iPhone, Installationen abstimmen).
2. **Quellen nur auf Abstract-Ebene;** mehrere Referenzen sind noch nicht verifiziert (§12.4).
3. **Pflichtanleitung koppelt an Texte** (§12.3), bis zur Umstellung auf v2.
4. **Geteilte Dateien in B3.4:** `NeuroResetTests`, `NeuroLibrary`, `SessionHistoryView`, `SessionDetailView`,
   `DisplayNames`, `BreathworkHomeView`. Vor jeder Änderung muss abgestimmt werden.
5. **Merge des Neuro-Branches** auf `main` nach diesem Commit: normaler Merge statt Fast-Forward; dieselben Dateien an
   anderen Zeilen.
