# Home & Routinen Redesign – Phase 1: Design Foundation

Stand 01.11.2026 · freigegeben: Phase 1 (Calm Glass, Tokens, Accessibility-Fallbacks, Reduce Motion, DEBUG-Vorschau).
Phase 2 (beide Screens vollständig als Vorschau, siehe unten) umgesetzt am 01.11.2026 – **nur DEBUG-Vorschau, kein
Produktiv-Screen geändert**; Übernahme in Home/Tab-Bar ist eine eigene Freigabe.
Verbindliche Referenzen: `docs/design/reference/home-routinen-home.webp`, `docs/design/reference/home-routinen-routinen.webp`.

## Umfang

| Datei | Änderung |
|---|---|
| `Sources/FocusUI/Design/CalmGlass.swift` (neu) | Glas-Ebenen `CalmGlassLevel` (hero, card, panel, control, bar), Oberfläche `.calmGlass(…)`, `CalmGlassCard`, `CalmGlassPlayButton`, `CalmGlassIconButton`, `CalmGlassSegmentedControl`, `CalmGlassProgressTrack`, `CalmGlassPressStyle` |
| `Sources/FocusUI/Design/FocusTheme.swift` | Glas-Farbtokens, Bereichsakzente `FocusAreaAccent`, neun Schriftstile `glass…` |
| `Sources/FocusUI/Screens/CalmGlassPreview.swift` (neu, nur DEBUG) | Vorschau aller Teile auf Platzhalter-Hintergrund, Beispieldaten gekennzeichnet |
| `AppRouter.swift`, `RootView.swift` | DEBUG-Route `.calmGlassPreview`, QC-Pfad `FOCUS_QC_PATH=glass` |
| `Tests/FocusCoreTests/CalmGlassTests.swift` (neu) | 4 Tests: Fallbacks, Akzente/Typografie, DEBUG-only ohne Datenzugriff, kein Produktiv-Screen nutzt das Glas |

Unverändert: Home, Tab-Bar, Navigation, alle Trainings-, Atem- und Session-Funktionen, Datenformate, Release-Konfiguration.

## Phase 1b – Korrektur nach Referenzvergleich (01.11.2026)

Pixelmessung in der Home-Referenz (Luminanz L, 0–255):

| Stelle | Referenz | Phase 1 (alt) |
|---|---|---|
| Seitenhintergrund | Petrol #042226, L 26–29 | fast Schwarz #070C0A |
| Glas gegenüber Hintergrund | **heller**, +20 bis +28 (Bereichskarten), +13 (Hero) | dunkler (dunkelgrüne Tönung 46–70 %) |
| Kontur | scharf, ≈ 0,5 pt, unten heller als oben (L 80–175) | 1 pt, oben hell, unten fast weg |
| Radius | ≈ 11 % der Kartenbreite (Bereichskarte ≈ 13–14 pt) | 22–26 pt |
| Schatten | praktisch keiner | weich, deutlich |
| Schrift | ≈ Faktor 1,2 unter der Lesbarkeit eines 402-pt-iPhones | Faktor 1,4 |

Neues Materialmodell `CalmGlassMaterial`: Anteil der Systemunschärfe, neutraler weißer Schleier, Tönung (Petrol oder
dunkel), Kontur oben/unten (0,75 pt, unten heller), Lichtkante innen unten, Glanz oben, Schatten. Drei Presets:

| Preset | Unschärfe | Schleier | Tönung | Kontur o/u | Lichtkante | Glanz | Schatten | gemessen (Karte − Seite) |
|---|---|---|---|---|---|---|---|---|
| A Subtle | 20 % | 3,5 % | – | 22/30 % | 8 % | 2,5 % | – | +23 / +14 |
| **B Balanced (Standard)** | 35 % | 4,5 % | 8 % Petrol | 24/36 % | 12 % | 4 % | 14 % | **+26 / +16** |
| C Deep | 100 % | – | 45 % dunkel | 20/22 % | 6 % | 3 % | 26 % | +14 / ±0 |

(gemessen im Simulator, iPhone 18 Pro, Bereichskarte / Hero über dunklem Platzhalter; Referenz +20…+28 / +13.)
Erkenntnis: Die Systemunschärfe hebt einen dunklen Hintergrund allein schon um ≈ +25 – deshalb bleibt der Schleier klein.

