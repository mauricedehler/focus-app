# FOCUS V8 – Fortschritt-Tab auf V7-Niveau (Designstudie)

Stand 30.10.2026 · Status: **Variante B freigegeben und umgesetzt (Teil 3).** Teil 1 = Designstudie, Teil 2 = Integrationsplan.
Die Varianten existieren nur als DEBUG-Vorschau (`ProgressPreview.swift`, Schalter `FOCUS_QC_PROGRESS=a|b`, für
Bilder zusätzlich `FOCUS_QC_PERIOD`, `FOCUS_QC_OFFSET`, `FOCUS_QC_SCROLL`). Im Release nicht enthalten.
Screenshots (nicht im Repo): `docs/design/screenshots/v8-progress/`.

## 1. Ist-Zustand

Reihenfolge: Titel · „Trainingsaktivität“ · Segmente Woche/Monat/3 Monate/Jahr · Aktivitätskarte (große
Zahl in zwei Größen, Pillen „9 Sessions / 5 Trainingstage“, dünnes Balkendiagramm mit Achse) · „Verteilung nach
Übung“ (volle Namen, graue Balken, „8:00 min“) · Breathwork-Karte · „Was hier entsteht“.

Befunde:
1. **Andere Zahlen als Home unter fast gleichem Namen.** Home „Diese Woche“ = Kalenderwoche Mo–So (12 min 20 s, 6
   Sessions, 4 Tage). Fortschritt „Woche“ = rollierende 7 Tage (15 min 50 s, 9 Sessions, 5 Tage).
2. **„Sessions“ bedeutet etwas anderes:** Home zählt abgeschlossene Sessions, Fortschritt alle Sessions mit Zeit
   (auch vorzeitig beendete).
3. **Zeitformat:** Fortschritt „8:00 min“, Home „8 min“ / „1 min 30 s“.
4. **Optik:** alte V5-Kartenfamilie (graue Flächen, graue Balken, Pillen, Achsenbeschriftung). Keine Signature
   Icons, keine Mint-Akzente, Kurztitel nicht genutzt.
5. **Leerzustand:** große „0 s“ und „0 Sessions / 0 Trainingstage“ – auf Home bewusst vermieden.
6. Die Breathwork-Karte (Breathwork-Bereich) nutzt dieselben rollierenden Zeiträume.

## 2. Variante A – „Angleichung“

Struktur und Zeitlogik bleiben (rollierend), werden aber **ehrlich beschriftet** und optisch an Home angeglichen.

- Segmente „7 Tage · 30 Tage · 13 Wochen · 12 Monate“, Karten-Titel „Letzte 7 Tage“ + Datumsbereich.
- Zusammenfassung im V7-Kartenstil: Gesamtzeit groß, „N Sessions · N Trainingstage“ (abgeschlossen, wie Home),
  optional Neurodrills/Breathwork-Aufteilung, Kapsel-Balken mit Mint, heute fett + Unterstrich.
- Verteilung mit Signature Icons, Kurztiteln, Zeitformat wie Home, Mint-Anteilsbalken.
- Breathwork-Karte unverändert. Ihre Beschriftung („Atemzeit · 7 Tage“) folgt automatisch dem neuen Namen.
- Leerzustände ohne große Null.

Plus: geringes Risiko, keine Änderung an Breathwork-Code, sofort konsistent im Stil. Minus: Home und Fortschritt
zeigen weiterhin unterschiedliche Zeiträume. Rollierende Wochentage beginnen mitten in der Woche („S S M D M D
F“).

## 3. Variante B – „Wochenbericht“

Kalenderzeiträume wie auf Home, mit Blättern in frühere Zeiträume.

- Segmente „Woche · Monat · Jahr“; darunter „‹ 26. Okt. – 1. Nov. ›“ (vor/zurück, 44-pt-Ziele, „vor“ in der
  Zukunft deaktiviert).
