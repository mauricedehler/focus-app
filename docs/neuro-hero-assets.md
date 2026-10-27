# Neuro Hero Assets – Spezifikation (Neuro Design V3)

Diese Spezifikation beschreibt die vier geplanten anatomischen 3D-Hero-Visualisierungen und wie sie ohne
Codeänderung in die App kommen. Bis sie vorliegen, zeigt die App die Scientific-Line-Art (Zwischenlösung).

## 1. Die vier Heroes

| # | Name (Dateiname) | Inhalt | Kamera |
|---|---|---|---|
| 1 | Anatomisches Gehirn (`neuro-brain-hero.png`) | Linke Hemisphäre lateral mit Kleinhirn und Hirnstamm; Sulci und Gyri realistisch, keine Areal-Färbung | seitlich, leicht von vorn oben (10–15°) |
| 2 | Präzise Sakkaden (`neuro-saccades-hero.png`) | Beide Augen frontal mit Lidern und Augenpartie, Blick auf ein linkes Ziel; zwei stationäre Zielpunkte als feine Lichtpunkte; Sehachsen als dünne Linien; **keine Bahn zwischen den Zielen** | frontal, Augenhöhe |
| 3 | Konvergenz & Divergenz (`neuro-convergence-hero.png`) | Beide Augäpfel von oben (transversal) mit Hornhaut, Linse, Sehnerv; Sehachsen konvergieren zu einem Nahpunkt (Fingerkuppe), Fernachsen parallel als Referenz | von oben, leicht schräg (20°) |
| 4 | Peripheres Sehen (`neuro-peripheral-hero.png`) | Kopf/Augen im Halbprofil, Gesichtsfeld als feine Isopteren-Schalen vor dem Auge, zentrale Fixation, ein peripheres Ziel | schräg von hinten oben (30°) |

Wissenschaftliche Grenzen: keine farbig hervorgehobenen Hirnareale, keine Aktivierungsdarstellung, kein
„Aufmerksamkeitsfeld“, keine anatomisch falschen Proportionen (Augenabstand ≈ 63 mm, Augapfel ≈ 24 mm).

## 2. Art Direction

- Materialien dunkel und matt (Graphit, nasses Gewebe dezent glänzend nur an Hornhaut/Iris), keine Comic- oder
  Glas-Optik.
- Licht: ein Hauptlicht von oben links (kühl-neutral), ein schmales Randlicht in Sage Green `#6AB98D` mit ≤ 15 %
  Intensität; kein Bloom, keine Neon-Glows, keine Lens Flares.
- Hintergrund transparent; das Asset wird auf `#0D1412` bis `#070C0A` gezeigt – auf diesen Tönen prüfen.
- Linien/Achsen (Sehachsen, Isopteren): 1–1,5 px bei 3×, Sage Green oder neutral weiß mit 40–60 % Deckkraft.
- Farbbereich: nur Grautöne und Sage Green; Deep Violet höchstens als sehr dezenter Schimmer beim Gehirn
  (Neuro-Modell), Neural Blue und Warm Gold nicht verwenden.

## 3. Technische Anforderungen

| Merkmal | Wert |
|---|---|
| Format | PNG, 8 bit pro Kanal, mit Alphakanal, sRGB |
| Basisgröße | 360 × 200 pt (Seitenverhältnis 1,8 : 1) |
| Auflösungen | `@2x` 720 × 400 px, `@3x` 1080 × 600 px (beide liefern) |
| Sicherheitsrand | Motiv innerhalb der mittleren 80 % der Breite; oben/unten je ≥ 8 % frei |
| Dateigröße | ≤ 600 KB pro Datei bei `@3x` (verlustfrei komprimiert) |
| Skalierung | Darstellung mit `scaledToFill` in Höhen von 150–220 pt; Motiv muss beschnitten noch funktionieren |

Optionale Motion-Clips für die Anleitungsschritte:

