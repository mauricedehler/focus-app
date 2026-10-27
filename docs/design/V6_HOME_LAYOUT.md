# V6 · Home nach Referenz · Schritt 1: Layout-Analyse und Spezifikation

Stand 27.10.2026 · **Analyse und Entwurf – kein App-Code geändert, kein Commit.**

- Referenz: `Drafts/design-reference-v6-home.webp`. Das ist die hochgeladene Datei, byte-identisch übernommen
  (SHA-256 `0cfde634…f43c`, 1536 × 1024 px). Sie ist WebP, deshalb trägt sie die Endung `.webp` statt `.jpeg`.
  So bleibt sie unverändert und die Endung stimmt.
- Farben und Material folgen weiter `Drafts/design-reference-v5.webp`.
- Visueller Vergleich: `docs/design/screenshots/v6-schritt1/` (nicht in Git). Dort liegen `entwurf.html`, die drei
  Vergleichsbilder `vergleich_17e.png`, `vergleich_18pro.png`, `vergleich_18promax.png` und `hero_alle_drills.png`.

## 1. Referenz – Aufbau (erster vollständiger Screen, iPhone 17e)

Die Referenz ist ein Mockup und keine App-Aufnahme.
- **Proportion:** Der Bildschirm ist gegenüber 390 × 844 pt um etwa 11 % zu hoch gezeichnet.
- **Messmethode:** Horizontale Maße habe ich über die Bildschirmbreite (390 pt) bestimmt, vertikale als Anteil am
  nutzbaren Bereich zwischen Statusleiste und Tab-Leiste. Diese Anteile sind dann auf die echten Gerätehöhen
  umgerechnet.

| Bereich | Referenz (gemessen, ≈) | Anteil am Inhaltsbereich |
|---|---|---|
| Begrüßung, 2 Zeilen + Profil-Button rechts | ≈ 46 pt; kleine Zeile ≈ 17 pt, große ≈ 28 pt semibold, Button ≈ 40 pt | 7 % |
| Wochenkalender (Buchstaben, Zahlen, Tag-Pill, 3 Seitenpunkte) | ≈ 68 pt; Pill ≈ 35 × 35 pt | 10 % |
| Hero-Karte | ≈ 250 pt; Radius ≈ 24 pt; Gehirn ≈ 51 % der Kartenbreite, volle Höhe, oben/rechts/unten angeschnitten | 35 % |
| Titel „Präzise Sakkaden“ | ≈ 30–31 pt semibold, 2 Zeilen | – |
| Beschreibung | ≈ 15–16 pt, 2 Zeilen | – |
| Start-Button | Kapsel ≈ 164 × 52 pt, Play-Symbol + „Starten“, nur so breit wie die Textspalte | – |
| „Dein Training“ + „Alle Übungen ›“ | ≈ 25 pt; 20 pt semibold / 14 pt | 4 % |
| Liste, 3 Zeilen | ≈ 213 pt, Zeile ≈ 70 pt, Icon-Kachel ≈ 44 pt, Titel 16 pt semibold, Unterzeile 13 pt | 30 % |
| Tab-Leiste | 5 Tabs, Symbol ≈ 22 pt, Label ≈ 11 pt, aktiv = Mint-Symbol + Mint-Label, kein Hintergrundfeld | – |
| Seitenrand | ≈ 12–14 pt | – |

## 2. Vergleich mit dem aktuellen Home (`c108a79`)

| | Referenz | Aktuell | Abweichung |
|---|---|---|---|
| Header | kleine Begrüßung + großer Name, nur Profil-Button | Datum + große Begrüßung, Kalender- und Profil-Button | ähnlich, aber ein Button zu viel |
| Wochenkalender | ja | fehlt | neu |
| Hero-Gehirn | ≈ 51 % Breite, volle Kartenhöhe | ≈ 42 % Breite, ≈ 21 % der Fläche | zu klein |
| Hero-Text | Titel, 1 Satz, Kapsel-Button | Titel, Kategorie, Fakten, Status, breiter Button | zu viele Zeilen |
| Hero-Höhe | konstant | 265–388 pt (+46 %) | zu stark schwankend |
| Liste „Dein Training“ | direkt unter dem Hero | fehlt; stattdessen Aktivität, Zuletzt trainiert, Readiness | neu |
| Erster Screen | Hero + 3 Drill-Zeilen | Hero + Aktivitätskarte | anders gewichtet |
| Tab-Leiste | leicht, ohne Punkt | leicht, mit Fixationspunkt über aktivem Tab | fast gleich |

## 3. Was aus der Referenz nicht übernommen wird

