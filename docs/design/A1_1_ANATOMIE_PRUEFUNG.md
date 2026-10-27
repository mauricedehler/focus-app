# A1.1 · Anatomie-Prüfung (Colin 27)

Stand 26.10.2026 · Stufe A1.1 (neutral, ohne Material-/Lichtdesign) · **nicht in der App, nichts gebündelt.**
Arbeitsdateien (nicht in Git): `Drafts/a1/` – `source/` (Quelldaten), `mesh/` (PLY + `report.json`),
`renders/a1.1/` (10 Ansichten + Kontaktbogen), `tools/` (Skripte).

## 1. Herkunft und Lizenz

| | |
|---|---|
| Datensatz | MNI Colin 27 Average Brain, Stereotaxic Registration Model, **high-resolution version 2008** |
| Offizielle Quelle | McConnell Brain Imaging Centre (BIC), MNI, McGill University – https://www.bic.mni.mcgill.ca/ServicesAtlases/Colin27Highres |
| Archiv | `mni_colin27_2008_nifti.zip` von `packages.bic.mni.mcgill.ca/mni-models/colin27/` |
| Archivstand | 304 154 468 Byte · Server `Last-Modified: Tue, 10 Jul 2012 22:07:38 GMT` · ETag `"12210764-4c480f559be80"` |
| SHA-256 | `462bae01973d15672769e3b7363e90956c0d3fb16a65ea51753fe9154d973d01` |
| Inhalt | `colin27_cls_tal_hires.nii` (Gewebeklassen), `colin27_t1/t2/pd_tal_hires.nii`, `README.txt`, `label_definitions.itksnap` – 0,5 mm isotrop, 362 × 434 × 362, Talairach-Raum |
| Lizenz | MIT/X11-artig (Wortlaut gesichert: `Drafts/a1/source/LICENSE-colin27-bic-webseite-2026-10-26.txt`): Nutzung, Kopie, Änderung, Weitergabe „for any purpose and without fee“, **Bedingung: Copyright-Hinweis in allen Kopien**; ohne Gewährleistung |
| Wichtig | **Das Archiv enthält keinen Lizenztext** – maßgeblich ist die BIC-Webseite (Stand gesichert). README nennt „27, 12 and 12 scans“, die Webseite „27, 11 and 12“ (T2/PD) – für uns ohne Belang, dokumentiert. |
| Pflichten | Copyright-Hinweis „Copyright (C) 1993–2009 Louis Collins, McConnell Brain Imaging Centre, Montreal Neurological Institute, McGill University“ in App („Über & Sicherheit“) und Asset-Doku; Quellenangabe empfohlen: Holmes et al. 1998 (J Comput Assist Tomogr 22:324–333), Aubert-Broche et al. 2006 (NeuroImage 32:138–145) |
| Datenschutz | Verwendet wird nur Hirngewebe (GM ∪ WM); Haut/Gesicht (in T1 enthalten) werden nicht extrahiert und nicht weitergegeben |
| Werkzeuge | Blender 5.2.3 LTS (offizielle SHA-256 geprüft, signiert Blender Foundation, Team 68UA947AUU) · Python-venv in `Drafts/a1/.venv`: numpy 2.0.2, nibabel 5.2.1, scikit-image 0.24.0, trimesh 4.4.9 (+ Pflichtabhängigkeiten, 13 Pakete) · `oxipng` erst für A1.3 |

## 2. Verfahren (reproduzierbar)

`tools/extract_mesh.py`: Klassen dekodieren (gespeichert als 0–255 = Label × 255/12, **gerundet** zurück auf 0–12) →
Maske GM ∪ WM → größte Zusammenhangskomponente (99,89 %) → eingeschlossene Hohlräume füllen (Ventrikel) → Gauß σ 0,6
Voxel → Marching Cubes 0,5 → größte Oberflächenkomponente → Taubin-Glättung (10 Iterationen) → PLY.
**Keine** prozeduralen Details, keine Displacement-/Rausch-Texturen.
`tools/render_anatomy.py`: graues mattes Material, drei weiße Flächenlichter fest an der Kamera, dunkelgrauer Grund,
Cycles 128 Samples, Seed 1977, 10 Ansichten.