Radien: Hero 18, Karte 14, Panel 18, Control 14, Bar 30. Typografie (Faktor ≈ 1,2, Minimum 11,5 pt): Wortmarke 13 ·
Begrüßung 31 regular · Eyebrow 11,5 gesperrt · Hero-Titel 20 · Abschnitt 18 · Bereichskarte 13 · Zeile 16 · Metadaten 14 ·
Kartentexte 11,5.

DEBUG-Vorschau in drei getrennten Seiten: `glass:home` (realistische Komposition), `glass:materials` (A/B/C auf
gekennzeichnetem Testmaterial), `glass:parts` (Bausteine, Fallbacks).

## Calm Glass – Grundsätze

- Das Glas hebt den Hintergrund leicht an (neutraler Schleier, wenig Unschärfe) statt ihn abzudunkeln.
- Feine, scharfe Kontur, unten heller; Lichtkante innen unten; Glanz nur oben; kaum Schatten; kein Glow.
- Bereichsakzent optional als sehr schwache Tönung (8 %) aus der unteren Ecke.
- Keine eigene Animation; Druck-Feedback 120 ms, Segmentwechsel 250 ms.

## Accessibility

| Einstellung | Verhalten |
|---|---|
| Transparenz reduzieren | deckendes Kartenmaterial, Haarlinie, kein Schatten, kein Glanz |
| Kontrast erhöhen | Tönung ≥ 82 %, helle durchgehende Kontur, kein Glanz, keine Akzenttönung, kein Schatten |
| Bewegung reduzieren | kein Skalieren beim Drücken, Segmentauswahl blendet statt zu gleiten |
| Dynamic Type | alle Stile skalieren relativ; Segmente einzeilig mit leichter Verkleinerung, ab AX-Größen gestapelt; Wörter werden nie getrennt |
| VoiceOver | Glas ist dekorativ; Bedienelemente mit Label, ausgewählter Zustand als Trait; Touchflächen ≥ 44 pt |

Die DEBUG-Vorschau kann jeden Fallback erzwingen (Auswahl im Bildschirm oder `FOCUS_QC_GLASS=…`), ohne Systemeinstellungen zu ändern.

## Bewusste Abweichung

Bereichskarten: Der Chevron steht in der Icon-Zeile statt neben dem Titel – sonst würde „Performance“ bei lesbarer
Größe getrennt. Passt ein Titelwort nicht in seine Karte (17e mit großer Schrift), werden die Karten gestapelt.

## Bild-Assets (Bedarf, nicht vorhanden)

Die Referenzmotive existieren nur in den beiden Screenshots (941 × 1672 px, mit UI darüber) – nicht als einzelne Dateien.

| Asset | Motiv | Mindestgröße |
|---|---|---|
| Home | fotorealistische Berglandschaft, Sonnenaufgang, dunkler Vordergrund | 1320 × 1500 px |
| Routinen | dunkler Dämmerungshimmel, warmes Horizontlicht, ohne Berge/Wald | 1320 × 2868 px |
| Morning Routine | Sonnenaufgang über Wolkenmeer | 1600 × 700 px |
| Evening Routine | Sonnenuntergang, dunkler Abendhimmel | 1600 × 700 px |

Bis zur Freigabe: gekennzeichneter Verlaufs-Platzhalter (nur DEBUG-Vorschau).

## Risiken und offene Punkte