| Merkmal | Wert |
|---|---|
| Dateiname | `neuro-<name>-motion.mov` (z. B. `neuro-saccades-motion.mov`) |
| Codec | HEVC mit Alpha, 30 fps, ≤ 6 s, ohne Ton |
| Größe | 1080 × 600 px, ≤ 2 MB |
| Inhalt | wie die Line-Art-Demo: Sakkaden mit **diskretem** Wechsel zwischen zwei festen Zielen; Konvergenz in drei Stufen; Peripheres Sehen mit wechselnder Zielposition bei fester Fixation |
| Verhalten | wird einmal abgespielt, „Erneut zeigen“ startet neu; bei Reduced Motion wird das Hero-Standbild gezeigt |

## 4. Integration (ohne Codeänderung)

1. Dateien in `Sources/FocusUI/Resources/` legen (`neuro-<name>-hero.png`, optional `@2x`/`@3x`, optional
   `neuro-<name>-motion.mov`).
2. `NeuroHero` zeigt automatisch das Hero-Asset statt der Line-Art; `NeuroIllustration` nutzt `neuro-<name>.png`
   für Karten und Schritte (optional, eigenes freigestelltes Motiv).
3. Build, Screenshots auf iPhone 17e, 18 Pro und 18 Pro Max prüfen (Standard- und große Schrift).

## 5. Herkunft und Lizenz

Vor jeder Integration dokumentieren: Urheber, Lizenz, Nutzungsrecht in einer kommerziellen App, Namensnennung.
Bevorzugt: eigene oder beauftragte Renderings mit vollständigen Nutzungsrechten. Freie anatomische Modelle
(z. B. unter CC BY-SA) nur nach rechtlicher Prüfung, da Share-Alike-Bedingungen auf die Assets durchschlagen können.
Es wurden keine kostenpflichtigen Assets beschafft.

**Gebündelte Assets**

| Datei | Inhalt | Herkunft | Lizenz / Pflicht | Bearbeitung |
|---|---|---|---|---|
| `Sources/FocusUI/Resources/neuro-home-hero.png` (720 × 720, RGBA, 755 KB, verlustfrei, SHA-256 `ddcd9010…12d6ac`) – **V6 B5 „Final Signature Brain“** | Home-Hero für alle sechs Neurodrills: dasselbe Gehirn, linke Seitenansicht, durchscheinend mit leuchtenden anatomischen Konturen, dekorativem Lichtnetz und sechs goldenen Lichtzentren (keine Areale, keine Aktivierungsdarstellung) | Eigene 3D-Visualisierung auf Basis von MNI Colin 27 Average Brain, high-resolution 2008 (McConnell Brain Imaging Centre, MNI, McGill; Archiv-SHA-256 `462bae01…3d01`) | MIT/X11-artig; Copyright-Hinweis „Copyright (C) 1993–2009 Louis Collins, McConnell Brain Imaging Centre, Montreal Neurological Institute, McGill University" in der App (Über & Sicherheit › Bildnachweis) | Geometrie A1.1b-v2 unverändert; B3-Zoomkamera (gleiche Position und Richtung, 103,7 mm); B4-Hülle (Transparenz, AO-Konturen, Fresnel-Kante, Goldkerne) + B3-Feinnetz + B5-Grobnetz, Compositing mit echtem Alpha, PNG verlustfrei – Details: `docs/design/V6_B4_TRANSLUCENT_NEURAL.md`, `V6_B5_FINAL_SIGNATURE.md`; Quell-Renderings in `Drafts/a1/renders/v6-b3`, `v6-b4`, `v6-b5` |

**Ersetzt (nachvollziehbar erhalten):** A1.3-Rendering (248 KB, SHA-256 `d17e47a1…31bb7`), gebündelt seit `c108a79`;
im Git-Verlauf und byte-gleich in `Drafts/a1/renders/a1.3/A13_75_ev-0.3_720.png`.