- Karten-Titel „Diese Woche“ / „Letzte Woche“ / „Dieser Monat“ / „Dieses Jahr“. Die Woche zeigt exakt die Werte
  der Home-Karte.
- Balken: Woche = 7 Tage (M…S), Monat = jeder Tag (Beschriftung 1/8/15/22/29), Jahr = 12 Monate (J…D).
- Verteilung wie A, für den gewählten Zeitraum.

Plus: eine Zeitlogik in der ganzen App, Rückblick auf frühere Wochen („Wie lief letzte Woche?“). Ruhig, ohne
Bewertung. Minus: **Die Breathwork-Karte kann Kalenderzeiträume und das Blättern heute nicht.** Sie rechnet
rollierend (`ActivityRange`). Für eine konsistente B-Umsetzung muss sie einen Zeitraum (`DateInterval`) annehmen –
eine Änderung an Breathwork-Code (`BreathworkProgressViews.swift`, `BreathworkActivity.swift`) und deren Tests, nur
nach deiner Freigabe und abgestimmt mit der Breathwork-Session. Ohne diese Änderung zeigt B beim Blättern
falsche Zeiträume in der Breathwork-Karte.

## 4. Leerzustände (beide)

| Zustand | Text |
|---|---|
| noch nie trainiert | „Hier erscheint deine Trainingszeit, sobald du eine Übung abgeschlossen hast.“ |
| Zeitraum ohne Zeit | „In diesem Zeitraum keine Trainingszeit.“ + leere Balken (Verteilung: gleicher Satz) |

Keine große „0 s“, keine Null-Pillen, keine Aufforderung.

## 5. Barrierefreiheit (Simulator)

- .xxLarge: beide ohne Abschneiden. Lange Übungsnamen brechen um.
- AX: **A** quetscht vier Segmente („13 Wo… 12 Mo…“). Bei der Umsetzung wird wie heute ab AX auf das Menü
  umgeschaltet (`TimeRangeSelector`). **B** passt (drei Segmente).
- Erhöhter Kontrast: Haarlinien wie auf Home.
- VoiceOver: Balken als ein Element mit Datum + Zeit. Verteilungszeilen „Name, Dauer“. Blättern-Buttons
  beschriftet („Vorheriger/Nächster Zeitraum“).
- Heute/aktueller Zeitraum per Fettung + Unterstrich, nicht nur Farbe.

## 6. Datenfragen zur Entscheidung

1. „Sessions“ im Fortschritt künftig = **abgeschlossene** Sessions (wie Home)? Vorzeitig beendete zählen weiter mit
   ihrer Zeit. Die Vorschau zeigt das bereits (8 statt 9).
2. Nur B: Breathwork-Karte auf Kalenderzeiträume umstellen (Breathwork-Code), oder ihren Inhalt in die neuen
   Karten übernehmen (Aufteilung + Verteilungszeile) und die Detailwerte (Atemzyklen) im Breathwork-Tab zeigen.

## 7. Empfehlung

**Variante B**, weil sie die Zeitlogik der App vereinheitlicht und mit dem Rückblick echten Mehrwert für
bewusstes Training bringt. Voraussetzung: Freigabe für die Anpassung der Breathwork-Karte an Kalenderzeiträume
(Frage 6.2). Ohne diese Freigabe **Variante A**, die sicher und sofort konsistent im Stil ist.

## 8. Technische Risiken

- B: neue Zeitraum-Aggregation (Woche/Monat/Jahr, DST, Zeitzone) – in FocusCore mit Tests umsetzen, wie
  `WeekActivity`.
- B: Monatsansicht mit 28–31 schmalen Balken (5 pt) – lesbar, aber ohne Einzelwerte. VoiceOver liest alle Tage
  mit Zeit.
- Beide: Breathwork-Karte bleibt optisch die alte Kartenfamilie, solange sie nicht angepasst werden darf.
- Die Vorschau berechnet bei jedem Rendern neu. Die Umsetzung bekommt einen Cache wie `AppModel.weekActivity`.

