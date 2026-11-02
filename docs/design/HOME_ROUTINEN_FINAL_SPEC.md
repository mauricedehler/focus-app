# FOCUS Home & Routinen – Final Design: Etappe 1 (Analyse & Spezifikation)

Stand 01.11.2026. Verbindliche Referenzen: `DesignReferences/FOCUS_HOME_FINAL.jpeg`, `DesignReferences/FOCUS_ROUTINEN_FINAL.jpeg`
(byte-identisch mit `docs/design/reference/home-routinen-*.webp`, 941 × 1672 px). Alle Maße unten sind aus den Bildern
gemessen (Kontur-Kanten per Helligkeitssprung, Farben per Pixelprobe) und in Punkt umgerechnet: **1 pt = 2,341 px**
(941 px ≙ 402 pt, Breite iPhone 16 Pro / 18 Pro).

## 0. Grundsatzbefunde

1. **Seitenverhältnis.** Die Referenzen sind 9 : 16 (402 × 714 pt). Ein iPhone 16/18 Pro hat 402 × 874 pt – **≈ 160 pt mehr
   Höhe**. Horizontal lassen sich die Referenzmaße 1 : 1 übernehmen; vertikal muss der Zusatzraum verteilt werden.
2. **Schriftgröße.** In Referenzproportion wären die Texte auf dem Gerät 9–16 pt groß (Kartentexte 8,9 pt, Kartentitel
   10,8 pt, Zeilen 12,6 pt) – unter der iOS-Lesbarkeit und ohne Reserve für Dynamic Type.
3. **Touchflächen.** Die Timeline-Zeilen der Routinen-Referenz sind 28,6 pt hoch, das Segment 32 pt – unter 44 pt.
4. **Auflösung.** Konsequenz aus 1–3: *Breiten, Ränder, Radien, Positionen und Bildkomposition exakt nach Referenz;
   Schrift und Höhen mit einem gemeinsamen Faktor ≈ 1,2* (Phase 1b). Der Faktor wird fast vollständig von der
   zusätzlichen Gerätehöhe aufgenommen: Home passt weiterhin **ohne Scrollen** auf einen 402 × 874-Bildschirm
   (Inhalt Referenz 521 pt × 1,2 ≈ 625 pt bei ≈ 680 pt verfügbarem Raum zwischen Statusleiste und Tab-Bar).

## 1. Design-Spezifikation Home (402 pt Breite)

### Hintergrund
- Foto-Asset (fehlt, s. §3) über die oberen ≈ 52 % (Referenz: Bild bis y ≈ 370 pt, darunter verlaufend).
- Komposition: Hauptgipfel x ≈ 57 %, y ≈ 15 %; Sonne x ≈ 80 %, y ≈ 15 %; Nebelband y ≈ 18–22 %; dunkler Nadelwald
  rechts; Himmel oben links dunkel petrol.
- Übergang in den Seitengrund: Petrol **#042226 → #06262C** (gemessen, L 26–32) – nicht das App-Token `#070C0A`.

### Header
| Element | Referenz | Spezifikation |
|---|---|---|
| Wortmarke „F O C U S“ | x 26 pt, Mitte y 50 pt, ≈ 52 pt breit | 13 pt regular, Sperrung 7; Abstand zum Safe-Area-Rand 8 pt |
| Mintlinie | x 87–160 pt, 2 pt, Verlauf nach rechts auslaufend | 73 × 2 pt, `accentBright` → transparent |
| Profilbutton | Ø 29 pt, rechts 18 pt, Glas mit feiner Kontur | Ø 42 pt sichtbar (Faktor 1,2 + Touch 44 pt) |
| „Guten Morgen, / Maurice“ | 2 Zeilen, x 26 pt, ≈ 25,5 pt regular | 31 pt regular, Zeilenabstand −2; Name aus Profil (fehlt, §6) |

