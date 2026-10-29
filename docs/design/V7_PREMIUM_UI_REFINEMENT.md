# FOCUS V7 · Premium UI Refinement – Bestandsaufnahme und Vorschlag

Stand 27.10.2026 · **Nur Analyse und Designvorschlag.** Kein App-Code geändert, keine neuen Assets, kein Commit.
- Grundlage: Commit `b1c1c41` (V6-Home mit B5).
- Screens: `docs/design/screenshots/v7-basis/` (nicht in Git). Dort liegen `V7_basis_vergleich.png`,
  `V7_basis_gescrollt.png`, `V7_entwurf.png` und der Nachbau `v7_entwurf.html`.
- Aufnahme:
  - echte App, Debug-Build aus dem committeten Stand;
  - Fixture `v6-home-saccades` (Empfehlung Präzise Sakkaden, „Zuletzt vor 6 Tagen“), Standardschrift, Dunkelmodus;
  - auf allen drei Geräten identisch; Statusleiste auf 9:41 gesetzt;
  - keine Nachbearbeitung.

## 1. Analyse der aktuellen V6

| Bereich | Stand V6 + B5 | Referenz | Bewertung |
|---|---|---|---|
| Header und Begrüßung | Datum 15 pt grau, „Guten Abend.“ 28 pt semibold, Profilkreis mit Haarlinie | „Guten Morgen“ klein, Name 28–30 pt **bold**, Avatar mit warmem Ring | sauber, aber leiser; Gewicht und Kontrast fehlen |
| Wochenkalender | Buchstaben 12 pt, Zahlen 17 pt regular, heute grüne Fläche mit dunkler Zahl | Zahlen kräftiger, heute leuchtend Mint, Seitenpunkte | funktional, wirkt etwas klein und flach |
| Hero-Karte | dunkle graugrüne Fläche, Haarlinie, Titel 26 pt semibold, Beschreibung 15 pt | Karte selbst leuchtet türkis aus der Bildtiefe, Lichtkante, Titel ≈ 30 pt bold | **größter Abstand:** das Gehirn leuchtet, die Karte nicht |
| B5-Gehirn und Position | groß, rechts angeschnitten, identisch für alle Drills, ≥ 12 pt zum Text | etwas größer, oben und unten angeschnitten | Position stimmt; Wirkung leidet an der toten Fläche dahinter |
| Hintergrund und Licht | flaches Fast-Schwarz, keine Raumwirkung | dunkles Türkis mit weichem Verlauf | Screen wirkt ohne Atmosphäre |
| Start-Button | gedämpftes Grün, dunkle Schrift, 48 pt | leuchtendes Mint, hell, mit Schimmer | zu zurückhaltend für die wichtigste Aktion |
| Trainingsliste | Kachel 40 pt flach mit dünnem Liniensymbol, lange Kategorien in 12 pt | Kachel 44 pt mit Tiefe, kräftigere Symbole, kurze Unterzeilen | wirkt wie eine Standardliste |
| Icons | SF Symbols light, 18–20 pt | kräftiger, teils gefüllt | zu dünn bei kleiner Größe |
| Typografie | Semibold-Hierarchie, viele Grautöne | weniger Stufen, mehr Kontrast (Bold/Regular) | korrekt, aber ohne Spannung |
| Abstände | Seitenrand 16 pt, Rhythmus 16/24 | etwas kompakter (≈ 12–14 pt) | in Ordnung; 16 pt beibehalten |
| Bottom Navigation | Symbole 18 pt light, Label 10 pt, Punkt über aktivem Tab | Symbole größer und gefüllt, aktives Label kräftig | korrekt, aber schwach |
| **Scrollen** | Inhalt läuft ungeschützt unter die Statusleiste (Titel unter „9:41“) | – | **sichtbarer Politurfehler** |
| Unter dem ersten Screen | Aktivitätszahl 40 pt light dominiert, Diagramm flach, „Zuletzt trainiert“ mit generischem Symbol | – | zweite Ebene wirkt einfacher als der obere Teil |

## 2. Die fünf wichtigsten Unterschiede zur Referenz

1. **Die Hero-Karte leuchtet nicht mit.**
   - Das B5-Gehirn leuchtet, die Karte dahinter ist flach und dunkelgrau.
   - In der Referenz entsteht ein türkiser Lichtraum um das Gehirn mit einer hellen Lichtkante.
2. **Typografisches Gewicht.**
   - Titel und Begrüßung sind semibold und kleiner; die Referenz setzt **bold** und größer.
   - Dadurch wirkt V6 leiser und weniger „Premium“.
3. **Start-Button.**
   - Gedämpftes Grün mit dunkler Schrift statt eines leuchtenden Mint-Buttons.
   - Die wichtigste Aktion tritt zu wenig hervor.
4. **Trainingsliste und Icons.**
   - Flache Kacheln, dünne Symbole und lange Kategorienamen.
   - Die Liste wirkt wie eine Systemliste statt wie eine gestaltete Auswahl.
5. **Screen-Atmosphäre und Navigation.**
   - Flacher schwarzer Hintergrund statt eines weichen türkisen Raums.
   - Dünne Tab-Symbole; ungeschützte Statusleiste beim Scrollen.

## 3. Vorschlag „FOCUS V7 – Premium UI Refinement“

Das B5-Gehirn bleibt **unverändert**. Alle Maßnahmen sind SwiftUI-Gestaltung (Verläufe, Typografie, Abstände), keine
neuen Bilder. Ein Nachbau in echten pt-Maßen liegt in `V7_entwurf.png`.

### 3.1 Screen-Atmosphäre
- Hintergrund: Verlauf `#08120F` → `#040807`.
- Dazu ein sehr weicher türkiser Lichtraum oben rechts hinter der Hero-Karte: radial, `#0E2A22`, scrollt mit.
- **Scroll-Schutz:** oben ein 60 pt hoher Verlauf von Hintergrund zu transparent unter der Statusleiste. Nach Apple
  HIG darf dort kein Inhalt ungeschützt erscheinen.

