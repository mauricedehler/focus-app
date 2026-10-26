# FOCUS V5 – Spezifikation der Neuro-Visualisierungen (E4)

Stand 26.10.2026 · ergänzt [`docs/neuro-hero-assets.md`](../neuro-hero-assets.md) (V3, vier Heroes) um Home-Hero,
Bibliotheks-Kacheln und die drei später hinzugekommenen Drills. Wo hier nichts Abweichendes steht, gilt V3
(Integration über `Sources/FocusUI/Resources/`, `NeuroHero` zeigt das Asset automatisch statt der Line-Art).

**Nutzerentscheidungen (26.10.):** eigene FOCUS-Visualisierungen, keine Stockbilder, keine generischen KI-Grafiken
als finale Assets. Gehirn ruhig, anatomisch glaubwürdig, **keine goldenen Lichtpunkte, keine Aktivierungszentren**.
Erlaubt: dezente türkisgrüne Konturbeleuchtung, natürliches Licht/Schatten, plastische 3D-Tiefe, medizinisch
anmutende Materialien, Gold nur als Markenakzent **außerhalb** der Anatomie.

Bis zur Lieferung: vorhandene Line-Art bleibt sichtbar. Wo ein Layout eine Bildfläche vorsieht, für die es keine
Line-Art gibt, wird sie **nur in DEBUG** als gekennzeichneter Platzhalter („Asset A1 folgt") gezeigt, in Release
fällt sie weg bzw. zeigt die Line-Art.

---

## 1. Ein visuelles System – sechs Identitäten

Alle Assets stammen aus **einer** 3D-Szene (gleiches Kopf-/Gehirn-/Augenmodell, gleiche Materialien, gleiches
Licht). Die Drills unterscheiden sich durch **Kamera, Ausschnitt und eine feine Bewegungslinie**, die die
tatsächliche Aufgabe zeigt – nie durch eingefärbte Hirnregionen.

| Ebene | Festlegung |
|---|---|
| Modell | anatomisch korrektes Erwachsenen-Gehirn (Großhirn, Kleinhirn, Hirnstamm), Augäpfel mit Hornhaut/Iris/Sehnerv; Augenabstand ≈ 63 mm, Augapfel ≈ 24 mm. Kopf nur als **sehr zurückhaltende Silhouette** (Glas-/Graphit-Hülle 10–15 % sichtbar), kein Gesicht mit Identität. |
| Material Gehirn | Graphit-Grün `#1A2420`–`#2B3A34`, matt (Roughness 0,6–0,7), feine Subsurface-Streuung für Plastizität; Sulci/Gyri deutlich, keine Venen-/Gore-Details. |
| Material Augen | Hornhaut klar mit einem Glanzpunkt, Iris neutral graugrün, Sklera abgedunkelt (`#9AA39E`), nie reinweiß. |
| Licht | Key von oben links (kühl-neutral, 5600 K), Fill sehr schwach, **Randlicht türkisgrün `#6AB98D`–`#7FC9A8` ≤ 15 %** von hinten rechts. Kein Bloom, keine Lens Flares, keine Partikel, keine Lichtpunkte. |
| Hintergrund | transparent; geprüft auf `#0D1412` (Karte) und `#070C0A` (Seite). |
| Bewegungslinie | 1,5 px @3x, Sage `#6AB98D` 60 % bzw. Off-White 45 %; Zielpunkte als **flache** Scheiben (kein Glühen), Ø 6 px @3x. |
| Gold | **nie im Asset.** Gold bleibt UI-Akzent (z. B. Hairline der Karte), damit die Anatomie neutral bleibt. |
| Farbraum | sRGB, 8 bit/Kanal, PNG mit Alpha (verlustfrei). |

Einheitliche Perspektive: Home und Bibliothek zeigen das Gehirn immer **lateral links, 10–15° von vorn oben**
(V3-Kamera). Drill-Heroes wechseln nur dort die Kamera, wo die Aufgabe es fachlich verlangt (Augen von oben bei
Konvergenz usw.).

---

## 2. Asset-Liste

### A1 · Home-Hero (`neuro-home-hero.png`)
| | |
|---|---|
| Ort | Home › Karte „Heute im Fokus", rechte Kartenhälfte, läuft randlos in die Karte |
| Motiv | Gehirn lateral links (V3-Kamera), Kleinhirn + Hirnstamm sichtbar; schwache Kopfsilhouette nach links auslaufend |
| Komposition | Objekt rechtsbündig, 8 % über den rechten Rand angeschnitten; linke 45 % des Bildes leer (dort steht Text); unten 25 % weicher Alpha-Verlauf auf 0 |
| Größe | Darstellung bis 236 pt (gemessen 200–228 pt) → **@3x 720 × 720 px**, @2x 480 × 480 px – Details: [`A1_HOME_HERO_BRIEF.md`](A1_HOME_HERO_BRIEF.md) |
| Gewicht | ≤ 300 KB @3x |
| Kleine Geräte | auf iPhone 17e bei 160 pt Höhe muss die Silhouette des Gehirns noch klar lesbar sein (Kontrast Randlicht ↔ Karte) |

### A2 · Bibliotheks-Kacheln (`neuro-<drill>-tile.png`, 6×)
| | |
|---|---|
| Ort | Training › Zeilenkarte, links (64–72 pt, Radius 16) |
| Motiv | **Kein Gehirn-Wiederholen sechsmal**, sondern der fachliche Kern des Drills in Nahaufnahme (siehe Tabelle §3), im selben Material/Licht |
| Komposition | quadratisch, Motiv zentriert, Innenrand 10 %, dunkler Grund (`#0D1412`) **eingebacken** (Kachel ist nicht freigestellt) |
| Größe | **@3x 216 × 216 px**, @2x 144 × 144 px |
| Gewicht | ≤ 60 KB @3x |
| Lesbarkeit | bei 64 pt muss das Motiv als Form erkennbar sein (Test: Graustufen, 50 % Größe) |

### A3 · Drill-Heroes DISCOVER (`neuro-<drill>-hero.png`, 6×)
Technik wie V3: 360 × 200 pt, @2x 720 × 400 px, @3x 1080 × 600 px, PNG mit Alpha, ≤ 600 KB, Motiv in den
mittleren 80 %, oben/unten ≥ 8 % frei, muss bei `scaledToFill` 150–220 pt Höhe funktionieren.
Die vier V3-Heroes (Gehirn, Sakkaden, Konvergenz, Peripherie) werden **im V5-Licht** neu gerendert; neu kommen
Stroop, VOR, Daumen-Kreis hinzu (§3).

### A4 · UNDERSTAND-Motion (optional, `neuro-<drill>-motion.mov`)
Wie V3 (HEVC mit Alpha, 30 fps, ≤ 6 s, 1080 × 600, ≤ 2 MB, einmal abspielen, Reduce Motion → Standbild).
Die Bewegung muss **exakt** dem Protokoll entsprechen (Zielpositionen, Rhythmus aus `DrillDefinition`) und vor
Integration vom Wissenschafts-Direktor geprüft werden.

### A5 · Wissenschaftliche Erklärungen (später, `neuro-science-<thema>.png`)
Nur bei Bedarf (Wissenschafts-Seite / Science Layer). Querformat 1080 × 600 px wie A3. Zulässige Themen: Augen-
muskeln und Blickachsen, Gesichtsfeld, vestibulo-okulärer Reflex (Schema). **Keine** Darstellung von
„aktivierten" Arealen, keine Netzwerkkarten.

---

## 3. Motive je Drill

| Drill (`drillId`) | Hero A3 – Kamera und Inhalt | Kachel A2 – Kern | Bewegungslinie |
|---|---|---|---|
| Präzise Sakkaden (`neuro-precise-saccades`) | V3: beide Augen frontal, Blick auf linkes Ziel, zwei stationäre Ziele | ein Auge frontal, zwei Zielscheiben links/rechts | gestrichelte Sehachse zum aktiven Ziel; **keine** Bahn zwischen den Zielen (Sakkade ist diskret) |
| Konvergenz & Divergenz (`neuro-convergence`) | V3: Augäpfel von oben (20°), Achsen konvergieren auf Fingerkuppe, Fernachsen parallel | zwei Augäpfel von oben, Achsen treffen sich | Sehachsen als Dreieck, Nahpunkt als Scheibe |
| Peripheres Sehen (`neuro-peripheral-attention`) | V3: Kopf im Halbprofil schräg von hinten oben, Isopteren-Schalen, zentrale Fixation + ein peripheres Ziel | Auge im Profil mit zwei Gesichtsfeld-Bögen | Bögen 1 px, Ziel am Rand |
| Stroop-Klatschen (`neuro-stroop-clap`) | Kopf/Augen frontal-3/4, vor dem Blick eine flach schwebende Karte mit Farbwort (neutral gesetzt, Wort + Farbfeld getrennt), Hände angedeutet unten | Farbwort-Karte mit kleinem Farbfeld | keine Linie; Karte im Fokus, Rest unscharf. **Farben der Karte = die tatsächlichen Stimulus-Farben des Drills** (aus Definition übernehmen, nicht erfinden) |
| VOR-Unterdrückung (`neuro-vor-cancellation`) | Kopf frontal, leicht von oben; Daumen/Ziel vor dem Gesicht; Kopf und Ziel drehen gemeinsam | Kopfsilhouette + Ziel vor dem Gesicht | **ein** gemeinsamer Rotationsbogen um die Hochachse für Kopf **und** Ziel (zeigt „mitbewegen"), Augen fixieren Ziel |
| Unendlicher Daumen-Kreis (`neuro-infinity-thumb`) | Augen frontal, davor Daumen-Spitze auf einer liegenden Acht | liegende Acht mit Daumenpunkt | Acht als durchgezogene Linie, Richtung mit **einem** kleinen Pfeil; Blick folgt (glatte Augenfolgebewegung) |
| Home/Gehirn | siehe A1 | – | keine |

Fachliche Abnahme: Jede Bewegungslinie wird vor der Produktion gegen die `DrillDefinition` (Positionen, Rhythmus,
Modi) und vom Wissenschafts-Direktor geprüft. Kein Motiv darf mehr behaupten als der Drill tut.

---

## 4. Herstellung (Vorschlag)

1. **Eine** Blender-Szene (Cycles), Basismodell mit nachweisbarer kommerzieller Lizenz (z. B. gekauftes
   Anatomiemodell mit Standard-Royalty-Free-Lizenz oder eigenes Modell). CC-BY-SA-Modelle nur nach rechtlicher
   Prüfung (Share-Alike).
2. Material- und Licht-Preset einfrieren (§1), dann pro Asset nur Kamera, Sichtbarkeit, Linien-Overlay.
3. Linien-Overlays als Vektor in der Szene (Grease Pencil / Kurven), nicht in der App, damit sie mit der Tiefe
   verschmelzen.
4. Export PNG mit Alpha, danach verlustfreie Kompression (`oxipng`/`pngquant` nur mit Sichtprüfung), Prüfung auf
   `#0D1412` und `#070C0A`, Graustufen- und 50-%-Test.
5. Herkunft je Datei in `docs/neuro-hero-assets.md` §5 dokumentieren.

Alternativ: Auftrag an eine:n medizinische:n 3D-Illustrator:in mit diesem Dokument als Briefing.

## 5. Laufzeit / Performance

- Bilder als Package-Ressource, Darstellung über `Image(decorative:)` (VoiceOver ignoriert sie, Inhalt steht im Text).
- Kacheln (A2) max. 216 px – kein Downsampling zur Laufzeit nötig; Heroes einmalig dekodiert, keine Animation.
- Gesamtbudget aller Assets ≤ 6 MB im App-Bundle (6 × 600 KB Heroes + 6 × 60 KB Kacheln + A1 ≈ 4,2 MB).
- Bei Reduce Transparency / Increased Contrast: Assets unverändert, aber Kartenkante `hairlineStrong`.
