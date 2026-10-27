# A1.4 · Home-Hero-Integration (finales anatomisches Gehirn)

Stand 27.10.2026 · **umgesetzt, nicht committet, nicht auf einem echten iPhone installiert.**
Screenshots der echten App (Simulator, Debug-Build, synthetische Fixtures): `screenshots/a1.4/`.

## 1. Asset
`Sources/FocusUI/Resources/neuro-home-hero.png` = freigegebenes A1.3-Rendering C (Neural Elegance B · 75 % · +0,4 EV),
byte-identisch (SHA-256 `d17e47a170eedd2432202b519a29c38cdf49fa370c452a0542bbe37d0e331bb7`), 720 × 720 RGBA,
254 073 Byte. Im Release-Bundle unverändert enthalten (Xcode komprimiert nicht nach). Keine neue Render-Variante.

## 2. SwiftUI (nur `TodaysFocusCard.swift`, `AboutView.swift`)
- **Alphakanal statt Lighten:** `.blendMode(.lighten)` entfernt; Masken (links 0,30 → 0,70 · w, oben/unten) bleiben,
  keine Box, kein Rahmen, kein Glow.
- **`HeroSlot`** – eine Geometrie für Fläche und Text: `side = min(max(0,56·w, 190), 236)`, Mitte `w − 0,42·side`
  (kompakt < 360 pt: `w − 0,36·side`, ~6 % Anschnitt am Okzipitalpol), Textreserve = sichtbare Gehirnkante
  (0,179·side) − 12 pt Abstand.
- **`HeroContentLayout`** (eigenes `Layout`, zustandslos): entscheidet aus der vorgeschlagenen Breite über Textbreite und
  Anordnung. Eine erste Version mit gemessener Breite (`@State`) erzeugte auf dem Pro Max mit dem längsten Titel eine
  **Layout-Endlosschleife** (99 % CPU, schwarzer Screen) – gefunden in den echten Screenshots, behoben, per Test
  abgesichert (kein `@State` in der Karte).
- **Gestapelt** (Gehirn über dem Text) ab `.xxLarge` oder wenn der Titel nebeneinander > 3 Zeilen bräuchte bzw. ein
  Wortteil nicht passt; die Umbruchschätzung bricht wie das System nach Bindestrichen („Stroop-|Klatschen").
- **Titel nie verkleinert.** Nur die Kategoriezeile darf bei extremen Größen bis 70 % schrumpfen statt ein langes Wort
  mitten zu trennen („Aufmerksamkeitskontrolle", vorher in AX-Größen getrennt – D-001).
- **Bildnachweis** (Lizenzpflicht Colin 27) in „Über & Sicherheit".
- **QC-Fixtures** (nur DEBUG) um `v5-home-long` und `v5-home-vor` erweitert – die unveränderte Empfehlungslogik liefert
  damit unterschiedliche Drills.

## 3. Prüfung
- `swift test`: **512/512** grün (neu: `HomeHeroIntegrationTests` – Asset-Hash/Format/Größe, Textreserve-Arithmetik,
  zustandsloses Layout, Titel ohne Skalierung, Lizenzhinweis; `QCFixtureTests` – Varianten). Bewusst angepasst:
  V3/V4 „kein `neuro-`-Asset" → „genau `neuro-home-hero.png`"; V5 „Lighten vorhanden" → „kein Blend-Modus".
- Builds: `swift build`, `swift test`, Xcode Debug, Xcode Release – erfolgreich. Release: 0 Treffer für
  Fixture-/Vorschau-Code.
- Geräte: iPhone 17e / 18 Pro / 18 Pro Max × drei Empfehlungen (Standard), `.xxLarge`, AX XL, Reduced Motion (18 Pro);
  keine Hänger (CPU 0 %), keine Überlappung Text/Gehirn, Startbutton immer sichtbar.
- **VoiceOver:** nicht live im Simulator automatisierbar; geprüft im Code: Gehirn und Fläche `accessibilityHidden`,
  Reihenfolge Überschrift → Titel (Header) → Kategorie → Fakten → Status → Button unverändert (Layout behält die
  Subview-Reihenfolge). Empfehlung: einmal manuell mit VoiceOver auf dem Gerät gegenhören.
- Geschützt und unverändert: Timing, Stimuli, Parameter, Scoring, Datenformat, Speicherung, Papierkorb,
  Ereignisprotokoll, Protokolle, `TodaysFocus`-Logik. Breathwork-Dateien der parallelen Session nicht berührt.

## 4. Vergleich mit `Drafts/design-reference-v5.webp`
| Aspekt | Referenz | FOCUS V5 (A1.4) |
|---|---|---|
| Anatomische Bildwirkung | Kopfprofil mit leuchtenden Bahnen, goldene Lichtpunkte, dramatisch | echtes MRI-Gehirn, matt-plastisch, ohne Leuchten (E1) – ruhiger, glaubwürdiger, weniger spektakulär |
| Material | glasig-transluzent, Glow | Graphitgrün, matte Feinstruktur, natürliche Schatten |
| Farbtemperatur | Teal + warmes Gold | kühles Graphitgrün mit Smaragd-Kontur, kein Gold |
| Komposition | Bild füllt die ganze Kartenhöhe, große Zahl links | Gehirn oben rechts, Text links, Startbutton über volle Breite (Referenz hat keinen Button) |
| Textabstände | eng, kein Konflikt (kurzer Text) | ≥ 12 pt zum Gehirn auf allen Geräten, auch beim längsten Titel |
| Premium-Wirkung | sehr hoch (Bildeffekt) | hoch (Material, Licht, Ruhe) – näher an „Studio-Präparat" als an „Sci-Fi" |
| Lesbarkeit | Text teils auf Bild | Text nie auf dem Gehirn, AA-Kontraste |
| Responsivität | nicht ersichtlich | 3 Geräte × Schriftgrößen geprüft, automatischer Wechsel in vertikale Anordnung |
| Nicht übernommen (bewusst) | Focus Readiness 78/100, Wochenkalender, Today's Plan, „Good Morning Maurice" | ehrliche Leerzustände, Aktivität, deutsche Begrüßung ohne Namen |

**Offene Punkte:** „VOR-Unterdrückung" bricht nach dem Bindestrich um (Systemverhalten); beim längsten Titel stehen
17e und 18 Pro gestapelt, der Pro Max nebeneinander – je Tag kann die Karte also unterschiedlich aussehen.
