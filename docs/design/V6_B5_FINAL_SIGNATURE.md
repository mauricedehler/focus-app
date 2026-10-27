# V6 · B5 Final Signature Brain – Vergleich B4 / B5

Stand 27.10.2026 · **Zur endgültigen Bildfreigabe.**
- Keine Integration, kein Asset überschrieben, kein Commit. B4 bleibt unverändert erhalten.
- Arbeitsdateien (nicht in Git): `Drafts/a1/tools/render_plexus.py`, `composite_b5.py`; Ergebnisse in
  `Drafts/a1/renders/v6-b5/`.
- Screens: `docs/design/screenshots/v6-b5/`.

## 1. Aufbau B5

- **Basis = B4 unverändert:** Die B4-Hülle (`B4_shell_1440.png`) wurde nicht neu gerendert. Damit bleiben gleich:
  - Geometrie, Kamera und Komposition;
  - Transparenz, anatomische Konturen und türkise Kante;
  - die sechs Goldkerne.
- **Zweites Lichtnetz, eigener Durchgang mit dem Gehirn als Verdeckung:**
  - 32 Knoten und 35 Verbindungen auf einer Hülle ca. 2,5 mm über den Gyruskämmen. Das Netz folgt damit räumlich
    der Gehirnform.
  - Knoten gleichmäßig verteilt (Poisson, fester Seed), mindestens 9 mm Abstand zu den Goldkernen, also keine
    überlagerten Lichtpunkte.
  - Linien Mint, deutlich kräftiger als das Feinnetz; Knoten hell.
  - Keine Areale, keine Zuordnung.
- **Schutz der Feinstruktur:**
  - Feinnetz von 0,6 auf 0,35 reduziert.
  - Glow der Hüllkonturen um etwa 20 % gesenkt.
  - Bloom erst ab Helligkeit 0,70 (B4: 0,62).
  - Dadurch liegt das Grobnetz klar über den feinen Konturen (Hierarchie Hauptnetz / Nebengewebe).
- Prüfsumme der Geometrie vor und nach den Renderings: OK.

## 2. Bildformate (B5, 720 px, gegen das verlustfreie Original auf Kartenfarbe)

| Format | Größe | PSNR | mittlerer Fehler | Alphakanal | Dekodieren (Mac, Ø 50×) | Befund |
|---|---|---|---|---|---|---|
| **PNG verlustfrei (oxipng)** | **755 KB** | Referenz | 0 | exakt | 4,7 ms | keine Verluste |
| HEIC q 0,95 | 324 KB | 38,7 dB | 2,0/255 | erhalten (Ø 0,5/255) | 6,7 ms | bei 3× Vergrößerung kaum Unterschied |
| HEIC q 0,85 | 205 KB | 36,8 dB | 2,6/255 | erhalten | 5,4 ms | feinste Linien minimal weicher |
| HEIC q 0,70 | 190 KB | 36,1 dB | 2,9/255 | erhalten | 5,5 ms | sichtbar weicher |
| PNG 8 Bit Palette | 172 KB | 34,2 dB | 3,7/255 | stufig (max 57/255) | 3,6 ms | **Stufen in Verläufen – ungeeignet** |

**Empfehlung:** **PNG verlustfrei.**
- Bildqualität hat Vorrang.
- Ein einzelnes Hero-Asset mit 755 KB ist für App-Größe und Ladezeit unkritisch: einmal dekodiert, ca. 5 ms.
- Rückfalloption: HEIC q 0,95 (324 KB, nahezu verlustfrei). Dafür muss geprüft werden, dass
  `UIImage(named:in:)` HEIC aus dem SwiftPM-Ressourcenbündel zuverlässig lädt.

## 3. VOR-Unterdrückung – weiche Trennstelle (App-Code, nur Home)

- **Home-Titel (`DisplayNames.homeTitle`):** `"VOR-Unter\u{00AD}drückung"`. Die weiche Trennstelle ist unsichtbar,
  solange die Zeile nicht dort bricht.