### 3.2 Header
- Begrüßung **30 pt bold**, Laufweite −0,6. Datum 15 pt in `#8FA39A`.
- Profilkreis 42 pt mit leichtem Innenverlauf, Mint-Ring (35 %) und sehr dezentem Schein.
- Keinen Namen: E5 gilt weiter.

### 3.3 Wochenkalender
- Wochentag-Buchstaben 12 pt **semibold**, Laufweite +0,4.
- Zahlen 18 pt medium.
- Heute: Mint-Verlauf `#6FF0C6` → `#2FB58A` mit dunkler Zahl und weichem Schatten.
- Trainingspunkte mit kleinem Glow.
- Weiterhin nicht interaktiv, keine Termine.

### 3.4 Hero-Karte (Hauptmaßnahme)
- **Kartenfläche:**
  - Grundverlauf `#123128` → `#08130F` (diagonal);
  - dazu ein radialer Türkis-Lichtraum **hinter dem Gehirn** (30 % → 0 %).
  - Das Gehirn „sitzt im Licht“ statt auf einer Fläche.
- **Lichtkante:**
  - 1-pt-Verlaufsrahmen, oben links hell Mint (45 %), unten rechts Mint (22 %);
  - ersetzt die graue Haarlinie.
- **Titel:**
  - **28 pt bold** auf allen Geräten, Laufweite −0,6.
  - Die Spaltenformel bleibt; ein Spaltencheck ist nötig, „Unterdrückung“ wird bereits weich getrennt.
- **Eyebrow und Beschreibung:**
  - Eyebrow „Heute im Fokus“ 15 pt semibold in `#7FF0C8`.
  - Status kürzer: „vor 6 Tagen“ statt „Zuletzt vor 6 Tagen“.
  - Beschreibung 15 pt in `#B7C4BE` (heller als heute).
- **Start-Button:**
  - 50 pt hoch, Verlauf `#78F2CC` → `#2FB58A`;
  - Label 17 pt **bold** dunkel;
  - innerer Glanz oben und weicher Mint-Schatten.
  - Kontrast dunkle Schrift auf Mint ≥ 7:1.

### 3.5 Trainingsliste
- Kachel 44 pt, Radius 13, Verlauf `#1F4A3D` → `#10261F`, innerer Lichtrand.
- Symbole 22–24 pt mit kräftigerer Strichstärke, teilweise gefüllt.
- **Eine Farbfamilie** (Mint/Türkis). Blau (Messung) und Violett (Fähigkeitsmodell) bleiben reserviert.
- Titel 16,5 pt semibold, Zeilenhöhe 66 pt.
- Unterzeilen 13 pt mit **kurzen Kategorienamen**, z. B. „Okulomotorik“ statt „Okulomotorische Kontrolle“.
  - Neue Anzeigetexte, nur für die Liste.
  - Brauchen deine fachliche Freigabe, wie die Drill-Beschreibungen.
- Karte mit leichtem Verlauf und Mint-Rand (10 %).

### 3.6 Bottom Navigation
- Symbole 24 pt, Strichstärke 1,7.
- Aktiver Tab: gefülltes Symbol, Mint, Label **bold**, dezenter Glow. Der Punkt bleibt (D4).
- Material-Hintergrund mit Blur, sodass Inhalte weich darunter verschwinden.
- Das eigene Training-Symbol (`NeuroTabGlyph`) bleibt; im Nachbau ist es nur angedeutet.

### 3.7 Zweite Ebene (unter dem ersten Screen)
- Aktivitätszahl von 40 pt light auf **32 pt medium**. Sie soll nicht größer wirken als der Hero-Titel.
- Balken mit Mint-Verlauf; der heutige Tag hervorgehoben.
- „Zuletzt trainiert“ mit derselben Kachelgestaltung wie die Liste, statt des generischen Uhr-Symbols.

### 3.8 Was ausdrücklich nicht geändert wird
- B5-Gehirn, Position und Abstandslogik.
- Inhalte, Daten, Empfehlungsregel, Navigation, fünf Tabs.
- Aktive Trainingsscreens bleiben eingefroren (`TrainingChrome`).

## 4. Barrierefreiheit und Risiken

- **Kontrast:** Alle Texte auf den neuen Verläufen bleiben ≥ 4,5 : 1.
  - Messpunkt: hellste Stelle des Hero-Lichtraums hinter dem Text.
  - Der Lichtraum sitzt deshalb **rechts hinter dem Gehirn**, nicht hinter der Textspalte.
- **Glow und Schein:** Bei „Kontrast erhöhen“ abschalten; Reduced Motion ist nicht betroffen, da nichts animiert.
- **Größere Schrift:** Der Titel mit 28 pt bold braucht etwas mehr Breite. Die bestehende Spaltenformel und das
  gestapelte Layout fangen das ab; das muss pro Gerät geprüft werden.
- **Farbsemantik:** Mehr Mint darf Erfolg und Bestätigung (ebenfalls Mint) nicht verwässern. Glows nur an der
  Hero-Karte, am aktiven Tab und am heutigen Tag.

## 5. Vorgeschlagene Reihenfolge (nach Freigabe)

1. **V7.1:** Hero-Karte (Lichtraum, Lichtkante, Titel, Button) und Scroll-Schutz. Größter sichtbarer Gewinn.
2. **V7.2:** Header, Wochenkalender, Bottom Navigation.
3. **V7.3:** Trainingsliste und Icons, dazu die kurzen Kategorienamen nach fachlicher Freigabe.
4. **V7.4:** Zweite Ebene (Aktivität, Zuletzt trainiert).

Jeweils mit:
- echten Screenshots auf 17e, 18 Pro und 18 Pro Max;
- großer Schrift und „Kontrast erhöhen“;
- Tests;
- Freigabe vor dem Commit.

## 6. Umsetzung V7.1 (Stand 27.10.2026, nicht committed)