### Tagesfokus (Hero)
| Maß | Referenz | Spezifikation |
|---|---|---|
| Rahmen | x 17–384 pt (Breite 367), Höhe 89 pt | Breite 367 (Ränder 17 pt), Höhe ≈ 108 pt |
| Radius | ≈ 11 pt | 12 pt |
| Gehirn | 76 × 64 pt, links 19 pt | 84 pt |
| Trennlinie | x 127 pt, ≈ 70 % der Kartenhöhe | 0,75 pt, Weiß 14 % |
| Eyebrow „DEIN TAGESFOKUS“ | x 145 pt, stark gesperrt | 11,5 pt regular, Sperrung 2,2, Mint 90 % |
| Titel | 15,8 pt semibold, 2 Zeilen | 20 pt semibold (echter Drill-Name; Wortbreitenprüfung) |
| Meta „◷ ≈ 4 Min · Neuro Training“ | 12,6 pt | 14 pt regular (echte Dauer) |
| Play-Button | Ø 31 pt, rechts 17 pt | Ø 42 pt, Touch 44 pt |
| Karussell-Punkte | vorhanden | **entfallen** (freigegeben) |

### Drei Bereichskarten
| Maß | Referenz | Spezifikation |
|---|---|---|
| Breiten | 118 / 116 / 117 pt, Abstand 8 pt | gleich (je ⅓ von 367 − 2 × 8) |
| Höhe | 94 pt | ≈ 112 pt |
| Radius | ≈ 9 pt | 10 pt |
| Icon | 26 pt Line-Art, oben links, Innenabstand 14 pt | 25 pt ultraLight (SF „brain“, „lungs“, „square.3.layers.3d“) |
| Titel | 10,8 pt semibold, **einzeilig** + Chevron rechts daneben | 13 pt semibold; „Neuro Training“/„Breathwork“ einzeilig nur mit Chevron in der Icon-Zeile (s. §6 A4) |
| Untertitel | 8,9 pt, 2 Zeilen | 11,5 pt, 2 Zeilen; Trennpunkt bleibt am Wort davor |
| Fortschrittsbalken | grün/blau/gold, 2 pt | **nur mit echter Bedeutung** – Vorschlag §6 A3 |
| Akzent | Protocols mit warmem Goldschimmer unten | Bereichsakzent 8 % aus der unteren Ecke |

### Deine Routine (kompakt)
| Maß | Referenz | Spezifikation |
|---|---|---|
| Rahmen | Breite 367 pt, Höhe 49 pt, Radius ≈ 11 pt | Höhe ≈ 60 pt, Radius 12 |
| Häkchen-Kreis | Ø 26 pt, links 14 pt | Ø 34 pt |
| Titel / Unterzeile | 12,4 / 10 pt | 16 medium / 14 regular |
| Schrittlinie | 4 Knoten Ø 12 pt über 147 pt, Text „2 von 4 erledigt“ darüber | 4 Knoten Ø 16 pt; bei > 4 Schritten: die nächsten 4 + „+6“ |
| Chevron | rechts | rechts |

### Deine Performance → „Deine Woche“ (Abweichung, §6 A1)
| Maß | Referenz | Spezifikation |
|---|---|---|
| Abschnittstitel | Balkensymbol + „Deine Performance“ 14,1 pt; rechts „Diese Woche ⌄“ | 18 pt medium „Deine Woche“; Zeitraum-Menü erst mit echter Auswahl |
| Karte | Höhe 108 pt, vertikale Trennlinie bei 50 % | Höhe ≈ 130 pt, Trennlinie bleibt |
| links | Radar mit 5 Achsen | **kein Radar** – Vorschlag: Aktivitätsring (Neuro / Breathwork / Routinen-Anteil der Minuten) |
| rechts | 4 Balken mit Scores 82/76/68/80 | echte Werte: Neuro-Minuten, Breathwork-Minuten, Sessions, Trainingstage (`WeekActivity`) |

### Tab-Bar (Etappe 6)
| Maß | Referenz | Spezifikation |
|---|---|---|
| Rahmen | 391 × 64 pt, seitlich 5 pt, schwebend, Enden voll gerundet | gleich; Unterkante über Home-Indikator (Safe Area) |
| Aktiv | Pille 58 × 50 pt, Mintverlauf, helle Oberkante | gleich, ohne dauerhaften Glow |
| Icons / Labels | 24 pt Line-Art, Labels 9,5 pt | 24 pt, Labels 11 pt (Faktor; Large-Content-Viewer bleibt) |
| Labels | Home · Neuro · Breathwork · Protocols · **Progress** | Deutsch: „Fortschritt“; Struktur siehe §6 A6 |