---

# Teil 2 – Technische Integration Variante B (Analyse, 30.10.2026)

Status: **Variante B freigegeben (Design + Kalenderlogik). Technischer Plan wartet auf Freigabe.** Keine
produktive Änderung, kein Commit.

## 9. Git- und Parallelstand

- Arbeitsbaum: nur eigene V8-Studie (`ProgressPreview.swift`, Debug-Weiche in `RootView.swift`, dieses Dokument).
  **Keine** uncommitteten Breathwork-Änderungen, kein Stash, keine weiteren Worktrees.
- Parallele Sessions (lokal): „Breathwork zur Tab-Bar hinzufügen“ und „Neuro-drills Aufmerksamkeit/Fokus“ – beide
  derzeit untätig. Letzte Breathwork-Commits: `f1d22b8` (Haptik/Ton), Doku `f77aa21`/`099b499`.

## 10. Wie Breathwork heute rechnet

| Stelle | Inhalt |
|---|---|
| `FocusCore/Breath/BreathworkActivity.swift` | `sessions/summary/buckets(_, range: ActivityRange, now:)` – Fenster = `TrainingActivity.buckets(range:)` (rollierend: 7 Tage, 30 Tage, 13 Wochen, 12 Monate, im regionalen Kalender). `Summary` = sessions (mit Zeit, jede Phase), completedSessions, notCompletedSessions, completedCycles, activeSeconds. |
| `FocusUI/Breathwork/BreathworkProgressViews.swift` | `BreathworkActivityCard(range:)` – einziger Aufrufer der Range-Funktionen. Zeigt Atemzeit, Pillen „Sessions“ (= mit Zeit) + „Atemzyklen“, Zusatz „Davon N nicht regulär abgeschlossen“, `FocusChart`, „Trainingsvolumen, kein Leistungswert.“ |
| Tests | `BreathworkActivityTests` (Range-Summen, Mirror der `Summary`-Felder, Quelltext `BreathworkActivityCard(range: range)` in TabScreens), `BoxBreathingIntegrationTests` (Range-Summe, Quelltext `BreathworkActivity.summary(model.sessions`), dazu `TrainingOverviewTests`, `QCFixtureTests`, `SessionDataSafetyTests`, `NeuroDesignV3Tests` für die rollierenden Training-Funktionen. |

Nicht betroffen: Atemprotokolle, `BreathSessionRun`, Timer, Messung/Rendering, `BreathHistory`, Breathwork-Tab,
Session-Detail, Speicherung. Die Kalenderintegration betrifft **nur Auswertung + Darstellung**.

## 11. Gemeinsame Zeitraumlogik (Vorschlag)

**Eine Aggregation für alles** (FocusCore, neu `Product/CalendarPeriod.swift` + `Product/PeriodActivity.swift`):

- `CalendarPeriod { kind: .week | .month | .year; interval: DateInterval }`
  - `current(kind, now, calendar)`, `previous()`, `next(now:)` (nil, wenn der Zeitraum nach heute begänne),
    `containing(date)`, `isCurrent(now)`, `buckets` (Tage bzw. Monate).
  - Woche: Montag 00:00 bis Montag 00:00 (`firstWeekday = 2`, unabhängig von der Region, wie `TrainingWeek`).
    Monat: 1. 00:00 bis 1. des Folgemonats. Jahr: 1. Jan. bis 1. Jan. Alles im aktuellen Kalender/der Zeitzone
    des Geräts, per Kalenderarithmetik (DST-, Monats- und Jahreswechsel-sicher; Wochen über den Jahreswechsel,
    z. B. 28. Dez. – 3. Jan., bleiben eine Woche).