**Geändert:**
- `TodaysFocusCard.swift`: Lichtraum als eigener Layout-Bereich hinter dem Gehirn, Kartenfläche, Lichtkante, Button-Stil.
- `FocusTheme.swift`: Farb-Tokens `heroDeep*`, `heroLight`, `cta*`; Schriftstufen `heroTitle` 27 pt bold und
  `heroButton` 17 pt bold.
- `HomeView.swift` und `HomeSections.swift`: `StatusBarScrollFade`.
- Neu: `Tests/FocusCoreTests/HomeV7Tests.swift`.

**Unverändert:** B5-Asset, Positionierungslogik, Empfehlungslogik, Startfunktion.

- **Titel 27 statt 28 pt bold:** Bei 28 pt bold wären „Konvergenz“ (150 pt) und „VOR-Unter-“ (152 pt) breiter als die
  Standardspalte auf dem 17e (149,5 pt). Das Gehirn wäre bei diesen Drills verrutscht oder der VOR-Titel dreizeilig
  geworden. Bei 27 pt passen alle sechs mit Reserve, und das Gehirn bleibt pixelgleich.
- **Lichtraum:**
  - Elliptischer Verlauf in fünf Stufen, ohne harte Kante, zentriert hinter dem sichtbaren Gehirn.
  - Die linke Kante liegt 8 pt vor der Gehirnsilhouette, also innerhalb des 12-pt-Abstands. Die Textspalte bleibt
    frei.
  - Aus bei „Kontrast erhöhen“.
- **Lichtkante:** zur Gehirnseite heller (Mint 38 %), zum Text hin 5–7 % Weiß; bei „Kontrast erhöhen“ einfache
  Haarlinie.
- **Start-Button:**
  - 50 pt, Mint-Verlauf, Label 17 pt bold dunkel.
  - Kontrast 4,5–7 : 1 und mehr, per Test berechnet.
  - Schatten zurückhaltend, aus bei „Kontrast erhöhen“.
- **Statuszeile:** „Zuletzt …“ **bleibt.** Ohne „Zuletzt“ wäre „gestern“ oder „heute“ mehrdeutig („heute“ was?).
  Die Kurzform erfüllt die Bedingung „eindeutiger zeitlicher Bezug“ nicht.
- **Scroll-Schutz:** Überblendung über die ganze obere Safe Area plus 14 pt. Die Höhe kommt aus der Safe Area des
  Geräts; der Schutz nimmt keine Berührungen an und ist für VoiceOver unsichtbar.
  - Der systemeigene Kanteneffekt ab iOS 26 ist bei iOS 17 als Ziel nicht allgemein nutzbar.

## 7. V7.1b – Signature Light Refinement (Stand 28.10.2026, nicht committed)

Nur die Lichtgestaltung der Hero-Karte. Unverändert gegenüber V7.1: B5-Gehirn, Position, Titel (27 pt bold),
Start-Button, Statuszeile, Kartenhöhe.

**Umsetzung:** `HeroLightStyle` in `TodaysFocusCard.swift`, Farb-Token `heroWarm`.

- **Lichtraum:** drei weiche elliptische Verläufe, jeweils mit gaußähnlichem Abfall in sieben Stufen, also ohne harte
  Kante und ohne Neonring:
  - türkiser Kern hinter dem Gehirn,
  - breiter Halo über die rechte Kartenhälfte,
  - ein sehr schwacher warmer Reflex.
  Alles zentriert auf das sichtbare Gehirn, leicht nach rechts versetzt; die Karte schneidet ab.
- **Varianten:**
  - **A** „Premium Balanced“: Kern 0,55, Halo 0,26, warm 0,07, Fläche 2,0 × 1,6 Gehirn.
  - **B** „Reference Glow“: Kern 0,72, Halo 0,40, warm 0,12, Fläche 2,4 × 1,9.
- **Kante:** links ruhig (5 % Weiß), nach rechts oben türkis; Spitze A 0,50, B 0,62. B zusätzlich mit weichem Glow
  oben rechts.
- **Entscheidung (28.10.2026):** **B „Reference Glow“ ist final**, in Debug und Release.
  - Der Prüf-Umschalter `FOCUS_QC_HERO_LIGHT` und die Variantenlogik sind entfernt.
  - Die Werte stehen fest in `HeroLight` (Kern 0,72, Halo 0,40, warm 0,12, Fläche 2,4 × 1,9, Kante 0,62 mit Glow).
  - Die feste Version ist pixelgleich mit den freigegebenen B-Aufnahmen (17e: Standard, Kontrast erhöht, AX).
- **Kontrast erhöhen:** Lichtraum und Glow aus, schlichte Haarlinie. Gemessen ist der Lichtbereich in A und B
  identisch.
- **Textkontrast** gegen den hellsten echten Hintergrund in der Textspalte (17e, p99):

  | | Titel | Beschreibung |
  |---|---|---|
  | V7.1 | 11,3 : 1 | 5,7 : 1 |
  | A | 11,5 : 1 | 5,8 : 1 |
  | B | 9,8 : 1 | 5,0 : 1 |

  Alle Werte liegen über 4,5 : 1.
- **Helligkeit über dem Gehirn** (17e, mittleres Grün): V7.1 38 → A 45 → B 61.
- **Gleichheit:** Gehirn und Licht sind bei allen sechs Empfehlungen pixelgleich (A und B, 17e und Pro Max).

## 8. V7.2 – Header, Wochenkalender, Navigation (Stand 28.10.2026)

**Unverändert:** Hero-Karte (B5, Reference Glow, Typografie, Button, Kartenhöhe, Position, Kante, Statuszeile),
Scroll-Schutz, Kalenderlogik und Daten, fünf Tabs.

- **Header:**
  - Begrüßung **30 pt bold** (vorher 28 semibold), neutral ohne Namen; Datum darüber unverändert.
  - Profilkreis 42 pt (Treffer 44 pt) mit tieftürkiser Füllung, Mint-Ring und Mint-Symbol, ohne Glow.
