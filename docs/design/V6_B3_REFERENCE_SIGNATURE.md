# V6 · B3 Reference Signature Brain

Stand 27.10.2026 · **Kandidat zur Bildfreigabe.**
- Keine Integration, kein Asset überschrieben, kein App-Code geändert, kein Commit. B2 bleibt unverändert erhalten.
- Arbeitsdateien (nicht in Git): `Drafts/a1/tools/render_b3.py`, `composite_b3.py`; `render_luminous.py` und
  `luminous_spill.py` sind um Kamera-Overrides und die Variante B3 erweitert. Ergebnisse in `Drafts/a1/renders/v6-b3/`.
- Screens: `docs/design/screenshots/v6-b3/`.

## Aufbau

- **Geometrie:** A1.1b-v2, Prüfsumme vor und nach den Renderings OK.
- **Kamera:** gleiche Position und Blickrichtung wie A1.3. Nur die Brennweite wächst von 85 auf 103,7 mm (×1,22,
  reiner Zoom, Perspektive identisch); der Shift ist angepasst.
- **Ergebnis der Kalibrierung:** Die sichtbare Silhouette beginnt weiter bei **0,179 links und 0,186 oben**, wie
  vom App-Layout erwartet. Der Abstand zum Text bleibt also ≥ 12 pt. Das Gehirn reicht nun bis 0,958 nach unten
  und wird rechts angeschnitten.
- **Material:** Struktur von Neural Elegance B (AO-Rampe, Mikro-Bump, Coat 0,08), aber türkis:
  - Grundton tief Türkis `#071B17`, Kämme `#16584A`;
  - selektive Aufhellung der Gyruskämme (AO-gesteuerte Emission);
  - durchscheinend wirkende türkise Kante (Emission abhängig vom Blickwinkel);
  - Sheen Mint.
- **Licht:** Key etwas kühler und schwächer; türkises Konturlicht verstärkt (44 W); dezentes türkises Unterlicht.
- **Leuchtebene:** Netz wie B2 entlang der Gyruskämme mit kräftigeren Linien. 8 goldene Lichtzentren, deren Kern
  ungesättigt bleibt; der warme Hof entsteht im Compositing, damit Gold in iPhone-Größe sichtbar ist. Dazu
  Streulicht mit B3-Albedo.
- **Compositing:**
  - mehrstufiger Glow der Linien;
  - goldene Höfe, nur um die Goldknoten herum;
  - kontrollierter Bloom ab Helligkeit 0,68;
  - feine türkise Atmosphäre direkt um die Silhouette;
  - weiche Schulter statt Clipping;
  - echter Alphakanal.
- **Rein dekorativ:** gleiches Bild für alle sechs Drills, keine Areale, keine drillabhängigen Muster.

## Bewertung

| Kriterium | B2 | B3 |
|---|---|---|
| Ähnlichkeit zur Referenz | gering (grau, matt) | **deutlich höher**: türkis, leuchtend, Gold sichtbar, füllt die Kartenhöhe |
| Leuchtkraft | zurückhaltend | klar leuchtend, ohne Neon |
| Türkisanteil | graugrün | satt türkis |
| Goldakzente in App-Größe | kaum sichtbar | als warme Lichtzentren gut sichtbar |
| Anatomische Glaubwürdigkeit | sehr hoch | hoch; Windungen klar, Oberfläche wirkt etwas glänzender |
| Räumliche Tiefe | mittel | gut (Kante, Unterlicht, Bloom) |
| Premium-Wirkung | edel, zu leise | stärker, markentauglich |
| Lesbarkeit Hero (nebeneinander) | gut | gut, kein Überlapp, Text klar abgesetzt |
| Konsistenz über alle sechs Drills | identisch | identisch (Ausnahme VOR-Position, siehe unten) |

## Noch bestehende Unterschiede zur Referenz

1. **Material:**
   - Referenz: ein gläsern-transluzentes Gehirn, das von innen leuchtet, mit vielen hellen Knoten und
     netzartigen Faserbündeln.
   - B3: ein anatomisch echtes, opakes Gehirn mit leuchtender Oberfläche.
   - Bewusst so, damit es realistisch und nicht generisch wirkt.
2. **Gold:**
   - Referenz: großflächiges Goldzentrum (Okzipitalbereich) und Hirnstamm-Fasern.
   - B3: 8 gleichmäßig verteilte Goldpunkte, ohne Region. So bleibt es frei von Aussagen über aktivierte Areale.
3. **Netzdichte:** Die Referenz hat deutlich mehr Knoten und Linien. B3 liegt bewusst zwischen B und C.
4. **Hirnstamm:** Die Referenz zeigt ihn als leuchtende Fasern. Colin 27 endet anatomisch korrekt; der Stamm liegt
   bei uns außerhalb des Bildausschnitts.
5. **Card-Glow:** Die Kartenkante der Referenz leuchtet mit; unsere Karte bleibt ruhig (App-Designsystem).
6. **Dateigröße:** 398 KB (oxipng, verlustfrei); Budget 300 KB. Lösung für das finale Asset: Atmosphäre und Glow
   unter 2/255 Alpha abschneiden oder 8-Bit-Palette prüfen. Muss vor der Integration gelöst werden.

## Befunde für eine spätere Integration (nicht umgesetzt)

1. **Gestapelte Anordnung (`.xxLarge`, AX):**
   - Das größere Gehirn ragt unten in den Titel.
   - Rechts schneidet die Bildkante des Assets die Silhouette hart ab.
   - Ursache: Das Layout nimmt für den gestapelten Fall die Unterkante 0,818 des alten Assets an.
   - Nötig: Bildanteile (`brainBottomShare` 0,958) und Bandhöhe im gestapelten Fall aus dem neuen Asset ableiten
     und den rechten Anschnitt im Band über die Kartenkante statt über die Asset-Kante legen.
2. **Konstante Position bei VOR-Unterdrückung:**
   - Mit einer weichen Trennstelle nur im Home-Titel („VOR-Unter·drückung“) bricht der Titel als
     „VOR-Unter-“ (139 pt) und „drückung“ (110 pt) um.
   - Beide Zeilen passen in die Standardspalte (≥ 150 pt). Das Gehirn stünde dann bei allen sechs Drills an
     derselben Position, und das Gehirn muss nicht für alle Drills nach rechts rücken.
   - Nötig: die Trennstelle U+00AD im Home-Titel und in der Umbruchmessung (`HeroSlot.parts`), dazu ein
     Simulator-Test, ob SwiftUI an der Trennstelle den Bindestrich zeigt.
