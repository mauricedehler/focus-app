# FOCUS V5 – Phase A: Referenzanalyse und Umsetzungsplan

Stand 26.10.2026 · **nur Analyse, kein App-Code geändert.**
Grundlage: Nutzer-Brief „FOCUS V5 — Premium Neuroscience Design Implementation", Referenzbild
(`reference/focus-v5-chatgpt-referenz.webp`, identisch mit dem im Chat geteilten Bild), IST-Screenshots
`screenshots/current/`, Quellcode `Sources/FocusUI`, bestehendes Konzept [`FOCUS_V5.md`](FOCUS_V5.md).

> **Vorbedingung offen:** Die im Brief als verbindlich genannte Datei `Drafts/design-reference-v5.png` existiert
> nicht. In `Drafts/` liegt nur `design-reference.png` (23.10., ältere V4-Referenz mit drei Screens). Das V5-Bild
> liegt als `docs/design/reference/focus-v5-chatgpt-referenz.webp` vor. Vor Phase B muss die Referenz unter dem
> verbindlichen Pfad liegen (Kopie/Konvertierung) oder der Pfad im Brief angepasst werden.

---

## 1. Analyse der Referenz – Screen für Screen

### 1.1 Markenblock (links oben)
- App-Icon: fotorealistisches Gehirn, dunkelgrün-graphit, mintgrünes Randlicht, **goldene Leuchtpunkte** entlang
  von Bahnen; quadratisch mit großem Radius, sehr dunkler Grund.
- Wortmarke `F O C U S` – Light/Thin, extremes Tracking (~0,6 em), Off-White. Unterzeile `NEUROATHLETICS`
  (Micro, Tracking ~0,4 em, gedämpft). Claim zweizeilig, Versalien, Tracking.
- Wirkung: Luxus über **Leere + Tracking + ein einziges Lichtobjekt**.

### 1.2 Home („Good Morning, Maurice")
- Header: zweizeilige Begrüßung (Zeile 1 gedämpft, klein; Zeile 2 Name, Medium ~20 pt). Rechts zwei kleine runde
  Icon-Buttons (Kalender, Avatar). Kein großer Titel.
- Wochenstreifen: 7 Tage, aktueller Tag als gefüllte grüne Kapsel. **Streak-Optik** (siehe §4).
- Hero-Karte „Focus Readiness 78/100": Zahl Display Light ~44 pt, Einheit klein gedämpft, Delta winzig.
  **Bild füllt die rechte Kartenhälfte** (Kopfprofil + Gehirn), blendet weich in die Kartenfläche aus; darunter eine
  dünne, leicht leuchtende Linie (Kurve). Karte ≈ 45 % Bildschirmbreite hoch, Radius ~22.
- „Today's Plan": eine Karte mit drei Zeilen (runder Icon-Badge mit hellem Grund, Titel 15 pt, Untertitel
  „8 min · Focus Drill" 12 pt gedämpft, Chevron). Zeilen ohne Trenner-Lärm.
- Tab-Bar: 5 Tabs, kleine Icons (~20 pt), Label 10 pt, aktiv mint, inaktiv grau; kein Hintergrundkasten.
- Gesamtmaßstab: **kleiner und dichter als unsere App** – drei Inhaltsblöcke auf einem Screen.

### 1.3 Sustained Attention (Training läuft)
- Fortschrittslinie oben (dünn, mint), Titel 20 pt zentriert, Untertitel klein.
- Stimulus: heller cremeweißer Punkt in konzentrischen, sehr dunklen Ringen mit feinem Fadenkreuz.
- Instruktion zentriert 13 pt, Antwort-Fläche als Kapsel unten.
- **Für uns: EXECUTE – tabu.** Nur als Stimmungsreferenz für Vorbereitungs-/Ready-Screens.

### 1.4 Your Brain („Performance & Development")
- Linksbündiger Titel 22–24 pt Semibold + Untertitel. Segment 7D/30D/3M/1Y als Kapseln.
- Großes Gehirn-Render (3/4-Ansicht) zentral, ~40 % Höhe.
- 7 Fähigkeitszeilen: Icon, Label 11 pt, dünner Balken, Wert rechts. **Erfundene Scores.**

