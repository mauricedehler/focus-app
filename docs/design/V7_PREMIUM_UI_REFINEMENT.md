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
