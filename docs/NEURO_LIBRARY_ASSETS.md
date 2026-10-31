# Neuro Library 2.0 – Bildmotive

Stand 31.10.2026 · Phase B (Asset-Integration) · gehört zu docs/design/NEURO_LIBRARY_AUDIT.md und zur Referenz
`docs/design/reference/neuro-library-2.0-ui-referenz.png`.

## Designreferenz

`docs/design/reference/neuro-library-2.0-ui-referenz.png` = `00_ui_referenz.png` aus der freigegebenen ZIP-Datei,
unverändert (SHA-1 `e4ece3dba01d7c2c227bbf7efd915072a8dd8ce5`). Verbindliche visuelle Zielvorlage für Library,
Übungsdetail, READY, LEARN, REMEMBER und TRAIN.

## Herkunft

Sechs gerenderte Rastermotive, gemeinsam mit ChatGPT entwickelt und vom Nutzer am 31.10.2026 visuell freigegeben
(Datei `FOCUS_Neuro_Library_2_Assets.zip`). Keine Fotografien Dritter, keine Stellisee-Fotos.
Nutzungsrechte: nach den Nutzungsbedingungen des Anbieters liegen die Rechte an den Ausgaben beim Nutzer –
**vor einem App-Store-Release rechtlich bestätigen** (wie bei docs/IMAGE_CREDITS.md).

## Originale (unverändert, `design/neuro-library/source/`)

| Datei | Motiv | Pixel | SHA-1 |
|---|---|---|---|
| `01_neuro_library_hero.png` | Gehirn über Berglandschaft (Library-Hero) | 1672 × 941 | `fafcf0d5c7264982bcb1561e72b44af5ebe4f416` |
| `02_sakkaden.png` | Profil mit zwei Blickzielen (Sakkaden) | 1672 × 941 | `fdadfa9df24e4f4aa99810a92007c2f2482b58c7` |
| `03_visuelle_kontrolle.png` | Auge, Sehbahn, Blickfeld | 1672 × 941 | `ea50e897bf715d47f439612172709289e9e473cc` |
| `04_vestibulaere_kontrolle.png` | Innenohr mit Bogengängen | 1670 × 941 | `c0a41262103e77b82a3f0230876960176de0c713` |
| `05_kognitive_kontrolle_pfc.png` | Gehirn, Stirnbereich hervorgehoben | 1672 × 941 | `e7fc07986d3d1a4027241c4d9f7044389f3dffc0` |
| `06_sensomotorische_kontrolle.png` | Sinneseindrücke Auge/Ohr/Hand/Balance | 1672 × 941 | `99334b132b0845ee56670d4cfb916c85611cec98` |

## App-Fassungen (`Sources/FocusUI/Resources/NeuroLibrary.xcassets`)

Erzeugt mit `design/neuro-library/make_neuro_library_assets.sh` (prüft die SHA-1): nur Skalierung und JPEG-Kompression
(Qualität 88), keine Filter oder Retusche. Hero in voller Breite (1672 px, wird über die ganze Bildschirmbreite
beschnitten gezeigt), alle anderen 1320 px (Breite iPhone Pro Max @3x). Zusammen ca. 1,9 MB statt 13 MB.
Speicher: dekodiert ca. 6 MB (Hero) bzw. 4 MB je Motiv.

Asset-Namen mit eigenem Präfix `nl2-` (nicht `neuro-`: dieser Namensraum gehört den Strichzeichnungen von
`NeuroAsset`; `neuro-saccades` hatte die Sakkaden-Strichzeichnung der Anleitung verdrängt, behoben in Step E).

Darstellung ausschließlich über `NeuroArtworkView` (`Sources/FocusUI/Design/NeuroArtwork.swift`): Fokuspunkt und Zoom
bestimmen den Ausschnitt, weiche Kantenverläufe lassen den dunklen Bildhintergrund in Karte oder Bildschirm übergehen.
Standardmäßig dekorativ für VoiceOver (der Kartentext trägt die Information); beschreibende Labels ohne Wirkungsaussagen.

## Fachliche Prüfung der Motive

- Visuelle Kontrolle: die hervorgehobene Bahn führt vom Auge zum Hinterkopf (Okzipitallappen) – passend.
- Vestibuläre Kontrolle: Bogengänge, Schnecke und Nerv erkennbar, bewusst vergrößert (Illustration, nicht maßstäblich).
- Kognitive Kontrolle: Hervorhebung im Stirnbereich (präfrontaler Kortex) – Lage passend.
- Sensomotorische Kontrolle: allgemeine Sinneseindrücke; der orofaziale Bereich (Drill 08) ist nicht eigens dargestellt.
- Hero: Gehirn als Baum über Bergen – Metapher, keine anatomische Aussage.

**Regel:** Lichtpunkte und Hervorhebungen sind Gestaltung. Sie dürfen in Texten nicht als gemessene oder selektive
Aktivierung bestimmter Hirnregionen beschrieben werden (CLAUDE.md: keine erfundenen Neuro-Claims).

## Vorschau

Nur Debug-Build: `FOCUS_QC_PATH=nl2assets` öffnet `NeuroLibraryAssetPreview` mit allen Motiven in den geplanten
Formaten (Library-Hero, Weitertrainieren, vier Bereichskarten, Übungsdetail-Hero) und vollständig.