- `PeriodActivity(sessions, period, now, calendar)` – dieselben Regeln wie `WeekActivity` (V7.4):
  Zeit = `activeSeconds` aller Sessions jeder Phase im Zeitraum bis Ende heute; Sessions = `phase == .completed`
  (inkl. 0 s); nicht abgeschlossen = übrige mit Zeit > 0 (nur gezählt, nicht gezeigt); Trainingstag = Kalendertag mit
  Zeit > 0; Zuordnung zum lokalen Starttag (`createdAt`, Mitternachtsregel V7); Neurodrills/Breathwork-Aufteilung;
  Verteilung je Drill; Atemzyklen (aus `breathwork.completedCycles`).
- **`WeekActivity` wird zur dünnen Hülle** über `PeriodActivity(.week, current)` → Home und Fortschritt rechnen
  denselben Code. Ein Test vergleicht beide für viele Zeitpunkte (Wochenwechsel, DST, Zeitzonen).
- Breathwork: **additive** Funktionen `BreathworkActivity.summary(_:in: CalendarPeriod, now:)` und
  `buckets(_:in:)` in `BreathworkActivity.swift`, die auf `PeriodActivity` (nur Breathwork-Sessions) aufsetzen. Die
  bestehenden Range-Funktionen und `Summary` bleiben unverändert → bestehende Breathwork-Tests bleiben grün.

## 12. Zeiträume und Navigation (Definition)

| Begriff | Definition |
|---|---|
| Aktueller Zeitraum | der Zeitraum, der den heutigen lokalen Tag enthält (Home-Referenzzeit `HomeClock`) |
| Vorheriger | gleiche Art, unmittelbar davor. Deaktiviert, wenn der Zeitraum vor dem Zeitraum der ersten gespeicherten Session läge (kein endloses Blättern ins Leere). Ohne Sessions deaktiviert. |
| Nächster | gleiche Art, unmittelbar danach; deaktiviert, sobald der aktuelle Zeitraum erreicht ist. **Nie** in die Zukunft. |
| Künftige Tage im aktuellen Zeitraum | gedimmte leere Balken, zählen nicht |
| Wechsel der Art | behält den Bezugstag (z. B. „Letzte Woche“ → Monat dieser Woche) |
| Tages-/Wochen-/Jahreswechsel | Fortschritt nutzt dieselbe Erneuerung wie Home (`HomeClock`: Mitternacht, Zeit-/Zeitzonenwechsel, Rückkehr in die App). Wer den aktuellen Zeitraum ansieht, springt automatisch in den neuen. |
| Zeitzone | alle Grenzen im aktuellen Gerätekalender; Cache nach Tag + Zeitzone |
| Titel | Woche „26. Okt. – 1. Nov.“ (mit Jahr, wenn ≠ aktuelles Jahr oder über den Jahreswechsel), Monat „Oktober 2026“, Jahr „2026“. Kopfzeile „Diese Woche / Letzte Woche / Dieser Monat / Dieses Jahr“, sonst neutral „Woche“ usw. |

## 13. Einheitliche Session-Definition (Home = Fortschritt = Breathwork-Karte)

- **Sessions** = abgeschlossene Sessions (`phase == .completed`), auch mit 0 s.
- **Vorzeitig beendet/offen** zählt nicht zu „Sessions“, ihre echte aktive Zeit zählt zur Aktivität.
- **Trainingstag** = Kalendertag mit positiver aktiver Zeit.
- Speicherung unverändert.

Folge für die Breathwork-Karte: Ihre Pille „Sessions“ zeigt dann `completedSessions` statt `sessions`. Der Zusatz
„Davon N nicht regulär abgeschlossen“ passt sprachlich nicht mehr („davon“). **Entscheidung nötig** (Frage A).

## 14. Betroffene Dateien

