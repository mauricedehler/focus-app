# Seitenhintergründe – Bild- und Herkunftsregister

Stand: 06.11.2026. Komponente `NaturePhoto` / `NaturePageBackground` in `Sources/FocusUI/HomeFinal/NatureBackground.swift`.
Die Glasflächen der Karten zeigen dieselbe Ansicht (`LiquidGlassBackdrop.rendered`, an der gemessenen Bildschirmoberkante).

Dieses Register ergänzt `docs/IMAGE_CREDITS.md`. Die Datei und die Bildnachweis-Ansicht (`ImageCreditsView.swift`) haben
offene Änderungen einer anderen Session; der Eintrag wird dort nach Abstimmung ergänzt (nicht überschreiben).

## Breathwork – Wasserfall (freigegeben 06.11.2026, Variante „Natural Premium“)

| | |
|---|---|
| App-Asset | `FocusBreathworkWaterfall` in `Sources/FocusUI/Resources/FocusBackgrounds.xcassets` (universal, JPEG, Display P3) |
| Motiv | mehrstufiger Wasserfall, tropischer Regenwald, türkisgrünes Wasserbecken |
| Herkunft | eigene Aufnahme des Nutzers: Maurice Dehler, iPhone 16, aufgenommen 21.05.2026 (EXIF); aus der Fotos-Mediathek als unbearbeitetes Original exportiert (`IMG_7392.jpeg`, 06.11.2026) |
| Rechteinhaber | Maurice Dehler (Fotograf, Angabe des Nutzers vom 06.11.2026) |
| Original im Repo (unverändert) | `design/nature/originals/breathwork-waterfall-IMG_7392.jpeg` |
| Original-Auflösung | 3024 × 4032 px JPEG (3 : 4), Display P3 |
| SHA-256 Original | `da1cd04d17ca4574235e14c62612eae2f595a48f870cf390831e50ac72a9c16b` |
| Bearbeitung | keine Bildbearbeitung: nur proportional auf 2151 × 2868 px verkleinert (Farbraum Display P3 beibehalten), JPEG Qualität 0,92 |
| Darstellung | bildschirmfüllend hinter der ganzen Breathwork-Hauptseite (≈ 61 % der Bildbreite sichtbar, Wasserfall mittig). Lesbarkeit über eigene UI-Ebenen, nicht in der Bilddatei: leichter Schleier oben, weiche elliptische Schatten hinter Titel, „Atem-Protokolle“ und „Dein Verlauf“, sanfter Auslauf unten in das FOCUS-Grün; bei Bedienungshilfen-Schriftgrößen eine breitere weiche Abdunklung |
| Seite | Breathwork-Hauptseite; das frühere Header-Foto (`bwk-header.jpg`, Lunge eingebrannt) bleibt nur für Bibliothek und Bereichsseiten |

Reproduzierbar: `swift design/nature/make_nature_backgrounds.swift`.