## 2. Design-Spezifikation Routinen (402 pt Breite)

| Element | Referenz | Spezifikation |
|---|---|---|
| Hintergrund | dunkler Dämmerungshimmel, warmes Licht rechts oben (y ≈ 130 pt), grüne Tiefe unten | Foto-Asset (fehlt) |
| Zurück-Pfeil | x 22–31 pt, y 48 pt | System-Zurück, 44-pt-Fläche |
| Titel „Routinen“ | zentriert, 16,3 pt medium | 20 pt medium |
| Segment | x 24–377 pt, Höhe 32 pt, aktiv links 176 pt, Mintkontur | Höhe 44 pt (Touch), Proportion gleich |
| „Aktive Routine“ | x 23 pt, 16,1 pt medium | 19 pt medium |
| Cover-Karte | 367 × 98 pt, Radius ≈ 11 pt, Foto rechts mit Sonne bei x ≈ 70 % | 367 × ≈ 118 pt, Foto-Asset, Text-Seite links abgedunkelt |
| Eyebrow / Titel / Meta | 9,5 gesperrt Mint / 21,3 medium / 12,3 | 11,5 / 26 medium / 15 |
| „•••“ und Play | Ø 28 / Ø 29 pt rechts übereinander | Ø 38 / Ø 40 pt, Touch 44 |
| Timeline-Panel | 367 × 299 pt, 10 Zeilen à 28,6 pt | Zeilen **44 pt** → Panel 440 pt, Seite scrollt (§6 A5) |
| Zeile | Knoten Ø 16 pt bei x 41 pt · Icon 19 pt bei x 81 pt · Titel bei x 109 pt, 12,6 pt · Dauer rechtsbündig · Chevron | Knoten Ø 22 · Icon 20 · Titel 16 regular · Dauer 15 · Chevron 13 |
| Verbindungslinie | durchgehend, dezent | 1,25 pt, Weiß 16 %; erledigt: Mint |
| Trennlinien | ab Icon-Spalte | 0,75 pt, Weiß 8 % |
| Tab-Bar | sichtbar, „Home“ aktiv | heute auf Unterseiten ausgeblendet (§6 A6) |

## 3. Assets: Bedarf, Bestand, Lücken

| # | Asset | Status | Anforderung |
|---|---|---|---|
| 1 | Home-Berglandschaft | **fehlt** | Foto, ≥ 1320 × 1500 px, sRGB; Komposition wie §1 (Gipfel 57 %/15 %, Sonne 80 %/15 %, Nebel, Wald rechts); untere 30 % dunkel auslaufend; kein Text/UI |
| 2 | Routinen-Dämmerungshimmel | **fehlt** | ≥ 1320 × 2868 px; ohne Berge/Wald; warmes Licht rechts oben, sonst sehr dunkel petrol/grün |
| 3 | Morning-Cover | **fehlt** | Sonnenaufgang über Wolkenmeer, ≥ 1600 × 520 px (Karte 367 × 118 pt @3x = 1101 × 354), Sonne bei x ≈ 70 %, linke Hälfte ruhig/dunkel für Text |
| 4 | Evening-Cover | **fehlt** | Sonnenuntergang, dunkler Abendhimmel, gleiche Maße und Bildsprache wie 3 |
| 5 | Gehirn im Tagesfokus | vorhanden (A1 `neuro-home-hero.png`, 720 × 720) – **Stil weicht ab** | Referenz: leuchtendes Netz-/Polygon-Gehirn, türkis mit warmgoldenen Lichtpunkten rechts. A1 ist anatomisch-faserig. Entscheidung: A1 behalten oder neues Asset |
| 6 | Icon „Ernährung“ (Apfel) | fehlt in SF Symbols | eigene Line-Art in `FocusSymbols.xcassets` (wie bisherige Signatur-Icons) |
| – | übrige Icons | vorhanden (SF Symbols) | sun.max, wind, eye, figure.run, scope, doc.text, book, snowflake, calendar, brain, lungs, square.3.layers.3d, person, ellipsis, play.fill |
| – | Referenz-Screenshots | vorhanden | nur Vergleich, nie als Hintergrund |
| – | `home-mountains.png`, Breathwork-Fotos | vorhanden, **ungeeignet/ausgeschlossen** | – |