Folgende Elemente widersprechen freigegebenen Entscheidungen oder realen Daten:

| Referenz | Problem | Entwurf |
|---|---|---|
| Name „Maurice“ | E5: kein Name | große Zeile = Begrüßung „Guten Morgen.“, kleine Zeile = Datum (E5 bleibt erfüllt) |
| Gehirn mit Leuchtpunkten, Netz, Gold | E1 | unverändertes A1-Asset (Colin 27, Neural Elegance B, +0,4 EV) |
| „8 min“, „6 min“, „5 min“ | echte Nenndauern sind 30–45 s | echte Dauer aus `nominalDurationSeconds` |
| „Visueller Fokus“, „Nah- und Fernfixierung“, „Zentrale Fixation“ | keine App-Begriffe | echte Kategorie (`category.shortDisplayName`) |
| farbige Icon-Kacheln (oliv, blau, petrol) | Blau = Messung, Violett = Fähigkeitsmodell | einheitliche dunkelgrüne Kachel, Mint-Symbol |
| goldener Ring am Profil-Button | Gold ist für Meilensteine reserviert | Haarlinie in Mint |
| 3 Seitenpunkte unter dem Kalender (Wochen wischen) | wäre eine neue Kalenderfunktion | entfällt; die Position nutzen echte Trainingspunkte |

## 4. Spezifikation (alle Maße in pt)

Geräte und Kartenbreiten:

| | Bildschirm | Safe Area oben/unten | Kartenbreite |
|---|---|---|---|
| iPhone 17e | 390 × 844 | 47 / 34 | 358 |
| iPhone 18 Pro | 402 × 874 | 62 / 34 | 370 |
| iPhone 18 Pro Max | 440 × 956 | 62 / 34 | 408 |

Seitenrand bleibt **16 pt** (`FocusSpacing.screen`). Die Referenz hat 12–14 pt; 16 pt ist das bestehende Raster der
App und hält Abstand zur Bildschirmrundung.

### 4.1 Header – 54 pt (+ 8 pt unter der Safe Area)
- Links, zwei Zeilen:
  - Datum „Dienstag, 27. Oktober“, 15 pt regular, `textMuted`, Zeilenhöhe 20.
  - Darunter die Begrüßung „Guten Morgen.“ / „Guten Tag.“ / „Guten Abend.“, 28 pt semibold, −0,4 Laufweite,
    `textPrimary`, Header-Trait.
  - Begrüßungsgröße heute 30 pt; künftig 28 pt wie die große Zeile der Referenz.
- Rechts: Profil-Button, Kreis 40 pt (Trefferfläche 44 pt), Haarlinie Mint 28 %, Symbol `person`.
- **Kalender-Button entfällt** (Referenz). Der Sitzungsverlauf bleibt erreichbar über:
  - Profil › Daten & Verlauf,
  - „Zuletzt trainiert“,
  - den Verlauf pro Drill.

### 4.2 Wochenkalender – 66 pt, 16 pt unter dem Header
- 7 gleich breite Spalten über die volle Inhaltsbreite, Montag bis Sonntag der aktuellen Woche (echtes Datum,
  `Calendar` mit Montag als Wochenbeginn).
- Wochentag-Buchstabe „M D M D F S S“: 12 pt medium, `textMuted`, Zeilenhöhe 16.
- 6 pt Abstand, dann die Tageszahl in einer Fläche 36 × 36, Radius 11, 17 pt, Ziffern tabellarisch:
  - **Heute:** grüner Verlauf `primaryGradient`, Zahl 17 pt semibold `textOnAccent`.
  - **Vergangen:** `textPrimary`.
  - **Zukunft:** `textMuted`.
- 4 pt darunter ein Punkt (4 pt, `accentPrimary`) an jedem Tag mit Training. Definition genau wie „Tage“ in der
  Aktivitätskarte: `TrainingActivity`, Sessions mit aktiver Trainingszeit > 0, inklusive Breathwork.
  - Keine Termine, keine Planung.
  - Nicht antippbar.
- VoiceOver liest den Kalender als **ein** Element, z. B. „Diese Woche: Training am Montag. Heute Dienstag,
  27. Oktober.“

### 4.3 Hero-Karte – 16 pt unter dem Kalender
**Rahmen**
- Radius 26 (`FocusRadius.hero`), Innenabstand 20.
- Hintergrund wie heute: Hero-Verlauf mit weichem Licht von links oben; Rand-Haarlinie wie heute.
- **Mindesthöhe 268 pt.** Inhalte wachsen darüber hinaus, es wird nichts abgeschnitten.

