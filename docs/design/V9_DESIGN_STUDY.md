# FOCUS V9 – Immersive Breathwork & Neural Training Experience (Designstudie)

Stand 31.10.2026 · Status: **Breathwork-V9-Sessiondesign ABGESCHLOSSEN – freigegebener Stand `68603a3`** (Abschnitt 13). Manuelle Geräte-/Accessibility-Abnahme offen.
Vorschau (lokales Studienwerkzeug, **nicht im Repo**): `Sources/FocusUI/Screens/V9DesignPreview.swift` und eine `#if DEBUG`-Weiche in
`HomeView.swift` (`FOCUS_QC_V9=prepare|breathe-wave|breathe-square|complete|library|discover|understand`,
`FOCUS_QC_V9_TECH=sigh|box`, `FOCUS_QC_V9_T=<ms>` friert die Animation ein, `FOCUS_QC_V9_BG=light` = heller Prüfhintergrund).
Screenshots (nicht im Repo): `docs/design/screenshots/v9-study/`. Gebaut in einer isolierten Kopie von `main`
(`2dae385`), ohne die laufenden Änderungen der parallelen Neuro-Session.

## 1. Bestandsaufnahme

### Breathwork
| Bereich | Heute |
|---|---|
| Tab | `BreathworkOverviewView` + `BreathworkCard` (Daten aus `DrillCatalog.breathwork`, Einstieg über `.neuroDrill(id)`) |
| DISCOVER | BREATH-001 `BreathIntroductionView` (Kernaussage, drei Phasen), BREATH-002 `BoxIntroductionView` |
| UNDERSTAND | Moduswahl, Pflichtanleitung beim ersten Mal (`BreathInstructionsView`, `BoxInstructionsView`), Bereit-Screen (`BreathReadyView`, `BoxReadyView`: Zyklen, Haptik, Endton – beide aus) |
| EXECUTE | `BreathSessionView` / Box-Session: Figur + Phasenwort + Countdown + Pause; `BreathCompletionView`: Modus, volle Zyklen, tatsächliche Dauer |
| Timer & Logik | `BreathSessionRun` (FocusCore) ist die einzige Zeitbasis. `BreathworkSessionController` speist sie je Display-Frame (`CADisplayLink`, `SessionClock`), speichert, löst Haptik/Endton/VoiceOver aus und hält das Display wach |
| Animation | `BreathCurveView` (goldene Kurve, BREATH-001) und `BoxSquareView` (Atemquadrat) – UIKit-Layer, die der Controller je Frame aus dem Engine-Frame zeichnet (Protokoll `BreathFigureView`). Keine eigene Animation, bei Reduce Motion statisch |
| Datenmodell der Phasen | `BreathSequence` (rein, testbar): `sample(atMs:)` → Phase, Fortschritt in der Phase, modelliertes Niveau 0…1 (Visualisierung, kein Lungenvolumen) |

### Neurodrills
| Bereich | Heute |
|---|---|
| Library | `TrainingOverviewView` / `TrainingCard` (Training-Tab), Signature Icons (`DrillTile`, `FocusSymbol`) |
| DISCOVER | `DrillDiscoverView` (Phasenleiste, Hero `NeuroIllustration`/`NeuroHero`, Fakten-Kacheln, Hinweis „Ohne Eye-Tracking …“) |
| UNDERSTAND | Moduswahl + `InstructionStep`s mit Visual: Line-Art (`NeuroLineArt`), `SaccadeDemo` (diskrete Sprünge, „Erneut zeigen“, Reduce Motion statisch), optional gerenderter Clip (`NeuroMotionClip`, derzeit kein Asset) |
| EXECUTE | `SaccadeSessionView` mit `SaccadeTargetsRepresentable` (UIKit, `DisplayLinkTrialRunner`, Timing-Diagnose), Ergebnis mit Selbstauskunft |

### Grafik & Technik
- Kein SceneKit, RealityKit oder Metal. Grafik = PNG-Assets (B5-Gehirn `neuro-home-hero.png`), SF Custom Symbols,
  SwiftUI-Shapes, UIKit-CALayer-Figuren, optionale Motion-Clips (Slot vorhanden, leer).
- Wiederverwendbar: `ActivityCardSurface`, `DrillTile`, `HeroPrimaryButtonStyle`, `DrillPhaseBar`, `InfoTileRow`,
  `BreathSequence.sample`, das Figurenprotokoll `BreathFigureView`, die Asset-Slots in `NeuroAsset`.

