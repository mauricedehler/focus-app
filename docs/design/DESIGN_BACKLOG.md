# Design-Backlog

Gepflegt vom Agent `design-direktor` (`.claude/agents/design-direktor.md`).
Dient als Gedächtnis zwischen Audit-Läufen. IDs fortlaufend (`D-001`, `D-002`, …).
Status ändert der Nutzer (Freigabe/Verwerfen) oder der Agent nach Umsetzung.

## Vorgeschlagen

_(erster Audit umgesetzt, siehe unten; zweiter Lauf D-014 – D-021 folgt)_

### D-011 · Hinweis „Andere Konfiguration“ pro Zeile ersetzen — S
- Seit D-008 zeigt der Punktstreifen Konfigurationswechsel. In der Liste könnte eine Trennlinie „darunter: frühere
  Konfiguration“ den Hinweis an jeder Zeile ersetzen – nur bei zusammenhängenden Konfigurationen.

### D-012 · Restliche englische Produktbegriffe — S (Produktentscheidung)
- „Focus Readiness“ (Home), „Stroop Decision“/„Stroop Go/No-Go“ (Verlauf) – deutsch benennen oder bewusst als
  Fachbegriff behalten.

### D-013 · Ungenutztes `home-mountains.png` entfernen — S
- Erst wenn ein anderes Asset in `Sources/FocusUI/Resources/` liegt (sonst entfällt `Bundle.module`).

### Zweiter Lauf 2026-10-26 („professionell, Wow“) – Audit + Konzepte
IST-Screenshots (iPhone 18 Pro, Simulator): `screenshots/current/` · Galerie Vorher ↔ Nachher:
[`concepts/index.html`](concepts/index.html) · Referenzbilder: `screenshots/concepts/`.
Empfohlene Reihenfolge: ~~D-020~~, ~~D-016~~ (umgesetzt) → **D-017**, danach Entscheidungen zu D-019, D-014, D-015.

### D-025 · FOCUS V5 – Designsystem nach ChatGPT-Referenz — L · Risiko mittel · **Konzept, Entscheidungen offen**
- Referenz: `reference/focus-v5-chatgpt-referenz.webp` · Spezifikation: [`FOCUS_V5.md`](FOCUS_V5.md) ·
  Mockups `concepts/V5-0*.html` · Renderings `screenshots/v5/`.
- Nutzer-Entscheidungen 2026-10-26: Gehirn nur ruhig (keine Leuchtpunkte), Champagner-Gold sparsam als zweiter
  Akzent, Deutsch Hauptsprache + Englisch umschaltbar, erst Mockups dann Code.
- Offene Entscheidungen: siehe `FOCUS_V5.md` (Gold-Button, Glas-Tab-Bar = D-015 A, Blau/Violett streichen,
  Off-White, Ergebnis-Zahl, Naturbilder-Quelle, Trend-Schwelle → Wissenschafts-Direktor).

### D-022 · „Zuletzt trainiert“ trennt Wörter bei größter Schrift (Home) — S · Risiko gering
- Bei AX5 bricht der Übungsname in „Unendlich|er Daume…“ (`screenshots/D-020/nachher-ax5.png`, unten).
  `LastTrainedCard` (`Screens/HomeView.swift`) wie D-001/D-020 behandeln: Icon über den Text, Name ohne Trennung.

### D-023 · Journal: Filter nach Übung + kompakte AX-Werte — S · Risiko gering
- Filter-Chips aus dem Konzept D-016 (`ChoiceChip`, `.selection`-Haptik), Zustand im View.
- Bei AX-Größen Wert und Uhrzeit in eine Zeile („0:45 · 22:42“) – spart eine Zeile pro Session
  (`screenshots/D-016/nachher-ax-large.png`).

### D-024 · Session-Detail-Titel doppeln den Modus — S · Risiko gering
- Detail und Verlauf heißen z. B. „Unendlicher Daumen-Kreis – Display“, darunter steht erneut „Display-Modus“
  (`screenshots/current/15-session-detail.png`). Wie im Journal: Titel = Übung, Modus als Eyebrow/Untertitel.

### D-017 · Session-Signatur – jede Session zeigt ihr eigenes Bild — M · Risiko mittel · **Konzept**
- **Konzept:** [`concepts/D-017-session-signatur.html`](concepts/D-017-session-signatur.html)
- **Wo:** `Screens/SessionDetailView.swift:264` (`NeuroSessionDetailView`), Daten `:86` (`NeuroSessionDetail`).
- **Beobachtung:** Screenshot 15: Detail ist eine reine Tabelle.
- **Vorschlag:** Bühne (232 pt) zeichnet die **Aufgabe** einmal nach (`trim`, `.spring(duration: 1.2, bounce: 0)`):
  Pursuit = dargestellte Acht (Geometrie aus derselben Funktion wie der Runner), Stroop = Strich pro Reiz
  (gefüllt/hohl/Punkt, Neural Blue), Sakkaden = diskrete Stufen, Peripher = Zielorte im Gesichtsfeld. Darunter
  Zyklus-Zeitleiste und drei Kennzahlen (`.signatureMetric` 24 pt Rounded). Pflichtzeile „Augenbewegungen werden
  nicht gemessen“.
- **Grundlage:** Tufte (K); präattentive Merkmale (B); Cleveland & McGill (B).
- **Leitplanken:** keine Bewertungsfarben, keine erfundenen Variationen (identische Zyklen nicht „versetzt“ zeichnen),
  RT mit „vorläufig“; Runner/StimulusCanvas unberührt.

