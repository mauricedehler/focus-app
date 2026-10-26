# A1 · FOCUS-Gehirn – Blender-Produktionsstrategie

Stand 26.10.2026 · **Konzept, noch nichts gerendert, nichts heruntergeladen, App unverändert.**
Grundlage: [`A1_HOME_HERO_BRIEF.md`](A1_HOME_HERO_BRIEF.md) · Stil: **NEURAL ELEGANCE × IMMERSIVE NEUROSCIENCE** ·
Entscheidungen E1 (ruhig, keine Lichtpunkte/Aktivierungszentren, kein Gold in der Anatomie), E4 (eigene
Visualisierung, keine Stock-/generischen KI-Bilder).

---

## 1. Anatomische Modellgrundlage

Anforderung: echte, nachvollziehbare Gehirngeometrie (keine prozedural erzeugten Furchen), kommerziell nutzbar,
Lizenz vor Integration geklärt.

| Option | Geometrie | Lizenz (geprüft 26.10.2026) | Bewertung |
|---|---|---|---|
| **A · MNI Colin 27 (2008, 0,5 mm)** – Mittelung aus 27 T1-Scans einer Person, inkl. Gewebeklassifikation (GM/WM/CSF) | echte Einzelperson-Anatomie, scharfe Sulci/Gyri, Kleinhirn, Hirnstamm | MIT/X11-artig: „use, copy, modify, and distribute … for any purpose and without fee … provided that the above copyright notice appear in all copies“ – Copyright © 1993–2009 Louis Collins, MNI, McGill | **Empfehlung.** Kostenlos, kommerziell erlaubt, nur Copyright-Hinweis nötig (Über-Seite + Asset-Doku). Eigene Oberflächen-Extraktion nötig (Schritt 5.1). |
| B · BodyParts3D / Z-Anatomy | handmodelliert, Gehirn eher grob | CC BY-SA 2.1 JP / 4.0, teils NC-Komponenten | **Abgelehnt.** Renderings wären vermutlich Share-Alike-pflichtig; NC-Teile; Qualität für Hero zu gering. |
| C · Kaufmodell (TurboSquid/CGTrader, Royalty-Free Standard) | schnell, oft sehr hübsch, Anatomie variiert (häufig künstlerisch) | Renderings kommerziell erlaubt, Modell nicht weitergeben; „Editorial“-Modelle ausgeschlossen | **Fallback**, falls A nicht die Materialwirkung erreicht. Anatomie vor Kauf vom Wissenschafts-Direktor prüfen. |
| D · OpenNeuro-Datensatz unter CC0 (z. B. UltraCortex 9,4 T, ds005216) | echte Einzelperson, sehr hohe Auflösung | CC0 (kommerziell frei) | Rechtlich am saubersten, aber Rohdaten: eigene Segmentierung nötig; Werkzeuge mit kommerziell freier Lizenz wählen (nicht FSL). Mehr Aufwand → Reserve. |

Bewusst **nicht** genutzt: FreeSurfer-Ausgaben (eigene Lizenzbedingungen für Weitergabe von Software/Daten, Ausgabe-
rechte nicht eindeutig geregelt) – bei Option A ist FreeSurfer nicht nötig.

Datenschutz: Colin 27 ist ein Scan einer realen, einwilligenden Person; verwendet wird **nur Hirngewebe**, keine Haut-
oder Gesichtsoberfläche – die Person ist nicht erkennbar.

**Rechte-Dokumentation (Pflicht vor Integration):** Quelle-URL, Download-Datum, SHA-256 des Archivs, wörtlicher
Lizenztext, Bearbeitungsschritte → `docs/neuro-hero-assets.md` §5; Copyright-Hinweis in „Über & Sicherheit“.

## 2. Material- und Lichtkonzept („Neural Elegance“)

**Leitbild:** ein hochwertiges anatomisches Präparat in einem dunklen Studio – ruhig, plastisch, präzise. Das Licht
erklärt die Form, es *bedeutet* nichts (keine Aktivierung, keine Bahnen).