### Einschränkungen
1. **Breathwork ist eingefroren.** Nutzerwunsch, von der Breathwork-Session übermittelt: BREATH-001/-002 (Protokolle,
   Timing, Zyklen, Phasen, Haptik/Endton, Speicherung, Verlauf, Detail, alle Box-Screens und -Texte) bleiben, wie sie sind.
   Jede Umsetzung der Studie in Breathwork-Dateien braucht deine ausdrückliche Freigabe.
2. **Parallele Neuro-Session** ändert gerade `RootView`, `AppRouter`, `DisplayNames`, `NeuroLineArt`, `DrillCatalog`
   u. a. (GazeStab). Die Neuro-Umsetzung muss danach koordiniert werden.
3. Trainingsbildschirme mit Display-Link-Timing dürfen keine Animation bekommen, die die Reizdarstellung verändert.

## 2. Designkonzept Breathwork (Starzersee)

**Landschaft.** Vollflächiges Foto, darüber eine **fest abdunkelnde Ebene** (35–50 %) statt Live-Blur, damit Texte
lesbar bleiben (Kontrast später je Bild messen). In der Studie ist es ein **gekennzeichneter Platzhalter**. Kein
lizenziertes Foto lag vor, und keine andere Landschaft wird als Starzersee ausgegeben.
- Du hast ein Foto geschickt, das Datum und Maße zufolge auf deinem Schreibtisch liegt (1672 × 941 px). Bevor es
  eingebaut wird, sind **Rechte und Ort zu bestätigen**.
- Technisch reicht es für das Hochformat nicht: Ein Pro-Max-Bildschirm hat 1320 × 2868 px. Ein Querformatbild mit
  941 px Höhe müsste etwa 3-fach vergrößert werden und würde unscharf. Benötigt wird ein Original mit mindestens
  ca. 2900 px Höhe (Hochformat oder großes Querformat). Speicherung als HEIC/JPEG, ca. 400–800 KB.

**PREPARE.** Landschaft gedimmt. Gruppen „Atemtechnik“, „Modus“ (vorhandene Modi), „Landschaft“ (Starzersee / Ohne
Landschaft), „Ton und Haptik“ (Standard aus, wie heute). Ein Sicherheitssatz, „Starten“. Die Werte kommen aus den
bestehenden Konfigurationen, nichts Neues.

**BREATHE.** Landschaft im Vollbild, oben Zyklus, Mitte die Atemfigur, darunter Phasenwort (+ Sekunden), unten nur
Pause (56 pt). Die Figur entwickelt die **bestehenden Konzepte** weiter (Abschnitt 2a). Atemkugel und organische Form
sind verworfen (Entscheidung 30.10.2026).

**COMPLETE.** Ruhig: Technik, Modus, **tatsächlich absolvierte Dauer**, volle Zyklen (heutige Werte), ein ruhiger
Satz, „Fertig“. Keine physiologischen Aussagen (kein „Stress gesenkt“, „Nervensystem beruhigt“).

## 2a. Premium-Atemfiguren (Korrektur 30.10.2026)

Grundsatz: Die vom Nutzer gewählten Visualisierungen bleiben und werden professionalisiert – keine Kugel, keine
organisch pulsierende Fläche. Beide Figuren lesen **dieselbe Geometrie wie heute** aus FocusCore (nur lesend) und die
Phasen aus `BreathSequence`; Phasendauern, Timer, Zyklen, Haptik, Endton, Speicherung, Sicherheit unverändert.

**A · Physiologischer Seufzer – Premium 3D Breathing Wave.** Die Kurve ist exakt die bestehende
(`BreathCurveLayout`): Einatmen steigt zum ersten Hügel, Nachatmen steigt ein zweites Mal weiter, Ausatmen fällt über
die längere Ausatmung kontinuierlich ab. Räumliche Wirkung ohne 3D-Engine:
- feiner, nach vorn auslaufender Boden (wenige konvergierende Linien) unter der Grundlinie,
- weicher Lichtvorhang unter dem bereits geatmeten Teil (Mint → transparent),
- leichtes Tiefenecho der ganzen Kurve dahinter (versetzt, sehr schwach) und eine ruhige Spiegelung unter der Grundlinie,
- die geatmete Strecke als mintgrüne Lichtlinie mit dünnem hellem Kern und kleinem, weichem Halo, der Rest als leise Spur,
- ein kleiner Lichtpunkt = „jetzt“ (bei Reduce Motion aus), Phasengrenzen gestrichelt, Phasennamen darunter (aktuelle fett + Mint).