- **Wochenkalender:**
  - Wochentag-Buchstaben semibold mit Laufweite; der heutige Buchstabe in Mint.
  - Tageszahlen 18 pt medium: vergangen hell, zukünftig gedämpft.
  - **Heute** als Mint-Kachel in derselben Lichtsprache wie der Start-Button (38 pt, dunkle fette Zahl); der weiche
    Schatten fällt bei „Kontrast erhöhen“ weg.
  - Echte Trainingstage als 5-pt-Mint-Punkt.
  - Weiterhin nicht interaktiv. Es gibt keinen „ausgewählten Tag“, nur heute und echte Aktivität.
- **Navigation:**
  - Symbole 21 pt: regular, aktiv semibold und gefüllt, wo SF Symbols das bietet. Das eigene Training-Symbol bekommt
    eine kräftigere Linie (aktiv 1,8, sonst 1,45).
  - Labels 10,5 pt mit kleinem Innenabstand.
  - Aktiver Zustand weiter über Punkt, Farbe und Gewicht (D4); kein Glow.
- **Gefunden und behoben:** Bei `.xxLarge` stießen „Breathwork“ und „Fortschritt“ auf dem 17e aneinander. Ein
  Innenabstand von 3 pt und eine Mindestskalierung von 0,75 halten jetzt einen Zwischenraum.
- **Tests:** drei neue V7.2-Regressionstests in `HomeV7Tests` für Header, Kalender und Navigation.

## 9. V7.3 – Trainingsliste und Icon-System (Stand 28.10.2026, nicht committed)

**Unverändert:**
- Hero, Header, Kalender, Navigation, Scroll-Schutz.
- Empfehlungs- und Auswahlregel, Reihenfolge, Ziel beim Antippen, Protokolle, Daten.
- Kategorienamen (siehe Vorschlag unten, wartet auf Freigabe).

**Gestaltung:**
- **Karte:** in der Türkis-Familie der Hero-Karte, aber leiser – leichter vertikaler Verlauf, feiner Mint-Rand (bei
  „Kontrast erhöhen“ Haarlinie), Radius 22. Kein Lichtraum, kein Glow, damit die Hero-Karte führt.
- **Zeilen:** mindestens 66 pt. Titel 16,5 pt semibold, Unterzeile 13 pt (vorher 12) für bessere Lesbarkeit;
  Trennlinien eingerückt.
- **Icon-Kachel `DrillTile`:** 44 pt, Radius 13, tieftürkiser Verlauf und feiner Lichtrand oben – Tiefe ohne Schein.
  Symbole einheitlich 20 pt medium, einfarbig Mint.

### Icon-Konzept (SF Symbols, eine Familie, eine Farbe)

| Übung | Symbol | Bezug zur Aufgabe |
|---|---|---|
| Präzise Sakkaden | `eye` | Blick als Werkzeug; Blicksprünge zwischen zwei Zielen |
| Konvergenz & Divergenz | `arrow.down.right.and.arrow.up.left` | zusammen- und auseinanderlaufende Pfeile = nah ↔ fern |
| Peripheres Sehen & Tippen | `scope` | zentrale Fixation mit Blickfeld und Randmarken |
| Stroop-Klatschen | `hands.clap` | Klatschen bei Konflikt (Go/No-Go, Realitätsmodus) |
| VOR-Unterdrückung | `gyroscope` (neu, vorher `arrow.left.and.right`) | Drehung und Gleichgewicht: Kopf und Ziel drehen gemeinsam; die App misst im Display-Modus die Gerätedrehung |
| Unendlicher Daumen-Kreis | `infinity` | liegende Acht, der der Blick folgt |

- `rotate.3d` geprüft und verworfen: wirkt in 20 pt wie ein Globus.
- **Ehrliche Grenze:** `gyroscope` ist das detailreichste Symbol und in 20 pt etwas unruhig. `eye` ist korrekt, aber
  allgemein.
- **Vorschlag zur Freigabe, noch nicht erstellt:** ein eigenes Linien-Icon-Set für alle sechs, abgeleitet aus den
  bestehenden Instruktions-Illustrationen (`NeuroLineArt`), mit einheitlicher Strichstärke von 1,8 pt bei 24 pt:
  - zwei Punkte mit Sprungbogen (Sakkaden),
  - liegende Acht mit Punkt (Daumen-Kreis),
  - Finger zur Nase (Konvergenz),
  - Kreuz mit Randpunkt (Peripher),
  - Kopf mit Drehpfeil und Zielpunkt (VOR),
  - Farbwort-Karte (Stroop).

  Das wäre ein neues Asset bzw. neuer Zeichencode und braucht deine Freigabe.

### Kategorienamen – Vorschlag (nicht übernommen)

| Übung | Bisher (`shortDisplayName`) | Vorschlag | Fachliche Begründung |
|---|---|---|---|
| Präzise Sakkaden | Okulomotorische Kontrolle | **Blicksprünge** | Protokoll: gezielte horizontale Sakkaden zwischen zwei Zielen mit ruhiger Fixation; beschreibt die Tätigkeit, keine Wirkung |
| Konvergenz & Divergenz | Visuelle Kontrolle | **Nah-Fern-Fixation** | Protokoll: binokulare Nahfixation bei wechselndem Abstand (Finger zur Nase und zurück) |
| Peripheres Sehen & Tippen | Visuelle Aufmerksamkeitskontrolle | **Zentrale Fixation & Rand** | Protokoll: zentral fixieren, Ziele oder Bewegungen im Randbereich wahrnehmen; der bisherige Begriff ist zu lang (bricht auf dem 17e um, bei AX mitten im Wort) |
| Stroop-Klatschen | Fokussierte / Selektive Aufmerksamkeit | **Wort-Farb-Konflikt** | Protokoll: Wort und Schriftfarbe vergleichen (passt/Konflikt) bzw. Klatschen bei Konflikt; beschreibt die Aufgabe statt eines Konstrukts |
| VOR-Unterdrückung | Vestibulookuläre Koordination | **Kopf-Blick-Koordination** | Protokoll: Ziel fixieren, Kopf, Rumpf und Ziel drehen gemeinsam; Alltagssprache, keine Aussage über eine VOR-Messung |
| Unendlicher Daumen-Kreis | Okulomotorische Kontrolle | **Blickfolge** | Protokoll: einem gleichmäßig bewegten Ziel auf einer liegenden Acht mit den Augen folgen (Smooth Pursuit) |