### 1.5 Breathwork (Box Breathing)
- Vollflächiges, entsättigtes Naturfoto (Bergsee, Dunst), Verlauf nach unten.
- Großer Ring (dünn, mint, Fortschritts-Bogen), „Inhale / 4s" im Ring, „Round 2 of 5" als Kapsel.
- Drei runde Bedienelemente unten. **Feature existiert nicht.**

### 1.6 Your Progress (Skills)
- Linksbündiger Titel, Text-Tabs (Overview/Skills/Sessions/Insights) mit Unterstrich.
- Hexagon-Radar mit 6 Achsen, dünnes Gitter, gefülltes Polygon. Darunter Karte „Skill Development +14 %".
- **Erfundene Werte.**

### 1.7 Visual Style / Design System (Tafeln)
- Palette: Dunkelgrün, Champagner-Gold, Graphit, Off-White.
- Typo: SF Pro Display. Elemente: Ring-Badge, Linien-Chart, Gehirn-Kachel, Fortschrittspille,
  **cremefarbener Primär-Button** (Kapsel, dunkler Text, Satzschreibung).

### 1.8 Additional Screens
- **Library:** Titel links + zwei Icon-Buttons, Filter-Kapseln, Zeilenkarten mit **64-pt-Bildkachel**
  (Gehirn-Render, jeweils anderer Ausschnitt/Lichtpunkte), Titel 15 pt, Kategorie + Dauer 12 pt, Chevron.
  Vier Drills pro Screen.
- **Session Complete:** Ring mit Haken (dünn, mint), Titel 20 pt, „Great work!", Ergebnis-Karte mit drei Zeilen
  (Icon, Label klein, Wert 15 pt, Delta rechts in Grün), **mint-Verlaufs-Button „Continue"** in Satzschreibung.
- **Focus Mode 25:00:** Naturfoto, Timer Display Light ~48 pt, runder weißer Play-Button. **Feature existiert nicht.**

### 1.9 Querschnitt – was die Referenz „premium" macht
| Merkmal | Referenz | Wirkung |
|---|---|---|
| Bildsprache | fotorealistische, beleuchtete Renders, die **in Karten hineinlaufen** | Tiefe, Hochwertigkeit – der größte Einzelfaktor |
| Typo-Maßstab | klein und leise (Titel 20–24, Karten 15, Labels 11–12), Zahlen Light | ruhig, erwachsen |
| Schreibweise | fast alles Satzschreibung; Versalien+Tracking nur in der Wortmarke | modern statt „Technik-Dashboard" |
| Dichte | 3–4 Blöcke pro Screen, Zeilen statt Großkarten | Übersicht, weniger Scrollen |
| Material | sehr dunkle Karten, feiner Verlauf, 1-px-Hairline, keine Schatten | Präzision |
| Licht | **ein** Lichtobjekt pro Screen (Gehirn, Ring, Naturbild) | Fokus der Komposition |
| Buttons | Kapsel, Satzschreibung, mint-Verlauf oder Creme | weich, hochwertig |
| Navigation | dünne Tab-Bar ohne Kasten | Inhalt dominiert |

---

## 2. Vergleich IST ↔ Referenz

