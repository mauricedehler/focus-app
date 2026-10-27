# V6 · B4 Translucent Neural

Stand 27.10.2026 · **Kandidat zur Bildfreigabe.**
- Keine Integration, kein Asset überschrieben, kein Commit.
- Arbeitsdateien (nicht in Git): `Drafts/a1/tools/render_b4.py`, `composite_b4.py`; Ergebnisse in
  `Drafts/a1/renders/v6-b4/`.
- Screens: `docs/design/screenshots/v6-b4/`.

## 1. Neues Rendering-Konzept (kein helleres B3)

Mehrschicht-Komposition aus einem Cycles-Durchgang und dem Compositing.

- **Geometrie und Kamera:**
  - Geometrie unverändert (A1.1b-v2, Prüfsumme vor und nach OK).
  - Kamera wie B3: gleiche Position und Richtung, nur Zoom. Sichtbare Silhouette links 0,179, oben 0,186.

- **Durchscheinende Hülle:**
  - Dunkler, glasiger Körper (`#06231D`, Gloss und Coat für die Form der Windungen).
  - Echte Transparenz: frontal ca. 16 % deckend, an Konturen und Kanten voll deckend.
  - Gerendert mit 24 Transparenz-Durchgängen. Die Konturen der abgewandten Seite scheinen durch (35 % Intensität).
    So entsteht die räumliche Staffelung.

- **Leuchtende anatomische Konturen:**
  - Schmales Emissionsband auf einer Höhenlinie der Umgebungsverdeckung, also am Übergang Gyrus → Sulcus.
  - Jede Linie folgt damit einer echten Windung; nichts ist zufällig verteilt.
  - Dazu eine türkise Fresnel-Kante und das Feinnetz aus B3 mit 60 % Gewicht.

- **Goldene Lichtzentren:**
  - 6 warme Lichtkerne 4,5–9,5 mm **unter** der Oberfläche, gestaffelt in der Tiefe; sie scheinen durch die Hülle.
  - Im Compositing bekommen sie Lichthöfe in drei Radien.
  - Die Auswahl verteilt die Punkte maximal über die Fläche (Farthest-Point), also keine Region und kein Areal.

- **Compositing:**
  - Glow des Konturlichts in drei Radien.
  - Kontrollierter Bloom ab Helligkeit 0,62.
  - Feine türkise Atmosphäre um die Silhouette.
  - Weiche Schulter statt Clipping; echter Alphakanal.

## 2. Accessibility-Korrektur (App-Code, Layout)

**Problem bei B3:** Im gestapelten Layout (`.xxLarge` und AX) überlagerte das größere Gehirn den Titel, und rechts
entstand eine harte Kante.

**Korrektur in `TodaysFocusCard.swift`:**
- `HeroSlot` arbeitet jetzt mit dem **sichtbaren Gehirnbereich des tatsächlich gezeigten Bildes** (`bounds`) statt
  mit festen Anteilen.
- **Gestapelt:**
  - Das Gehirn bekommt ein eigenes Band; der Text beginnt 12 pt unter dem sichtbaren Gehirnende.
  - Ein im Bild selbst angeschnittenes Gehirn wird an die Kartenkante gelegt, der Anschnitt sitzt also nie mitten
    in der Karte.
- **Nebeneinander:** Linke Kante und vertikale Mitte kommen ebenfalls aus `bounds`. Für das gebündelte A1-Asset
  ergibt das exakt die bisherigen Werte, die normale Karte bleibt also unverändert.
- **Woher die Werte kommen:**
  - Release und normaler Start verwenden die Konstanten des gebündelten Assets.
  - Neuer Test: Die Konstanten stimmen auf ±2 px mit dem Alphakanal des PNG überein.
  - Nur eine DEBUG-Vorschau (`FOCUS_QC_HERO_IMAGE`) misst das Kandidatenbild einmal aus.
- **Tests:** `HomeHeroIntegrationTests` hat neue Aussagen; ein Token wurde von der festen Konstante auf `b.minX`
  umgestellt.