**B · Box Breathing – Premium 3D Breathing Square.** Das Quadrat und die Bewegung bleiben
(`BoxSquarePresentation`): im Uhrzeigersinn von links unten – Einatmen die linke Seite hinauf, Halten oben, Ausatmen
rechts hinab, Halten unten zurück; der Lichtpunkt folgt dem echten Phasenfortschritt. Räumlich: eine flache Glasplatte
(dezente Fläche, Rückebene, an den Ecken verbunden). Die aktuelle Seite ist eine Mint-Lichtkante, erledigte Seiten
schwach Mint, kommende leise. Eckpunkte markieren die Phasenanfänge, die vier Seiten sind außen benannt (aktuelle fett
+ Mint), Countdown in der Mitte. Reduce Motion: kein Lichtpunkt; aktuelle Seite + Beschriftung tragen die Information.

**Lesbarkeit über dem Foto.** Statische, weiche Abdunklung nur hinter der Figur (radial) und unter den Texten (Schatten),
zusätzlich die Bildabdunklung – kein Echtzeit-Blur. Geprüft über dem dunklen Platzhalter und einem hellen Prüfhintergrund
(Schnee/Himmel).

**Produktiv** würde jede Figur eine neue `BreathFigureView` (UIKit-Layer: `CAShapeLayer` für Linie/Kanten, ein
vorgerenderter Halo statt Live-Blur), vom Controller im bestehenden Frame-Takt gezeichnet – Änderung an
Breathwork-Dateien, nur mit Freigabe.

## 3. Designkonzept Neuro Library

Karte im V7-Stil: Signature-Tile (`focus.saccades.jump`), Nummer + Kategorie, Dauer/Equipment, Titel groß,
ein Satz Beschreibung, rechts das **B5-Gehirn** (bestehendes, freigegebenes Asset, für alle Drills gleich), CTA
„Kennenlernen“ + „Verlauf“. Bei großen Schriften stapeln sich die Buttons.
„Realistische anatomische Visualisierung“: Für die Augen gibt es noch kein Asset. Ein gerendertes Augenpaar (3D-Render
oder Illustration nach Referenz) wäre ein eigener Asset-Auftrag. In der Studie steht es als Schema mit Kennzeichnung.

## 4. Designkonzept Neuro Training Experience (Pilot: Präzise Sakkaden)

**DISCOVER.** Großes Hero: Augenpaar (Schema → später Render) mit zwei Zielen, Blick auf dem linken. Kurzer Text zur
Aufgabe („schnell und direkt zwischen zwei Zielen, jedes scharf sehen, Kopf ruhig“), Fakten-Kacheln, Hinweis „ohne
Eye-Tracking“. Keine Aussage über Gehirnareale.

**UNDERSTAND.** Animierte Demonstration eines Zyklus nach dem Protokolltext: linkes Ziel fixieren (Demo 1,2 s) →
direkter Sprung (als Sprung dargestellt, ~70 ms) → rechtes Ziel fixieren → zurück. Pfeil zeigt die Richtung, die
Bildunterschrift den aktuellen Schritt. Drei nummerierte Ausführungshinweise. „Erneut zeigen“. Bei Reduce Motion drei
statische Stufen nebeneinander. VoiceOver: ein Satz, der die Bewegung beschreibt.

**EXECUTE – Vorschläge (keine Vorschau, Timing bleibt unangetastet).**
1. Korrekte Ausführung: kurzer Hinweis „Kopf ruhig“ vor dem Start, im Training nur Ziele.
2. Lesbarkeit: Ziele kontrastreich (Mint auf Schwarz), Mindestgröße nach Abstand, Statuszeile außerhalb des
   Blickfeldes.
3. Reizdarstellung: weiter über `DisplayLinkTrialRunner`, ohne Übergangsanimationen; Gerätemessungen 60/120 Hz
   stehen aus (docs/TIMING.md).
4. Ablenkungsfreiheit: keine Landschaft, kein Glow, keine Partikel im Training.
5. Accessibility: Pause-/Ende-Ziele ≥ 44 pt, VoiceOver-Ansage nur bei Start/Ende, nicht pro Ziel.

## 5. Technische Machbarkeit

