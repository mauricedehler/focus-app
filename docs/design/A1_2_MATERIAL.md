# A1.2 · Materialentwicklung (Colin 27, Geometrie A1.1b-v2)

Stand 27.10.2026 · **noch nicht committet, nicht in der App, keine Lichtinszenierung (A1.3).**
Arbeitsdateien in `Drafts/a1/` (nicht in Git): `tools/render_material.py`, `tools/card_mock.py`, Bilder in
`renders/a1.2/` (`vergleich_material.png`, `home_karte.png`, `simulator_B_lighten.png`).

## 1. Rahmenbedingungen

- **Geometrie eingefroren:** `variants/B_clean/*.ply` schreibgeschützt; SHA-256 vor und nach allen Renderings geprüft
  (`B_clean.frozen.sha256`). Keine Änderung an Windungen, Furchen, Kleinhirn, Hirnstamm oder Topologie.
- **Identisch für alle drei Materialien:** Kameras (Hero 12°/18°, Seite, Dreiviertel 140°/18°, Detail 135 mm), drei
  weiße Flächenlichter fest an der Kamera, Welt fast schwarz, Belichtung −0,7, AgX, Cycles 256 Samples, Seed 1977,
  transparenter Hintergrund.
- **Ausgeschlossen:** Emission, Bloom/Glare, farbige Lichter, Lichtpunkte, Partikel, Verbindungslinien.
- Feinstruktur und Furchen-Abdunklung sind reine **Shading-Effekte** (Bump, Ambient Occlusion) – das Mesh bleibt
  unverändert.

## 2. Die drei Materialien

| | A · Clinical Graphite | B · Neural Elegance | C · Translucent Neuro |
|---|---|---|---|
| Grundfarbe (Windung → Furche) | `#454B48` → `#2A2F2D` | `#3E5248` → `#22302A` | `#3E5248` → `#22302A` |
| Rauheit | 0,74 (matt) | 0,52 ± 0,08 (Feinstruktur) | 0,56 ± 0,06 |
| Reflexion | Specular 0,22 | Specular 0,38 · Coat 0,12 (R 0,32) · Sheen 0,08 | Specular 0,34 · Coat 0,08 |
| Feinstruktur (Bump) | – | 0,06 | 0,04 |
| Subsurface | – | – | 0,30 · Radius 1,5 mm (undurchsichtig, keine Region transparent) |

## 3. Bewertung (1 = schwach … 5 = stark)

| Kriterium | A | B | C |
|---|---|---|---|
| Anatomische Erkennbarkeit | 4 | **5** | 4 |
| Premium-Wirkung | 3 | **4** | 4 |
| Natürlichkeit des Materials | 3 (steinern/tonig) | 4 (aus nächster Nähe leicht feucht-glänzend) | 4 |
| Plastische Tiefenwirkung | 3 | **5** | 4 |
| Gyri und Sulci | 3 | **5** | 4 |
| Erkennbarkeit bei 200 pt | 3 | **5** | 4 |
| Harmonie mit FOCUS V5 | 3 (Grau bricht die Grünpalette) | **5** | 5 |
| Kein KI-/Sci-Fi-Look | **5** | 4 (mehr Sättigung würde „Jade-Figur“ wirken) | 4 |

**Messwert Detailkontrast** (Hochpass-Mittel der Luminanz im 621-px-Asset, entspricht 207 pt @3x – je höher, desto
besser sind Windungen bei Anzeigegröße lesbar): A 0,015 · **B 0,022** · C 0,020.
RMS-Kontrast: A 0,73 · B 0,79 · C 0,79.

**Ehrliche Einordnung:** B ist bei Anzeigegröße klar die beste Variante. C unterscheidet sich von B nur durch etwas
weichere Kanten und bringt keinen eigenen Gewinn. A ist präzise, wirkt aber wie Stein oder Ton und fällt aus der
grünen V5-Palette. Aus nächster Nähe (Detailaufnahme) zeigt B einen leicht feuchten Glanz (Coat); bei 200 pt fällt
das nicht auf, für A1.3 empfehle ich trotzdem Coat 0,12 → ~0,08.

## 4. Home-Karte: Lighten vs. Alphakanal

Getestet im originalgetreuen Nachbau der Karte (Farben, Verläufe, Masken und Slot-Maße aus `TodaysFocusCard.swift`,
370 pt) und gegengeprüft im echten Simulator (iPhone 18 Pro, DEBUG-Vorschau `FOCUS_QC_HERO_IMAGE`, B-Asset,
Lighten = aktueller Code) – Nachbau und Simulator stimmen überein. **Produktiver SwiftUI-Code unverändert.**

| Material | Anteil Gehirnfläche dunkler als Karte | Kontrastverlust durch Lighten | Detailverlust |
|---|---|---|---|
| A | 5,8 % | 0,7 % | 1 % |
| B | 4,8 % | 0,4 % | < 1 % |
| C | 5,3 % | 0,5 % | < 1 % |

**Befund:** Bei diesen Materialien ist der Unterschied **messbar sehr klein** – die Schatten-Untergrenze aus dem
Briefing wirkt. Mein erster visueller Eindruck („Lighten flacht die Furchen sichtbar ab“) hat sich in der Messung
nicht bestätigt.
**Empfehlung trotzdem: Alphakanal (normale Überlagerung)** für das finale Asset. Er gibt die Gehirnanatomie und
Materialwirkung exakt wieder; Lighten ist nur eine Absicherung für Bilder ohne sauberen Alphakanal, schneidet aber
jede künftig gewollte tiefere Schattierung (A1.3) ab und verschiebt Farbtöne kanalweise (bei Grau: Grünkanal der
Karte setzt sich durch). Umstellung erst bei der Integration und nur mit Freigabe.

## 5. Weitere Befunde für A1.3

- **Komposition:** Im Slot ist das Gehirn groß und rückt an den Titel heran (Asset selbst sauber gerahmt, ~85 %
  Breite). Vorschlag A1.3: Objekt im Quadrat ~75 % statt ~85 % oder Slot-Mitte weiter nach rechts.
- **Dateigröße:** 720-px-PNG 364–404 KB > 300 KB-Budget → verlustfreie Optimierung (`oxipng`) in A1.3, keine
  sichtbaren Kompromisse.
- Die Linienzeichnung bleibt in der App, bis ein finales Asset freigegeben ist.

## 6. Empfehlung

**B · Neural Elegance** als Material für A1.3 (mit leicht reduziertem Coat), Einbindung über **Alphakanal**.
