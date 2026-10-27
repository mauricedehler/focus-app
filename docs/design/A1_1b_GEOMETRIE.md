# A1.1b · Geometrie-Bereinigung Colin 27 – Vorher/Nachher

Stand 27.10.2026 · Version **A1.1b-v2** · neutral (graues Material, weißes Licht) · **nicht in der App, nichts
committet außer dieser Doku (nach Freigabe).** Arbeitsdateien in `Drafts/a1/` (nicht in Git).

## 1. Original geschützt, Stände versioniert

| Stand | Ort | Hinweis |
|---|---|---|
| MRT-Quelldaten | `source/colin27/` | unverändert (Archiv-SHA-256 `462bae01…3d01`) |
| A1.1-Meshes | `mesh/colin27_brain_{full,left}.ply` | SHA-256 vor und nach A1.1b identisch (`mesh/A1.1_original.sha256`, geprüft) |
| A · Original | `variants/A_original/` | byte-identische Kopie von A1.1 |
| B · Anatomically clean | `variants/B_clean/` | v2 (v1 erhalten in `variants_v1/`) |
| C · Enhanced (**experimentell**) | `variants/C_enhanced/` | Visualisierungsvariante von B, **nicht für die App freigegeben** |

Reproduzierbar: `tools/refine.py` (v2; v1 = `tools/refine_v1.py`), `tools/tentorium.py`, `tools/metrics.py`,
`tools/diff_colors.py`, `tools/render_anatomy.py`, Protokolle `variants/refine_log.json`, `variants/metrics.json`.
Keine Zufallselemente (Abtastung für Abstandsmessung mit festem Seed 1977).

## 2. Verfahren B – nur messbar begründete Eingriffe

Jeder Kandidat wird einzeln geprüft und mit Kriterium, Größe, Region und Umgebung (Liquor/Dura/Gefäß in der
Original-Klassifikation) protokolliert. Basale Mittellinie (Sehnerv, Riechbahn, Hypothalamus) ist geschützt.

| Schritt | Kriterium | Ergebnis |
|---|---|---|
| 0 · Isolierte Voxel-Fragmente | nicht mit dem Gehirn verbunden (bereits in A) | 1 400 entfernt (in A und B) |
| 1 · Dünne Brücken | ≤ 1 mm dick **und** ≥ 2 getrennte Kontakte **und** überspannt ≥ 1 mm | **95** entfernt (0,97 ml) – davon Sylvische Furche 4, Zentralfurche 7, Temporal 10, Parietal 15 |
| 1 · Häute | ≤ 1 mm dick **und** ragt ≥ 1,5 mm heraus, ≥ 2,5 mm³ | **44** entfernt (0,41 ml) |
| | Umgebung der Entfernten | Median **99 %** Liquor/Dura/Gefäß → Artefakt belegt |
| | behalten | 8 648 Kandidaten (keine Artefakt-Kriterien), 37 geschützt (basale Mittellinie) |
| 1b · Gefäßstränge (v2) | ≤ 2 mm dick **und** ≥ 2 Kontakte **und** röhrenförmig (Längs/Quer ≥ 4) **und** ≥ 80 % Liquor/Gefäß umgeben | **10** entfernt (437 mm³; 8–44 mm lang, 91–100 % in Liquor/Gefäß) – u. a. Strang über der Sylvischen Furche (A. cerebri media) und über dem Temporallappen; 12 544 Kandidaten behalten |
| 2 · Poren/Tunnel | ≤ 5 mm³ **und** ≤ 3 mm Ausdehnung **und** ≥ 75 % umschlossen | **63** gefüllt (17 mm³); 11 603 abgelehnt (zu groß 360, langgestreckt = möglicher Sulcus 894, offen 10 349) |
| 3 · Kleinhirn (separat) | Region unter datenbasiert gemessenem Tentorium (62 % der Spalten direkt gemessen, robuste Flächenanpassung); kleine Schlitze ≤ 50 mm³ schließen, Glättung σ 0,8 statt 0,6 Voxel mit 2 mm weichem Übergang | 1 601 Schlitze (1,4 ml) geschlossen |
| 4 · Hirnstamm | Medulla am Rand des Datensatzes (z ≈ −72 mm) abgeschnitten → ebene Schnittfläche bei z = −68 mm, **nichts modelliert** | 558 mm³ entfernt, Fläche geschlossen |
| 5 · Abgelöste Teile | nach Schritt 1/1b nicht mehr verbunden; einzeln geprüft | 49 (463 mm³); größtes 233 mm³ bei (−28, 16, −49) unter dem Temporalpol an der Schädelbasis (vermutl. Nerv/Gefäß), weitere < 64 mm³ meist in Liquor |