| Thema | Bewertung |
|---|---|
| SwiftUI | Vorbereitung, Abschluss, Library, DISCOVER, UNDERSTAND: reines SwiftUI. BREATHE-Figur produktiv als UIKit-Layer (`BreathFigureView`), damit sie im bestehenden Frame-Takt des Controllers läuft. Die Studie nutzt `TimelineView` nur zur Vorschau |
| Grafik | Statisches Foto + Abdunklung. Welle/Quadrat: `CAShapeLayer` (Linie, Kanten, Vorhang), Halo als vorgerenderte Ebene statt Live-Blur, Lichtpunkt als Layer-Position. Kein SceneKit/Metal nötig |
| iPhone 16 Pro | 120 Hz ProMotion: eine Layer-Transformation pro Frame ist vernachlässigbar. Live-`Material`-Blur über dem Foto während BREATHE vermeiden (GPU-Last) → vorab gedimmtes Bild/Gradient |
| Energie | Statisches Bild, eine Figur, Display bleibt (wie heute) wach. Kein Video, keine Partikel |
| Reduce Motion | Wie heute bei Kurve und Quadrat: kein Lichtpunkt, aktuelle Phase/Seite hervorgehoben, Phasenwort + Countdown tragen die Information. UNDERSTAND: statische Stufen |
| VoiceOver | Bestehende Phasenansagen des Controllers bleiben. Figur `accessibilityHidden`, Phasenwort + Restzeit als Text |
| Dynamic Type | PREPARE/COMPLETE skalieren (geprüft bis AX L). Phasenwort groß, aber gedeckelt, damit die Figur Platz behält |
| Wiederverwendung | Eine `BreathFigureView` für alle Atemtechniken (Phasen aus `BreathSequence`), Landschaften als austauschbare Assets. Neuro-Hero/Demo als Muster für alle sechs Drills (Augen-Render, 2 Ziele / Bewegungsbahn je Drill) |

## 6. Wissenschaftliche Einschränkungen

| Begründet (Protokoll/Evidenz) | Rein gestalterisch |
|---|---|
| Phasenfolge und -längen der Atemtechniken (bestehende, versionierte Designparameter in FocusCore) | Landschaft, Farben, räumliche Wirkung (Boden, Vorhang, Echo, Glasplatte), Lichtpunkt |
| Sakkaden: Fixieren bis scharf → direkter Blicksprung → Fixieren; Kopf ruhig (Protokolltext) | Darstellung der Augen, Demo-Dauer 1,2 s pro Fixation, Pfeil |
| Sakkaden sind schnelle Sprünge (bei 10–20° etwa 40–70 ms), daher Sprung statt Gleiten in der Demo | Schema-Augen bis zum Render |

- Keine Aussagen über gezielte Aktivierung von Gehirnarealen, keine Diagnose, keine Wirkversprechen.
- Der physiologische Seufzer ist in einer Studie (Balban et al., 2023) für die Stimmung besser abgeschnitten als
  Achtsamkeit. Das bleibt bei den bestehenden, vorsichtigen Formulierungen und wird **nicht** auf COMPLETE als
  Effekt behauptet.
- Landschaftsbilder: Eine zusätzliche Wirkung („Natur beruhigt“) wird nicht behauptet. Es ist eine Gestaltungsentscheidung.
- Die App misst ohne Eye-Tracking keine Augenbewegungen. Das bleibt sichtbar.
- Ein anatomisch korrektes Augen-Render muss konjugierte (parallele) Augenbewegungen zeigen, ohne hervorgehobene
  Muskeln/Nerven als „aktiviert“.

## 7. Screenshots

`docs/design/screenshots/v9-breath/` (Korrektur): Welle in Einatmen/Nachatmen/Ausatmen, Quadrat in allen vier Phasen,
beide über hellem Prüfhintergrund, .xxLarge, AX, erhöhter Kontrast; 18 Pro / 18 Pro Max je Welle + Quadrat.
`docs/design/screenshots/v9-study/`: PREPARE, COMPLETE, Library, DISCOVER, UNDERSTAND (die dortigen Kugel-/Organisch-Bilder
sind verworfen).

## 8. Empfohlene Reihenfolge

1. **Assets klären:** Starzersee-Foto (Rechte, Ort, hochauflösendes Original/Hochformat) und Augen-Render
   (Auftrag/Erstellung). Ohne sie bleibt jede Umsetzung beim Platzhalter.