**Folge (gemäß Vorgabe):** Etappe 2 (Home-Hintergrund) und Etappe 4 (Routinen-Hintergrund, Cover) können technisch
vorbereitet, aber nicht final abgenommen werden, solange Assets 1–4 fehlen.

## 4. Gegenüberstellung bisherige UI ↔ Referenz

| Bereich | Heute (produktiv) | Referenz |
|---|---|---|
| Hintergrund | einfarbig #070C0A | Foto + Petrol-Verlauf |
| Header | Datum + „Guten Morgen.“ (bold, ohne Name) + Profil | Wortmarke + Linie, 2-zeilige Begrüßung mit Name, Glas-Profilbutton |
| Wochenleiste | vorhanden | entfällt |
| Tagesfokus | großer Hero (Gehirn rechts, Text links, Start-Kapsel) | kompakte Glaskarte (Gehirn links, Trennlinie, Play-Kreis rechts) |
| „Dein Training“-Liste | 3 Drills | entfällt → drei Bereichskarten |
| Routine | – | kompakte Karte |
| Aktivität | Wochenkarte (Balken je Tag) | „Deine Performance“ (Radar + Balken) |
| Material | deckende dunkle Karten | transparentes Glas (Phase 1b: B Balanced, gemessen +26/+16 vs. Referenz +20…28/+13) |
| Radien | 22–26 pt | 9–12 pt |
| Tab-Bar | flach am Rand, 5 Tabs inkl. Profil, aktiver Punkt | schwebende Glas-Kapsel, aktive Mint-Pille, Protocols statt Profil |
| Routinen-Screen | – | vollständig neu |

## 5. Implementierungsplan

Jede Etappe: Simulator-Screenshot iPhone 18 Pro (402 pt, Standardschrift) **neben und überblendet** mit der auf
1206 px skalierten Referenz, Abweichungsliste, Korrektur, dann 17e und große Schrift; Tests, Debug-/Release-Build; Freigabe.

| Etappe | Inhalt | Dateien | Voraussetzung |
|---|---|---|---|
| 2 | Home-Hintergrund (Asset-Slot + Petrol-Verlauf), Header, Tagesfokus an `InstructionGate`/QuickStart | neue `Screens/Home/…`, `HomeView.swift` (Hook bleibt lokal, Commit per gefiltertem Patch) | Asset 1 für die Abnahme; Entscheidung Name (§6 A2) |
| 3 | Bereichskarten, Routine-Karte (Empty State ohne Daten), „Deine Woche“ | Home-Komponenten, `WeekActivity` lesend | **Freigabe A1/A3 vor Umsetzung** |
| 4 | Routinen-Hintergrund, Segment, aktive Routine (DEBUG-Preview-Daten) | `FocusUI/Routines/…`, DEBUG-Route | Assets 2–4; Routinen-Datenmodell ist eigene Phase |
| 5 | Timeline (beliebig viele Schritte, VoiceOver, Dynamic Type) | `Routines/…` | A5 |
| 6 | Tab-Bar visuell; Struktur nur nach separater Freigabe | `FocusTabBar`, `AppTab`, `RootView` | A6 |
| 7 | Accessibility, Regression, Endabnahme | Tests | – |

## 6. Technische Risiken und funktionale Abweichungen (Entscheidungen)

- **A1 Performance-Karte:** Kein Radar ohne valide Messwerte. Vorschlag: links Aktivitätsring (Minutenanteile), rechts
  vier echte Werte; Titel „Deine Woche“. Wird vor der Umsetzung als Vorschau vorgelegt.
- **A2 Name „Maurice“:** wird nirgends gespeichert. Braucht ein optionales Namensfeld (eigener Speicherort, keine
  Änderung an `profile.json`) + Eingabe im Profil. Bis dahin „Guten Morgen“ ohne Name.
- **A3 Fortschrittsbalken der Bereichskarten:** keine Größe mit echter Bedeutung „von 100 %“. Vorschlag: statt Balken eine
  Akzentzeile mit echtem Wert („3 Sessions diese Woche“) – oder Balken nur, wenn ein Wochenziel existiert.
- **A4 Kartentitel:** Referenztitel einzeilig mit Chevron daneben ist bei lesbarer Größe nicht möglich
  („Performance“ 13 pt = 81 pt bei 91 pt Innenbreite). Chevron in der Icon-Zeile (dokumentierte Abweichung).
