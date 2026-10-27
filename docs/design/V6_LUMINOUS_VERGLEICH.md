# V6 · Luminous Neuroscience · Lichtvarianten A / B / C

Stand 27.10.2026 · **Vergleich zur Freigabe.**
- Kein Asset überschrieben, keine produktive Integration, kein App-Code geändert, kein Commit.
- Arbeitsdateien (nicht in Git): `Drafts/a1/tools/render_luminous.py`, `luminous_spill.py`, `composite_luminous.py`
  (Iteration 1 als `*_v1.py`) und die Ergebnisse in `Drafts/a1/renders/v6-luminous/`.
- Vergleichsbilder: `docs/design/screenshots/v6-luminous/` (nicht in Git).

## 1. Aufbau – was unverändert bleibt

- **Geometrie:** A1.1b-v2 (Variante B). SHA-256 vor und nach allen Renderings: `brain_full.ply OK`, `brain_left.ply OK`.
- **Material, Kamera, Komposition, Licht:** Neural Elegance B (Coat 0,08), A1.3-Kamera (162°/12°, 85 mm,
  Abstand 0,5764 m, Shift −0,055/0,015), 75 %-Komposition, Signature-Licht und Belichtung −0,3. Das freigegebene
  Rendering `A13_75_ev-0.3_1440.png` liegt **unverändert** als Basis darunter.
- **Leuchtende Details:** zwei getrennte Durchgänge, ein Rendering pro Variante, gleiche Kamera.
  1. *Linien und Punkte:* Das Gehirn dient als Holdout, verdeckt also, wird aber nicht gerendert. Die Linien folgen
     den **Gyruskämmen**: kürzester Weg über das echte Mesh mit Kosten, die in Sulci stark steigen, danach geglättet.
     Die Knoten sitzen gleichmäßig verteilt auf Kämmen (Poisson-Abstand, fester Seed 1977).
  2. *Streulicht:* Das Gehirn mit unverändertem Material wird **nur** von kleinen Punktlichtern an denselben Knoten
     beleuchtet. Das ergibt das weiche Licht auf den benachbarten Windungen.
- **Compositing:** additiv im vormultiplizierten Raum mit weichen Gauß-Glows in mehreren Radien und weicher
  Schulter statt hartem Clipping. Das Ergebnis hat einen **echten Alphakanal**. Der Export auf 720 px läuft wie
  beim A1-Asset.
- **Rein dekorativ:**
  - keine Areale, keine Zuordnung zu Funktionen oder Drills, keine Beschriftung;
  - Gold sitzt auf maximal verteilten Knoten (Farthest-Point), bildet also nie eine Region;
  - die Linien sind keine nachgewiesenen Verbindungen.

| | Knoten | Verbindungen | Gold | beleuchtete Pixel | Datei 720 px |
|---|---|---|---|---|---|
| A · Subtle | 55 | 22 | 2 | 0,6 % | 297 KB |
| B · Signature | 100 | 66 | 7 | 2,1 % | 304 KB |
| C · Immersive | 150 | 147 | 14 | 6,0 % | 336 KB |

**Iteration 1, verworfen:** gerade Sehnen zwischen den Punkten wirkten wie ein generisches „Plexus“-Netz, also wie
Sternbilder. Die Linien brannten ins Weiße, und das Streulicht machte die Oberfläche milchig.
- Iteration 2 führt die Linien entlang der Kämme.
- Die Linien bleiben gesättigt in Mint.
- Das Streulicht ist schwächer.
- Das Gold ist enger gebündelt.

## 2. Qualitätskontrolle

Bewertet an der 1440-px-Tafel, an Detailausschnitten (2×) und an den echten App-Screens (17e / 18 Pro / 18 Pro Max).