**Inhalt** (von oben)
1. Zeile über die volle Breite:
   - links „Heute im Fokus“, 14 pt semibold, `accentText`;
   - rechts der echte Status (`TodaysFocusStatus`, z. B. „Zuletzt vor 6 Tagen“ / „Neu für dich“), 12 pt, `textMuted`
     bzw. `accentText`. Der Status liegt über dem Gehirn, das Gehirn beginnt erst bei ≈ 41 pt.
   - Das ⋯-Menü entfällt. Der Verlauf ist über die Liste bzw. die Trainingskarte erreichbar.
2. 10 pt Abstand, dann der Titel = `drill.name`, **26 pt semibold** (heute 24 pt; Referenz ≈ 30 pt, siehe 4.3.1).
   Er wird nie verkleinert.
3. 8 pt Abstand, dann ein Satz Beschreibung, 15 pt regular, `textSecondary`, höchstens 2 Zeilen bei Standardschrift.
   **Neue Texte, Vorschlag zur Freigabe**, funktional und abgeleitet aus `functionalTarget`, ohne Neuro-Versprechen:

   | Drill | Vorschlag |
   |---|---|
   | Präzise Sakkaden | Blicksprünge und ruhige Fixation üben. |
   | Unendlicher Daumen-Kreis | Ein bewegtes Ziel gleichmäßig verfolgen. |
   | Konvergenz & Divergenz | Nahes Ziel bei wechselndem Abstand fixieren. |
   | Peripheres Sehen & Peripheres Tippen | Zentral fixieren, den Rand wahrnehmen. |
   | VOR-Unterdrückung | Kopf und Ziel gemeinsam bewegen. |
   | Stroop-Klatschen | Auf die Farbe achten, nicht aufs Wort. |

4. Darunter flexibler Abstand, mindestens 18 pt. Dann die Start-Kapsel:
   - Höhe 48, Breite = Textspalte, mindestens 140;
   - Play-Symbol + „Starten“, `HeroPrimaryButtonStyle`;
   - VoiceOver-Label „Präzise Sakkaden starten“;
   - Ziel unverändert `router.show(.neuroDrill(drill.id))`.

**Fakten und Kategorie** („30 s · 2 Modi · iPhone“, „Okulomotorische Kontrolle“) wandern in die Liste. Der Hero zeigt
nur, was die Referenz zeigt.

#### 4.3.1 Textspalte und Gehirn
Breiten in SF Pro 26 pt semibold gemessen. Das längste nicht trennbare Wort ist „Unterdrückung“ mit 173 pt.

**Textspalte**
- Breite = `max(0,44 · w − 8, längstes Wort des Titels)`, höchstens `0,55 · w − 20`.
- Umgebrochen wird nach Leerzeichen und Bindestrichen.

**Gehirn** (A1-Asset unverändert, 720 px, echter Alphakanal, ohne Lighten, ohne Glow)
- Asset-Kantenlänge `side = min(0,84 · w, 330)`: 300 / 311 / 330 pt.
- Sichtbare linke Gehirnkante = Textspalte + 20 + **12 pt Abstand**. Bei langen Wörtern rückt das Gehirn nach rechts
  statt den Titel zu verkleinern.
- Vertikal mittig, +8 pt. Das Gehirn reicht von ≈ 41 bis ≈ 231 pt (17e).
- Rechts wird es an der Kartenkante angeschnitten wie in der Referenz, dann sitzt der Okzipitalpol außerhalb.
- Keine linke Maske mehr nötig, weil der Alphakanal den Übergang leistet. Die Kartenform schneidet rechts.

Gemessen im Entwurf:

| | Textspalte | Gehirn sichtbar | Anteil Kartenbreite |
|---|---|---|---|
| 17e | 150 pt (VOR: 169) | 176 pt (VOR: 157) | **49 %** (heute 42 %) |
| 18 Pro | 155 pt (VOR: 169) | 183 pt (VOR: 169) | **50 %** |
| 18 Pro Max | 172 pt | 204 pt | **50 %** |

Sichtbare Gehirnfläche ≈ 36 % der Karte (heute ≈ 21 %, Referenz ≈ 50 %). Mehr ginge nur mit stärkerem Anschnitt
oder kleinerem Titel.

#### 4.3.2 Höhen (Standardschrift, gemessen im Entwurf)