- **A5 Timeline-Zeilen:** 28,6 pt → 44 pt (Touch); 10 Zeilen passen nicht mehr auf einen Bildschirm, die Seite scrollt.
- **A6 Navigation:** Die Referenz zeigt die Tab-Bar auch auf der Routinen-Unterseite; heute erscheint sie nur auf
  Tab-Wurzeln. Protocols statt Profil verdrängt den Profil-Tab (Profil dann nur über Home-Header). Beides separate Freigabe.
- **A7 Tagesfokus-Inhalt:** echte Drills dauern 30–60 s, nicht „≈ 4 Min“; Titel echter Drill-Name.
- **A8 Routine-Daten:** existieren nicht; produktiv zeigt die Karte bis zur Routinen-Phase den Empty State. Die
  Referenzansicht nur als gekennzeichnete DEBUG-Preview.
- **A9 Seitengrund Petrol:** Änderung nur für Home/Routinen (eigenes Token), nicht global – sonst ändern sich alle Screens.
- **A10 Glas über Fotos:** Unschärfe kostet Renderzeit (≈ 8 Glasflächen gleichzeitig); auf dem Gerät messen. Lesbarkeit
  über hellen Bildstellen erst mit den echten Assets prüfbar.
- **A11 17e (390 × 844 pt):** 12 pt schmaler, 30 pt niedriger – Home kann knapp scrollen; Karten-Fallbacks bleiben.
- **A12 Commit-Hygiene:** `HomeView.swift` enthält den lokalen V9-Hook; Commits nur per gefiltertem Patch.
- Unverändert bleiben: Neuro Library 2.0, LEARN/REMEMBER/TRAIN, Breathwork, Engines, Persistenz, Sicherheitslogik.

## 7. Etappe 2 – isolierte Vorschau (01.11.2026)

Neu (nicht in Home/Navigation eingebunden): `Sources/FocusCore/Product/HomeGreeting.swift` (Begrüßung mit optionalem
Namen, echte Dauer), `Sources/FocusUI/HomeFinal/HomeFinalComponents.swift` (Maße, Hintergrund-Slot mit Lesbarkeits-
schicht, Gerüst, Header, Tagesfokus), `HomeFinal/HomeFinalPreview.swift` (DEBUG, `FOCUS_QC_PATH=glass:stage2`),
`Tests/FocusCoreTests/HomeFinalTests.swift`. Tokens `homePageTop/Bottom` (nur Home/Routinen), Kontur-Abstimmung in
`CalmGlass.swift`.

Gemessen im Simulator (iPhone 18 Pro, Standardschrift) gegen die Referenz (pt, Oberkante):

| Element | Referenz | Vorschau | Δ | Ursache |
|---|---|---|---|---|
| Uhrzeit | 12 | 26 | +14 | echte Statusleiste / Dynamic Island (nicht änderbar) |
| Wortmarke | 47 | 63 | +16 | folgt der Statusleiste |
| Begrüßung Zeile 1 / 2 | 74 / 97 | 98 / 127 | +24 / +30 | Statusleiste + Faktor 1,2 (Zeilenabstand angeglichen: 0,94 em) |
| Tagesfokus Ober-/Unterkante | 157 / 246 | 196 / 299 | +39 / +53 | Statusleiste + Faktor 1,2; Höhe 103 statt 89 |

Lesbarkeit über Foto (WCAG, weiße Begrüßung gegen Hintergrund): Referenz 5,8 : 1 (Mittel) / 3,2 : 1 (hellste 10 %);
nicht freigegebenes Kandidatenfoto `home-landscape-sunrise.jpg` trotz Lesbarkeitsschicht 2,4 : 1 / 1,8 : 1 →
**Asset-Anforderung:** Himmel hinter Statusleiste und Begrüßung so dunkel wie in der Referenz (Kontrast ≥ 4,5 : 1).

## 8. Etappe 3 – Konzept (01.11.2026, noch nicht umgesetzt)

DEBUG-Konzeptseite `FOCUS_QC_PATH=glass:stage3` (`HomeFinal/HomeFinalStage3Concept.swift`): statische, gekennzeichnete
Beispielwerte, kein Datenzugriff, nichts verdrahtet.