2. **Neuro Library-Karte** (eigene Dateien, nach Abschluss der parallelen Neuro-Session).
3. **Sakkaden DISCOVER + UNDERSTAND** (`DrillIntroComponents`/Sakkaden-Intro; mit der Neuro-Session abstimmen).
4. **Breathwork BREATHE-Figuren** als neue `BreathFigureView`s (Premium-Welle, Premium-Quadrat) – braucht deine Freigabe für Breathwork-Dateien.
   Timer, Zyklen, Haptik, Endton, Speicherung, Sicherheit bleiben unverändert.
5. **Breathwork PREPARE/COMPLETE** mit Landschaft (ebenfalls Breathwork-Dateien).
6. **EXECUTE-Verbesserungen** der Sakkaden erst nach den Gerätemessungen (Timing).

## 9. Stazersee-Bildauswahl (30.10.2026, wartet auf Auswahl)

Fünf echte, lizenzierbare Fotos des Lej da Staz geprüft (Vorschauen geladen und angesehen; nichts im Repo).
Vergleich je Foto mit drei Hochformat-Ausschnitten (iPhone 18 Pro Max, 1320 × 2868):
`docs/design/screenshots/v9-stazersee/STAZ_c1…c5.png`; Breathwork-Vorschau (Premium Breathing Wave) für die zwei
besten: `BREATH_c3.png`, `BREATH_c4.png` (Fotos nur in einer isolierten QA-Kopie, `FOCUS_QC_V9_PHOTO=c3|c4`).

| # | Foto | Quelle · Lizenz | Original | Hochformat | Bewertung |
|---|---|---|---|---|---|
| 1 | Lej da Staz in the evening | Paradise Chronicle · Commons · CC BY-SA 4.0 | 5760 × 3840 | ausreichend | Abendlicht nur auf den Bergen, blauer Himmel, Gasthaus und trockenes Gras dominieren; Spiegelung nur teilweise – nein |
| 2 | Lej da Staz with Piz Muragl, Piz Languard | Paradise Chronicle · Commons · CC BY-SA 4.0 | 5760 × 3840 | ausreichend | blaue Stunde, kühl-violetter Anflug, aber Enten-Wellen brechen die Spiegelung, flach – eher nein |
| 3 | Lej da Staz with Piz Muragl | Paradise Chronicle · Commons · CC BY-SA 4.0 | 5760 × 3840 | ausreichend (Ausschnitt 1767 × 3840) | perfekte Spiegelung, Schneegipfel, ruhig; Herbstgold, bedeckter Himmel – **Kandidat** |
| 4 | Lej da Staz kurz vor Sonnenaufgang | Simon Gamma · Unsplash License | 8633 × 2428 (Panorama) | 1,18-fach hochskaliert | Raureif-Morgen, spiegelglatt, Hauch Nebel, klares Blau; Komposition im Hochformat sehr gut, Schärfe knapp – **Kandidat** |
| 5 | Lej da Staz im Herbst | Robert Hrovat · Unsplash License | 3840 × 2160 | 1,33-fach hochskaliert | professionell, aber Tageslicht, kräftiges Gelb, Wolken, Steg dominant – zu unruhig |

**Keines der fünf hat eine rosa-violette Stimmung.** Für genau diese Stimmung: Agenturfoto lizenzieren (z. B. Photo12,
Alamy, lookphotos – kostenpflichtig, ohne Share-alike) oder Auftrag an einen Fotografen vor Ort (Oktober/November,
Morgengrauen). Eine farbliche Umdeutung eines der Fotos ins Rosa wäre eine Bildbearbeitung und müsste als solche
gekennzeichnet werden (bei CC BY-SA erlaubt, Weitergabe unter gleicher Lizenz).

## 10. Dynamic Alpine Breathwork – Tageszeit-Landschaft (30.10.2026, wartet auf Freigabe)

**Steuerung (Studie, `V9AlpineLight` in `V9DesignPreview.swift`):** lokale Gerätezeit, keine Standort- oder
Wetterdienste. 05:00–17:59 = Alpine Sunrise, 18:00–04:59 = Alpine Sunset; Grenzen zentral als
`sunriseStartHour`/`sunsetStartHour`. Die Wahl wird **einmal beim Start einer Session** getroffen (`@State`) und bleibt
bis zum Ende – Pause/Fortsetzen ändern sie nicht; erst die nächste Session wertet die Zeit neu aus. Produktiv gehört
die Regel als reine Funktion nach FocusCore (mit Tests: Grenzen 04:59/05:00/17:59/18:00, Zeitzone), die Auswahl in den
Session-Start (Breathwork-Dateien → Freigabe).