| Datei | Änderung | Bereich |
|---|---|---|
| `FocusCore/Product/CalendarPeriod.swift` | neu | eigener |
| `FocusCore/Product/PeriodActivity.swift` | neu (gemeinsame Aggregation) | eigener |
| `FocusCore/Product/WeekActivity.swift` | delegiert an `PeriodActivity`, API gleich | eigener |
| `FocusUI/AppModel.swift` | Cache je Zeitraum (wie `weekActivity`) | eigener |
| `FocusUI/Screens/TabScreens.swift` | `ProgressOverviewView` neu (B), `DrillDistributionCard` neu | eigener |
| `FocusUI/Screens/HomeActivityCard.swift` | Balken in gemeinsame Komponente auslagern (optisch identisch) | eigener |
| `FocusUI/Design/*` | gemeinsame Balken-/Kartenkomponente; `TimeRangeSelector`/`FocusChart` bleiben (Breathwork-Verlauf?) bzw. ungenutzt | eigener |
| `FocusUI/Navigation/RootView.swift`, `Screens/ProgressPreview.swift` | Debug-Studie entfernen | eigener |
| `FocusCore/Breath/BreathworkActivity.swift` | **additiv**: `summary(_:in:)`, `buckets(_:in:)` | **Breathwork** |
| `FocusUI/Breathwork/BreathworkProgressViews.swift` | `BreathworkActivityCard(period:)` statt `(range:)`, Text „Atemzeit · Diese Woche“, Pille = abgeschlossene Sessions, Zusatz je Frage A | **Breathwork** |
| `Tests/FocusCoreTests/BreathworkActivityTests.swift` | 1 Quelltext-Erwartung (`BreathworkActivityCard(period:`) + neue Kalender-Tests | **Breathwork** |
| `Tests/FocusCoreTests/BoxBreathingIntegrationTests.swift` | voraussichtlich unverändert (Quelltext `BreathworkActivity.summary(model.sessions` bleibt) | Breathwork |
| `Tests/…` Progress-Tests (`NeuroDesignV3`, `TrainingOverview`) | Erwartungen an den neuen Fortschritt | eigener |

## 15. Implementierungsplan (sichere Reihenfolge)

1. **FocusCore-Kern** (kein UI, kein Breathwork): `CalendarPeriod`, `PeriodActivity`, `WeekActivity` als Hülle.
   Tests: Grenzen Woche/Monat/Jahr, DST, Zeitzonen, Jahreswechsel-Woche, vorher/nächster/Zukunft, Gleichheit
   Home ↔ Fortschritt, Session-Definition, Mitternachtsregel. Alle V7-Tests müssen unverändert grün bleiben.
   → Commit 1.
2. **Breathwork-Darstellung** (abgegrenzt, vorher `git status` + Rückfrage, ob die Breathwork-Session gerade an
   diesen zwei Dateien arbeitet): additive Funktionen + Karte auf `period`. Keine Änderung an Protokollen,
   Timer, Verlauf, Detail. Tests: neue Kalender-Summen für Breathwork, bestehende Range-Tests grün. → Commit 2.
3. **Fortschritt-UI** (V7-Stil, Navigation, Verteilung mit Signature Icons, Leerzustände, AX/VoiceOver). Debug-
   Studie entfernen. → Commit 3.
4. **QA**: 17e / 18 Pro / 18 Pro Max, Standard/.xxLarge/AX/Kontrast, VoiceOver-Beschriftungen, Release-Scan.

## 16. Barrierefreiheit (Umsetzung)

- Zeitraum-Titel als Überschrift. „Vorherige/Nächste Woche“ als Buttons (44 pt) mit Zustand. Zusätzlich
  `accessibilityAdjustableAction` auf dem Titel (Wischen auf/ab blättert).
- Balken: ein Element, liest nur Tage/Monate mit Zeit („Montag, 26. Oktober 2 min …“) bzw. „keine Trainingszeit“.
- Segmente bei AX: drei Segmente passen (geprüft). Sonst Menü wie heute.
- Reduced Motion: Zeitraumwechsel ohne Bewegung (höchstens Überblenden, bei Reduced Motion keine Animation).
- Heute/aktueller Zeitraum: Fettung + Unterstrich, nie nur Farbe.