- Alle Vorschläge beschreiben, was man tut, nicht was im Gehirn passiert. Sie behaupten keine Wirkung und keine
  Messung.
- **Umsetzung nach Freigabe:** nur als Home-Anzeigetext (wie die Kurztitel). Die fachlichen Kategorien im
  Datenmodell, in der Bibliothek und in den Einführungen bleiben unverändert.

**Weitere Befunde und Prüfung:**
- **Befund:** Mit der größeren Unterzeile bricht „Visuelle Aufmerksamkeitskontrolle“ auf dem 17e zweizeilig um. Bei
  AX-Größe trennt iOS das Wort ohne Bindestrich; das gab es schon in V6. Die kürzeren Kategorien würden beides lösen.
- **Tests:** zwei neue V7.3-Tests (Liste, eindeutige Icons). `HomeV6Tests` Zeilenhöhe 64 → 66 pt.
- **Ergebnis:** isoliert 583/583 grün, vier Builds erfolgreich.

### V7.3 – Freigegebene Home-Kategorien (28.10.2026, umgesetzt)

`DisplayNames.homeCategory` gilt nur in der Home-Trainingsliste, für Anzeige und VoiceOver. Unverändert bleiben
Drill-Namen, Anleitungen, Bibliothek (`category.shortDisplayName`), Datenmodell, Empfehlung und Speicherung.

| Übung | Home-Kategorie |
|---|---|
| Präzise Sakkaden | Blicksprünge |
| Konvergenz & Divergenz | Nah-Fern-Sehen |
| Peripheres Sehen & Tippen | Zentrum & Peripherie |
| Stroop-Klatschen | Wort-Farb-Konflikt |
| Unendlicher Daumen-Kreis | Blickfolgebewegung |
| VOR-Unterdrückung | *vorläufig unverändert:* Vestibulookuläre Koordination |

**Prüfung VOR-Unterdrückung** (gegen `VORCancellationTexts`):
- **Protokoll:** einen Punkt bzw. den Daumennagel fixieren und Kopf, Oberkörper und Gerät bzw. Hände **gemeinsam**
  langsam nach links und rechts drehen. Ausdrücklich nicht das Gerät unabhängig vom Kopf schwenken.
- **„Kopf-Blick-Koordination“:** nicht falsch, aber unscharf. Der Begriff passt genauso auf die normale VOR-Übung
  (Kopf bewegt sich, Ziel steht), also gerade das Gegenteil dieser Aufgabe. Er unterscheidet die Übung nicht.
- **Vorschlag:** **„Fixation bei Kopfdrehung“**, alternativ „Mitbewegtes Ziel“.
  - Beschreibt genau die Tätigkeit: Blick hält ein Ziel, das sich mit dem Kopf mitdreht.
  - Behauptet keine Messung oder Unterdrückung des Reflexes.
  - Passt einzeilig auf den 17e („40 s · Fixation bei Kopfdrehung“).
- Bis zur Freigabe bleibt die bisherige Kategorie.

**Einzeiligkeit 17e (Standardschrift):** Alle neuen Unterzeilen sind einzeilig, im Simulator und per Test gemessen
(Textbreite ≤ 246 pt bei 13 pt). Bei großen Schriftgrößen brechen sie natürlich an Wortgrenzen und Bindestrichen um,
nichts wird abgeschnitten. Die bisherige Silbentrennung mitten in „Aufmerksamkeitskontrolle“ entfällt.

### V7.3 – FOCUS-Icon-System (Entwurf, nicht integriert)

Konzepttafel `docs/design/screenshots/v7-3-icons/icon_entwurf.png`:
- SF aktuell und neuer Entwurf nebeneinander;
- Kachel 44 pt bei normalem und bei erhöhtem Kontrast;
- 24 pt, 20 pt und ohne Farbe.

Raster 24 pt, Linie 1,8 pt, runde Enden, eine Farbe; gefüllte Punkte nur für das Ziel bzw. den Reiz.

| Übung | Motiv |
|---|---|
| Präzise Sakkaden | zwei Fixationsziele mit einem Sprungbogen und Pfeil (schneller, gezielter Blicksprung) |
| Konvergenz & Divergenz | zwei Augen, deren Sehachsen auf ein nahes Ziel zulaufen; die Ferne gestrichelt |
| Peripheres Sehen & Tippen | Fixationskreuz im Zentrum, gestricheltes Blickfeld, Reiz am Rand |
| Stroop-Klatschen | Wortkarte mit Textzeilen und einem Farbpunkt, der nicht dazu passt (Konflikt) |
| VOR-Unterdrückung | Kopf im Profil, Blick auf ein mitgeführtes Ziel, Bogen mit Pfeil (gemeinsame Drehung) |
| Unendlicher Daumen-Kreis | liegende Acht mit einem wandernden Ziel |

Keine Hirn- oder Aktivierungsmotive. Alle sechs sind auch einfarbig unterscheidbar.

**Ehrliche Bewertung:**
- **Konvergenz** und **Peripher** sind stärker als die SF-Symbole.
- **Sakkaden** und **Daumen-Kreis** sind gleichwertig bis etwas besser; sie zeigen die Bewegung statt nur ein Auge.
- **Stroop** ist abstrakter als die Hände.
- **VOR** ist das schwierigste Motiv; bei 20 pt bleibt das Kopfprofil klein.

Vor einer Integration sollten VOR und Stroop noch eine Feinrunde bekommen.
- **Umsetzung nach Freigabe:** als eigene SwiftUI-`Shape`-Icons (vektoriell, Dynamic-Type-fähig, ohne Bild-Assets).

### V7.3 – VOR-Kategorie und Icon-Runde 2 (28.10.2026)