Kennzahlen (`report.json`): Hirngewebe 1655 ml (GM 994 ml, WM 660 ml – Talairach-Raum ist größer als ein
Durchschnittsgehirn), Ausdehnung 145 × 180 × 157 mm, Mesh 2,88 Mio. Dreiecke, nicht wasserdicht, Euler −1776.

Behobener Fehler: Die erste Skriptversion schnitt die 0–255-Labels ab statt zu runden (CSF erschien als 0, „Fat 2“ als
undokumentiertes „8“). GM und WM waren davon nicht betroffen – das Mesh ist identisch.

## 3. Bewertung der anatomischen Qualität

**Überzeugend (echte Anatomie, für den Hero geeignet):**
- Gesamtform und Proportionen, Silhouette lateral und von oben; Frontal- und Okzipitalpol klar geformt.
- Gyri/Sulci individuell und glaubwürdig; Zentralfurche, Sylvische Furche, Interhemisphärenspalt eindeutig.
- Temporallappen mit Pol, Kleinhirn und Hirnstamm in plausibler Lage.

**Probleme der Rohgeometrie (vor Materialdesign zu beheben):**
1. **Brücken/Häute** über der Sylvischen Furche und vereinzelt über Sulci (Gefäße/Hirnhäute als GM klassifiziert,
   Partialvolumen) – im Hero-Ausschnitt sichtbar.
2. **Punktförmige Löcher** in Sulci (dunkle „Poren“), wo Furchenwände im Voxelgitter verschmelzen und Tunnel bilden
   (Euler −1776) – wirken wie Perforationen.
3. **Ausgefranste Fragmente** an der Basis (orbitofrontal, Temporalpol, um den Hirnstamm) und raue Stellen parietal
   oben.
4. **Kleinhirn**: Folia bei 0,5 mm nicht aufgelöst, Oberfläche mit Schlitzen/Löchern – wirkt unanatomisch glatt bzw.
   beschädigt. (Im Hero wird der untere Bereich ausgeblendet, trotzdem korrigieren.)
5. **Hirnstamm** am Volumenrand abgeschnitten (offene Röhre in der Basalansicht).
6. Medialer Schnitt (Ansicht 08) zeigt Innenstrukturen statt einer Medialfläche – für den lateralen Hero irrelevant.
7. Gyri leicht „aufgequollen“, Sulci als schmale Spalten – anatomisch korrekt für eine Pialfläche aus MRI, wirkt aber
   weniger plastisch als Präparatfotos.

## 4. Vorschlag A1.1b – Geometrie-Bereinigung (Freigabe nötig)

Nur artefaktentfernend, keine erfundenen Strukturen:
- Morphologische Öffnung der Maske (Radius 1 Voxel = 0,5 mm) → entfernt Häute/Brücken < 1 mm.
- Kleine Tunnel/Löcher topologisch schließen (Hohlraum- und Handle-Entfernung nur unter Schwellgröße).
- Fragmente: nur Komponenten > Mindestgröße behalten (schon teilweise aktiv).
- Kleinhirn getrennt: stärker glätten (Folia sind ohnehin nicht abbildbar), Löcher schließen.
- Hirnstamm sauber kappen (Schnittfläche schließen), im Hero ohnehin ausgeblendet.
- Optional: Pialfläche um 0,2–0,3 mm nach innen versetzen → Sulci öffnen minimal (bessere Plastizität); als Variante
  neben dem Original vergleichen, weil es die Anatomie geringfügig verändert.
Danach dieselben 10 Ansichten neu rendern (Vorher/Nachher).