**Prüfung:**
- 538/538 Tests grün; die Gesamtzahl ist gestiegen, weil die Breathwork-Session parallel Tests ergänzt.
- iOS-Debug-Build erfolgreich.
- 17e und Pro Max geprüft bei `.xxLarge` und AX: kein Überlapp, Anschnitt an der Kartenkante.

`NeuroLineArt.swift` habe ich **nicht** angefasst, weil die Breathwork-Session dort parallel arbeitet. Die Messung
liegt deshalb in `TodaysFocusCard.swift`.

## 3. Bewertung (17e und Pro Max, echte App)

| Kriterium | B3 | B4 |
|---|---|---|
| Ähnlichkeit zur Referenz | mittel (opakes, türkises Gehirn) | **hoch:** durchscheinend, von innen leuchtend, filigrane Lichtstruktur |
| Transparenzwirkung | keine | überzeugend; Rückseite scheint gestaffelt durch |
| Leuchtende anatomische Konturen | Netz über der Oberfläche | Konturen *aus* der Anatomie (Gyrus/Sulcus-Grenzen) |
| Räumliche Tiefe | mittel | hoch (Vorder- und Rückseite, Gold in der Tiefe) |
| Goldene Lichtzentren | sichtbar, klein | gut sichtbar, mit Hof, heller als die Linien |
| Premium-Ästhetik | gut | stark; eigenständig und nicht „Plexus“ |
| Wirkung bei kleiner Größe (17e, ~200 pt) | ruhig, klar | leuchtet sofort; Feinstruktur wird zu einem leicht flirrenden Gewebe, die einzelnen Gyri sind weniger klar |
| Anatomische Glaubwürdigkeit | hoch | Form und Lappen klar; Oberflächendetail weniger lesbar als B3 |
| Konsistenz über alle sechs Drills | identisch | identisch (VOR-Position wie bisher, siehe unten) |

## 4. Was noch von der Referenz abweicht

1. **Struktur:**
   - Die Referenz kombiniert ein gläsernes Gehirn mit einem **groben Plexus-Netz** aus geraden Linien und vielen
     hellen Knoten.
   - B4 zeigt stattdessen feine, anatomisch geführte Konturen. Das wirkt hochwertiger und weniger generisch, ist
     aber filigraner.
2. **Gold:** Die Referenz hat ein großes Goldzentrum im Hinterkopfbereich; B4 hat 6 verteilte Kerne, bewusst ohne
   Region.
3. **Hirnstamm und Fasern:** Die Referenz zeigt leuchtende Fasern unterhalb des Gehirns. Unser Modell endet
   anatomisch; dort ist nichts.
4. **Kartenwirkung:** Die Referenzkarte leuchtet mit; unsere Karte bleibt ruhig.
5. **Dateigröße:** **744 KB**. Feine durchscheinende Strukturen lassen sich verlustfrei kaum komprimieren.
   - Für die Integration nötig: 8-Bit-Palettenquantisierung mit Sichtprüfung (erwartet ca. 250–300 KB) oder
     HEIC mit Alpha.

## 5. Technische Einordnung

Die Pipeline kann diese Bildsprache erzeugen; B4 zeigt das. Ein Pfadtracer mit echter Volumen-Subsurface
(Transmission durch das gesamte Gehirnvolumen) würde physikalisch korrekter durchscheinen. Er wäre aber deutlich
langsamer und schwerer zu kontrollieren. Die gewählte Mehrschicht-Komposition reproduziert die Referenz
kontrollierter.

Wenn noch mehr Referenznähe gewünscht ist, gibt es den nächsten Hebel (**B5**): ein zweites, dezentes
**Plexus-Netz** auf einer etwas größeren Hülle um das Gehirn, mit wenigen hellen Knoten wie in der Referenz.
Keine neue Rendering-Methode nötig.

## 6. VOR-Unterdrückung

Unverändert gegenüber B3: Das Gehirn rückt bei VOR etwa 19 pt nach rechts. Die Lösung mit weicher Trennstelle
(„VOR-Unter·drückung“, siehe `V6_B3_REFERENCE_SIGNATURE.md`) ist vorbereitet und wartet auf Freigabe.