- **VOR-Kategorie auf Home:** **„Mitbewegtes Ziel“** (freigegeben). Auf dem 17e bei Standardschrift einzeilig
  (Simulator und Test); bei `.xxLarge` natürlicher Umbruch; VoiceOver liest die Kategorie mit. Drill-Name
  „VOR-Unterdrückung“ unverändert (Test).
- **Icon-Runde 2** (`docs/design/screenshots/v7-3-icons/icon_entwurf_r2.png`, nicht integriert):
  - Linie einheitlich **2,0 pt** (R1: 1,8 pt), Motive optisch im Bereich 3–21 zentriert.
  - Gefüllte Punkte nur für Ziel bzw. Reiz.
  - Sakkaden: Zielpunkt gefüllt (Richtung des Sprungs). Konvergenz: Augen als Kreise statt Mandelformen. Peripher und
    Daumen-Kreis: kräftigere Linie und größerer Reiz.
  - **Stroop R2-A:** Wortkarte (Reiz) und Klatschen (Reaktion). **Stroop R2-B:** Wortkarte mit zwei Antworten ✓ / ✕.
  - **VOR R2-A:** Kopf und Ziel über einem gemeinsamen Drehbogen. **VOR R2-B:** Kopf und Ziel fest verbunden, darüber
    ein Drehpfeil.

**Empfehlungen:**
- **Stroop: R2-B.** Bei 20 pt eindeutig (Haken und Kreuz stehen für „passt/Konflikt“) und ohne Buchstaben.
  - Es fehlt der motorische Anteil des Klatschens.
  - R2-A zeigt beides, ist aber bei 20 pt zu kleinteilig; die Klatschstriche lesen sich wie Schraffur.
  - Ehrlich: Das SF-Symbol `hands.clap` ist bei 20 pt **besser erkennbar** als R2-A. R2-B ist gleichwertig, aber
    inhaltlich präziser, weil der Kern der Aufgabe der Vergleich ist.
- **VOR: R2-B.** Die durchgezogene Verbindungslinie zwischen Kopf und Ziel zeigt „bewegen sich als Einheit“. Damit gibt
  es keine Verwechslung mit Blickstabilisierung bei feststehendem Ziel; dort wäre das Ziel getrennt und
  ortsfest.
  - Bei 20 pt bleibt R2-B klar (ein Kreis, ein Punkt, eine Linie, ein Pfeil).
  - R2-A wirkt bei 20 pt wie ein Gesicht.

**Technische Architektur – Vergleich (noch keine Entscheidung):**

| | A · SwiftUI-`Shape` | B · Vektor-Assets (SVG/PDF im Asset-Katalog) |
|---|---|---|
| Skalierung | verlustfrei, Strichstärke pro Größe steuerbar | verlustfrei; Strich skaliert mit, außer bei Symbol-Template |
| Wartbarkeit | Code-Review und Tests im Repo; Änderungen ohne Design-Tool | Pflege im Design-Tool; Diffs schwer lesbar |
| Performance | vernachlässigbar (wenige Pfade) | vernachlässigbar |
| Konsistenz | Raster und Linie zentral als Konstanten | je Datei, Konsistenz manuell |
| Wiederverwendung | überall in SwiftUI; nicht in Widgets ohne Code, nicht außerhalb der App | überall, auch Widgets, Website, Marketing; als **SF Custom Symbol** sogar mit Dynamic Type und Gewichten |
| Accessibility | eigene Beschriftung je Verwendung | als Custom Symbol identisch zu SF Symbols (Large Content Viewer, Gewichte) |

**Tendenz:** **B als SF Custom Symbols**. Es passt zur bestehenden SF-Symbol-Nutzung, skaliert mit Dynamic Type und
ist außerhalb der App wiederverwendbar. A ist schneller zu iterieren und bleibt für Entwürfe sinnvoll. Die
Entscheidung liegt bei dir.

### V7.3 – Abschluss (28.10.2026)

- **Freigegeben und integriert:** Trainingsliste (V7.3-Gestaltung) und die sechs Home-Kategorien:
  - Blicksprünge
  - Nah-Fern-Sehen
  - Zentrum & Peripherie
  - Wort-Farb-Konflikt
  - Mitbewegtes Ziel
  - Blickfolgebewegung
- **In der App bleiben vorerst die SF Symbols.**
- **Freigegebene Icon-Richtungen** (nur Entwurf, `screenshots/v7-3-icons/icon_entwurf_r2.png`):
  - Sakkaden R2, Konvergenz R2, Peripherie R2, Daumen-Kreis R2
  - **Stroop B:** Wortkarte mit ✓ und ✕
  - **VOR B:** Kopf und Ziel verbunden, mit Drehpfeil

## 10. Nächste Phase – FOCUS-Icon-System (Plan, nicht begonnen)

**Technischer Prototyp zuerst für Stroop B und VOR B** als wiederverwendbare Vektor-Assets, bevorzugt **SF Custom
Symbols**. Dazu wird aus den R2-SVG-Pfaden ein Symbol-Template exportiert und in den Asset-Katalog von `FocusUI`
übernommen (`Image("…", bundle: .module)`).

**Prüfkriterien:**
- **Lesbarkeit:** bei 20 und 24 pt in der 44-pt-Kachel sowie bei 17 und 28 pt (Navigation, große Schrift).
- **Skalierung:** Dynamic Type von xSmall bis AX5 mit `.imageScale` bzw. `.font`-Bindung. Prüfen, ob die 2-pt-Linie
  mitskaliert oder auf Mindeststärke bleibt.
- **Gewichtsstufen:** ein Custom Symbol braucht mindestens Regular-Varianten in S, M und L; Ultralight/Black optional.
  Prüfen, ob die Interpolation aus Light und Bold (Template 4+) saubere Mittelgewichte ergibt.