| Screen | Aktueller Stand | Referenz | Geplante Verbesserung |
|---|---|---|---|
| **Home** | Wortmarke `<◉> FOCUS` getrackt, Datum, „Guten Tag." 34 pt Bold, Fixations-Linienkunst rechts oben; Hero „HEUTE IM FOKUS" (Versalien, grün, Tracking) mit Linienkunst, Titel ~30 pt, Chips, Button „TRAINING STARTEN" in Versalien; Aktivitätskarte mit 18 min 15 s | Kleiner Zwei-Zeilen-Header, Hero mit randlos einlaufendem Gehirn-Render, Light-Zahl, Plan-Liste mit drei Zeilen | Header verkleinern (Begrüßung + Datum, kein Name, da keiner gespeichert); Hero: Bildfläche rechts (Asset A1) mit Ausblendung, Titel 24 pt, Button Satzschreibung grün; Eyebrow ohne Versalien-Grün; Dichte erhöhen, damit Aktivität im ersten Screen sichtbar ist |
| **Training (Bibliothek)** | 6 große Karten mit Linienkunst-Banner (~260 pt hoch), ~1,5 Karten pro Screen, Kategorie in grünen Versalien | Zeilenkarten mit 64-pt-Bildkachel, 4 pro Screen, Titel links | Kompakte Zeile: Bildkachel (A2, je Drill eigenes Motiv) · Titel · Kategorie · Dauer/Modi · Chevron; „Verlauf" als sekundäre Aktion; Seitentitel links groß statt zentriert getrackt |
| **DISCOVER (Intro)** | Linienkunst-Hero, Ziel/Dauer/Voraussetzungen/Modi/Sicherheit vorhanden | großes Render, ruhige Typo | Hero-Render je Drill (A3), Abschnitte als ruhige Info-Zeilen, Sicherheit unverändert sichtbar |
| **UNDERSTAND** | Bewegungs-Linienkunst + Schritte | – (keine direkte Referenz) | Größere, präzisere Bewegungsvisualisierung im V5-Material; Inhalt/Schritte unverändert |
| **EXECUTE** | eigene Stimulus-Screens | Sustained-Attention-Screen | **keine Änderung** (Timing, Stimuli, Haptik, Lebenszyklus geschützt) |
| **Fortschritt** | Zentrierter getrackter Titel, Segment, 18 min 15 s, Balkenchart mit Achse, Verteilung nach Übung, leere Bereiche | Linker Titel, Text-Tabs, Radar mit Werten, Entwicklungskarte | Linker Titel, V5-Material, Chart-Feinschliff (dünnere Balken, Gold-/Mint-Bezug „heute"); Fähigkeiten-Radar **nur als leeres Netz** mit „Noch keine Werte"; keine Deltas |
| **Your Brain / Analytics** | existiert nicht | 7 Scores + Gehirn | **nicht übernehmen** (erfundene Scores); höchstens Gehirn-Atmosphäre auf Wissenschafts-Seite |
| **Ergebnis (Session Complete)** | D-007 „Ankommen": Ring + Haken, Kennzahlen, Selbstauskunft, Pausen | Ring-Haken, Titel, Ergebnis-Karte mit Deltas, „Continue" | Ergebnis-Karte im Zeilenstil der Referenz, Button Satzschreibung; **keine Deltas**, Sicherheits-/Pauseninfos bleiben |
| **Verlauf / Journal / Detail** | D-016 Journal, D-008 Messinstrument | Sessions-Tab | V5-Material + Typo, Inhalte unverändert |
| **Profil / Über / Papierkorb** | Listen im alten Stil | – | Nur Token-Effekt aus Phase B (Typo, Material) |
| **Tab-Bar** | eigene `FocusTabBar`, 4 Tabs, Icons ~28 pt, Labels 13 pt | 5 Tabs, ~20 pt Icons, 10 pt Labels | 4 Tabs bleiben, Gehirn-Symbol bleibt; Icons/Labels verkleinern, ruhiger Hintergrund |
| **Breathwork / Focus Mode** | existiert nicht | Naturfoto, Ring, Timer | **nur dokumentiert** (§5), nichts aktivieren |

### Größte visuelle Unterschiede (nach Wirkung)
1. **Bildsprache:** Linienkunst ↔ beleuchtete 3D-Renders. Ohne echte Assets bleibt V5 „gleiche Farben, andere App".
   → asset-abhängig, nicht per Code lösbar (§3).
2. **Typografie-Charakter:** wir nutzen getrackte Versalien an vielen Stellen (Seitentitel, Eyebrows, Button) und
   größere Titel. Referenz: Satzschreibung, kleinerer Maßstab, Light-Zahlen. → größter **code-seitiger** Hebel.
3. **Dichte/Komposition:** unsere Karten sind 1,5–2× so hoch; Bibliothek zeigt 1,5 statt 4 Drills.
4. **Material:** Bild läuft in der Referenz randlos in die Karte und blendet aus; bei uns sitzt Kunst in einem
   abgesetzten Banner.
5. **Navigation:** schwere Tab-Bar und zentrierte Versalien-Titel ↔ leichte Tab-Bar und linke Titel.
6. **Buttons:** Versalien + Tracking ↔ Satzschreibung, weicher Verlauf.

---

## 3. Benötigte Bild-Assets (fehlen vollständig)

Im Projekt existiert genau ein Bild-Asset (`home-mountains.png`, ungenutzt, vgl. D-013). Nach Brief §5 sind
Platzhalter nicht als finale Premium-Visualisierung zulässig. Bis die Assets da sind, bleibt die heutige
Linienkunst als **Fallback** (die Layouts aus Phase C/D werden so gebaut, dass das Bild nur getauscht wird).

| ID | Wo | Motiv | Komposition | Größe (@3x) | Format |
|---|---|---|---|---|---|
| **A1** | Home, Hero „Heute im Fokus", rechte Kartenhälfte | Menschliches Gehirn, seitliche 3/4-Ansicht von links, Graphit/Dunkelgrün, mint Randlicht | Objekt rechtsbündig, linke 40 % frei und weich in Kartenfarbe `#0D1412` auslaufend; Freisteller oder exakt passender Hintergrund | 600 × 600 px (200 pt) | PNG mit Alpha oder HEIC ≤ 250 KB |
| **A2.1–A2.6** | Bibliothek, Bildkachel je Drill | **Dasselbe Gehirn**, je Drill andere Ansicht/Ausschnitt + feine drill-bezogene Linie als Overlay (Sakkaden: zwei Blickpunkte mit Sprunglinie; Konvergenz: zwei Augenachsen zu einem Punkt; Peripherie: Gesichtsfeld-Bogen; Stroop: Wort-/Farb-Paar; VOR: Kopf-Rotationsbogen; Daumen-Kreis: liegende Acht) | quadratisch, Objekt zentriert, 8 % Rand, dunkler Grund | 216 × 216 px (72 pt) | HEIC/PNG ≤ 60 KB |
| **A3.1–A3.6** | DISCOVER-Hero je Drill | wie A2, großzügiger Ausschnitt, mehr Luft oben für Titel-Überlagerung | Querformat, Objekt rechts-mittig, unteres Drittel auslaufend | 1179 × 786 px (393 × 262 pt) | HEIC ≤ 300 KB |
| **A4** | Wissenschafts-/Über-Seite (optional) | Gehirn frontal-3/4, ruhig | zentriert | 900 × 900 px | HEIC ≤ 250 KB |
| **A5** | Ergebnis-Screen (optional), später Breathwork | entsättigte Naturlandschaft (Bergsee, Dunst), keine Personen | oben Bild, untere 50 % in Hintergrund auslaufend | 1179 × 1200 px | HEIC ≤ 300 KB |

**Regeln für alle Gehirn-Assets:** keine farbig hervorgehobenen Areale, keine Punkte auf bestimmten Regionen, die
eine Drill-Wirkung suggerieren. Goldene Lichtpunkte nur, wenn freigegeben (§4 Entscheidung E1) und dann **gleichmäßig
verteilt / dekorativ**, nie auf die Region eines Drills gelegt. Drill-Unterscheidung über das **Linien-Overlay**
(Bewegung des Drills), nicht über „aktivierte" Areale.

**Herkunft:** eigene Renders (z. B. Blender mit lizenzfreiem Anatomie-Modell), Auftrag, oder KI-Generierung mit
geklärter kommerzieller Nutzung. Pro Bild Urheber, Quelle, Lizenz, Datum dokumentieren (`docs/neuro-hero-assets.md`).
Im Projekt technisch: Asset Catalog in `App/` bzw. Package-Ressource in `FocusUI`, `Image(decorative:)`,
Downsampling auf Zielgröße, kein Laden in Listen-Scrollpfaden über Zielgröße hinaus.

---

## 4. Widersprüche und offene Entscheidungen

Der neue Brief beantwortet mehrere offene Punkte aus `FOCUS_V5.md` §14 und widerspricht einigen früheren
Festlegungen. **Ich setze den neuen Brief als maßgeblich an, wo er eindeutig ist**, und brauche Entscheidungen nur
bei echten Konflikten.

### Durch den Brief entschieden (übernehme ich so)
| Punkt | Früher (FOCUS_V5.md) | Jetzt laut Brief |
|---|---|---|
| Primär-Button | Gold vorgeschlagen | **Grün** ist Aktionsfarbe; Gold nur für wenige Akzente |
| Blau / Violett | streichen vorgeschlagen | **bleiben**: Blau = Messung/Assessment, Violett = Fähigkeitsmodell |
| Tab-Bar | Glas-Tab-Bar (D-015 A) vorausgesetzt | 4 Tabs bleiben, nur behutsam anpassen → keine Glas-Pflicht |
| Readiness-Zahl | entfällt | entfällt (bestätigt) |
| Wochenkalender | entfällt | nur ohne neue Logik/Daten → **entfällt** (Streak-Optik, kein Mehrwert) |
| Breathwork, Focus Mode | Idee | nur Dokumentation |

### Konflikte – brauche deine Entscheidung
- **E1 · Leuchtpunkte im Gehirn.** Am 26.10. entschieden: „Gehirn nur ruhig, keine Leuchtpunkte". Der Brief fordert
  „selektive warmgoldene Lichtpunkte" (rein dekorativ). Empfehlung: **wenige, gleichmäßig verteilte, sehr gedämpfte
  Goldpunkte nur in A1/A4**, nicht in Drill-Kacheln – dort Linien-Overlay statt Punkte.
- **E2 · Anzahl Drills.** Der Brief nennt drei Neurodrills (Sakkaden, Konvergenz, Peripherie). Der Katalog
  enthält **sechs** aktive Übungen (+ Stroop-Klatschen, VOR-Unterdrückung, Unendlicher Daumen-Kreis). Empfehlung:
  alle sechs gestalten, keine ausblenden.
- **E3 · Sicherung vor Phase B.** Der Brief sagt „V4 und Session Data Safety V1 sind committed". Im Arbeitsbaum
  liegen aber **25 geänderte + 6 neue Dateien unkommittet** (u. a. D-016 Trainingsjournal, `SessionJournal`,
  `MeasurementStrip`, `DrillZoomTransition`). Empfehlung: diesen Stand **vor** Phase B committen, damit V5-Änderungen
  sauber getrennt und zurückrollbar sind.
- **E4 · Assets.** Wer liefert A1–A3 (eigene Renders / Auftrag / KI mit Lizenz)? Ohne sie erreicht Phase C die
  Referenz nur in Typo, Material und Komposition, nicht in der Bildwirkung.
- **E5 · Sprache der Begrüßung.** „Good Morning" ist im Brief ein Beispiel; Hauptsprache ist Deutsch → „Guten Morgen"
  (tageszeitabhängig, existiert bereits). Kein Name, da keiner gespeichert ist.

### Annahmen (sag Bescheid, falls falsch)
- „Alle vier Builds" = `swift build`, `swift test`, `xcodebuild -scheme FocusApp` Debug und Release (Simulator).
- Screenshots: iPhone 17e, iPhone 18 Pro, iPhone 18 Pro Max – alle drei Simulatoren sind vorhanden.
- App-Icon bleibt beim Fixationspunkt (D-019, Commit `55b4f69`); das Gehirn-Icon der Referenz wird nicht übernommen.

---

## 5. Bewusst nicht übernommen (wissenschaftliche Grenze)

Focus Readiness 78/100 und „+12 % vs. yesterday" · alle Fähigkeits-Scores (Your Brain, Radar) · „Skill Development
+14 %" · Ergebnis-Deltas (−12 %, +4 %, +10 %) · „Great work!" · „Train your brain. Focus your life." (Wirkversprechen)
· Wochenstreifen · Today's Plan mit Breath Reset · Filter-Chips „Auditory", Drill „Dual Task" · 5. Tab · Kopfprofil
mit Gehirn als Hero-Figur (Atmosphäre ja, Personendarstellung nein) · Aktivierungsoptik auf Drill-Karten.

**Breathwork/Focus Mode (Zukunft, nur Dokumentation):** Vollflächiges, entsättigtes Naturbild mit Verlauf; ein
dünner Ring als einzige Geometrie; Phase + Sekunden im Ring (Display Light); Runde als Kapsel; max. drei runde
Bedienelemente. Voraussetzung: wissenschaftliche Prüfung (Wissenschafts-Direktor), eigenes Modul, eigene Freigabe.

---

## 6. Priorisierter Umsetzungsplan

Jede Phase endet mit: `swift test`, 4 Builds, Screenshots auf 3 Geräten (Standard + AX-Größe), Prüfung „keine
Trainingslogik verändert" (Diff auf `FocusCore` und EXECUTE-Views leer), Doku im Backlog. Kein Commit ohne Freigabe.

### Phase B – Designsystem (≈ 1 Lauf, Risiko gering)
1. **Typografie** in `FocusTheme.swift`: Maßstab nach Brief (Display 30–34, Screen-Titel 26–28, Card 18–20, Body 16,
   Secondary 13–14, Micro 11–12); Eyebrows **Satzschreibung oder sehr leises Tracking**; Button Satzschreibung;
   Zahlen Light + `monospacedDigit`. Alles `relativeTo:` für Dynamic Type.
2. **Farben**: Palette des Briefs gegen bestehende `FocusColor` abgleichen (fast identisch: `#070C0A`, `#0D1412`,
   `#6AB98D`, `#78A9D1`, `#9988C2`, `#C9A66B` existieren bereits). Ergänzen statt duplizieren: `surfaceElevated`
   `#14201B` (heute `#202C28`), `textPrimary` `#F1F3EF`, `textSecondary`/`Tertiary`, `border` Weiß 8 %.
   Kontraste nachrechnen (AA). `FocusAccentRole` bleibt mit Blau/Violett.
3. **Material**: `FocusSurface.card` (Verlauf + Hairline + Innenkante), `.hero` (mit Bild-Slot rechts und
   Ausblendmaske), `.row` (Zeilenkarte mit 64/72-pt-Kachel). Metriken nach Brief (20/22/16/18/24/44).
4. **Buttons**: `FocusPrimaryButton` grün, Kapsel, Satzschreibung, 54 pt; Press 120 ms.
5. **Tab-Bar**: Icons/Labels verkleinern, ruhiger.
6. **EXECUTE-Absicherung**: prüfen, ob Stimulus-/Ready-Views geänderte Tokens nutzen; ggf. auf eigene Konstanten
   pinnen, bevor Werte sich ändern.

### Phase C – Home (Risiko gering)
Kompakter Header · Hero „Heute im Fokus" mit Bild-Slot (A1, bis dahin Linienkunst) · Titel/Untertitel/Meta/Button
neu gesetzt · Aktivitätskarte im neuen Material, im ersten Screen sichtbar · „Zuletzt trainiert" als ruhige Zeile.
Logik von `TodaysFocus` unverändert.

### Phase D – Bibliothek + DISCOVER/UNDERSTAND (Risiko gering–mittel)
Zeilenkarten statt Banner-Karten (alle 6 Drills) · Seitentitel links · DISCOVER mit A3-Hero · UNDERSTAND-Visualisierung
größer im V5-Material. Zoom-Übergang (D-005) mit neuen Kacheln prüfen.

### Phase E – Fortschritt + Ergebnis (Risiko mittel: Vergleichbarkeit)
Linker Titel, Chart-Feinschliff, leeres Fähigkeiten-Netz · Ergebnis-Karte im Zeilenstil ohne Deltas · Journal/Detail
im neuen Material.

### Phase F – Visueller Gesamt-Audit
Bewertungsmatrix je Screen (Ähnlichkeit, Premium, Glaubwürdigkeit, Hierarchie, Lesbarkeit, Bedienbarkeit,
Performance, Konsistenz) + offene Abweichungen.

**Reihenfolge-Empfehlung:** E3 (Commit) → B → C, parallel Asset-Beschaffung (E4) anstoßen, weil sie den längsten
Vorlauf hat und über die „Wow"-Wirkung entscheidet.

---

## 7. Stand nach Phase B + C (26.10.2026, nicht committet, wartet auf visuelle Freigabe)

**Sicherung vorab:** `eac31be` (Breathwork-Einführung, isoliert gebaut/getestet) und `1e1b49c` (Design-Stand vor V5).
Screenshots (29 MB) bewusst nicht im Repo.

**Phase B – Designsystem** (`FocusTheme.swift`, `FocusComponents.swift`)
- Farben nach Brief: Text `#F1F3EF` / `#A6B1AA` / `#86928B` (Brief-Wert `#76847C` angehoben, sonst < 4,5 : 1 auf
  `surfaceElevated`), `surfaceElevated #14201B`, `surfaceTop #111A17`, Hairline Weiß 8 % (Erhöhter Kontrast 24 %).
- Typo: Satzschreibung für Labels, Seitentitel, Buttons; neue Stile `screenTitle` 28, `eyebrow` 13; Karte 18,
  Trainingstitel 24, Zahlen Light, Button 16 Semibold, Tab 10.
- Material `focusCardSurface` (Verlauf + Hairline + Innenkante), Radien 26/22/16/14/12, Rand 16 pt, Button 50/52 pt.
- Seitentitel linksbündig (Training, Breathwork, Fortschritt, Profil); Tab-Leiste 5 Bereiche, leichter, transluzent.
- **EXECUTE eingefroren:** `TrainingChrome` + `trainingScreenTitle`/`trainingButton` mit den alten Werten;
  Session-Views/Pausen-Overlay nutzen nur diese (Test `FocusV5DesignTests`).

**Phase C – Home:** kompakter Kopf (Datum, Begrüßung, zwei runde Buttons), Hero mit Text links und Visualisierung
rechts (Asset-Slot A1/A3, bis dahin Line-Art), Fakten als eine Zeile, Aktivitätskarte kompakter. Reihenfolge und
Empfehlungslogik unverändert.

**Tests:** 462/462 grün; 2 Testzeilen bewusst an V5 angepasst (Kontrast-Paare auf neue Farben + zusätzliche Paare;
Hero-Bühnenhöhe 121 → 150), 4 neue Tests (EXECUTE-Einfrierung, Satzschreibung, 5 Tabs, keine erfundenen Werte).
Behobener Fund: Layout-Endlosschleife bei großer Schrift durch `containerRelativeFrame` → fester Freiraum.
Vergleich: `screenshots/v5-home/vergleich.png`.

**Nachschärfung (Freigabe-Runde 1):**
- Aktivitätskarte: Der beim Antippen gezeigte Wert schwebt über den Balken statt eine eigene Zeile zu reservieren
  (`FocusChart.overlaysReadout`, nur Home); Daten und Berechnung unverändert.
- A1-Slot `NeuroAsset.homeHero` (`neuro-home-hero`): rechtsbündig, angeschnitten, nach links/oben/unten ausgeblendet,
  `blendMode(.lighten)` → kein sichtbarer Bildkasten. DEBUG-Vorschau ohne Bundling: `FOCUS_QC_HERO_IMAGE=<Pfad>`.
  Layout-Test mit einem Referenz-Ausschnitt (nur lokal, nicht im Repo; enthält Leuchtpunkte → keine Stilvorlage).
- Tab-Label darf bei großer Schrift leicht schrumpfen („Breathwork" statt „Breathwo…").
- Simulatoren nach den Aufnahmen zurückgesetzt (17e: App entfernt, Pro Max: Originaldaten, Statusleiste zurück);
  Erscheinungsbild „Dunkel" bleibt gesetzt (Ausgangswert nicht protokolliert).