| Drill | Titelzeilen | 17e | 18 Pro | 18 Pro Max |
|---|---|---|---|---|
| Präzise Sakkaden | 2 | 268 | 268 | 268 |
| Unendlicher Daumen-Kreis | 3 / 3 / 2 | 296 | 296 | 268 |
| Konvergenz & Divergenz | 2 | 268 | 268 | 268 |
| Peripheres Sehen & Peripheres Tippen | 4 | 307 | 307 | 307 |
| VOR-Unterdrückung | 2 | 268 | 268 | 268 |
| Stroop-Klatschen | 2 | 268 | 268 | 268 |
| **Spanne** | | **+15 %** | **+15 %** | **+15 %** |

Heute: +46 % auf 17e und 18 Pro. Der einzige Ausreißer ist der 4-zeilige Titel „Peripheres Sehen & Peripheres Tippen“.
Siehe Entscheidung D3.

#### 4.3.3 Große Schrift
- Ab `.xxLarge`, oder wenn der Titel nebeneinander mehr als 4 Zeilen bräuchte, gestapelt:
  - Gehirn als Band oben, `side = 0,62 · w`, rechtsbündig angeschnitten, sichtbarer Teil ≈ 0,62 · side hoch;
  - darunter Text und Button über die volle Breite.
- Titel und Beschreibung wachsen frei.
- Die bestehende zustandslose `Layout`-Lösung aus A1.4 bleibt das Prinzip: kein `@State`, keine Messschleife.

### 4.4 „Dein Training“ – 24 pt unter dem Hero
**Kopfzeile, 28 pt hoch**
- links „Dein Training“, 20 pt semibold, Header-Trait;
- rechts „Alle Übungen ›“, 14 pt, `textSecondary`, Trefferfläche 44 pt → Tab Training
  (`router.selectedTab = .training`).

**Listenkarte**, 8 pt darunter
- Radius 20, `surfacePrimary`, Haarlinie.

**Zeilen**
- mindestens 64 pt hoch, Innenabstand 10/14;
- Kachel 40 × 40, Radius 12, dunkelgrün mit Mint-Haarlinie;
- SF-Symbol 20 pt light, Mint. Wie in der Tab-Leiste, keine Stock-Grafik. Vorschlag:

  | Drill | Symbol |
  |---|---|
  | Sakkaden | `eye` |
  | Daumen-Kreis | `infinity` |
  | Konvergenz | `arrow.down.right.and.arrow.up.left` (nah–fern) |
  | Peripher | `scope` |
  | VOR | `arrow.left.and.right` |
  | Stroop | `hands.clap` |

- Titel `drill.name`, 16 pt semibold, darf umbrechen.
- Unterzeile „30 s · Okulomotorische Kontrolle“, 13 pt, `textMuted`, darf umbrechen.
- Chevron rechts, Separator ab 68 pt eingerückt.

**Ziel** jeder Zeile: `router.show(.neuroDrill(drill.id))`, derselbe Weg wie die Trainingskarte.

**Inhalt:** siehe Entscheidung D1. Es gibt keine personalisierte Auswahl und keinen Tagesplan.

**Platz auf dem ersten Screen** (Standardschrift, Hero 268): 17e ≈ 3,5 Zeilen, 18 Pro ≈ 3,6, 18 Pro Max ≈ 4,7. Damit
ist die Referenzwirkung „Hero + 3 Zeilen“ auf allen Geräten erreicht.

### 4.5 Weitere Inhalte darunter (16 pt Abstand)
- „Deine Trainingsaktivität“ und „Zuletzt trainiert“ bleiben **unverändert** in Daten und Berechnung.
- Die Hinweis-Karte „Focus Readiness“ zeigt heute keine Zahl. Siehe D2.
- Hinweis auf nicht abgeschlossene Sessions bleibt unverändert über dem Hero (Papierkorb-Pfad unverändert).

### 4.6 Tab-Leiste
- 5 Tabs unverändert: Home · Training · Breathwork · Fortschritt · Profil.
- Symbole 21 → 22 pt, Label 10 pt.
- Aktiv: Mint-Symbol und Mint-Label.
- Hintergrund: Material + 82 % Dunkelgrün, Haarlinie oben. Höhe 50 + Home-Indikator, wie heute.
- **Fixationspunkt über dem aktiven Tab:** Die Referenz hat keinen. Er ist aber die Formkennung aus D-010, weil
  Breathwork und Training kein gefülltes Symbol haben. Vorschlag: behalten. Siehe D4.

### 4.7 Dynamic Type, Reduced Motion, VoiceOver
- **Header:** Die Begrüßung wächst. Ab Accessibility-Größen rutscht der Profil-Button unter die Begrüßung.
- **Kalender:** Begrenzt auf `.xxxLarge`, wie die Tab-Leiste, weil 7 Spalten nicht beliebig wachsen können. Die volle
  Information liegt im VoiceOver-Text.