- **Erhöhter Kontrast:** Darstellung in der Kachel mit Haarlinie, monochrom und hierarchisch.
- **Wiederverwendbarkeit:** dieselben Assets für Home-Liste, Trainingsbibliothek, Einführungen und Widgets.
- **Wartbarkeit:** Quell-SVGs und Exportskript im Repo, damit Änderungen nachvollziehbar sind.
- **Kompatibilität:** iOS-Mindestziel 17.
  - Custom Symbols werden seit iOS 13 unterstützt.
  - Variable Gewichtsinterpolation und Symbol-Effekte erst ab iOS 17; die Effekte nutzen wir nicht.
  - Zu prüfen ist die SwiftPM-Ressourcenverarbeitung (`.process("Resources")`) für `.symbolset`.

**Abnahme:** Vergleich SF ↔ Custom in echten Simulator-Screenshots (17e, Pro Max), Kontrast und große Schrift; erst
danach Entscheidung zur Asset-Architektur und schrittweise Übernahme der übrigen vier Icons.

## 11. V7.3.1 – FOCUS Custom Symbols, Prototyp (29.10.2026, nicht committed, nicht aktiviert)

**Machbarkeit (geprüft):**
- **Paketstruktur:** SF Custom Symbols funktionieren im bestehenden Swift-Paket ohne Architekturänderung.
  - `Sources/FocusUI/Resources/FocusSymbols.xcassets` wird über `.process("Resources")` von `swift build` und
    `xcodebuild` mit `actool` übersetzt.
  - Beide Symbole liegen im `Assets.car` als **Vector Glyph**, auch im Release-Bundle.
  - Laden über `Image(name, bundle: .module)`.
- **iOS 17:** Custom Symbols gibt es seit iOS 13. Verwendet werden nur Größe und Gewicht per `.font` sowie Farbe per
  `.foregroundStyle`; keine Symbol-Effekte.
- **Bestehende Ressourcenprüfungen:** Die Tests auf `neuro-*` greifen nicht, weil der Katalog `FocusSymbols` heißt.

**Quellen (nachvollziehbar, editierbar):**
- `design/icons/source/focus-icons.swift`: Vektorquelle im 24er-Raster, Linie 2,0, runde Enden. Sie wandelt die
  Striche in gefüllte Konturen um (CoreGraphics `copy(strokingWithWidth:)` und `union`) und schreibt die
  SF-Symbol-Vorlage.
- `design/icons/templates/*.svg`: erzeugte Vorlagen. Ein Test stellt sicher, dass Vorlage und Katalog identisch sind.
- Erneut erzeugen: `swift design/icons/source/focus-icons.swift design/icons/templates`, dann in die `.symbolset`
  kopieren.

**Schnittstelle:** `FocusSymbol` (`Design/FocusSymbols.swift`).
- `.stroopConflict` und `.vorMovingTarget`.
- `image` liefert das Custom Symbol oder automatisch das SF-Fallback (`hands.clap`, `gyroscope`).
- `forDrill(_:)` ordnet Übungen ihr Symbol zu.
- `preview(for:)` aktiviert die Symbole nur in DEBUG mit `FOCUS_QC_FOCUS_ICONS=1`.
- `DrillTile(symbol:custom:)` nimmt das Custom Symbol optional entgegen.
- **Release:** Der Schalter ist nicht enthalten (geprüft); die reguläre App zeigt unverändert SF Symbols.
- **Eignung:** Home, Trainingsbibliothek und Einführungen über dasselbe `FocusSymbol.image`. Widgets bräuchten den
  Katalog im Widget-Target; das Swift-Paket kann dort mit eingebunden werden. Noch nicht integriert.

**Optische Größe:** Erste Fassung (Raster → 84 Einheiten) wirkte bei 20 pt nur 15 pt groß; angepasst auf 115 Einheiten
(≈ 1,15 × Punktgröße). Gemessen im System-Renderer: Stroop 20 × 21 pt, VOR 19 × 20 pt bei 20 pt; SF `gyroscope`
24 × 24 pt, `hands.clap` 31 × 29 pt.

**Gewichte und Skalierung:**
- **Gewichte:** Nur die Regular-M-Vorlage ist nötig. Ultralight und Black zeigen dieselbe Kontur (geprüft); die Linie
  bleibt fest bei 2,0 im Raster.
- **Ausbaustufe für echte Gewichtsinterpolation:** zusätzlich Ultralight-S und Black-S mit gleicher Punktstruktur.
  Für die Kachel (fest 20 pt medium) nicht nötig.
- **Dynamic Type:** In der Kachel bleiben Icons **bewusst fest** (44-pt-Kachel, 20 pt). Geprüft bei Standard,
  `.xxLarge` und AX: Die Kachel bleibt stabil, nur der Text wächst. An anderen Stellen (z. B. Navigation) würden die
  Symbole mit `.font(.body)` usw. wie SF Symbols mitwachsen.
- **Erhöhter Kontrast:** Darstellung wie SF in der Kachel mit Haarlinie. Einfarbig sind beide gut unterscheidbar.

**Lesbarkeit:**
- **Stroop B:** bei 20 pt klar (Karte, ✓, ✕), ohne Buchstaben. Gegenüber `hands.clap` deutlich kleiner und leichter;
  der motorische Anteil fehlt.
- **VOR B:** bei 20 pt klar (Kopfkreis, Verbindung, Ziel, Drehpfeil); keine Verwechslung mit feststehendem Ziel.
  Wirkt in der Kachel leichter als `gyroscope`.
- **Gemeinsamer Befund:** Neben SF-Symbolen in derselben Liste wirken die Custom Symbols etwas kleiner und dünner.
  Vor der Übernahme die optische Größe auf etwa 1,25 × anheben und die Linie in der Vorlage auf etwa 2,2 setzen, oder
  das ganze Set gleichzeitig umstellen, damit nichts gemischt wird.

**Empfehlung zur Architektur (noch nicht festgelegt):** **SF Custom Symbols im FocusUI-Katalog**, erzeugt aus der
Swift-Vektorquelle im Repo.
- Gründe: funktioniert nachweislich (Swift-Paket, Debug, Release, iOS 17), verhält sich wie SF Symbols (`.font`,
  Farbe, Large Content Viewer) und ist überall in der App wiederverwendbar.