**Bildrecherche (Wikimedia Commons, Vorschauen angesehen):** Ein Sunrise-/Sunset-Paar vom Stazersee gibt es frei
lizenziert nicht. Zwei Paare desselben Sees:

| Paar | Sunrise | Sunset | Original | Hochformat | Lichtstimmung | Konsistenz |
|---|---|---|---|---|---|---|
| **Stellisee (Zermatt)** – Empfehlung | Jean Schmitt, „Sunrise on the Matterhorn“ | Giles Laurent, „Matterhorn reflecting in Stellisee at sunset“ (19.08.2023) | 6016 × 4016 / 6877 × 4585 | Ausschnitt 1/2 Bildhöhe ≥ 4016 px – scharf | Sunrise: rosa-goldenes Alpenglühen, pastellrosa Himmel, spiegelglatt. Sunset: warmes Gold-Orange, Wolkenspiegelung, wenig Violett | gleicher See, fast gleiche Perspektive (Matterhorn mittig + Spiegelung) |
| Riffelsee (Zermatt) – Alternative | Deralpinbergsteiger (10.07.2022) | Deralpinbergsteiger (09.07.2022) | 4000 × 6000 (nativ Hochformat) | ohne Hochskalieren | Sunrise: goldener Gipfel, blauer Himmel. Sunset: kräftig rosa Wolken, dunkler | gleicher Fotograf/See, aber unterschiedliche Vordergründe (Wollgras / Steine) |

Alle vier: CC BY-SA 4.0 → Nennung in der App (Bildnachweis) und bearbeitete Fassung (Ausschnitt, Abdunklung) unter
gleicher Lizenz. Quellen: commons.wikimedia.org/wiki/File:Sunrise_on_the_Matterhorn.jpg,
…/File:043_Matterhorn_reflecting_in_Stellisee_at_sunset_Photo_by_Giles_Laurent.jpg,
…/File:Matterhorn_at_sunrise_reflecting_in_the_Riffelsee.jpg, …/File:Matterhorn_reflection_in_the_Riffelsee_at_sunset.jpg.
Hinweis: Das Matterhorn ersetzt damit den Stazersee als Motiv – Entscheidung des Nutzers.

**Vorschauen:** `docs/design/screenshots/v9-alpine/` – Kandidaten (`ALP_*`), Wave Sunrise/Sunset je Paar, Square auf
allen vier, 17e / AX / Kontrast. Beide Atemfiguren bleiben auf allen Bildern lesbar (feste Abdunklung, weicher
Schatten hinter der Figur, kein Echtzeit-Blur).

## 11. Finale Entscheidungen (30.10.2026)

- **Signature-Umgebung:** Stellisee (Zermatt) mit Matterhorn als zusammengehöriges Paar – keine Mischung mit dem
  Riffelsee. Sunrise: Jean Schmitt. Sunset: Giles Laurent.
- **Tageszeit:** lokale Gerätezeit, 05:00–17:59 Alpine Sunrise, 18:00–04:59 Alpine Sunset, keine Standortberechtigung,
  keine externen Dienste. Festgelegt beim Session-Start, unverändert bis zum Ende (auch bei Pause/Fortsetzen).
- **Atemfiguren:** Physiologischer Seufzer = Premium 3D Breathing Wave, Box Breathing = Premium 3D Breathing Square.
  Keine Kugel, keine organische Form. Phasen und Zeiten der Protokolle unverändert.

### Bildrechte (geprüft auf den Commons-Dateiseiten, 30.10.2026)