**Bewusst nicht korrigiert (anatomische Verfälschung möglich):**
- Offene dunkle „Poren“ (10 349 Kandidaten): Stellen, an denen Furchenwände im 0,5-mm-Gitter verschmelzen.
  Schließen würde Sulci überbrücken, Aufschneiden würde Sulci erfinden → bleiben.
- Verzweigte Gefäße (z. B. parietal) erfüllen das Röhrenkriterium nicht → bleiben.
- Restliche Topologie-Henkel: Genus 581 (echte Kortexfläche hätte 0) – nicht ohne Eingriff in Sulci entfernbar.
- Kleinhirn: große horizontale Spalten können echte Fissuren sein → bleiben. **Folia (≈ 1 mm) sind bei 0,5 mm nicht
  auflösbar; es werden keine Folia modelliert.**

## 3. Quantitative Kontrolle

| | A Original | B Clean | C Enhanced (exp.) |
|---|---|---|---|
| Dreiecke | 2 875 104 | 2 761 386 | 2 707 282 |
| Wasserdicht | nein (118 Randkanten) | **ja** | **ja** |
| Euler / Genus | −1776 / – | −1160 / 581 | −980 / 491 |
| Nicht-mannigfaltige Kanten / entartete Flächen | 0 / 0 | 0 / 0 | 0 / 0 |
| Oberfläche | 2102 cm² | 2037 cm² (−3,1 %) | 2069 cm² (−1,6 %) |
| Volumen | 1655,2 ml (Voxel) | 1658,9 ml (Mesh) · 1654,1 ml (Voxel, −0,07 %) | 1614,1 ml (−2,7 % ggü. B) |
| Voxel geändert ggü. A | – | −22 656 / +14 173 (1,4 % des Volumens) | – |

**Oberflächenverschiebung** (Abstand jedes Vertex zur anderen Oberfläche, symmetrisch):

| | Median | p95 | p99 | Max | Anteil > 0,5 mm |
|---|---|---|---|---|---|
| A → B (was in B fehlt) | 0,00 mm | 0,29 mm | 2,52 mm | 10,96 mm | 3,7 % |
| B → A (was in B neu ist) | 0,00 mm | 0,10 mm | 0,32 mm | 5,38 mm (Hirnstamm-Abschluss) | 0,2 % |
| B → C | 0,23 mm | 0,36 mm | 0,52 mm | 7,51 mm | 1,1 % |

**Nach Region (A → B, Anteil > 0,5 mm / p99):** Sylvische Furche 0,3 % / 0,06 mm · Zentralfurche 1,7 % / 1,2 mm ·
Temporallappen 2,5 % / 2,6 mm · Parietal 4,4 % / 2,4 mm · Kleinhirn **14,0 %** / 5,8 mm · Hirnstamm 5,0 % / 3,0 mm ·
übrige Kortexfläche 2,6 % / 1,8 mm. Am stärksten betroffen: Kleinhirn (geschlossene Schlitze), parietale und
temporale Gefäßverläufe, Hirnstamm-Ende. Die Kortexwindungen selbst (Median 0,00 mm) sind unverändert.

**Variante C:** Iso-Fläche nach innen (Median 0,22 mm) → Furchen minimal weiter offen; Volumen −2,7 %, Oberfläche
+1,6 % ggü. B. Dünne Restteile verschwinden (Max 7,5 mm), **mehr offene Poren werden sichtbar**.

## 4. Vergleich (Bilder in `Drafts/a1/renders/a1.1b/`)

`vergleich_perspektiven_1.png`, `vergleich_perspektiven_2.png` (10 Perspektiven A|B|C), `vergleich_details.png`
(Sylvische Furche, Zentralfurche, Temporallappen, Parietale Oberfläche, Kleinhirn, Hirnstamm), `qc_aenderungen.png`
(Diagnose: rot = in B entfernt, blau = in B ergänzt), `../v1_v2.png` (Wirkung des Gefäßschritts).

## 5. Empfehlung

**Variante B (A1.1b-v2) als Grundlage für A1.2.**
- Entfernt belegbare Artefakte (Häute, Brücken, Gefäßstränge, Fragmente, offener Hirnstamm), Kortex unverändert,
  wasserdicht, keine neuen Mesh-Fehler.
- Restmängel (offene Poren, verzweigte Gefäße, Kleinhirn ohne Folia) sind dokumentiert; im Hero-Ausschnitt fallen
  vor allem die Poren auf – das Material (A1.2) mildert sie (Cavity/Okklusion), ohne die Geometrie zu verfälschen.
- C bringt kaum sichtbaren Gewinn, zeigt aber mehr Poren und verändert die Anatomie messbar → nicht empfohlen.

**Entscheidung 27.10.2026:** Variante B (A1.1b-v2) ist die verbindliche, ab jetzt unveränderliche Geometrie für A1.2 ff.;
Variante C wird nicht weiterverwendet.
