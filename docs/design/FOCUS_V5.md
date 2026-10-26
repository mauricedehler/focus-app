# FOCUS V5 – Designsystem (Konzept)

Stand 26.10.2026 · Modus C (Konzept) · **kein App-Code geändert**. Der Eintrag im `DESIGN_BACKLOG.md` wird später
ergänzt (Vorschlag: `D-021 FOCUS V5 Designsystem`, Status „Konzept").

Mockups: [`concepts/V5-00-designsystem.html`](concepts/V5-00-designsystem.html) (Token-Tafel),
[`V5-01-home`](concepts/V5-01-home.html), [`V5-02-bibliothek`](concepts/V5-02-bibliothek.html),
[`V5-03-ergebnis`](concepts/V5-03-ergebnis.html), [`V5-04-verlauf`](concepts/V5-04-verlauf.html),
Tafel [`V5-uebersicht`](concepts/V5-uebersicht.html). Gemeinsames CSS: `concepts/assets/focus-v5.css`.
PNG-Renderings (Headless Chrome, 2×): `screenshots/v5/`. Referenz des Nutzers: `reference/focus-v5-chatgpt-referenz.webp`.

---

## 1. Leitidee

**Premium Neuroscience, ruhig gebaut.** Dark Luxury (tiefschwarze, leicht grüne Flächen, räumliche Tiefe durch Licht),
Neural Green × Champagne Gold als *Lichtakzente* statt Neon, Apple-Level-Typografie, Daten mit Achse, Einheit und
Stichprobe. Wir übernehmen die **visuelle Qualität** der Referenz, nicht ihre Funktionen oder Zahlen.

## 2. Designprinzipien

1. **Eine Handlung, ein Gold.** Pro Screen genau eine Primärhandlung; sie (und höchstens ein Label) trägt Gold.
   *Grundlage: Hick-Hyman, Fitts – belegt.*
2. **Licht statt Leuchten.** Tiefe aus drei Ebenen (bg → card → glass), Innenlicht links oben, 1-px-Hairlines.
   Kein Glow, kein Bloom, keine Lichtpunkte. *Geschmack, konsistent mit `neuro-hero-assets.md`.*
3. **Gewicht statt Farbe.** Große Zahlen leicht (Light), Überschriften kräftig (Semibold); Farbe bleibt für Bedeutung.
   *Konvention (Apple HIG Typography).*
4. **Nur messen, was gemessen wird.** Jede Zahl stammt aus `FocusCore`-Modellen; wo nichts existiert, ehrlicher
   Leerzustand. Capacity ≠ Today's Performance ≠ Readiness. *Produktprinzip (CLAUDE.md, PROJECT_BRIEF).*
5. **Daten mit Rückgrat.** Gemeinsame Skalen, direkte Beschriftung, n sichtbar, Titel nennt den Befund.
   *Cleveland & McGill, Tufte – belegt.*
6. **Ruhe im Training.** EXECUTE-Screens bleiben unberührt (siehe §10).
7. **Natur als Kontrast, Gehirn als Atmosphäre** – nie als Wirkversprechen.

## 3. Farb-Tokens

Kontraste nach WCAG 2.2 (relative Luminanz), gerechnet; „bg / surface" = auf `#060A09` / `#0C1311`.

### Flächen
| V5-Token | Hex | Text Primary darauf | Rolle |
|---|---|---|---|
| `background` | `#060A09` | 17,6 : 1 | Seite |
| `backgroundSecondary` | `#09100D` | 17,0 : 1 | Listen-Hintergrund |
| `surface` | `#0C1311` (Verlauf von `surfaceTop #101916`) | 16,7 : 1 | Karten |
| `surfaceElevated` | `#131C19` | 15,4 : 1 | Kacheln, Popover |
| `surfaceSelected` | `#1C2B25` | 13,1 : 1 | Auswahl |
| `hairline` / `hairlineStrong` | Weiß 7 % / 12 % | – | Kanten, Gitter, Trenner |

### Neural Green (Training, Aktion „aktiv", Daten)
| V5-Token | Hex | bg / surface | Rolle |
|---|---|---|---|
| `green` (= heutiges `sageGreen`) | `#6AB98D` | 8,5 / 8,0 | Linienkunst, aktive Daten, Ring |
| `greenBright` (= `accentBright`) | `#8FD1AC` | 11,3 / 10,6 | Maximum-Balken, success |
| `greenText` | `#A9E3C4` | 13,7 / 13,0 | aktiver Tab, Haken |
| `chartBarRest` (unverändert) | `#5B7065` | 3,7 / 3,5 | ruhende Balken (WCAG 1.4.11 ≥ 3 : 1) |
| `greenDeep` | `#2F5E47` | – | nur Flächen-Tönung, kein Text |

### Champagne Gold (zweiter Akzent, sparsam)
| V5-Token | Hex | bg / surface | Rolle |
|---|---|---|---|
| `gold` | `#D9C49C` | 11,7 / 11,0 | ein Label pro Screen, Icon-Details |
| `goldLine` | `#B59A6B` | 7,4 / 7,0 | Hairlines, Bezugs-Ring „heute" |
| `goldFillTop` → `goldFillBottom` | `#EADCBE` → `#CBB487` | – | Primär-Button |
| `textOnGold` | `#17140D` | 13,6 (oben) / 9,1 (unten) auf Fill | Button-Text |

**Gold – ja:** ein Abschnitts-Label pro Screen, der Primär-Button, Hero-Hairline, Bezugspunkt „heute" in Charts,
Icon-Details (Logo-/App-Icon-Ring). **Gold – nein:** große Flächen, Leistung/Rang („besser"), Glow, alles im Training.

### Text
| V5-Token | Hex | bg / surface / selected |
|---|---|---|
| `textPrimary` (warmes Off-White) | `#F3F1EC` | 17,6 / 16,7 / 13,1 |
| `textSecondary` | `#C3CAC6` | 11,9 / 11,3 / 8,9 |
| `textMuted` | `#8F9994` | 6,8 / 6,4 / 5,0 |
| `textFaint` | `#5E6863` | 3,5 / 3,3 – **nur** Chevrons/Deko, kein Fließtext |

### Status
| V5-Token | Hex | bg / surface | Hinweis |
|---|---|---|---|
| `warning` | `#E2A15A` (alt `#D9B36B`) | 9,0 / 8,5 | nach Orange verschoben, sonst mit Gold verwechselbar |
| `error` | `#E07F6E` (alt `#D97B6B`) | 7,0 / 6,7 | |
| `success` | = `greenBright` | 11,3 / 10,6 | |

Status immer mit Symbol + Text (WCAG 1.4.1).

## 4. Material · Licht · Verläufe

| Token | Spezifikation | SwiftUI-Skizze |
|---|---|---|
| `card` | Verlauf `surfaceTop → surface` (0→60 %), Rand `hairline`, Innenkante oben Weiß 3,5 % | `LinearGradient` + `strokeBorder` + `overlay(alignment: .top)` 1 px |
| `hero` | Radial Sage 13 % bei (12 %, 0 %), Basis `#111C18 → #0B1210`, Champagner-Hairline oben (55 %, nach außen ausblendend), Radius 28 | `RadialGradient` + `LinearGradient`; Hairline als `Rectangle().fill(LinearGradient)` 1 pt |
| `glass` | nur funktionale Ebene (Tab-Bar, Segment, Back-Button), Blur 24, Sättigung 140 % | iOS 26: `.glassEffect()` / System-`TabView`; davor `.ultraThinMaterial` |
| Schatten | keine Schlagschatten auf Schwarz; nur Hero `0 24 48 rgba(0,0,0,.4)` zur Ablösung | |
| Scroll-Kante | weicher Verlauf statt harter Nav-Bar-Linie | `scrollEdgeEffectStyle(.soft)` (iOS 26) |

## 5. Typografie (SF Pro, Dynamic Type)

| V5-Stil | Spezifikation | relativeTo | ersetzt (`FocusFont`) |
|---|---|---|---|
| `hero` | Display **Light** 56 · −1,6 · tabular | `.largeTitle` | `metric` (40 Regular) |
| `metric` | Display Light 34 · −0,8 · tabular | `.largeTitle` | `statValue`/`metric` |
| `metricUnit` | Display Light 20–24 · `textMuted` | `.title2` | `metricUnit` (22 Light) |
| `largeTitle` | Display Semibold 34 · −0,6 | `.largeTitle` | neu (Screen-Titel links) |
| `greeting` | = `largeTitle` | | `greeting` (30) |
| `title` | Display Semibold 24 · −0,4 | `.title2` | `trainingTitle` (26) |
| `headline` | Semibold 17 · −0,2 | `.headline` | `cardTitle` (19) |
| `body` | Regular 16, Zeilenhöhe 1,45 | `.callout` | `body` |
| `secondary` | Regular 14 | `.subheadline` | `secondary` |
| `eyebrow` | Semibold 11 · +2,2 · Versalien | `.caption2` | `cardLabel` (12 · 2,5) / `screenLabel` |
| `caption` / `axis` | Regular 12 / 11 · tabular | `.caption1` | `statLabel` / `axis` |
| `button` | Semibold **17 · Satzschreibung** | `.headline` | `button` (13 · Versalien · 1,3) |
| `tab` | Medium 10 | `.caption2` | `tab` (11) |
| `arrivalMetric` | unverändert (Rounded 44) **oder** auf `hero` umstellen – offene Entscheidung | | |

Keine neue Schrift als Asset (SF Pro Display/Text sind System). Versalien-Tracking nur noch für das kleine Label.

## 6. Raster · Abstände · Radien

- **Spacing (4-pt):** 4 · 8 · 12 · 16 · 20 · 24 · 32 · 40 · 48.
  `screen` 14 → **20**, `card` 18 → **20**, Abstand zwischen Karten 14–16, Abschnittsabstand 24–32.
- **Radien (continuous):** `hero` 24 → **28**, `card` 18 → **22**, `row` 14 → **16**, `tile` 12 → **14**,
  `inset` 10 → **`control` 12**, Pille ∞. Innen = Außen − Abstand (konzentrisch).
- **Primär-Button:** Höhe 44 → **54**, Kapsel. Touch-Ziele ≥ 44 pt.

## 7. Motion

| Token | Wert | Einsatz |
|---|---|---|
| `appear` (neu) | `.spring(duration: 0.5, bounce: 0)`, 10 pt Steigen + Fade, 60 ms versetzt, max. 6 Elemente | erstes Erscheinen von Screen-Blöcken |
| `reveal` | 0,35 → **0,6 s** ease-out, Balken 40 ms versetzt | Charts, einmalig |
| `arrivalRing` / `arrivalCheck` | unverändert (0,6 s ohne Überschwingen / 0,36 s) | Ergebnis |
| `press` / `step` | unverändert | |
| `reducedFade` | unverändert 150 ms | **alles** bei Reduce Motion (`FocusMotion.resolved`) |

Keine Dauer-/Loop-Animationen, kein Parallax außer der bereits vorgeschlagenen 0,7× auf Linienkunst (D-015).

## 8. Haptik (`sensoryFeedback`)

| Moment | Feedback | Regel |
|---|---|---|
| Training starten | `.impact(weight: .light)` | einmal beim Tippen |
| Session abgeschlossen | `.success` | synchron zum Ring-Schluss, nie für „Leistung" |
| Zeitraum/Segment wechseln | `.selection` | nur bei echter Änderung |
| Löschen bestätigen | `.warning` | nur destruktiv |
| EXECUTE | – | V5 fügt keine Haptik hinzu |

## 9. Mapping alt → neu (`Sources/FocusUI/Design/FocusTheme.swift`)

| Heute (`FocusColor.*`) | Hex heute | V5 | Hinweis |
|---|---|---|---|
| `backgroundPrimary` | `#070C0A` | `background` `#060A09` | minimal dunkler |
| `backgroundSecondary` | `#0A120F` | `#09100D` | |
| `surfacePrimary` | `#0D1412` | `surface` `#0C1311` + `surfaceTop #101916` | Verlauf statt Fläche |
| `surfaceElevated` | `#202C28` | `#131C19` | deutlich dunkler, Tiefe über Hairline |
| `surfaceSelected` | `#23392F` | `#1C2B25` | |
| `tabBar` | `#060C0A` | entfällt → `glass` | nur mit D-015 A |
| `borderDefault` / `borderSubtle` | `#1B221F` / `#111916` | `hairline` 7 % / Increased Contrast `hairlineStrong` 12 % + bisherige IC-Werte | IC-Varianten beibehalten |
| `accentPrimary` / `sageGreen` | `#6AB98D` | `green` **unverändert** | Linienkunst + Drill-Views unberührt |
| `accentPrimaryDark`, `primaryGradient` | `#49956B` | entfällt für CTA → `goldFill` | grüner Verlauf nur noch, falls „Training starten" grün bleiben soll (Entscheidung) |
| `accentBright` | `#7FD3A8` | `greenBright` `#8FD1AC` | |
| `accentHighlight` / `accentText` | `#ADF7D7` / `#B3EED8` | `greenText` `#A9E3C4` | zusammengelegt |
| `textPrimary` | `#FFFFFF` | `#F3F1EC` | warmes Off-White |
| `textSecondary` / `textMuted` | `#C9D1D5` / `#959BA0` | `#C3CAC6` / `#8F9994` | leicht grüner/wärmer, AA bleibt |
| `textOnAccent` | `#0E2318` | `textOnGold` `#17140D` | |
| `neuralBlue` | `#78A9D1` | **entfällt** → Neutral (`textSecondary`) + `goldLine` als Bezugspunkt | betrifft `.measurement` (7 Dateien, u. a. `MeasurementStrip`, Stroop/VOR/Peripheral-Views) – vor Umsetzung prüfen, dass keine davon EXECUTE ist |
| `deepViolet` | `#9988C2` | **entfällt** → Neutral | `.cognitiveModel` (2 Dateien) |
| `warmGold` | `#C9A66B` | → `gold` `#D9C49C` | `.milestone` (heute ungenutzt) |
| `warning` / `error` | `#D9B36B` / `#D97B6B` | `#E2A15A` / `#E07F6E` | |
| `hero*`, `stage*`, `heroChip`, `iconDisc`, `cardGlowTop` | div. | in `hero`-Material aufgehen lassen | Token-Bereinigung |

`FocusAccentRole` neu: `.training` → green, `.highlight` → gold (ersetzt `.measurement`/`.cognitiveModel`/`.milestone`).
Regel bleibt: Sage + höchstens **ein** Akzent pro Screen – jetzt app-weit immer derselbe (Gold).
Die Ausnahme „Fortschritt mit drei Akzenten" entfällt; Bereiche werden über Überschrift + Gold-Label für „Messung"
getrennt.

## 10. EXECUTE-Grenze (unverändert)

Stimulus-Screens (`StimulusCanvas*`, `StimulusPresenter`, `DisplayLinkTrialRunner`, Session-Controller) behalten eigene
Task-Farben (`fixationColorHex`, `targetColorHex`) und Hintergrund. V5 bringt dort kein Gold, kein Glas, keine
Verläufe, keine Motion/Haptik. **Bei Umsetzung zu prüfen:**
1. Nutzen Vorbereitungs-/Countdown-Ansichten der Drills `FocusColor.backgroundPrimary` o. Ä.? Dann Hex-Änderung
   (`#070C0A → #060A09`) bewusst entscheiden bzw. Stimulus-Ansichten auf eigene Konstanten pinnen.
2. Glas-Tab-Bar während EXECUTE vollständig ausgeblendet (heute Vollbild).
3. Kein Blur/`glassEffect` über laufenden Stimuli (GPU-Last → verlängerte Frame-Intervalle, siehe `docs/TIMING.md`).
4. `accentPrimary` wird u. a. in `PreciseSaccadesViews.swift` genutzt – Hex bleibt gleich, also kein Effekt.

## 11. Bildsprache

**Gehirn – ruhig.** Anatomische Linien-/3D-Anmutung als Atmosphäre auf Home-Hero und Wissenschafts-Seite; keine
Aktivierungs-/Lichtpunkte, keine Areal-Färbung, kein Glow. Mockup-Platzhalter: `concepts/assets/v5-brain.svg`
(eigene Vektorzeichnung, frei verwendbar, anatomisch vereinfacht). Endgültig: `neuro-brain-hero.png` nach
`docs/neuro-hero-assets.md` (Graphit matt, Sage-Randlicht ≤ 15 %); V5-Ergänzung: Champagner nur als feine Kontur
erlaubt, nicht als Licht.

**Natur – Kontrast.** Ruhige, entsättigte, dunkle Landschaften (Dunst, Bergkämme, stilles Wasser), nur außerhalb des
Trainings (Ergebnis, Erst-Start). Mockup-Platzhalter: `concepts/assets/v5-nature-ridge.svg` (eigene Vektorgrafik).
**Asset-Vorschlag (nicht beschafft):**
- Bevorzugt eigene Fotos oder Auftragsarbeit (volle Rechte, keine Namensnennung nötig).
- Alternativ Stock mit kommerzieller Lizenz; Unsplash-/Pexels-Lizenz erlaubt kommerzielle Nutzung ohne Namensnennung,
  verbietet aber u. a. das Weiterverkaufen unveränderter Bilder – **Lizenztext zum Zeitpunkt des Downloads sichern**.
- Pro Bild dokumentieren: Urheber, Quelle/URL, Lizenz + Datum, Bearbeitung. Keine erkennbaren Personen/Marken.
- Technik: 1179 × 900 px (3×), HEIC/JPEG ≤ 300 KB, dunkel gegradet, unteres Drittel ausblendbar.

**App-Icon.** Bleibt beim Fixationspunkt (D-019 Richtung A). V5 fließt ein: Basis `#08100D → #17271F`, äußerer Ring
`goldLine` (55 %), innerer Ring Sage 35 %, Punkt `greenBright`. Kein Gehirn im Icon. Siehe V5-00 › Bildsprache.

## 12. Screens (Mockups)

| Mockup | Daten-Grundlage (FocusCore) | Kern |
|---|---|---|
| V5-01 Home (DE + EN) | `TodaysFocus`, `TrainingActivity` (Woche), `SessionJournal` („Zuletzt …") | Gehirn-Atmosphäre, Hero mit Gold-CTA, Aktivität |
| V5-02 Bibliothek | `DrillCatalog.all`, `DrillCategory`, Dauer/Modi/Equipment, letzte Session | 6 Übungen auf einem Screen, Wissenschafts-Karte |
| V5-03 Ergebnis | `StroopDisplayMetrics` (answered, accuracy, match/conflict `medianRTMs`, `medianRTDifferenceMs`), Pausen, Selbstauskunft | Naturbild, Ring, eine Zahl, RT-Punktdiagramm „vorläufig" (Beispielwerte) |
| V5-04 Verlauf | `ActivityBucket`, Verteilung je Übung, Stroop-Verlauf je Session (aus IST-Screenshots 18/20/21) | Kennzahl, Balken, n je Punkt, leeres Radar als ehrlicher Leerzustand |

## 13. Abweichungen von der Referenz (mit Begründung)

| Referenz | V5 | Warum |
|---|---|---|
| „Focus Readiness 78 /100, +12 % vs. gestern" | entfällt; Home zeigt nächste Übung + aktive Zeit | Kein validierter Score; `ReadinessModel` speichert nur Rohantworten. Capacity ≠ Performance ≠ Readiness |
| „Your Brain": 7 Fähigkeitsbalken mit Werten | leeres Radar-Netz + „Noch keine Werte" | erfundene Werte; erst mit validierten Assessments |
| Radar-Polygon, „Skill Development +14 %" | nicht gezeigt | dito; Deltas ohne Grundlage |
| Leuchtendes Gehirn mit goldenen Aktivierungspunkten (Icon, Hero, Karten) | ruhige Linien, keine Punkte; Icon = Fixationspunkt | Entscheidung 1; keine Aktivierungsbilder (Neuro-Claim-Nähe) |
| „Train your brain. Focus your life." | „Aufmerksamkeit bewusst steuern." | „Train your brain" ist ein Wirkversprechen; unsere Formulierung beschreibt das Ziel funktional |
| „Session Complete – Great work!" + Deltas −12 % / +4 % | „Session gespeichert" + Werte ohne Vergleich | keine Lob-Floskeln, Einzel-Session-Deltas sind Rauschen |
| Wochenkalender mit markiertem Tag | entfällt | Streak-Optik |
| „Today's Plan" mit Breath Reset, Breathwork-Screen, Pomodoro „Focus Mode 25:00" | entfällt | Features existieren nicht (siehe §15 Ideen) |
| Filter-Chips in der Library, „Dual Task", „Auditory" | entfällt | 6 Übungen brauchen keinen Filter; Inhalte existieren nicht |
| 5 Tabs (Home/Train/Analytics/Library/Profile) | 4 Tabs wie heute | keine Navigationsänderung ohne Freigabe |
| Großes Weiß-auf-Gold „Primary Button" + mint „Continue" | ein Gold-Button pro Screen, kein Mint | Ein-Akzent-Regel |
| Personen-Silhouette mit Gehirn | nicht übernommen | Gehirn nur als Atmosphäre, keine Figur |
| Neon-Mint-Ringe/Glows | Sage-Linien 1–1,5 pt ohne Glow | Leitplanke „kein Bloom" |

## 14. Offene Entscheidungen (Nutzer)

1. **Primär-Button Gold vs. Grün:** Gold für *jede* Primärhandlung (Vorschlag) – oder „Training starten" bleibt
   grün und Gold nur für Labels/Hairlines?
2. **Tab-Bar:** schwebende Glas-Tab-Bar (= D-015 A, System-`TabView`, iOS 26) – Voraussetzung für V5-Optik.
3. **Akzent-Regel:** Neural Blue und Deep Violet streichen, Gold als app-weit einziger zweiter Akzent (Vorschlag) –
   inkl. Wegfall der Fortschritt-Ausnahme?
4. **Off-White `#F3F1EC`** statt Reinweiß für Text?
5. **Ergebnis-Zahl:** `arrivalMetric` (Rounded 44) behalten oder auf Display Light 56 (`hero`) vereinheitlichen?
6. **Naturbilder:** eigene Fotos / Auftrag / Stock? Wer liefert, welche Motive?
7. **Trend-Schwelle** im Verlauf („ab 5 Sessions mit je ≥ 10 Antworten") ist ein Platzhalter – wissenschaftlich
   festlegen (Wissenschafts-Direktor).
8. **Reihenfolge der Umsetzung** (Vorschlag in §16).

## 15. Offene Punkte / Ideen (Freigabe nötig – nicht in den Mockups)

- **Lokalisierung (offener Umsetzungspunkt):** Deutsch Hauptsprache, Englisch umschaltbar. Strings liegen heute als
  `String(localized:)` mit deutschen Schlüsseln (z. B. `DisplayNames.swift`) – String Catalog (`Localizable.xcstrings`)
  mit `de` als Quellsprache und `en` anlegen; In-App-Umschalter vs. System-Sprache entscheiden (HIG empfiehlt
  System-Einstellung, iOS bietet pro App eine Sprachwahl). Befund aus V5-01: EN-Titel ≈ 10 % breiter → Titel
  zweizeilig erlauben, Chips umbrechen, kein `lineLimit(1)`. Auch FocusCore-Texte (`StroopClapTexts`,
  `VORCancellationTexts`) betroffen – Architekturfrage, wo lokalisiert wird.
- **Idee: Breathwork/Regulation** (Referenz „Breath Reset") – nur nach wissenschaftlicher Prüfung, eigenes Modul.
- **Idee: Fokus-Timer** (Referenz „Focus Mode 25:00") – Produktentscheidung; Risiko Feature-Drift.
- **Idee: Readiness-Check sichtbar machen** (`ReadinessModel` existiert) – nur Rohantworten, kein Score.

## 16. Empfohlene Umsetzungsreihenfolge (nach Freigabe)

1. Tokens in `FocusTheme.swift` ergänzen (neue Namen parallel, alte als Alias) – kein visueller Bruch.
2. Typo-Skala + CTA (Gold, Satzschreibung) + Spacing/Radien – größte Wirkung, geringes Risiko.
3. Material `card`/`hero` + Hairlines.
4. Screens: Bibliothek → Home → Verlauf → Ergebnis.
5. Glas-Tab-Bar (mit D-015 A), dann Bild-Assets (Gehirn-Hero, Natur) sobald Lizenz geklärt.

## 17. Was nicht geklappt hat / Grenzen dieses Laufs

- Kein Simulator-Lauf: Mockups sind HTML im iPhone-Rahmen, IST-Bilder stammen aus `screenshots/current/` (frühere
  Läufe). Aussagen zum heutigen Code sind aus Quellcode + diesen Screenshots abgeleitet.
- Gehirn und Natur sind **eigene Vektor-Platzhalter**, kein 3D-Render und kein Foto – die Endwirkung hängt von den
  echten Assets ab.
- Glas/Blur im HTML ist eine Annäherung an Liquid Glass.
- Ergebniswerte (V5-03) sind Beispielwerte; Verlaufswerte gerundet aus den IST-Screenshots.
- Dynamic Type (AX-Größen) und Reduce Motion sind im Mockup nur teilweise abgebildet (Reduce Motion per
  `prefers-reduced-motion`); große Schrift ist nicht gerendert.