| Kriterium | A · Subtle | B · Signature | C · Immersive |
|---|---|---|---|
| Anatomische Glaubwürdigkeit | sehr hoch, wie A1 | hoch; Oberfläche minimal heller | gut; Netz konkurriert stellenweise mit den Windungen |
| Gyri/Sulci sichtbar | voll | voll | etwas überlagert (Temporallappen unten) |
| Natürlichkeit der Linien | ruhig, aber in App-Größe kaum lesbar | folgt den Kämmen klar, wirkt gezeichnet | dicht, teils „blitzartig“ verästelt |
| Lichtpunkte | fein | fein, gut verteilt | viele; Gold an einzelnen Stellen fleckig |
| Räumliche Tiefe | gering | gut (Tiefenabfall + Streulicht) | stärkste Präsenz |
| Premium-Wirkung | edel, aber kaum Unterschied zu A1 | **am stimmigsten**: wissenschaftlich und leuchtend zugleich | effektvoll, nähert sich der Referenz, wirkt aber eher „Tech-Visual“ |
| Generischer KI-Look vermieden | ja | ja | grenzwertig (Dichte) |
| Lesbarkeit bei 200 pt (App) | Effekt verschwindet fast | Netz klar erkennbar, Gold kaum | Netz deutlich, ruhig genug |

**Echte V6-Hero-Karte:**
- Der Abstand Text–Gehirn bleibt unverändert, weil das Layout gleich ist.
- Die Beschreibung bleibt in allen Varianten gut lesbar, weil das Leuchten nur auf dem Gehirn liegt.
- Der Kontrast zur Karte steigt von A1 → C leicht.
- Die Goldakzente sind in App-Größe nur bei C wirklich wahrnehmbar.

## 3. Empfehlung

**B · Signature Neural als gemeinsame Grundlage für alle sechs Neurodrills.** Davor ein kleiner, letzter
Feinschliff, nur bei den Parametern der Lichtebene:
1. Gold in B etwas präsenter: Knoten-Emission Gold +30 %, 1–2 Knoten mehr. Bei 200 pt ist Gold sonst kaum sichtbar.
2. Linien-Emission in B um etwa 15 % anheben, damit das Netz auf dem 17e etwas klarer trägt.
3. Datei-Budget: B liegt mit 304 KB knapp über 300 KB. Lösung beim finalen Export über eine sichtbar verlustfreie
   Optimierung (oxipng), sonst leicht weniger Glow-Radius.

**Begründung:**
- A unterscheidet sich in App-Größe zu wenig von A1.
- C kommt der Referenz-Leuchtkraft am nächsten, wird auf sechs Kacheln nebeneinander aber zu laut. Seine Dichte
  rückt es in Richtung generischer Tech-Visuals.
- B verbindet anatomische Glaubwürdigkeit mit sichtbarer, gezeichnet wirkender Lichtstruktur. Es skaliert am besten
  von der großen Hero-Karte bis zur kleinen Bibliothekskachel.

## 4. Plan für alle sechs Neurodrills (nach Freigabe)

1. **Gemeinsame Basis:** dasselbe Gehirn, dasselbe Material, dieselbe Lichtcharakteristik B und derselbe Seed für
   die Knotenverteilung. Alle sechs wirken dadurch als Familie.
2. **Unterscheidung nur durch fachlich korrekte Aufgaben-Grafik neben bzw. vor dem Gehirn, nie durch Areale:**
   - Präzise Sakkaden: zwei Fixationsziele mit Sprungbahn
   - Konvergenz & Divergenz: Nah- und Fernziel auf der Blickachse
   - Peripheres Sehen & Tippen: zentrales Kreuz mit Randziel
   - Stroop-Klatschen: Farbwort-Karte
   - VOR-Unterdrückung: Kopfdrehung mit mitlaufendem Ziel
   - Unendlicher Daumen-Kreis: liegende Acht

   Linienart wie die bestehenden Instruktionsvisuals, in Mint auf einer eigenen Ebene.
3. **Flächen:** Home-Hero (720 px), sechs Trainingskacheln, Drill-Einführungen. Aktive Trainingsscreens bleiben
   unverändert und ablenkungsarm.
4. **Ablauf:** zuerst ein Asset (Home-Hero B) mit Prüfsummen, Größenbudget und echten Screenshots; danach die sechs
   Varianten; jeweils mit Freigabe. Die Bildnachweis-Zeile zu Colin 27 bleibt gültig.