| Element | Festlegung |
|---|---|
| Kortex-Material | Principled BSDF · Basis Graphit-Grün `#24302B` (Gyri) → `#1B2521` (Sulci, über Ambient Occlusion/Cavity) · Roughness 0,58–0,68 · Subsurface 0,04–0,06, Radius kurz (0,6/0,8/0,5 mm), Farbe `#3C5A4C` · Specular 0,35 · leichter Clearcoat 0,08 (feuchte, aber nicht nasse Anmutung) |
| Kleinhirn | gleiches Material, Roughness +0,05, minimal dunkler – optisch ruhiger als der Kortex |
| Hirnstamm | gleiches Material, läuft unten weich aus (wird von der App ohnehin ausgeblendet) |
| Key-Light | Area 1,2 m, oben links vorn (Azimut −45°, Elevation 40°), 5600 K, weich – modelliert die Gyri |
| Fill | Area groß, links unten, sehr schwach (≈ 8 % Key) – Mitteltöne halten (Schatten ≥ `#18241F`, siehe Brief §2) |
| Rim smaragd | Area schmal, hinten rechts oben, `#5FB58A` (Smaragd/Sage), ≈ 30–40 % Key, nur Kontur |
| Rim mint | Area schmal, hinten links unten, `#8FD1AC` (Mint), ≈ 12–15 % Key – trennt Kleinhirn/Temporallappen vom Grund |
| Welt | schwarz, Stärke 0 (keine Umgebungsspiegelung, die den Grund aufhellt) |
| Verboten | Emission, Bloom/Glare, Partikel, Volumetrics mit Lichtstrahlen, Lens Flares, farbige Areal-Masken, Gold |
| Räumliche Tiefe | über Licht-Staffelung + sehr leichte Tiefenunschärfe (f/8 equiv., Fokus auf Frontal-/Parietallappen) – kein Nebel |
| Farbmanagement | AgX, Look „Base Contrast“, Exposure so, dass hellste Gyri-Kanten ≈ `#A9C9B8` erreichen; Export sRGB |

## 3. Kameraperspektive Home-Hero

- **Linke Hemisphäre lateral**, Frontallappen zeigt nach links zur Textspalte (Blickrichtung „in die Karte hinein“).
- Kamera **12° von oben, 18° von vorn** gedreht → Frontallappen leicht verkürzt, Parietal-/Okzipitallappen plastisch,
  Sylvische Furche als ruhige Diagonale, Kleinhirn unten rechts sichtbar.
- Brennweite 85 mm (Vollformat-Äquivalent) → geringe Verzerrung, „Studio-Präparat“-Wirkung.
- Konsistenz: dieselbe Kamera ist Ausgangspunkt für A2/A3 (nur Ausschnitt/Overlay ändern sich).

## 4. Kompositionsregeln (aus dem gemessenen App-Slot)

- Quadrat 720 × 720 px; Gehirn 78–85 % der Breite, Schwerpunkt bei 55 % (leicht rechts), Oberkante ~12 %,
  Unterkante ~88 %; obere 10 % rechts frei (Optionen-Button).
- Linkes Drittel darf dunkel auslaufen (App blendet 30 → 70 % der Kartenbreite aus).
- Kein Element außerhalb der Anatomie (kein Kopf, keine Person, keine Linien, kein Text).
- Lesbarkeit: Silhouette muss bei 157 pt (große Schrift) in Graustufen klar sein.
- Hintergrund transparent; App mischt per `lighten` – Schatten nicht dunkler als `#18241F` (sonst verschwindet Form).

## 5. Reproduzierbare Pipeline

### 5.1 Geometrie (Python, außerhalb von Blender)
1. Colin-27-Archiv (NIfTI, 291 MB) laden, SHA-256 notieren.
2. Maske Hirngewebe = Klassen GM (2) ∪ WM (3); Ventrikel/CSF nicht.
3. Leichte Gauß-Glättung der Maske (σ 0,5 Voxel), **Marching Cubes** auf 0,5-Isofläche (`scikit-image`),
   Koordinaten in mm.
4. Hemisphären trennen (Mittelebene x = 0), linke Hemisphäre + Kleinhirn + Hirnstamm behalten.
5. Taubin-Glättung (formerhaltend, ~20 Iterationen), Dezimierung auf ≈ 400–600 k Dreiecke, Export `.ply`.
6. Prüfbild (Graustufen, Standardlicht) → Freigabe der Anatomie durch Wissenschafts-Direktor **vor** Look-Dev.