### Datenprüfung Fortschrittsanzeigen

| Karte | gewünschte Metrik | heute vorhanden | fehlt |
|---|---|---|---|
| Neuro Training | abgeschlossene Sessions / optionales Wochenziel | Sessions der Woche: ja (`SessionRecord.phase == .completed`, Kalenderwoche wie `WeekActivity`; Bereichstrennung über `BreathworkActivity.isBreathwork`, reine Berechnung, kein neues Modell) | **Wochenziel** (neue optionale Einstellung + Eingabe) |
| Breathwork | dito | ja (dito) | **Wochenziel** |
| Performance Protocols | erledigte / geplante Aktivitäten | nein | **Protokolle, Planung, Abschlüsse** (eigene Funktion) |

Ohne Ziel: kein Balken, stattdessen der echte Wert („3 Sessions diese Woche“). Protocols: „Vorschau“, keine Anzeige.
Hinweis: Ein Wochenziel weicht von der V7.4-Regel „kein Ziel, keine Prozente“ ab – nur optional, vom Nutzer gesetzt,
ohne Druck-/Streak-Texte (CLAUDE.md).

### Deine Woche – Varianten (alle Werte aus `WeekActivity`, vorhanden)

| | Variante 1 · Aktivitätsring | Variante 2 · Wochenrad |
|---|---|---|
| links | Ring: Minutenanteil Neuro (Sage) / Breathwork (Blau), Summe in der Mitte | 7 radiale Balken Mo–So, Länge = Minuten des Tages relativ zum längsten Tag |
| rechts | Neuro-Minuten, Breathwork-Minuten (Balken = Anteil an der Woche), Abgeschlossen x / begonnen, Trainingstage x / 7 | Gesamtzeit, Sessions, Trainingstage x / 7 (Balken), Ø Minuten je Trainingstag |
| Quelle | `neuroSeconds`, `breathworkSeconds`, `completedSessions`, `completedSessions + notCompletedSessions`, `trainingDays` | `activeSeconds`, `days[].activeSeconds`, `completedSessions`, `trainingDays` |

Balken nur dort, wo ein echtes „von“ existiert. Offene Punkte für die Umsetzung: große Schrift (Beschriftung über den
Balken, Ring-Text skalieren), leere Woche (eigener Zustand ohne Ring/Balken), Routinen-Abschlüsse erst mit Routinen-Phase.

### Routine-Karte

Zustände: ohne Routine (heute produktiv: ruhiger Hinweis, kein Button ins Leere), 4 Schritte, lange Routine (höchstens
4 Knoten, Fenster um den nächsten offenen Schritt, Rest als „+N“).

## 9. Vollständige Home-Vorschau (01.11.2026)

DEBUG `FOCUS_QC_PATH=glass:final`, `FOCUS_QC_HOME_IMAGE=<DesignReferences/FOCUS_HOME_BACKGROUND_A.webp>`
(`HomeFinal/HomeReferencePreview.swift`, Glas: `HomeFinal/LiquidGlass.swift`). Hintergrund A gewählt (wärmer beleuchteter
Nebel wie in der Referenz); B per Pfad umschaltbar. Beide 941 × 1672 px – für @3x wäre ≥ 1206 px Breite schärfer.
Kontrast weißer Text: Wortmarke 8,8 : 1, Begrüßung 4,9 : 1 (Referenz 9,2 / 4,2 : 1).

Calm Liquid Glass: kein graues Systemmaterial. Jede Karte zeigt eine einmal vorberechnete, weichgezeichnete Kopie des
Fotos genau an ihrer Position, darüber eine dunkelgrüne Tönung (Hero 42 %, Karte 36 %, Tab-Bar 62 %), oben ein leichter
Glanz, unten eingefangenes Licht, eine 0,75-pt-Kontur (oben/unten 30 %, Seiten 14 %). Reduce Transparency: deckend;
Increase Contrast: Tönung 86 %, Kontur 45 %.

Korrigierte Abweichungen (Runde 1 → 2): (1) Landschaft zu hoch – Foto 1,12-fach gezoomt, Horizont unter der Begrüßung;
(2) Bereichskarten ≈ 50 % zu hoch – kompakter; (3) Wochenwerte umgebrochen – einzeilig; (4) Leerraum über der Tab-Bar –
Abstände verteilt; (5) Gehirn zu klein – 92 pt. Danach: 17e Routine-Karte einzeilig (kürzere Verbinder), Tab-Bar-Labels
ab xLarge begrenzt.