- **Hero:** siehe 4.3.3. **Liste:** Zeilen wachsen, Text bricht um, Kacheln bleiben.
- **Reduced Motion:** keine neuen Animationen. Es gibt nur das bestehende Drücken (120 ms) bzw. eine Überblendung.

## 5. Offene Entscheidungen

- **D1 · Inhalt der Liste „Dein Training“**
  - **(a) Empfehlung:** alle sechs Neurodrills in Katalogreihenfolge (fest, keine Auswahl).
  - (b) Nur die ersten drei des Katalogs + „Alle Übungen“. Wirkt wie die Referenz, ist aber eine willkürliche Auswahl.
- **D2 · Focus-Readiness-Hinweis auf Home**
  - **Empfehlung:** von Home in den Tab Fortschritt verschieben. Dort gibt es den Hinweis „Noch nicht verfügbar“
    schon; das macht Home ruhiger.
  - Alternative: unverändert unten auf Home lassen.
- **D3 · Langer Titel „Peripheres Sehen & Peripheres Tippen“** (4 Zeilen, +15 %)
  - **Empfehlung:** so lassen.
  - Alternative: eigener kurzer Home-Titel, z. B. „Peripheres Sehen & Tippen“ (3 Zeilen, ≈ +10 %). Das wäre ein neuer
    Anzeigetext neben dem Drill-Namen.
- **D4 · Fixationspunkt in der Tab-Leiste**
  - **Empfehlung:** behalten (Barrierefreiheit).
  - Alternative: entfernen und das aktive Label semibold setzen.
- **D5 · Beschreibungstexte** (Tabelle 4.3): Freigabe oder Änderungen.

## 6. Auswirkungen bei der Umsetzung (Schritt 2, nach Freigabe)

**Dateien**
- `HomeView.swift`: Header, Kalender, Liste, Reihenfolge.
- `TodaysFocusCard.swift`: Hero-Komposition, `HeroSlot`.
- `FocusComponents.swift`: Tab-Symbolgröße.
- Neu, nur Darstellung: Beschreibungstexte und Symbolzuordnung in `DisplayNames.swift`.
- `FocusCore` nur lesend: `TrainingActivity` für die Kalenderpunkte. Falls dafür ein kleiner Helfer „Trainingstage der
  Woche“ nötig ist, kommt er mit Tests und ohne Änderung bestehender Berechnungen.

**Bestehende Design-Tests, die das alte Layout festschreiben**
- Datumsformat:
  - `NeuroDesignV3Tests` prüft `.weekday(.wide).day().month(.wide)`; bleibt erfüllt.
- InsightCard und Readiness auf Home:
  - `NeuroDesignV3Tests` prüft `InsightCard` + `role: .measurement`;
  - `TrainingOverviewTests` und `NeuroResetTests` prüfen „Noch keine Messung“.
  - Nur betroffen, wenn D2 = verschieben.
- Hero:
  - `FocusV5DesignTests` erwartet `NeuroIllustration` und `TodaysFocusStatus` im Hero;
  - `NeuroDesignV4Tests` erwartet `stageHeight 150`;
  - `HomeHeroIntegrationTests` prüft die `HeroSlot`-Konstanten.
- Diese Tests prüfen Gestaltung, nicht Trainingslogik. Sie werden nicht gelöscht oder abgeschwächt, sondern
  auf die neuen Werte umgestellt, jeweils mit gleicher oder strengerer Aussage, und einzeln im Bericht ausgewiesen.
- Neue Tests:
  - Kalender: Montag-Start, heute markiert, Punkte nur aus echten Sessions;
  - Liste: alle Drills, Katalogreihenfolge, Navigationsziel;
  - Hero: Spalten- und Gehirnformel, Abstand ≥ 12 pt, kein Text-Bild-Überlapp, Mindesthöhe;
  - Texte: keine verbotenen Neuro-Claims.

**Unverändert**
- Timing-Engine, Stimuli, Parameter, Scoring, Protokolle, Datenformate, Speicherung, Papierkorb, Ereignisprotokoll,
  Empfehlungsregel `TodaysFocus.suggestion`, A1-Asset.

**Abnahme**
- Simulator 17e / 18 Pro / 18 Pro Max, jeweils mit:
  - Standardschrift, `.xxLarge`, AX-Größe;
  - allen sechs Empfehlungen über Fixtures;
  - Reduced Motion und VoiceOver-Prüfung.
- Echte Screenshots direkt neben der Referenz. Keine Installation auf dem echten iPhone.