- Die Quelle bleibt diff-fähig und testbar.
- **Alternative:** reine SwiftUI-`Shape`s. Sie wären nur nötig, wenn variable Strichstärken pro Größe gewünscht sind.

### V7.3.1 – Vollständiges Set (29.10.2026, Debug-Prototyp, nicht aktiviert)

**Alle sechs Neurodrills** als SF Custom Symbols in `FocusSymbols.xcassets`, erzeugt aus
`design/icons/source/focus-icons.swift`:

| Übung | Symbol | Motiv |
|---|---|---|
| Präzise Sakkaden | `focus.saccades.jump` | zwei Ziele, Sprungbogen mit Pfeil zum gefüllten Ziel |
| Konvergenz & Divergenz | `focus.convergence.near` | zwei Augen, Sehachsen zum nahen Ziel, Ferne-Marke darüber |
| Peripheres Sehen & Tippen | `focus.peripheral.field` | Fixationskreuz, gestricheltes Blickfeld, Reiz am Rand |
| Stroop-Klatschen | `focus.stroop.conflict` | Wortkarte, ✓ / ✕ (Variante B) |
| VOR-Unterdrückung | `focus.vor.movingtarget` | Kopf und Ziel verbunden, Drehpfeil (Variante B) |
| Unendlicher Daumen-Kreis | `focus.pursuit.eight` | liegende Acht, wanderndes Ziel |

**Vereinheitlichung:**
- Linie für alle 2,1 im Raster (vorher 2,0); optische Größe 1,25 × Punktgröße (vorher 1,15).
- Gewichtung angeglichen: Stroop-Karte und Antworten verkleinert, Ziele von Sakkaden und Daumen-Kreis vergrößert.

**Gemessen** (System-Renderer, 20 pt medium; Ausdehnung / Tintenfläche):

| Symbol | Ausdehnung | Tintenfläche |
|---|---|---|
| Sakkaden | 23 pt | 119 pt² |
| Konvergenz | 24 pt | 128 pt² |
| Peripher | 24 pt | 149 pt² |
| Stroop | 22 pt | 173 pt² |
| VOR | 21 pt | 134 pt² |
| Daumen-Kreis | 21 pt | 124 pt² |

- Spanne der Tintenfläche beim Custom-Set: Faktor 1,45.
- Zum Vergleich die bisherigen SF Symbols: 24–31 pt Ausdehnung, 87–223 pt² Tintenfläche, Faktor 2,6.

**Schnittstelle:** `FocusSymbol` mit sechs Fällen; `forDrill` ordnet alle sechs zu.
- Jeder Fall hat als Fallback genau das SF-Symbol, das die App heute zeigt (Test).
- Die Vorschau gibt es nur in DEBUG mit `FOCUS_QC_FOCUS_ICONS=1`.
- Im Release ist der Schalter nicht enthalten; die sechs Vektor-Symbole sind im Paket, werden aber nicht verwendet.

### V7.3.1 – Feinrunde Sakkaden und Daumen-Kreis (29.10.2026)

- **Präzise Sakkaden:**
  - Statt des dünnen Winkels eine **gefüllte Pfeilspitze** in Richtung der Bogentangente. Zwischen Pfeilspitze und
    gefülltem Ziel bleibt eine sichtbare Lücke.
  - Ziel etwas tiefer und kleiner (Radius 2,6 statt 3,1), damit Ziele und Bogen ausbalanciert sind.
- **Unendlicher Daumen-Kreis:**
  - Die Linie der liegenden Acht ist rund um den Zielpunkt **ausgespart** (Aussparung Radius 4,0, Punkt Radius 2,4).
    Der Punkt steht damit frei, ohne Gewicht hinzuzufügen.
  - Die Acht ist minimal breiter und höher (2,8–21,2) für eine klarere Schleifenform.
- **Unverändert:** Die übrigen vier Templates sind byte-identisch (Prüfsumme vor/nach); die Schnittstelle
  `FocusSymbol` ist unverändert; weiterhin nur das Gewicht Regular.
- **Gemessen** (20 pt, Ausdehnung / Tintenfläche):

  | Symbol | Ausdehnung | Tintenfläche |
  |---|---|---|
  | Sakkaden | 23 pt | 113 pt² |
  | Konvergenz | 24 pt | 128 pt² |
  | Peripher | 24 pt | 149 pt² |
  | Stroop | 22 pt | 173 pt² |
  | VOR | 21 pt | 134 pt² |
  | Daumen-Kreis | 22 pt | 111 pt² |

  Die Spanne des Gewichts bleibt im Rahmen (Faktor 1,56).
- **Reproduzierbarkeit:** Erneutes Erzeugen aus der Quelle ist byte-identisch mit den eingecheckten Vorlagen;
  Vorlagen und Katalog stimmen überein (Test).

### V7.3.1 – Produktive Aktivierung (29.10.2026)

- **Aktiv in allen Builds:** Alle sechs FOCUS-Icons sind gemeinsam aktiv, in Debug und Release.
  `DrillTile(symbol:custom: FocusSymbol.forDrill(drill.id))`; der Debug-Schalter `FOCUS_QC_FOCUS_ICONS` und
  `preview(for:)` sind entfernt.
- **Release:** `Assets.car` enthält alle sechs `Vector Glyph`s. Die echte Release-App im Simulator (17e, echte, leere
  Daten) zeigt die neuen Icons.
- **Fallback praktisch geprüft:** Eine isolierte Kopie ohne `FocusSymbols.xcassets` (ohne Codeänderung) zeigt alle
  sechs bisherigen SF Symbols (`eye`, `arrow.down.right.and.arrow.up.left`, `scope`, `hands.clap`, `gyroscope`,
  `infinity`).
- **Unverändert:** Die Icons sind dekorativ (`accessibilityHidden`). VoiceOver liest weiter Name, Dauer und Kategorie
  der Zeile. Ebenfalls unverändert: Bibliothek, Einführungen, Navigation und das Gewicht Regular.