Bleibende, dokumentierte Abweichungen: Statusleiste ≈ 20 pt höher (Gerät); Schrift ≈ 1,15 × Referenz (Lesbarkeit, min. 11 pt);
Neuro-Untertitel dreizeilig (Referenz zweizeilig bei 8,9 pt); Chevron der Bereichskarten in der Icon-Zeile; Akzentstriche
statt Fortschrittsbalken (keine echten Ziele); Wochennetz zeigt Minuten je Wochentag statt Scores; Gerät ≈ 160 pt höher –
freier Raum über der Tab-Bar; Tab „Protocols“ abgeblendet (nicht verfügbar); SF-Symbol „brain“ statt Referenz-Icon;
anatomisches Gehirn (freigegeben) statt Netz-Gehirn.

## 10. Home-Vorschau – Korrekturrunde 2 (01.11.2026)

- Bildgrading beim Laden (`LiquidGlassBackdrop.Grading`): Sättigung 0,72; Himmel oben abgedunkelt (55 % → 0 bis 26 %
  Bildhöhe); zusätzliche Abdunklung links hinter der Begrüßung (62 % → 0 bis 62 % Breite, unten bis 30 % Bildhöhe);
  Landschaft gleitet ab 19 % → 40 % Bildhöhe in Petrol #042227 (94 %). Die Glas-Kopie entsteht aus dem gegradeten Bild
  (Unschärfe σ 10, Sättigung 0,7) – keine bräunliche Trübung mehr hinter dem Tagesfokus.
- Glas: Tönung #0F302B (Hero 50 %, Karte 40 %, Control 45 %, Bar 58 %) + weißer Schleier 3–5,5 %, Kontur 0,6 pt
  (oben 24 %, Seiten 10 %, unten 20 %), Glanz 4 %/3 %.
- Kontrast weiß: Wortmarke 8,9 : 1, „Guten Morgen,“ 6,1 : 1, „Maurice“ 4,1 : 1 (große Schrift, Anforderung 3 : 1;
  Referenz 10 / 6,0 / 7,4 : 1).
- Höhen (pt, Referenz → Vorschau): Tagesfokus 89 → 90, Bereichskarten 94 → ≈ 115, Routine 49 → 46, Woche 107 → ≈ 162
  (größeres Diagramm, nutzt die zusätzliche Gerätehöhe), Tab-Bar 64 → 58.

## 11. Home-Vorschau – letzte Korrekturen (02.11.2026)

- Bereichskarten gemessen 109 pt (Ziel 105–110), alle drei gleich hoch; Texte vollständig, Neuro dreizeilig.
  Wortbreitenprüfung: passt ein Wort nicht in seine Karte (größere Schrift, 17e), werden die Karten gestapelt – kein Wort
  wird getrennt.
- Tagesfokus-Glas transparenter (Tönung 42 %, Schleier 3 %); Kontrast Titel 6,8 : 1, Dauer 7,0 : 1.
- „Deine Woche“ (Richtung freigegeben) – Definitionen für die spätere Produktion (aktuelle Kalenderwoche, nur
  abgeschlossene Sessions): Wochenrad = abgeschlossene Trainingsminuten je Wochentag (relativ zum längsten Tag);
  Neuro / Breathwork = abgeschlossene Minuten, Balken = Anteil an den abgeschlossenen Minuten der Woche; Sessions =
  Anzahl abgeschlossener Sessions, **ohne Balken** (keine Bezugsgröße); Trainingstage = Tage mit ≥ 1 abgeschlossener
  Session, Balken = von 7. Hinweis: `WeekActivity` zählt heute Zeit aller Sessions (auch vorzeitig beendete) und
  Trainingstage nach Trainingszeit – für die Produktion ist eine eigene, reine Berechnung nach diesen Definitionen nötig
  (kein neues Datenmodell). Große Schrift: Diagramm über den Werten, ab AX Beschriftung über dem Balken;
  Diagrammbeschriftung bis xxLarge, VoiceOver liest jeden Tag mit Minuten.