### D-015 · Tiefe und Glas – Licht, Scroll-Kante, schwebende Navigation — M (A) / S (B) · Risiko gering–mittel · **Konzept, Freigabe nötig**
- **Konzept:** [`concepts/D-015-tiefe-und-glas.html`](concepts/D-015-tiefe-und-glas.html)
- **Wo:** `Navigation/RootView.swift:33` (`FocusTabBar` per `safeAreaInset`), `Design/FocusComponents.swift:347`,
  `Screens/TodaysFocusCard.swift:99` (`TodaysFocusSurface`), alle ScrollViews ohne Kanten-Behandlung.
- **Beobachtung:** Inhalt läuft hart unter die Statusleiste (Screenshots 02, 04, 17); opake Tab-Bar schneidet ab.
- **Vorschlag:** A: ab iOS 26 System-`TabView` (Liquid Glass, `.tabBarMinimizeBehavior(.onScrollDown)`), iOS 17–25
  Fallback `FocusTabBar`; Scroll-Kante (`.scrollEdgeEffectStyle(.soft, for: .top)` bzw. Verlauf-Inset, Token
  `scrollEdge`); kompaktes Logo per `onScrollGeometryChange`; Innenlicht `heroLight`/`heroRim` statisch;
  0,7×-Parallaxe nur auf Linienkunst (`visualEffect`), Reduce Motion aus. B: nur Kante + Licht.
- **Grundlage:** HIG `liquid-glass.md` (Glas nur funktionale Ebene) (K); Bewegungsparallaxe als Tiefenhinweis (B), UI-Transfer Heuristik.
- **Leitplanken:** kein Glow/Bloom, Bereit/Session/Stimulus unverändert. Tab-Bar-Wechsel = Navigation → Freigabe.

### D-018 · Bibliothek dichter, mit Tiefe beim Scrollen — S–M · Risiko gering · **Konzept**
- **Konzept:** [`concepts/D-018-bibliothek.html`](concepts/D-018-bibliothek.html)
- **Wo:** `Screens/TabScreens.swift:38` (`TrainingCard`).
- **Beobachtung:** 6 Karten à ~230 pt, 2 sichtbar; Verlauf-Zeile wiederholt sich; Kategorie bricht zweizeilig.
- **Vorschlag:** horizontale Karte (Linienkunst 118 pt links), „zuletzt …“-Zeile, Verlauf ins `contextMenu`
  (bleibt in der Einführung), kurze Kategorie, `scrollTransition` (0,94 / 40 % an der Oberkante), AX → heutiges
  vertikales Layout. Erneutes Tippen auf aktiven Tab scrollt nach oben (heute ohne Wirkung).
- **Grundlage:** HIG `collections.md`, `tab-bars.md` (K); Hick-Hyman (Heuristik).

### D-014 · Erster Start „Ein Punkt“ — M · Risiko gering · **Konzept, Produktfreigabe nötig**
- **Konzept:** [`concepts/D-014-erster-start.html`](concepts/D-014-erster-start.html)
- **Beobachtung:** Kein Erst-Start; die App öffnet im Dashboard, „was sie nicht ist“ steht nur in Über & Sicherheit.
- **Vorschlag:** `FirstLaunchView`: `FixationMark` setzt sich (0,7 s, bounce 0), fünf Blickfeld-Ringe, Hinweis
  „Schau einen Moment auf den Punkt.“, dann drei Sätze (30–45 s / keine Diagnose / Daten lokal) + Sicherheitssatz,
  CTA „Erste Übung kennenlernen“ / „Erst umsehen“. Punkt → Logo per `matchedGeometryEffect`. Flag in `App/`.
- **Grundlage:** HIG `onboarding.md › Teach through interactivity`, `launching.md` (K); Cognitive Load (Heuristik).

### D-019 · App-Icon-Richtung: ruhiger Punkt statt leuchtendes Gehirn — S/M · Risiko gering · **Konzept, Marke → Freigabe**
- **Konzept:** [`concepts/D-019-app-icon.html`](concepts/D-019-app-icon.html)
- **Wo:** `App/FocusApp/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`
- **Beobachtung:** Gehirn mit Neon-Glow und gelben „Aktivierungs“-Lichtpunkten – widerspricht FocusTheme (kein
  Glow/Bloom) und `docs/neuro-hero-assets.md` §1 (keine Aktivierungsdarstellung); passt nicht zur Signatur ‹◉›.
- **Vorschlag:** A „Blickfeld“ (empfohlen), B „Sprung“, C „‹◉›“. Umsetzung in Icon Composer mit Ebenen
  (Hintergrund / Ringe / Punkt), Varianten Dunkel/Getönt/Klar.
- **Grundlage:** HIG `app-icons.md`, `branding.md` (K); Motiv Geschmack.

### D-021 · Kleinere Funde (ohne Konzept) — S · Risiko gering
- Wissenschafts-Vorschau: Eyebrow „Die Wissenschaft hinter der Übung“ liegt auf der Linienkunst (Screenshot 33).
- Phasenanzeige „Kennenlernen · Verstehen · Trainieren“ fehlt auf Modus-Wahl und Anleitung (11, 12), ist auf
  Einführung und Bereit sichtbar – Ort im Ablauf geht verloren.
- Anleitungsschritt „Gerät halten“ zeigt die Acht statt eines Geräts (12).
- Über & Sicherheit: Silbentrennung „Bli-ckübungen“ (25); Abschnittsköpfe dort in Satzschreibung grau, sonst
  Versal-Eyebrows.