Abhängigkeiten (kommerziell frei): `numpy`, `nibabel` (MIT), `scikit-image` (BSD), `trimesh` (MIT).

### 5.2 Blender-Szenenstruktur (`tools/a1-brain/focus_brain.blend`, per Skript erzeugt)
```
FOCUS_Brain (Szene)
├── 00_Geometry
│   ├── Brain_Cortex_L        (importiertes PLY, Smooth Shading, Weighted Normals)
│   ├── Brain_Cerebellum      (getrennt für eigenes Material-Tuning)
│   └── Brain_Stem
├── 10_Materials              (FOCUS_Cortex, FOCUS_Cerebellum – als Asset-Library markiert)
├── 20_Lights
│   ├── Key_Area  · Fill_Area · Rim_Emerald · Rim_Mint
├── 30_Cameras
│   ├── CAM_A1_HomeHero       (85 mm, 12°/18°)
│   └── CAM_A2_…, CAM_A3_…    (später, gleiche Szene)
└── 90_Guides                 (nur Viewport: Kompositionsraster 720², 10-%-Ränder, Slot-Ausblendung als Overlay)
```
Alles wird von `build_scene.py` (Blender-Python) aus der PLY-Datei aufgebaut → identisches Ergebnis bei jedem Lauf;
die `.blend`-Datei ist Ergebnis, nicht Quelle. Version von Blender wird im Skript geprüft (LTS, z. B. 4.2).

### 5.3 Render-Einstellungen
| | |
|---|---|
| Engine | Cycles, GPU (Metal, Apple M4) |
| Auflösung | 2880 × 2880 px (4×), später verkleinert → saubere Kanten |
| Samples | 1024, adaptiv (Noise Threshold 0,005), Denoise OpenImageDenoise |
| Film | **Transparent** (Alpha), Pixel-Filter 1,2 px |
| Light Paths | Max Bounces 8, Caustics aus, Clamp Indirect 3 |
| Farbmanagement | AgX / Base Contrast, sRGB-Ausgabe, 16-bit-PNG-Zwischenstand |
| Seed | fest (z. B. 1977) → reproduzierbares Rauschen |

### 5.4 Export finales Asset
1. 16-bit-PNG (2880²) → Lanczos-Verkleinerung auf **720 × 720** (und 480 × 480 für @2x), Premultiplied-Alpha korrekt
   behandeln (Kantensäume vermeiden).
2. Konvertierung nach 8-bit sRGB mit Dither, Alpha erhalten.
3. Verlustfreie Optimierung (`oxipng -o 4 --strip safe`). Ziel ≤ 300 KB; wenn größer: **zuerst** Bildinhalt prüfen
   (Rauschen, unnötige Feinstruktur im ausgeblendeten Bereich), erst dann vorsichtig `pngquant` mit Sichtprüfung
   gegen das Original (keine Banding-/Kantenartefakte akzeptieren).
4. Kein eingebrannter Kartenhintergrund.
5. Prüfung im Simulator **ohne Einbau** (`FOCUS_QC_HERO_IMAGE`, Brief §6) auf 17e / 18 Pro / 18 Pro Max, Standard +
   große Schrift, mit Fixture `v5-home`.
6. Erst nach Freigabe: Datei in `Sources/FocusUI/Resources/`, Rechte-Doku, Test „kein `neuro-`-Asset gebündelt“
   bewusst anpassen.

## 6. Ablauf und Freigabepunkte

1. **Jetzt:** Freigabe Modellgrundlage (A) + Material/Licht/Kamera (dieses Dokument, Konzepttafel).
2. Installation der Werkzeuge (Blender LTS, Python-Umgebung, `oxipng`) und Download Colin 27 – **nur mit Freigabe**.
3. Geometrie extrahieren → Graustufen-Prüfbild → Anatomie-Freigabe (Wissenschafts-Direktor + Nutzer).
4. Look-Dev: 3 Licht-Varianten (Rim stärker/schwächer, Fill-Höhe) als Kontaktbogen → Auswahl.
5. Finales Rendering → Export → Simulator-Prüfung → Freigabe → Einbau.