## 12. Etappe 3 – Drei Hauptkarten (02.11.2026)

Eigene Glasebene `.tile` im bestehenden LiquidGlass-System (Tönung 33 %, Schleier 4,5 %, weicher Lichtfang oben links,
Reflex an der Unterkante); Tagesfokus- und Routine-Karte unverändert. Radius 13, Breiten wie Referenz (⅓, Abstand 8).
Ein System für alle drei Karten: Icon-Box 26 × 20 (SF Symbols „brain“, „lungs“, „square.3.layers.3d“, Strichstärke thin),
Titel 12 pt semibold (Sperrung −0,3), Beschreibung 10,5 pt, Akzentspur 3 pt (Segment 36 %, dekorativ, VoiceOver
ausgeblendet). Neuro-Beschreibung ohne „Emotionen“. Chevron neben dem Titel wie in der Referenz, solange
„Neuro Training“ einzeilig daneben passt (18 Pro, 16 Pro); sonst in der Icon-Zeile (17e). Protocols: „Vorschau“ statt
Chevron, kein Button-Trait, VoiceOver „Vorschau, noch nicht verfügbar“. Höhe 109 pt (Referenz 93): die Protocols-Karte
braucht zwei Titel- und zwei Beschreibungszeilen; kleiner nur mit Schrift unter 12 / 10,5 pt.

## 13. Hauptkarten nach Originalreferenz (02.11.2026)

Referenzraster gemessen (pt ab Kartenoberkante, 402 pt): Icon 8–30, Titel ab 37 (zweizeilig ab 32, enger Durchschuss),
Beschreibung darunter, Balken unten bündig 80–84, Karte 93; Text, Icon und Balken auf einer Einrückung (15); Chevron
neben dem Titel. Glas Referenz innen #1B3438 (L 42–47), heller als die Seite; oben L 62, unten L 55.
Umsetzung: `.tile` bläulich (Tönung #2B4246, 50 %, Schleier 2 %, Licht oben 7 %, unten 5 %) → innen L 46–49.
Eigene Line-Icons (`RefLineIcon`: Gehirn frontal mit zwei Hälften, Lunge mit Luftröhre/Bronchien, drei Ebenen; ein
Strich 1,15 pt). Titel 11 pt semibold (Referenz 10,8), Beschreibung 10 pt (8,9), Zeilenabstand ≈ 1,0 em. Balken:
hellere Spur, leuchtendes Segment 40 % (auf allen Karten gleich, dekorativ), 3,5 pt, unten bündig. Höhe ≈ 101 pt.
Protocols: Chevron gedimmt, „Vorschau“ in der Icon-Zeile, kein Button-Trait.

## 14. Routinen – technische Umsetzung (02.11.2026, Design freigegeben)

- `Sources/FocusUI/HomeFinal/RoutinesView.swift`: die freigegebene Seite (Final Polish) als reguläre View, Route
  `AppRoute.routines`, Einstieg über die Routine-Karte auf Home (Button, Optik unverändert). Zurück schließt die Seite;
  die schwebende Tab-Bar ist an `router.selectedTab` gebunden.
- Bilder im Bundle: `routinen-background.jpg`, `routinen-cover-morning.jpg`, `routinen-cover-evening.jpg` (aus
  DesignReferences/FOCUS_ROUTINEN_BACKGROUND.png, FOCUS_COVER_MORNING.png, FOCUS_COVER_EVENING.png; JPEG 90).
- Glas: eigene Ebene `.panel` (Timeline, grün-petrol), Segment-Spur `.tile`; Home unverändert.
- Platzhalter: Beispieldaten (gekennzeichnet), Play- und Menü-Button nur Darstellung (nicht antippbar, VoiceOver
  „noch nicht verfügbar“), Schritte nicht antippbar (ab xxLarge 44-pt-Zeilen, bereit für später), Discover „Bald
  verfügbar“, Evening-Cover nur per DEBUG-Schalter. Offen: Routinen-Datenmodell, Erstellung/Bearbeitung, Auswahl
  einzelner Schritte, Session-Steuerung, Verknüpfung mit abgeschlossenen Sessions.
- DEBUG: `FOCUS_QC_PATH=routines` (Seite), `FOCUS_QC_ROUTINES_DIR`, `FOCUS_QC_ROUTINE=evening`.