## 17. Tests (neu)

Kalender: Woche Mo–So in Berlin/New York/Tokio, Sonntag→Montag, Monatsende (28/29/30/31), Schaltjahr,
Jahreswechsel-Woche, DST März/Oktober. Navigation: vorher/nächster, kein Zukunftszeitraum, erster-Session-Grenze,
Artwechsel behält Bezugstag. Daten: Gleichheit `WeekActivity` ↔ `PeriodActivity(.week)`, abgeschlossen/vorzeitig/
0 s/offen, Trainingstage, Aufteilung, Verteilung, Atemzyklen, Mitternacht. Breathwork: Kalender-Summe = Summe der
Breathwork-Sessions im Zeitraum, Range-Funktionen unverändert. UI-Quelltext: keine Scores/Streaks/Ziele, keine große
Null, Signature Icons in der Verteilung, AX-Pfade, Release ohne QC-Schalter.

## 18. Risiken durch parallele Entwicklung

- Breathwork-Session könnte gleichzeitig `BreathworkProgressViews.swift`/`BreathworkActivity.swift` oder deren Tests
  ändern → Konflikt. Gegenmaßnahme: Schritt 2 klein und kurz, vorher Status prüfen, bei fremden Änderungen stoppen.
- Neuro-Drill-Session könnte Drills ergänzen → Verteilung/Icons/Router. Der V7.5-Routertest schlägt dann bewusst an.
- `FocusChart`/`TimeRangeSelector`/rollierende Funktionen werden für Fortschritt ungenutzt. Entfernen erst in einem
  späteren Aufräumschritt, damit Breathwork-Tests und Fixtures nicht mitgeändert werden müssen.

---

# Teil 3 – Umsetzung (V8)

Drei Commits:
1. `feat(core): add unified calendar activity periods` – `CalendarPeriod`, `PeriodActivity`, `WeekActivity` als
   Hülle, Cache in `AppModel` (`periodActivity`, `firstActivity`).
2. `feat(breathwork): support calendar progress periods` – additiv `BreathworkActivity.summary(_:in:)`,
   `BreathworkActivityCard(period:now:periodName:)` im V7-Stil, Zusatz „nicht regulär abgeschlossen“ entfernt,
   gemeinsame `ActivityComponents` (Kartenfläche, Balken). Mit der Breathwork-Session abgestimmt.
3. `feat(progress): implement V8 premium calendar progress` – Fortschritt-Tab (Woche/Monat/Jahr, Blättern,
   Verteilung mit Signature Icons, Leerzustände, AX), gemeinsame Referenzzeit `ReferenceTimeRefresh` (Home +
   Fortschritt), Home-Balken über `ActivityBars`, Debug-Studie entfernt, QC-Fixture `v8-progress` (nur DEBUG).

Abweichung von der Studie: Die Verteilung zeigt die **vollen Übungsnamen** (Breathwork mit Kategorie, z. B.
„Breathwork · Box Breathing“). Die Kurztitel bleiben nach der V6-Regel Home-only.

Navigation: `anchor` = erster Tag eines gewählten früheren Zeitraums (nil = aktuell). Ein gewählter früherer
Zeitraum bleibt bestehen und wird im aktuellen Kalender/der Zeitzone neu berechnet. Er folgt `now` erst wieder,
wenn er selbst zum aktuellen Zeitraum geworden ist. Artwechsel über `CalendarPeriod.switching`. VoiceOver: Titel
als Überschrift mit „anpassbar“ (Wischen auf/ab blättert), Buttons „Vorheriger/Nächster Zeitraum“, Balken als ein
Element.

Ungenutzt (bewusst nicht entfernt, eigener Aufräumschritt): `TimeRangeSelector`, `FocusChart`,
`DurationMetric`, rollierende `TrainingActivity.buckets/summary` und `BreathworkActivity.summary(range:)` – noch von
Tests/Fixtures genutzt.