- Seitenhintergrund: Die Referenz ist Petrol (#042226), das App-Token `backgroundPrimary` fast Schwarz. Die Vorschau
  nutzt den Referenzton; ob das Token für Home/Routinen geändert wird, ist eine Entscheidung für Phase 2.
- Glas-Lesbarkeit hängt vom späteren Foto ab; im Platzhalter auch über der hellen Sonnenfläche lesbar. Erneut prüfen, sobald die Assets vorliegen (Phase 2).
- `.ultraThinMaterial` je Karte kostet Renderzeit; bei 5–8 Karten unkritisch, auf dem Gerät messen.
- Lange Drill-Namen im Hero (z. B. „Blickstabilisation“) brauchen in Phase 2 dieselbe Wortbreiten-Prüfung wie der bisherige Hero.
- Warm Gold für Protocols ist eine freigegebene Ausnahme der Meilenstein-Regel (nur über `FocusAreaAccent`).
- Simulatorprüfung (18 Pro, 17e) ersetzt keine Geräteabnahme.

## Phase 2 – Beide Screens vollständig, jedes Teil als reales Material (01.11.2026)

Auftrag: Aufbau und Design exakt wie die Referenzen, jedes Teil realistischer. Umsetzung als DEBUG-Vorschau
`FOCUS_QC_PATH=glass:home` und `glass:routines` (neue Datei `Sources/FocusUI/Screens/CalmGlassScreens.swift`).
Screenshots (Simulator iPhone 18 Pro): `screenshots/home-routinen-phase2/` (`home-18pro-top.png`, `home-18pro-scrolled.png`,
`routines-18pro.png`).

| Teil | Umsetzung |
|---|---|
| Seitenhintergrund Home | Fotomaterial aus dem Bundle: linker Teil des Neuro-Library-Heros (Bergkette in der Dämmerung) über die oberen 50 %, in Petrol auslaufend; Sonne als kleiner heißer Kern + warmer Hof (Screen-Blend), oben rechts wie in der Referenz |
| Seitenhintergrund Routinen | Himmel des Stellisee-Sonnenuntergangs (oberes Bilddrittel), mit Petrol multipliziert, warmes Licht oben rechts |
| Glas (alle Karten) | Material B unverändert; neu `glow:` – Lichtsaum unten innen (Screen) plus farbiger Halo unter der Fläche (aktive Routine, Tab-Bar) |
| Start-Button | beleuchtete Scheibe: Mint-Verlauf, Glanzpunkt oben links (radial), dunklerer Rand unten, Kontur oben hell/unten schwach, Mint-Halo (aus bei Kontrast erhöht) |
| Tagesfokus-Hero | Gehirn = Ausschnitt desselben Heros, Ränder radial ins Glas aufgelöst, warmes Licht dahinter; Trenner als vertikaler Lichtverlauf; Pager-Punkte (Mint-Kapsel + zwei Punkte) |
| Bereichskarten | Icons ultraleicht 25 pt, Chevron in der Icon-Zeile (bewusste Abweichung, s. o.), Fortschrittsspur mit Verlauf, Glanzlinie und Eigenfarb-Glow (`CalmGlassLitTrack`) |
| Routine-Zeile | Check-Ring mit Innenlicht, Schritt-Knoten (erledigt = Mint mit Haken + Glow, offen = Ring), einzeilig ab 366 pt Breite |
| Deine Performance | Fünf-Achsen-Radar (Canvas): vier Ringe, Speichen, gefüllte Fläche mit Verlauf, leuchtende Kontur und Eckpunkte; Beschriftungen über/unter den Eckpunkten (bei 11,5 pt passen sie nicht daneben); vier Spuren mit Werten – **Beispieldaten, kein Score der App** |
| Tab-Bar | `CalmGlassTabBar`: schwebende Glasleiste (Level bar, Mint-Glow unten), aktiver Tab als mint-beleuchtete Glas-Pille (Form + Gewicht + Trait, nie nur Farbe), gleitet (Reduce Motion: Überblendung) |
| Routinen-Kopf | Zurück-Chevron 44 pt, zentrierter Titel (`glassScreenTitle` 19), Segmentsteuerung unverändert |
| Aktive Routine | Wolkenband des Sonnenuntergangs rechts, nach links ins Glas aufgelöst, gesättigt/warm multipliziert, kleine Sonne, oben abgedunkelt; „…“-Glasknopf, Start-Scheibe, Mint-Lichtsaum unten |
| Zeitleiste | zehn Zeilen ≥ 46 pt, Knoten mit Verbindungslinie (erledigt = beleuchtete Mint-Scheibe mit Haken, offen = Ring mit Nummer), Icons leicht 19 pt, Dauer, Chevron, Haarlinien |
| Statusleiste | eigener Verlauf in Seitenfarbe (der Produktiv-Verlauf ist fast schwarz und würde über Petrol stören) |

Neue Schriftstile: `glassScreenTitle` 19 medium, `glassRoutineTitle` 24 semibold.

### Bildmaterial (01.11.2026, zweiter Schritt: echte Fotografien)

Drei frei lizenzierte Fotografien von Wikimedia Commons, Auswahl aus 26 Kandidaten (Commons-API, nur CC BY / CC BY-SA /
CC0, ≥ 3000 px): Home = Sonnenaufgang bei Škofja Loka (Dreamy Pixel, CC BY 4.0), Routinen = Abendhimmel mit Wolkentürmen
(PattayaPatrol, CC BY-SA 4.0), Morning Routine = Pico do Arieiro über dem Wolkenmeer (Marco Klapper, CC BY 2.0). Build,
SHA-1-Prüfung, Ausschnitte und Lizenzbedingungen: docs/IMAGE_CREDITS.md, `design/landscapes/make_home_landscapes.swift`.
Nachweis in der App: Profil › Über & Sicherheit › Bildnachweise der Landschaftsfotos. Die Sonne ist jeweils die des Fotos;
gezeichnete Sonnen gibt es nur noch als Notbehelf, falls eine Datei fehlt (`CalmGlassPreviewImage.usesStandIns`).
Das Gehirn der Tagesfokus-Karte bleibt ein Ausschnitt des Neuro-Library-Heros.

Home-Hintergrund: Foto über 56 % der Seitenhöhe, um 136 pt angehoben, damit die Gipfel im Freiraum unter der Begrüßung stehen
und der nahe Grat hinter dem Hero; in der App Petrol-Multiplikation (34 %), dunklerer Himmel oben für die weiße Schrift,
Auslauf in die Seitenfarbe unter dem Hero. Routinen: 50 % der Höhe, um 96 pt angehoben (Wolkenkronen hinter dem Titel,
beleuchteter Horizont hinter der aktiven Routine), Petrol-Multiplikation (46 %).

### Bedienelemente nach Apple HIG (01.11.2026, Skill `apple-design`)

Rückmeldung des Nutzers: Haken und kleine Elemente wirkten „nach KI“. Umgestellt auf Systemsymbole und flache Füllungen
(`icons.md › Best practices`: Symbolgewicht = Textgewicht, einheitliche Strichstärke; `sf-symbols.md › Rendering modes`;
`tab-bars.md › Best practices`: gefüllte Symbole für den gewählten Tab; `liquid-glass.md`: Glas sparsam, kein Glow):

| Element | vorher | jetzt |
|---|---|---|
| Haken (Zeitleiste, Routine-Schritte) | gezeichnete Mint-Scheibe mit Verlauf, Glanzpunkt und Glow | `checkmark.circle.fill` (Palette: dunkler Haken auf Mint), offene Schritte `n.circle` / `circle` |
| Check-Ring „Deine Routine“ | Ring mit Innenlicht und Schatten | `checkmark.circle` light 34 pt |
| Start-Button | beleuchtete Scheibe mit Highlights, Kontur, Halo | flache Mint-Scheibe mit `play.fill` (wie Musik/Fitness) |
| Pager-Punkte | Mint-Kapsel mit Glow | Page-Control-Punkte, weiß 90 % / 30 % |
| Fortschrittsspuren | Verlauf, Glanzlinie, Glow | flache Akzentfüllung auf ruhiger Spur (wie `ProgressView`) |
| Chevrons | 13 pt medium | Disclosure-Indicator 14 pt semibold, tertiär |
| Tab-Bar | mint-beleuchtete Pille mit Halo, Glow unter der Leiste | neutrale Glas-Pille (weiß 12 %), gefülltes Symbol wenn vorhanden, kein Glow |
| Segmentsteuerung | Verlauf + Mint-Kontur | flache Salbei-Füllung, feine Haarlinie, leichter Schatten |
| Zeitleisten-Icons | light 19 pt | regular 18 pt (Gewicht der Zeile) |
| Radar | Glow | keiner |
| Glas-Lichtsaum | 22 % innen + farbiger Halo | 14 % innen, kein Halo (nur aktive Routine) |

### Offene Punkte Phase 2

- Bereichskarten: „Fokus · Konzentration“ bricht bei 11,5 pt in drei Zeilen (Referenz: zwei Zeilen bei kleinerer Schrift);
  Karten dadurch ≈ 150 pt statt ≈ 115 pt hoch. Entweder kürzere Texte oder die Minimalgröße neu entscheiden.
- Performance-Karte zeigt Beispielwerte; die App hat keinen validierten Score (Capacity ≠ Today ≠ Readiness). Vor einer
  Produktivübernahme ist zu klären, welche echten Größen dort stehen dürfen – oder die Karte entfällt.
- Tab-Labels der Referenz (Neuro · Breathwork · Protocols · Progress) weichen von den Produktiv-Tabs (Training · Fortschritt ·
  Profil) ab; nur Vorschau.
- Nicht geprüft: 17e, Dynamic-Type-AX, Reduce Transparency/Increase Contrast auf den neuen Seiten (Fallbacks kommen aus Phase 1),
  Gerät.
- Rechte: CC-BY-Fotos verlangen Namensnennung (erledigt über die Bildnachweis-Seite); der Abendhimmel ist CC BY-SA 4.0 –
  die bearbeitete Datei steht unter derselben Lizenz (wie die Stellisee-Fotos, docs/IMAGE_CREDITS.md). Vor dem
  App-Store-Release wie bei den Breathwork-Landschaften rechtlich bestätigen.
