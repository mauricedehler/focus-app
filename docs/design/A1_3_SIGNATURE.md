# A1.3 · Signature Lighting & Home-Komposition

Stand 27.10.2026 · **Renderings zur Freigabe – nicht in der App, nicht committet, SwiftUI unverändert.**
Arbeitsdateien (nicht in Git): `Drafts/a1/tools/render_signature.py`, `export_asset.py`, `card_mock_a13.py`;
Ergebnisse `Drafts/a1/renders/a1.3/` (`A13_75_720.png`, `A13_80_720.png`, `vergleich_a13.png`, `home_karte_a13.png`).

## 1. Geometrie
A1.1b-v2 (Variante B), schreibgeschützt. SHA-256 **vor** und **nach** dem Rendern geprüft: `brain_full.ply OK`,
`brain_left.ply OK` (`checksum_before.txt`, `checksum_after.txt`).

## 2. Material B verfeinert
Wie A1.2 (Graphitgrün `#3E5248` → Furche `#22302A`, Rauheit 0,52 ± 0,08, Specular 0,38, Sheen 0,08), **Coat 0,12 → 0,08**
(Coat-Rauheit 0,32 → 0,34) – weniger feuchter Glanz. Feinstruktur unverändert (Shading, keine Displacement-Struktur).

## 3. Signature Lighting
| Licht | Position (relativ zur Kamera) | Farbe | Leistung / Größe |
|---|---|---|---|
| Key | oben links, leicht vorn | neutral (≈ 5600 K) | 24 W · 0,55 m (weich) |
| Kontur (Rim) | hinten rechts oben | Smaragd `#5FB58A` | 17 W · 0,28 m |
| Fill | rechts unten vorn | Mint `#8FD1AC` | 4 W · 0,9 m |
Welt fast schwarz, Belichtung −0,7, AgX. Keine Emission, kein Bloom/Glare, keine Punkte, keine Partikel, kein Gold.
Cycles 256 Samples (adaptiv), Seed 1977, 1440 px, transparenter Hintergrund (echter Alphakanal, keine Kartenfarbe).

## 4. Kompositionen (gleiche Kamera 162°/12°, 85 mm, gleiches Licht)
| | Abstand | Gehirnbreite (gemessen) | Mitte | oben / unten |
|---|---|---|---|---|
| A · 75 % | 0,576 m | **74,6 %** | 55 % | 18,5 % / 81,8 % |
| B · 80 % | 0,540 m | **79,6 %** | 55 % | 16,2 % / 83,9 % |

## 5. Export
1440 px 16 bit → 720 × 720 px über **vormultipliziertes Alpha** (Lanczos, keine Kantensäume) → 8 bit gerundet
(Fehler ggü. Float-Referenz max 0,5/255, Mittel 0,19/255) → `oxipng -o max --strip safe --alpha`.

| Datei | vor Optimierung | **nach Optimierung** |
|---|---|---|
| `A13_75_720.png` | 274 KB | **240 KB** |
| `A13_80_720.png` | 304 KB | **266 KB** |
Qualitätsvergleich nach Optimierung: Alpha und **alle sichtbaren Pixel identisch**; nur die Farbwerte vollständig
transparenter (unsichtbarer) Pixel wurden umgeschrieben → sichtbar verlustfrei, keine Artefakte. Budget 300 KB erfüllt.

## 6. Qualitätskontrolle
**Messwerte** (Asset auf Kartenfarbe, 621 px ≈ 207 pt @3x):
| | Detailkontrast Windungen | Kontrast Gehirn/Karte | dunkler als Karte |
|---|---|---|---|
| A1.2 Material B (85 %) | 0,022 | 3,37 : 1 | 4,8 % |
| A1.3 · 75 % | 0,016 | 2,17 : 1 | 13,2 % |
| A1.3 · 80 % | 0,017 | 2,33 : 1 | 11,3 % |

**Abstand Textspalte ↔ sichtbares Gehirn** (≥ 50 % Deckkraft nach App-Maske; negativ = Gehirn reicht in die
maximal mögliche Textspalte):
| | iPhone 17e | iPhone 18 Pro | iPhone 18 Pro Max |
|---|---|---|---|
| A1.2 (85 %) | −15 pt | −21 pt | −38 pt |
| A1.3 · 75 % | **−3 pt** | **−8 pt** | −23 pt |
| A1.3 · 80 % | −8 pt | −13 pt | −29 pt |
Sichtbar wird eine Berührung nur bei sehr langen Titelzeilen (z. B. „Peripheres Sehen & Peripheres Tippen“). Auf dem
Pro Max ist der Wert schlechter, weil die Textspalte mit der Breite wächst, der Bild-Slot aber bei 236 pt gedeckelt ist
(Slot-Logik in `TodaysFocusCard.swift` – bei der Integration anpassen, nicht jetzt).

**Bewertung**
- *Anatomie:* in beiden Varianten klar (echte Windungen, Sylvische Furche, Temporallappen); Unterseite (Temporal,
  Kleinhirn) geht im Signature-Licht weich ins Dunkel über.
- *Material:* natürlicher als A1.2 – weniger Glanz, kein Plastik.
- *Tiefe:* deutlich plastischer und ruhiger; die Smaragd-Kontur trennt den Umriss oben rechts dezent von der Karte.
- *Farbe:* Graphitgrün harmoniert mit der Karte; kein Neon, kein Sci-Fi-Eindruck.
- *Premium:* klar über A1.2 – wirkt wie ein Studio-Präparat statt eines hell ausgeleuchteten Modells.
- *Lesbarkeit Titel:* 75 % konkurriert am wenigsten; 80 % wirkt präsenter, rückt aber näher an den Titel.
- *Ehrlicher Nachteil:* Das Signature-Licht ist dunkler → Detailkontrast −25 %, Kontrast zur Karte 2,2–2,3 : 1. Bei
  200 pt sind die Windungen noch gut erkennbar, aber weniger knackig als in A1.2.