- **Umbruchmessung (`HeroSlot.parts`):** bricht auch an U+00AD und misst dabei den sichtbaren Bindestrich mit.
- **Ergebnis im Simulator:**
  - Hero bei Standardschrift: „VOR-Unter-“ / „drückung“; SwiftUI zeigt den Trennstrich korrekt.
  - Das Gehirn steht **bei allen sechs Empfehlungen an derselben Position**, ohne Text-Bild-Überlagerung.
  - In der Liste und bei `.xxLarge`, wo genug Platz ist, steht ungetrennt „VOR-Unterdrückung“.
- **Name außerhalb von Home unverändert:** voller Name, ID und Daten. VoiceOver und Start-Button nennen
  „VOR-Unterdrückung“.
- **Tests:** `HomeV6Tests` um den VOR-Kurztitel erweitert. Eindeutigkeit und „Teil des vollen Namens“ werden ohne
  die Trennstelle geprüft.
- **Prüfung:** 551/551 Tests grün (die Zahl wächst durch die parallele Breathwork-Session), iOS-Build erfolgreich.

## 4. Bewertung B4 und B5 (echte App, 17e und Pro Max)

| Kriterium | B4 | B5 |
|---|---|---|
| 1 Referenzähnlichkeit | hoch (Transparenz, Leuchten) | **höher:** zusätzlich die markante Netzstruktur der Referenz |
| 2 Anatomische Erkennbarkeit | Lappen und Form klar, Feingewebe flirrt leicht | gleich gut; das Feingewebe ist ruhiger, das Grobnetz überdeckt die Form nicht |
| 3 Türkise Leuchtwirkung | stark | gleich stark, durch Linien und Knoten etwas gerichteter |
| 4 Goldene Lichtzentren | klar | klar; jetzt sichtbar in das Netz eingebunden |
| 5 Räumliche Tiefe | hoch | hoch; das Netz auf der äußeren Hülle ergibt eine zusätzliche Ebene |
| 6 Klarheit bei ~200 pt | gutes Leuchten, wenig Halt fürs Auge | **besser:** wenige klare Linien geben Struktur und Blickführung |
| 7 Premium-Wirkung | sehr gut | sehr gut; leicht „technischer“, bleibt aber hochwertig |
| 8 Einheitlichkeit über 6 Drills | identisch | identisch, jetzt auch mit gleicher Position bei VOR |

**Risiko B5:** Ein Plexus-Netz kann generisch wirken. Das bleibt hier kontrolliert:
- wenige Linien;
- räumlich der Gehirnform folgend;
- untergeordnet unter die anatomischen Konturen.

## 5. Empfehlung

**B5 als endgültige Visualisierung.** Begründung:
- Es erreicht die beiden Merkmale, die die Referenz ausmachen: transparentes Leuchten aus der Anatomie (von B4)
  **und** das markante Lichtnetz.
- Es ist bei echter iPhone-Größe klarer als B4, weil das Grobnetz dem Auge Halt gibt.
- Es reduziert gleichzeitig das Flirren des Feingewebes.

**B4 bleibt die ruhigere, rein anatomische Alternative.** Wer die maximale wissenschaftliche Zurückhaltung
bevorzugt, wählt B4. Für die Wirkung der Referenz ist B5 näher.

## 6. Bei Freigabe (nicht umgesetzt)

1. B5 als `neuro-home-hero.png` (verlustfreies PNG) einbinden und das A1-Asset ersetzen. Neue SHA-256 in die Tests;
   Bildnachweis Colin 27 bleibt.
2. `HeroSlot.defaultBounds` auf die B5-Silhouette setzen: 0,179 / 0,186 / Unterkante 0,958 / rechts
   angeschnitten. Der bestehende Test prüft die Werte gegen den Alphakanal.
3. Echte Screenshots auf 17e, 18 Pro und 18 Pro Max, dann Commit nur mit Freigabe.