| | Alpine Sunrise | Alpine Sunset |
|---|---|---|
| Datei | [File:Sunrise_on_the_Matterhorn.jpg](https://commons.wikimedia.org/wiki/File:Sunrise_on_the_Matterhorn.jpg) | [File:043_Matterhorn_reflecting_in_Stellisee_at_sunset_Photo_by_Giles_Laurent.jpg](https://commons.wikimedia.org/wiki/File:043_Matterhorn_reflecting_in_Stellisee_at_sunset_Photo_by_Giles_Laurent.jpg) |
| Titel | Sunrise on the Matterhorn | Matterhorn reflecting in Stellisee at sunset |
| Fotograf | Jean Schmitt (User:Jschmitt7) | Giles Laurent (User:Giles Laurent) |
| Quelle | eigenes Werk (`{{own}}`), Wikimedia Commons | eigenes Werk (`{{own}}`), Wikimedia Commons; Commons *Quality Image* |
| Aufnahme | 9. 9. 2018, 06:57 (EXIF) | 19. 8. 2023, 20:28 (EXIF) |
| Original | 6016 × 4016 JPEG, SHA-1 `dd2493e3…7230` | 6877 × 4585 JPEG, SHA-1 `72d97839…a271` |
| Lizenz | CC BY-SA 4.0 (`{{self|cc-by-sa-4.0}}`), AttributionRequired = true | CC BY-SA 4.0 (`{{self|cc-by-sa-4.0}}`), AttributionRequired = true |

**Erforderliche Nennung (TASL):** Titel, Fotograf, Quelle (Link zur Dateiseite), Lizenz (Link), Hinweis auf Änderungen.
Beispiel: „Sunrise on the Matterhorn“ – Foto: Jean Schmitt, Wikimedia Commons, CC BY-SA 4.0; zugeschnitten und
abgedunkelt.

**Zugeschnittene/abgedunkelte Fassungen:** Das sind Bearbeitungen. Sie stehen ebenfalls unter CC BY-SA 4.0 und werden als
solche gekennzeichnet. Es kommen keine zusätzlichen Bedingungen hinzu. Die App-Lizenz (EULA) gilt nicht für die Bilder,
die Bildnachweis-Seite sagt das. Die bearbeiteten Fassungen werden mit Nennung bereitgestellt, zum Beispiel als eigene
Dateien auf Commons, die auf das Original verweisen, oder im Repo mit Lizenzhinweis.

**Zu prüfen:** CC BY-SA 4.0 verbietet „wirksame technische Schutzmaßnahmen“, die die Lizenzrechte einschränken.
Ressourcen im App-Bundle sind nicht FairPlay-verschlüsselt (nur das Programm). Mit der zusätzlich frei verfügbaren
bearbeiteten Fassung gilt das als unkritisch – **keine Rechtsberatung, vor Release kurz rechtlich bestätigen lassen.**

**Bildnachweis in der App** (Vorschau `FOCUS_QC_V9=credits`): kurze Zeile auf dem Foto (Fotograf + Lizenz, 11 pt,
VoiceOver „Bildnachweis: …“) und eine vollständige Seite **Profil › Über & Sicherheit › Bildnachweise**. Dort stehen je Bild
Verwendung, Titel, Fotograf, Ort/Datum, Link zur Originaldatei, Link zur Lizenz (44-pt-Ziele) und der Änderungshinweis.

## 12. Implementierungsplan (produktiv – braucht Freigabe für Breathwork-Dateien)

Grundsatz: `BreathSessionRun`, `BreathSequence`, `BreathPattern`, `BoxPattern`, Zyklen, Timer, Haptik, Endton,
Speicherung und Sicherheitslogik bleiben **byte-gleich** (Test vergleicht Quelltext-Hashes vorher/nachher). Die Landschaft
wird **nicht gespeichert** (keine Datenformatänderung).

1. **Tageszeit-Regel (FocusCore, neu):** `BreathworkLandscape { sunrise, sunset }` + `BreathworkLandscapeSchedule`
   (`sunriseStartHour = 5`, `sunsetStartHour = 18`, `landscape(at:calendar:)`). Tests: 04:59 / 05:00 / 17:59 / 18:00,
   Mitternacht, Zeitumstellung, Zeitzone. → Commit 1.
2. **Assets & Nennung:** Originale laden (SHA-1 prüfen), reproduzierbares Skript (Zuschnitt 1320 × 2868 aus der vollen
   Höhe, keine Farbänderung). Die Abdunklung kommt **nicht** ins Bild, sondern als Ebene im Code, dann bleibt die Datei
   ein reiner Zuschnitt. Export als HEIC/JPEG (~0,5–0,8 MB je Bild), `docs/IMAGE_CREDITS.md`, Bildnachweis-Seite in
   `AboutView`. → Commit 2.
3. **Premium-Figuren (Breathwork-Dateien):** `PremiumBreathWaveView` und `PremiumBoxSquareView` als `BreathFigureView`
   (UIKit-Layer: `CAShapeLayer` für Spur, Linie, Kern, Vorhang, Boden; Halo als vorgerenderte, weiche Ebene statt
   Live-Blur; Lichtpunkt als Layer-Position). Gespeist aus denselben Daten wie heute (`BreathCurveLayout` /
   `BreathCurvePresentation`, `BoxSquarePresentation`). Reduce Motion wie heute: kein Punkt, aktuelle Phase/Seite
   hervorgehoben. → Commit 3.
4. **Session-Bildschirm (Breathwork-Dateien):** Landschaft als statische Hintergrundebene (einmal dekodiert,
   herunterskaliert), feste Verlaufs-Abdunklung + weicher Schatten hinter der Figur, Textschatten, kurze Bildnennung.
   Die Wahl trifft der Controller **einmal beim Start** und hält sie bis zum Ende – Pause/Fortsetzen ändern sie nicht.
   Option „Ohne Landschaft“ (dunkel) für Nutzer, die es ruhiger mögen. → Commit 4.
5. **QA:** 17e / 18 Pro / 18 Pro Max, Standard/.xxLarge/AX/Kontrast/Reduce Motion/VoiceOver. Danach – nach deiner
   Freigabe – Gerätemessung auf dem iPhone 16 Pro (Instruments: Frame-Zeiten bei 120 Hz, Energie, Speicher ≈ 15 MB
   pro dekodiertem Bild).
6. **Koordination:** Vor Schritt 3/4 mit der Breathwork-Session abstimmen. Kleine, getrennte Commits.

### Finaler Designcheck (Screenshots `docs/design/screenshots/v9-final/`)

Sunrise/Sunset × Wave/Square auf 18 Pro Max, 18 Pro, 17e; AX, erhöhter Kontrast, Reduce Motion (kein Lichtpunkt),
Bildnachweis-Seite Standard/AX. Ergebnis: Fotos echt und ruhig, Matterhorn + Spiegelung im Hochformat vollständig,
Figuren und Phasentexte auf beiden Bildern lesbar (feste Abdunklung, weicher Figurenschatten, Textschatten), keine
Echtzeit-Effekte. Offene Kleinigkeit für die Umsetzung: Linktexte der Bildnachweis-Seite bei AX linksbündig umbrechen.
Die Vorschau nutzte verkleinerte Commons-Vorschaubilder (3840 px Breite, leicht hochskaliert) – produktiv werden die
Originale (≥ 4016 px Höhe) verwendet.

## 13. Abschluss Breathwork-V9-Sessiondesign (31.10.2026)

Freigegebener Stand: **`68603a3`** (auf `main`, gepusht mit `2385d4e`). Umgesetzt in diesen Commits:

| Commit | Inhalt |
|---|---|
| `07f3e5a` | Tageszeit-Regel Sunrise 05:00–17:59 / Sunset 18:00–04:59 (Gerätezeit, je Session fest) |
| `14a3c95` | Stellisee-Fotos (CC BY-SA 4.0), Bildnachweis-Seite, docs/IMAGE_CREDITS.md |
| `98e34bb` | Premium Breathing Wave und Premium Breathing Square |
| `3e8a3e3` | Session-Integration, Option „Landschaft“, keine Landschaft in Session-Daten |
| `6fe70ac` | Lesbarkeit über dem Foto (Seitennamen, Verlauf, Bildnachweis-Bereich) |
| `a4764a7` | Feste Pause-Leiste bei AX-Schriftgrößen (Box) |
| `68603a3` | Eine Hauptkurve (keine gespiegelte Welle), Bildnachweis nur unter Profil › Über & Sicherheit |
| `2385d4e` | Geräte-Performance mit/ohne Landschaft dokumentiert (bestanden) |

Unverändert: Atemprotokolle, Phasendauern, Timer, Haptik, Endton, Session-Speicherung, Sicherheitslogik.
Weitere visuelle Änderungen am Session-Design nur nach neuer Freigabe.

**Offen (manuelle Abnahme, docs/BREATH_002_QA.md §19):** OLED-Bildqualität, Haptik, Abschlusston, Pause/Fortsetzen
durch echte Berührung, VoiceOver, AX-Pause-Leiste auf dem Gerät; rechtliche Bestätigung der Bildnachweise vor
App-Store-Release (docs/IMAGE_CREDITS.md).

Nicht übernommen: die Vorschau-Varianten dieser Studie (Kugel, organische Form, Neuro-Library/-Training-Konzepte,
Abschnitte 3–4) – sie bleiben Studie; Neuro-Themen werden separat entschieden.