## 7. Empfehlung
**Komposition A · 75 %** – beste Balance aus Präsenz und Ruhe, geringste Konkurrenz zum Titel auf allen Geräten.
Vor der finalen Freigabe ein kleiner Feinschliff (nur Belichtung, sonst identisch): **+0,3 bis +0,4 EV**, um den
Detailkontrast wieder Richtung A1.2 zu heben, ohne die Lichtstimmung zu verlieren. Bei der späteren Integration:
Einbindung über Alphakanal (ohne Lighten) und Slot-/Textabstand auf großen Geräten anpassen – beides nur mit Freigabe.

---

## 8. Final Refinement – Belichtung (75 %-Komposition, verbindlich gewählt)

Nur die globale Belichtung variiert (`render_signature.py`, 8. Parameter); Geometrie, Material (Coat 0,08), Kamera,
Lichtpositionen und -farben, Komposition, 256 Samples und Seed identisch. SHA-256 der Geometrie vor und nach: OK.

| | Belichtung | Datei (oxipng) | Detailkontrast | Kontrast zur Karte | dunkler als Karte | Sättigung Ø | Spitzlicht p99 |
|---|---|---|---|---|---|---|---|
| A · Referenz | −0,7 | 240 KB | 0,016 | 2,17 : 1 | 13,2 % | 0,322 | 0,30 |
| B · +0,3 EV | −0,4 | 246 KB | 0,019 (+19 %) | 2,48 : 1 | 10,3 % | 0,310 | 0,35 |
| C · +0,4 EV | −0,3 | 248 KB | **0,020 (+25 %)** | **2,59 : 1** | 9,6 % | 0,305 | 0,36 |
Zum Vergleich A1.2 Material B: Detailkontrast 0,022. Alle drei sichtbar verlustfrei optimiert (Alpha und sichtbare
Pixel identisch). Sättigung sinkt mit der Belichtung leicht (AgX) – kein zusätzliches Grün. Spitzlichter bleiben
moderat (keine Leuchtwirkung).

**Bewertung:** C zeigt Gyri und Sulci bei 200 pt am klarsten und löst die Unterseite besser von der Karte, ohne die
ruhige Studio-Stimmung zu verlieren; die Oberfläche wirkt weiterhin matt und natürlich. B liegt dazwischen. A ist am
dunkelsten und stimmungsvollsten, verliert aber bei kleinen Geräten Details.

## 9. Responsive Integration (Vorschlag, noch kein Code)

**Ursache:** `TodaysFocusCard` reserviert für die Visualisierung fest 128 pt, die Gehirnfläche wächst aber mit der
Kartenbreite (`side = min(max(0,56·w, 190), 236)`). Sichtbare Gehirnkante (≥ 50 % Deckkraft) im 75-%-Asset: 0,179·side.

| Gerät | side | Textspalte heute | Überschneidung heute | Reserve neu | Textspalte neu |
|---|---|---|---|---|---|
| iPhone 17e (358 pt) | 200,5 | 194 pt | +3 pt | 142,5 pt | 179,5 pt |
| iPhone 18 Pro (370 pt) | 207,2 | 206 pt | +8 pt | 147,5 pt | 186,5 pt |
| iPhone 18 Pro Max (408 pt) | 228,5 | 244 pt | +23 pt | 163,3 pt | 208,7 pt |

**Regeln (Gehirngröße bleibt unverändert):**
1. **Gekoppelte Textreserve:** `reserve = 0,741 · side − 6` (sichtbare Gehirnkante + 12 pt Luft) statt fester 128 pt;
   der Faktor wird aus dem freigegebenen Asset abgeleitet und mit ihm dokumentiert.
2. **Kompakte Breiten (< 375 pt):** Slot-Mitte von `w − 0,42·side` auf `w − 0,36·side` → Gehirn ragt ~12 pt weiter über
   den rechten Rand (≈ 6 % Anschnitt am Okzipitalpol), Textspalte bleibt dadurch bei ~191 pt (heute 194 pt) – kein
   zusätzlicher Titelumbruch.
3. **Große Schrift:** Ab `.xxLarge` (heute erst ab Accessibility-Größen) die gestapelte Anordnung verwenden (Gehirn
   zentriert über dem Text). Rechnerisch endet das sichtbare Gehirn dort ~11 pt über dem Titel – keine Überlappung.
   Zusätzlich `ViewThatFits`: Würde der Titel nebeneinander mehr als 3 Zeilen brauchen, automatisch gestapelt.
4. **Keine Verkleinerung, kein `minimumScaleFactor`** auf dem Titel (bestehende Regel: Text wächst, wird nie gestaucht).
5. Einbindung über Alphakanal ohne `lighten`; Masken bleiben (links 0,30 → 0,70 · w, oben/unten wie heute).
6. Abnahme: Simulator 17e / 18 Pro / 18 Pro Max × Standard / `.xxLarge` / AX-Größe × typischer und längster Titel,
   Fixture `v5-home`.

## 10. Empfehlung

**C · +0,4 EV** als finales Home-Hero-Asset (`A13_75_ev-0.3_720.png`, 720 × 720, 248 KB) und die responsive Integration
nach Abschnitt 9 – beides erst nach deiner visuellen Freigabe.