### Technischer Fund (kein Design-Punkt, an Entwicklung)
- **Schwarzer Screen nach schnellem Zurück:** Verlauf → Einführung → Bibliothek per zweimal schnell „Zurück“ +
  Tab-Tipp hinterließ einen schwarzen Screen mit Zurück-Button (Screenshot `current/90-…png`); erst Wischen-zurück
  stellte die Bibliothek wieder her. Vermutlich Zoom-Übergang (D-005, `Design/DrillZoomTransition.swift`)
  unterbrochen. Reproduktion auf Gerät prüfen.

### Offene fachliche Entscheidung (kein Design-Punkt)
- **Mindestanzahl Antworten** für einen aussagekräftigen Median (Konzept D-008 schlug 5 vor) wurde **nicht**
  eingeführt. Das wäre ein Parameter in `MetricConfiguration` und braucht eine fachliche Freigabe.

_Nicht aufgenommen, notiert:_ Bereit-Screens (z. B. Sakkaden) zeigen vier Sicherheitsblöcke vor dem Start-Button;
eine Verdichtung (Stopp-Kriterium immer sichtbar, „Abklären lassen" bei Wiederholung einklappbar) berührt die
Green-Zone-Sicherheit und braucht zuerst eine Produktentscheidung.

## Freigegeben

- **D-010 · Variante A „Blickfeld"** – freigegeben vom Nutzer am 2026-10-26. Details siehe Eintrag oben und
  [`concepts/D-010-fixationspunkt.html`](concepts/D-010-fixationspunkt.html). Damit verbunden: Logo ‹○› → ‹◉›,
  Bergfoto `home-mountains.png` entfällt. Noch offen: deutsche Tab-Labels („Fortschritt") hängen an D-004 und sind
  nicht ausdrücklich mit freigegeben. Umsetzungsstart noch nicht beauftragt.

## Umgesetzt

### ✅ D-016 · Trainingsjournal statt „Training, Training, Training“ — S–M · Risiko gering
- **Konzept:** [`concepts/D-016-trainingsjournal.html`](concepts/D-016-trainingsjournal.html)
- **Beobachtung (vorher):** „Alle Sessions“ zeigte in jeder Zeile nur „Training · Datum · Abgeschlossen“
  (`screenshots/D-016/vorher-standard.png`, bei AX-Large mit Trennung „Abgeschlos-sen“: `vorher-ax-large.png`).
- **Umgesetzt (2026-10-26):** Nach Kalendertag gruppiert (neuester zuerst), Kopf „Heute/Gestern/Wochentag, Datum“ +
  „n Sessions · aktive Zeit“, darunter ein Tagesband 0–24 h (1-pt-Linie, 1,5-pt-Strich je Session, Ring bei nicht
  regulär abgeschlossener Session; VoiceOver „n Sessions zwischen x und y Uhr“). Zeile: Linienkunst der Übung
  (48 × 32 pt), Übungsname (Peripher: Variante wie im Verlauf), „Modus · Status“, rechts aktive Zeit „0:40“ +
  Uhrzeit. Nicht abgeschlossen: gestrichelter Glyph-Rand + Status in `warning` (Form und Text, nicht nur Farbe).
  Gesamtzahl über dem ersten Tag. Titel „Alle Sessions“ (unterscheidet sich vom drill-bezogenen „Verlauf“).
  AX-Größen: Werte unter den Titel statt daneben, Kopf zweizeilig.
- **Bewusst nicht umgesetzt:** Filter-Chips aus dem Konzept (eigener Zustand + Auswahl-Logik → als D-023 vorgeschlagen).
- **Dateien:** `Sources/FocusUI/Screens/SessionHistoryView.swift` (neu aufgebaut: `SessionJournalList`,
  `JournalDayHeader`, `DayBand`, `JournalRow`), neu `Sources/FocusCore/Product/SessionJournal.swift`
  (reine, abgeleitete Logik: Gruppierung, Tagessumme, Bandposition nach Uhrzeit – auch an 25-h-Tagen –,
  Dauertexte; keine Datenmodelländerung), neu `Tests/FocusCoreTests/SessionJournalTests.swift` (4 Tests)
- **Belege:** `screenshots/D-016/` – vorher-standard, vorher-ax-large, nachher-standard, nachher-standard-gescrollt,
  nachher-ax-large. Reduce Motion: nicht betroffen (keine Animation hinzugefügt).
- **Tests:** `swift test` 431/431 grün (vorher 427 + 4 neue), iOS-Build grün.
- **Nacharbeit:** Zustand „nicht abgeschlossen“ nur im Code geprüft – im Datenbestand gibt es keine solche Session,
  und für den Nachweis wurde bewusst keine angelegt.
- **Commit-Vorschlag:** `feat: Alle Sessions als Trainingsjournal nach Tagen mit Übungsnamen und Tagesband (D-016)`

### ✅ D-020 · AX-Bruch der Kopfzahl „18 min 15 s“ (Home) — S · Risiko gering
- **Beobachtung (vorher):** Bei AX-Large brach die Zahl in „1 mi 1 s / 8 n 5“ um, „DEINE TRAININGSAKTIVI…“ wurde
  abgeschnitten (`screenshots/D-020/vorher-ax-large.png`).
- **Umgesetzt (2026-10-26):** `DurationMetric` bildet je Zahl + Einheit eine untrennbare Gruppe (`fixedSize`);
  passen die Gruppen nicht nebeneinander, stapeln sie (`ViewThatFits`). Home: Sessions-Zeile rutscht bei Platzmangel
  unter die Zahl; Kartenkopf ab AX-Größen zweizeilig (Label, darunter Zeitraum-Menü). `SectionLabel` darf lange
  Einzelwörter bis 0,75 verkleinern statt abzuschneiden (wirkt app-weit nur, wenn ein Wort nicht passt).
  Standardschrift pixelgleich zum Vorher-Stand.
- **Dateien:** `Sources/FocusUI/Design/FocusChart.swift` (`DurationMetric`), `Sources/FocusUI/Screens/HomeView.swift`
  (`activityCard`, neu `rangeMenu`, `activitySummary`), `Sources/FocusUI/Design/FocusComponents.swift` (`SectionLabel`)
- **Belege:** `screenshots/D-020/` – vorher-standard, vorher-ax-large, nachher-standard, nachher-ax-large, nachher-ax5
- **Tests:** `swift test` 427/427 grün, iOS-Build grün. (Kein UI-Snapshot-Test: das Package hat keine UI-Tests.)
- **Nacharbeit:** „Zuletzt trainiert“ trennt bei AX5 „Unendlich|er“ (siehe D-022).
- **Commit-Vorschlag:** `fix: Trainingszeit im Home bricht bei großer Schrift nicht mehr mitten im Wort (D-020)`

Umsetzung 2026-10-26 (Modus B, Reihenfolge D-001 → D-002 → D-003 → D-004 → D-006 → D-005 → D-010 → D-007 → D-009 → D-008). Nach jedem Punkt `swift test` (427 Tests) und iOS-Build grün. Nicht committet.

### ✅ D-001 · Dynamic-Type-Brüche beheben (Wörter werden mitten im Wort getrennt) — S · Risiko gering
- **Wo:** `Design/DrillIntroComponents.swift:455` (3 `InfoTile` nebeneinander), `:48`; `Screens/TabScreens.swift:189`
  (`MetricPill`), `Design/FocusComponents.swift:153` (`TimeRangeSelector`), `:275/:300` (`FocusTabBar`).
- **Beobachtung:** Schon bei Standardschrift „Aufmerksamk|eit" (Stroop-Intro). Bei AX-Large: „Sekund|en",
  „Trainings|ziel", „Equipme|nt", „Trainingstag|e", „3 / Monate"; Tab-Labels wachsen auf ~22 pt und stoßen aneinander.
- **Vorschlag:** Tiles: `ViewThatFits(in: .horizontal)` → bei Nicht-Passen bzw. `dynamicTypeSize.isAccessibilitySize`
  `VStack` aus Zeilen (Label links `statLabel`, Wert rechts, wie `FactsCard`). Pills/Segmente: `.fixedSize()` +
  Umbruch auf 2 Zeilen pro Pill bzw. Segment-Control als `Picker` im Menü ab `.accessibility1`. Tab-Bar: Labels auf
  `.dynamicTypeSize(...DynamicTypeSize.xLarge)` deckeln und `.accessibilityShowsLargeContentViewer()` setzen
  (System-Verhalten des Tab-Bars). Regel ins Designsystem: „Wörter werden nie getrennt" als Test-Snapshot.
- **Grundlage:** WCAG 1.4.4 (AA) · HIG `typography.md › Keep text truncation to a minimum` / `Consider adjusting
  your layout at large font sizes` (K).
- **Leitplanken:** nur Intro/Tabs, keine EXECUTE-Screens.
- **Umgesetzt (2026-10-26):** Tiles prüfen per `FocusFont.longestWordWidth`, ob jedes Wort passt; sonst `FactsCard`-Zeilen. Stroop-Intro stapelt jetzt schon bei Standardschrift (gewollt).
- **Dateien:** `Design/DrillIntroComponents.swift` (neu `InfoTileRow`), `Screens/TabScreens.swift` (Pills via `ViewThatFits`), `Design/FocusComponents.swift` (Zeitraum-Menü ab AX-Größen, Tab-Labels bis `.xLarge` + Large Content Viewer)
- **Nacharbeit:** Restliche Text-Layouts (z. B. Bereit-Screen `LabeledContent`) bei AX5 prüfen.
- **Commit-Vorschlag:** `fix: Wörter werden bei großer Schrift nicht mehr getrennt (D-001)`

### ✅ D-002 · Trainings-Chart lesbar und präzise machen — S · Risiko gering
- **Wo:** `Design/FocusTheme.swift:31–33`, `Design/FocusChart.swift:83–114`, `Screens/TabScreens.swift:166`.
- **Beobachtung:** Inaktive Balken `#2B3B34→#17211D` auf `#0D1412` = **1,58:1 bzw. 1,13:1** (WCAG 1.4.11 fordert
  3:1). Skala zeigt krumme Werte „7:45 min / 3:53 min" (max, max/2). „18:15 min" mischt Uhrzeit-Format und Einheit.
  Ist der heutige Tag leer, gibt es keinen „heute"-Anker.
- **Vorschlag:** Token `chartBarRest = #5B7065` (3,51:1), Verlauf entfällt (flache Füllung, Data-Ink); aktiver Balken
  `accentBright`. „Nice ticks" (0 / 5 / 10 min bzw. 0 / 30 / 60 s), dazu 1-px-Gitterlinien in `borderSubtle`. Heute:
  6-pt-Punkt `accentHighlight` über der Achse auch bei 0. Kopfzahl als „18 min 15 s" (Zahlen `metric`, Einheiten
  `metricUnit`) oder `Duration.formatted(.units(allowed: [.minutes, .seconds], width: .narrow))`. Optional Umstieg
  auf Swift Charts (`BarMark`, `.chartXSelection`) für Audio-Graph/VoiceOver-Navigation gratis.
- **Grundlage:** WCAG 1.4.11 (K, Zahlen gemessen); Cleveland & McGill – Länge auf gemeinsamer Basislinie (B);
  Tufte Data-Ink (K); HIG `charting-data.md › Make every chart in your app accessible` (K).
- **Leitplanken:** Sage Green, keine Bewertung, nur echte Trainingszeit.
- **Umgesetzt (2026-10-26):** Ruhende Balken 3,51:1; Skala 0/5/10 min usw. (`niceDuration`); Kopfzahl „18 min 45 s“. `TrainingActivity.durationText` (FocusCore, getestet) unverändert.
- **Dateien:** `Design/FocusTheme.swift` (`chartBarRest`, `chartGrid`), `Design/FocusChart.swift` (flache Balken, runde Skala, Gitter, Heute-Marker, `DurationMetric`), `Screens/HomeView.swift`, `Screens/TabScreens.swift`
- **Nacharbeit:** Optional später Swift Charts für Audio Graph.
- **Commit-Vorschlag:** `fix: Trainings-Chart mit WCAG-Kontrast, runden Achsenwerten und Heute-Marker (D-002)`

### ✅ D-003 · Haptik als leise Sprache einführen (bisher 0 Stellen) — S · Risiko gering (nicht in EXECUTE!)
- **Wo:** `ChoiceChip` (`Design/ResultComponents.swift:97`), `TimeRangeSelector`, `ResultHeader` (`:9`),
  `HeroPrimaryButtonStyle` (`Screens/TodaysFocusCard.swift:225`).
- **Vorschlag:** Genau drei Bedeutungen, app-weit konsistent: `.sensoryFeedback(.selection, trigger: selection)` für
  Chips/Segmente; `.sensoryFeedback(.success, trigger: drawn)` einmal beim Ergebnis (nur `completed`);
  `.sensoryFeedback(.impact(weight: .light), trigger:)` beim Bestätigen von „Training starten" auf dem Bereit-Screen
  (vor dem Session-Start, nicht im Runner). Keine Haptik in `*SessionView`, `StimulusCanvas*`, Runner.
- **Grundlage:** HIG `playing-haptics.md › Use haptics consistently` / `prefer short haptics that complement
  discrete events` (K).
- **Leitplanken:** Haptik nie während Training (Timing/Ablenkung); keine Belohnungs-Haptik-Muster.
- **Umgesetzt (2026-10-26):** Bewusst **nicht** umgesetzt: Impact-Haptik beim Start – sie läge direkt vor dem Session-Start (Timing schlägt Optik). Keine Haptik in Session-Views (geprüft: alle Aufrufe liegen in *CompletionView/Preparation).
- **Dateien:** `Design/ResultComponents.swift` (`ChoiceChip` .selection, `ResultHeader` .success nur mit `arrival`), `Design/FocusComponents.swift` (Zeitraum .selection), `Design/DrillIntroComponents.swift` (`FocusSegmentedChoice` .selection), Ergebnis-Views der 6 Drills (`arrival: true`)
- **Nacharbeit:** Auf Gerät prüfen (Simulator hat keine Haptik).
- **Commit-Vorschlag:** `feat: Haptik als leise Sprache – Auswahl und Abschluss (D-003)`

### ✅ D-004 · Eine Sprache, ehrliche Struktur — S · Risiko gering (Markenfrage → Freigabe nötig)
- **Wo:** `TodaysFocusCard.swift:45` („Today's Focus"), `TabScreens.swift:102` („Progress"), `FocusComponents.swift:282`,
  `DrillIntroComponents.swift:12` („Discover/Understand/Execute"), `:35` (Opazität 0,6), `TabScreens.swift:52` und
  `DrillIntroComponents.swift:444` („Neuro 01…").
- **Beobachtung:** Deutsch/Englisch gemischt auf denselben Screens (Profil vs. Progress). Kommende Phasen-Labels in
  `textMuted × 0,6` ≈ **3,2:1** bei 12 pt (< 4,5:1). „NEURO 01–06" suggeriert eine Reihenfolge, die es nicht gibt.
- **Vorschlag:** Deutsch durchgehend: „Heute im Fokus", „Fortschritt", Phasen „Kennenlernen · Verstehen · Trainieren".
  Kommende Phasen `textMuted` 100 % (7,0:1) + 1-px-Linie statt Ausgrauen. Nummer → Kategorie-Eyebrow
  („Okulomotorik", „Selektive Aufmerksamkeit"); Nummer nur in Debug/Science-Layer.
- **Grundlage:** Nielsen H4 Konsistenz (K); WCAG 1.4.3 (K); HIG-Craft-Lens „01/02/03 auf Inhalt ohne Sequenz" (K).
- **Umgesetzt (2026-10-26):** Nummer bleibt nur in den Daten (`neuroNumber`).
- **Dateien:** `Screens/TodaysFocusCard.swift` („Heute im Fokus“), `Design/FocusComponents.swift` (Tab „Fortschritt“), `Screens/TabScreens.swift` (Titel, Kategorie-Eyebrow), `Design/DrillIntroComponents.swift` (Phasen „Kennenlernen · Verstehen · Trainieren“, volle `textMuted`-Deckkraft, Kategorie statt „Neuro Training 0X“), `Screens/HomeView.swift` (`DrillMetaRow.showsCategory`), Tests `NeuroDesignV2Tests`/`V3Tests` angepasst
- **Nacharbeit:** Offen: „Focus Readiness“ (Home) und Modusnamen „Stroop Decision / Go/No-Go“ sind noch englisch – Produktbegriffe, separat entscheiden.
- **Commit-Vorschlag:** `feat: durchgehend deutsche Labels und Kategorie statt Nummer (D-004)`

### ✅ D-006 · Token-Hygiene, Erhöhter Kontrast, Reduce-Motion-Lücke — M · Risiko gering
- **Wo:** 21 `Color(hex:)` außerhalb `FocusTheme` (u. a. `TodaysFocusCard.swift:107,124,189`, `HomeView.swift:315`,
  `TrashView.swift`, `NeuroLineArt.swift`), 38× `cornerRadius: <Zahl>` (24/14/12/10), 47× `.system(size:)`;
  `HeroPrimaryButtonStyle` animiert Press ohne Reduce-Motion-Check (`TodaysFocusCard.swift:237–239`);
  0× `colorSchemeContrast`.
- **Vorschlag:** `FocusRadius { hero 24, card 18, tile 12, inset 10, chip = Capsule }`, `FocusColor.heroTop/heroMid/
  heroBase/chipFill/iconDisc`, `FocusIconSize { s 11, m 15, l 19 }`. Bei `colorSchemeContrast == .increased`:
  `borderDefault → #3A4741`, `textMuted → textSecondary`, Chart-Balken `#6E7A74`. Press-Scale über
  `FocusMotion.resolved`. **Ausgenommen:** `Color(hex:)` in `*SessionController.swift`/`StroopViews` = Stimulusfarben
  (tabu, nicht anfassen).
- **Grundlage:** Design-Token-Prinzip (K); HIG `accessibility.md` Increase Contrast (K).
- **Umgesetzt (2026-10-26):** Keine `Color(hex:)` mehr in Design/Screens außer Stroop-Illustrationsfarben (Stimulus-Palette, tabu). Hero-Button respektiert Reduce Motion. Erhöhter Kontrast im Simulator geprüft.
- **Dateien:** `Design/FocusTheme.swift` (`FocusRadius`, `FocusIconSize`, Hero-/Stage-/Chip-Farben, `Color(hex:increasedContrast:)` für border/textMuted/chartBarRest), `Screens/TodaysFocusCard.swift`, `Screens/HomeView.swift`, `Screens/TrashView.swift`, `Screens/ScienceLayerPreview.swift`, `Design/NeuroLineArt.swift` (Stage-Verlauf), `Design/DrillIntroComponents.swift`, Icon-Größen in Design/Screens
- **Nacharbeit:** Restliche Icon-Größen 12/16/18 pt und `TrainingLayouts` (Trainingsscreen, tabu) nicht tokenisiert.
- **Commit-Vorschlag:** `refactor: Design-Tokens für Radien, Icons, Hero-Farben und Erhöhten Kontrast (D-006)`

### ✅ D-005 · Räumliche Kontinuität: Zoom-Übergang Karte → Einführung — S–M · Risiko gering
- **Wo:** `TabScreens.swift:38` (`TrainingCard`), `TodaysFocusCard.swift:29`, Ziel `DrillIntroComponents.swift:451`
  (`NeuroHero` in `DrillDiscoverView`).
- **Vorschlag:** `@Namespace` im Tab-Root, `.matchedTransitionSource(id: drill.id, in: ns)` auf der Hero-Fläche der
  Karte, `.navigationTransition(.zoom(sourceID: drill.id, in: ns))` auf der Intro-View. Die Line-Art „wächst" in die
  Einführung, Wisch-zurück schrumpft sie zurück (interaktiv, systemeigen). Reduce Motion: System-Fallback prüfen, sonst
  `FocusMotion.resolved` → Crossfade. Nie auf Ready→Session anwenden.
- **Grundlage:** HIG `motion.md › Add motion purposefully` (K); Objektpermanenz/räumliches Gedächtnis (K).
- **Umgesetzt (2026-10-26):** iOS 18+: `matchedTransitionSource` + `.navigationTransition(.zoom)`, nur Route `.neuroDrill`; iOS 17 und Reduce Motion: normaler Push. Eigener Namespace je Tab-Stack.
- **Dateien:** neu `Design/DrillZoomTransition.swift`, `Navigation/RootView.swift` (Scope je Tab + Ziel), `Screens/TabScreens.swift`, `Screens/TodaysFocusCard.swift` (Quellen)
- **Nacharbeit:** Übergang im Simulator ausgelöst (Hin + Wisch-zurück funktionieren); Zwischenframes nicht als Screenshot belegt – auf Gerät ansehen.
- **Commit-Vorschlag:** `feat: Zoom-Übergang von der Drill-Karte in die Einführung (D-005)`

### ✅ D-010 · Der Fixationspunkt als visuelle Signatur (mutig) — L · Risiko gering–mittel (Marke → Freigabe) · **Konzept: Variante A „Blickfeld" empfohlen**
- **Konzept (Modus C, 2026-10-26):** [`concepts/D-010-fixationspunkt.html`](concepts/D-010-fixationspunkt.html) · Übersicht: [`concepts/index.html`](concepts/index.html)
- **Wo:** `Design/FocusComponents.swift:240` (`FocusLogo` ‹○›), `:260` + `Screens/HomeView.swift:93`
  (`MountainBackdrop`), Tab-Bar, Timeline-Knoten, Chart-„heute", Status-Chip.
- **Beobachtung:** Die App hat mit der wissenschaftlichen Line-Art bereits eine eigene Sprache – das Berg-Foto auf
  Home ist der einzige fotografische Fremdkörper und wirkt wie Stock-Material. Der Punkt im Logo wird nirgends
  weitergedacht.
- **Vorschlag:** Ein 6-pt-Sage-Punkt mit 1-px-Ring (= ruhige Fixation) wird das einzige wiederkehrende Markenzeichen:
  Logo, Aktiv-Indikator unter dem Tab (zusätzlich zur Farbe, nicht nur Farbe), Timeline-Knoten, „heute" im Chart,
  Ursprung des Zoom-Übergangs (D-005). Home-Hintergrund: statt Bergfoto ein statisches „Blickfeld" – 4–5
  konzentrische Isopteren-Hairlines (0,5 pt, `sageGreen` 6–10 %) um einen Punkt oben rechts, nach links ausgeblendet.
  Keine Animation, kein Glow.
- **Grundlage:** Gestalt – Ähnlichkeit/Wiedererkennung (K); HIG `branding.md` (Identität in wenigen definierenden
  Momenten) (K); Rest Geschmack (G).
- **Leitplanken:** Punkt nie in Stimulus-Farbe/-Größe auf Trainingsscreens (Verwechslung mit Zielpunkt
  ausgeschlossen: EXECUTE bleibt unberührt). Markenänderung → nur nach Freigabe.
- **Umgesetzt (2026-10-26):** Variante A „Blickfeld“ (statisch, 0,5 pt, 22 → 8 %).
- **Dateien:** `Design/FocusComponents.swift` (`FixationMark`, Logo ‹◉›, `GazeFieldBackdrop` statt `MountainBackdrop`, Tab-Punkt), `Screens/HomeView.swift`, `Screens/TodaysFocusCard.swift` (Status-Chip), `Design/ResultComponents.swift` (Zeitachsen-Knoten: Ring/Punkt/hohl), `Design/FocusChart.swift` (Heute als Fixationsmarke bei ≤ 12 Balken)
- **Nacharbeit:** `Resources/home-mountains.png` ist jetzt ungenutzt, bleibt aber liegen: Ohne Ressource entfiele `Bundle.module` (Hero-Asset-Slot) – erst löschen, wenn ein anderes Asset im Ordner liegt.
- **Commit-Vorschlag:** `feat: Fixationspunkt als visuelle Signatur, Blickfeld statt Bergfoto (D-010)`

### ✅ D-007 · „Ankommen" – der Ergebnis-Moment als Peak-End (Signatur) — M · Risiko gering · **Konzept (Modus C) empfohlen**
- **Konzept (Modus C, 2026-10-26):** [`concepts/D-007-ankommen.html`](concepts/D-007-ankommen.html) · Übersicht: [`concepts/index.html`](concepts/index.html)
- **Wo:** `Design/ResultComponents.swift:9–42` (`ResultHeader`), Verwendung u. a. `Convergence/ConvergenceViews.swift:169`,
  `Stroop/StroopViews.swift:303`, `Neuro/PreciseSaccadesViews.swift:388`.
- **Beobachtung:** Ende jeder Übung = 48-pt-Check + Faktentabelle + Fragebogen. Funktional korrekt, aber der Moment,
  an den man sich erinnert, ist ein Formular.
- **Vorschlag:** Oberes Drittel als ruhige „Ankunft": 72-pt-Ring (1,5 pt, `sageGreen`), schließt sich einmal per
  `trim` in 0,6 s (`.spring(duration: 0.6, bounce: 0)`), danach zeichnet sich der Haken (vorhandene `CheckShape`),
  synchron eine `.success`-Haptik (D-003). Darunter eine Kennzahl: aktive Zeit „0:30" in
  `.system(size: 44, weight: .semibold, design: .rounded).monospacedDigit()`, Label „aktive Trainingszeit"
  `statLabel`. Fakten auf eine Zeile verdichtet („Realitätsmodus · selbstgesteuert"). Fragen folgen mit 24 pt Abstand.
  Kein Lob-Text, keine Punkte. Reduce Motion: Ring und Haken statisch, Crossfade 150 ms.
- **Grundlage:** Peak-End-Regel (Kahneman; B als allgemeiner Befund, Übertragung auf UI = Heuristik); HIG `motion.md
  › Aim for brevity and precision in feedback animations` (K).
- **Leitplanken:** Ergebnis-Screen liegt nach dem Runner; Runner/Session-Controller unverändert. Keine Gamification.
- **Umgesetzt (2026-10-26):** Zahl = aktive Zeit (`TrainingActivity.activeSeconds`) für alle Drills. Abgebrochene Sessions behalten das kompakte Layout. Reduce Motion: Ring/Haken sofort, Zahl 150-ms-Fade.
- **Dateien:** `Design/ResultComponents.swift` (Arrival-Layout, `ArrivalFacts`), `Design/FocusTheme.swift` (`arrivalRing`, `arrivalCheck`, `FocusFont.arrivalMetric` in SF Rounded), Ergebnis-Views der 6 Drills (`activeSeconds:`, Dauer-Zeile entfällt nur bei regulärem Abschluss)
- **Nacharbeit:** Für den Nachweis wurde eine QC-Konvergenz-Session erzeugt und danach (zusammen mit der aus dem Audit) in den Papierkorb gelegt.
- **Commit-Vorschlag:** `feat: Ankommen – ruhiger Abschlussmoment im Ergebnis (D-007)`

### ✅ D-009 · Progress ehrlich verdichten (3 von 4 Bereichen sind Leerzustände) — M · Risiko gering
- **Wo:** `Screens/TabScreens.swift:126–151`, `Design/FocusComponents.swift:182` (`SkillRadarWeb`).
- **Beobachtung:** Unter der Trainingsaktivität folgen „Noch keine Assessments", ein leeres Radar mit erzwungenen
  Trennstrichen („Fokus-/Rückgewinnung") und „Noch nicht verfügbar". Zwei Drittel des Screens sind Versprechen.
- **Vorschlag:** Die drei Leerzustände in **eine** Karte „Was hier entsteht" mit drei Zeilen (Akzentpunkt +
  Titel + eine Zeile Status) zusammenfassen; das leere Radar wandert in „Über & Sicherheit"/Science-Layer. Frei
  werdenden Platz mit echten Daten füllen: „Verteilung nach Übung" (horizontale Balken, aktive Minuten je Drill,
  Sage Green, sortiert) – deskriptiv, ohne Wertung.
- **Grundlage:** Nielsen H8 (K); Krug „Goodwill" (K); PROJECT_BRIEF §28 (ruhig, klar) und Capacity ≠ Performance.
- **Umgesetzt (2026-10-26):** Verteilung nur aus gespeicherten Sessions (aktive Zeit je Drill, gleiche Regel wie die Wochenübersicht). Radar liegt in „Über & Sicherheit“ (Release-sichtbar), nicht im DEBUG-Science-Layer.
- **Dateien:** `Screens/TabScreens.swift` (`DrillDistributionCard`, `PendingAreaRow`, eine Karte „Was hier entsteht“, Alert entfernt), `Screens/AboutView.swift` (leeres Fähigkeitsmodell hierher), Tests `NeuroDesignV3Tests`/`TrainingOverviewTests` angepasst
- **Nacharbeit:** —
- **Commit-Vorschlag:** `feat: Fortschritt zeigt Verteilung nach Übung statt drei Leerzuständen (D-009)`

### ✅ D-008 · Verlauf als Messinstrument statt Logliste (Signatur) — M · Risiko mittel (Vergleichbarkeit!) · **Konzept empfohlen**
- **Konzept (Modus C, 2026-10-26):** [`concepts/D-008-verlauf.html`](concepts/D-008-verlauf.html) · Übersicht: [`concepts/index.html`](concepts/index.html)
- **Wo:** `Design/ResultComponents.swift:178–247` (`SessionTimeline`), Titel aus `StroopViews.swift:372`,
  `VORViews.swift:281`, `PursuitViews.swift:266`, `ConvergenceViews.swift:234`.
- **Beobachtung:** Zeilen wiederholen „30 Sekunden · Selbstgesteuert"; Messwerte (z. B. „4 Antworten · 50 % richtig")
  stecken im Fließtext; „Andere Konfiguration – nicht direkt vergleichbar" steht an jeder Zeile.
- **Vorschlag:** Oben pro Modus ein kleiner Swift-Charts-Streifen (120 pt): ein Punkt pro Session (`PointMark`,
  Neural Blue für Messwerte, Sage für reine Trainingszeit), Konfigurationswechsel als vertikale `RuleMark`-Hairline mit
  Label „neue Konfiguration" – Vergleichbarkeit wird *sichtbar* statt pro Zeile wiederholt; keine Verbindungslinie
  über Konfigurationsgrenzen. Zeilen tabellarisch: Uhrzeit links, Wert rechts in `statValue` monospacedDigit.
  RT-Werte mit Kennzeichnung „vorläufig" (`reactionTimesProvisional`).
- **Grundlage:** Cleveland & McGill – Position auf gemeinsamer Skala (B); Tufte Data-Ink (K); PROJECT_BRIEF §37
  (persönliche Baseline, keine Normen).
- **Leitplanken:** rein deskriptiv, keine Trendpfeile/Bewertung, Display- und Realitätsmodus nie in einem Chart.
- **Umgesetzt (2026-10-26):** Umgesetzt für Stroop (Decision: Anteil richtig + n; Go/No-Go: vollständig gezeigte Reize, technisch – Sichtbarkeit wie bisher). Echte Zeitachse, Linien nur innerhalb einer Konfiguration, Wechsel als Hairline + „neu“, ältere Konfiguration gedimmt, neueste Session mit Fixationsring. **Keine** Mindestanzahl/hohlen Punkte. „vorläufig“-Etikett im Component vorhanden, aber keine RT gezeigt – die Verlaufsdaten enthalten heute keine RT.
- **Dateien:** neu `Design/MeasurementStrip.swift` (Swift Charts), `Design/ResultComponents.swift` (`SessionTimeline.chart`), `Stroop/StroopViews.swift` (`StroopHistoryView.strip`)
- **Nacharbeit:** Andere Drills haben im Verlauf keine Messwerte (nur Selbstauskunft/Trainingszeit) – dort bleibt die Zeitachse. Per-Zeilen-Hinweis „Andere Konfiguration“ bleibt vorerst (Konfigurationen können abwechseln).
- **Commit-Vorschlag:** `feat: Verlauf als Punktstreifen mit sichtbaren Konfigurationswechseln (D-008)`


## Verworfen
