# A1.4 · Analyse Home-Hero und Home-Gesamteindruck

Stand 27.10.2026 · **reine Analyse, keine Layoutänderung.** Grundlage: echte App (Simulator, Debug, Fixtures
`v5-home` / `v5-home-vor` / `v5-home-long`), Screenshots `screenshots/a1.4/`, gemessene Kartenhöhen aus dem
DEBUG-Protokoll (`QC hero final height`).

## 1. Layout-Konsistenz kurze ↔ lange Titel

| Gerät | Stroop-Klatschen | VOR-Unterdrückung | Peripheres Sehen & Peripheres Tippen | Spanne |
|---|---|---|---|---|
| iPhone 17e | 265 pt · nebeneinander | 308 pt · nebeneinander | 388 pt · **gestapelt** | +46 % |
| iPhone 18 Pro | 265 pt · nebeneinander | 308 pt · nebeneinander | 388 pt · **gestapelt** | +46 % |
| iPhone 18 Pro Max | 265 pt · nebeneinander | 277 pt · nebeneinander | 294 pt · nebeneinander | +11 % |

**Befund:** Auf kleinen und mittleren Geräten wechselt die Karte je nach Tagesempfehlung zwischen zwei Kompositionen
(Gehirn rechts ↔ Gehirn oben, 200–207 pt ↔ 157 pt) und wächst bis +46 %. Ursache ist allein die Titellänge
(> 3 Zeilen → gestapelt). Auch der Fall dazwischen (VOR: Titel + Kategorie + Fakten je 2 Zeilen) macht die Karte
+16 % höher. Lesbarkeit und Dynamic Type sind in allen Fällen erfüllt – die Inkonsistenz ist rein kompositorisch.

**Vorschläge (nicht umgesetzt, Freigabe nötig):**
1. **Mindesthöhe** der Karte im Nebeneinander-Modus (~300 pt): kurze und mittlere Titel teilen sich dieselbe Höhe,
   die Karte „springt“ zwischen Tagen kaum noch. Kein Einfluss auf Dynamic Type (wächst weiter).
2. **4 Titelzeilen nebeneinander** bei Standardgrößen zulassen (statt 3): der längste Titel bliebe auf 17e/18 Pro in
   der Signatur-Komposition (Karte ~360 pt). Ab `.xxLarge` bleibt die vertikale Anordnung.
3. **Gestapelter Modus:** Gehirn 157 → ~185 pt, damit der Wechsel nicht zusätzlich die Bildwirkung reduziert.
4. Fakten- und Statuszeile im Nebeneinander-Modus unter das Gehirn auf volle Breite ziehen (das Gehirn endet bei
   ~172–195 pt) – spart eine Zeile bei VOR. Größerer Eingriff ins Layout, daher zuletzt.

## 2. Anatomische Bildwirkung (nur Komposition und Größe)

| | 17e | 18 Pro | 18 Pro Max | gestapelt (17e/18 Pro) |
|---|---|---|---|---|
| Slot-Kante | 200 pt | 207 pt | 228 pt | 157 pt |
| sichtbare Gehirnbreite (75 %) | ~150 pt (6 % rechts angeschnitten) | ~155 pt | ~171 pt | ~118 pt |
| Anteil an der Kartenbreite | 42 % | 42 % | 42 % | 33 % |

**Bewertung:** Nebeneinander ist das Gehirn auf allen drei Geräten präsent und klar als Hauptbild lesbar, die
Proportion ist konstant (42 % der Breite). Die Referenz wirkt präsenter, weil ihr Bild (Kopf + Gehirn) die volle
Kartenhöhe füllt (~50 % der Fläche gegenüber ~21 % bei uns). Zwei Dämpfer der Präsenz ohne Größenänderung:
die linke Ausblendmaske (Frontallappen nur ~70 % deckend) und – im gestapelten Fall – die kleinere Darstellung.
Vorschlag: linke Maske von 0,30–0,70·w auf ~0,42–0,72·w verschieben (Frontallappen voll sichtbar, Abstand zum Text
bleibt durch die Textreserve gesichert); im gestapelten Fall s. Vorschlag 1.3.

## 3. Home-Gesamteindruck

| Element | Material / Form | Typografie | Farbe | Bewertung |
|---|---|---|---|---|
| Hero-Karte | Verlaufsfläche + Licht, 26-pt-Radius, Gehirn, Kapsel-Button | 24 pt Titel, ruhige Sekundärzeilen | Graphitgrün, Mint-Label | **Premium**, klarer Fokus |
| Trainingsaktivität | V5-Kartenmaterial, Haarlinie | **40-pt-Zahl** dominiert, wirkt größer als der Hero-Titel | graue Balken, Grün nur „heute“ | solide, aber Hierarchie-Konkurrenz zum Hero; Diagrammfläche wirkt leer bei wenig Daten |
| Zuletzt trainiert | Zeilenkarte, SF-Symbol im Kreis | 18 pt Titel | Grün | funktional, das generische Symbol fällt neben dem Gehirn ab |
| Focus Readiness | Zeilenkarte | 12 pt Erklärtext | **Blau** (Mess-Akzent) | korrekt (ehrlicher Leerzustand), farblich ein zweiter Akzent auf Home |
| Navigation | transluzente Leiste, Haarlinie, 5 Linien-Glyphen | 10 pt | Mint aktiv | ruhig und konsistent; das eigene Training-Glyph passt zur Linienwelt, nicht zum 3D-Gehirn – für Icons richtig |

**Gesamturteil:** Die Designsprache ist einheitlich (Material, Radien, Haarlinien, Satzschreibung, Farbsystem). Der
Hero ist jetzt deutlich hochwertiger als der Rest – das ist als Hierarchie gewollt, macht aber die zweite Ebene
sichtbar „einfacher“. Größte Hebel für einen geschlossenen Premium-Eindruck:
1. Aktivitätszahl 40 → ~34 pt (Light), damit der Hero die größte Typo-Ebene bleibt.
2. Aktivitätsdiagramm bei wenig Daten kompakter / ruhiger (weniger Leerfläche).
3. „Zuletzt trainiert“ mit der Linienzeichnung bzw. A2-Kachel des Drills statt SF-Symbol (sobald A2 existiert).
4. Readiness-Zeile: Blau beibehalten (Bedeutung „Messung“), aber Symbol und Zeile zurückhaltender, oder Zeile
   unter die Aktivität in eine gemeinsame „Messung“-Gruppe.
