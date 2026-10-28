# BREATH-002 – Box Breathing: Real-Device-QA (Phase B4)

Stand 2026-10-27 · Basis: Commit `c27c041` (B3). Geprüft wurde ein sauberer Build aus diesem Commit, ohne die nicht
committeten Änderungen der Werkstatt. Dazu kam eine reine QA-Ergänzung im DEBUG-QC-Pfad (`xstart:custom-<ein>-<halten>-<aus>-<halten>-<min>`).
BREATH-002 bleibt in Release gesperrt und steht nicht im Katalog.

**Status:** Messdaten auf dem echten Gerät erhoben. **VoiceOver, Haptik, Reduce Motion auf dem Gerät und alle
subjektiven Eindrücke sind nicht geprüft**: Der Nutzer stand dafür nicht zur Verfügung („nur Messdaten“). Ergebnisse
aus dem Simulator gelten hier ausdrücklich nicht als Geräteprüfung.

## 1. Testgerät und Bedingungen

| | |
|---|---|
| Gerät | iPhone 16 Pro (iPhone17,1), „iPhone von Maurice“, ProMotion bis 120 Hz |
| iOS | 27.0.1 |
| Build | Debug, aus `c27c041` (+ QC-Pfad), über `devicectl` installiert und gestartet |
| Daten | nur der isolierte QC-Fixture-Modus (`FOCUS_QC_FIXTURE=v5-home`, temporäres Verzeichnis); echte Nutzerdaten nicht gelesen oder geschrieben |
| 60 Hz | Stromsparmodus **an**: iOS liefert dann 60 Hz, obwohl die App 120 Hz anfordert |
| 120 Hz | Stromsparmodus **aus** |
| Thermik | durchgehend „nominal“ |
| Bedienung | ausschließlich per `devicectl`, keine Fingereingaben. Fortsetzen und Beenden per Tipp waren deshalb nicht möglich. |

## 2. Was gemessen wird – und was nicht

- **Gemessen:** der Zeitpunkt jedes Display-Link-Callbacks (`CACurrentMediaTime` über `SessionClock`).
- **Vom System vorhergesagt:** `targetTimestamp`, der vorhergesagte Präsentationszeitpunkt des vorbereiteten Frames.
  Engine, Punkt, Füllstand und Countdown verwenden genau diese Zeit.
- **Nicht gemessen:** wann ein Pixel tatsächlich auf dem Display erscheint. Dafür bräuchte es eine Kamera oder
  Photodiode. Keine Aussage dieses Berichts behauptet Pixelgenauigkeit.
- **Erkennungsverzug:** erkannte aktive Zeit minus geplante aktive Zeit eines Phasenwechsels; er liegt durch die
  Frame-Abtastung bei höchstens einem Frame.
- **Punkt, Füllstand und Countdown** werden je Frame aus demselben Engine-Frame berechnet (`BoxSquarePresentation`,
  in Unit-Tests geprüft). Auf dem Gerät werden sie nicht Frame für Frame protokolliert. Die Gerätedaten belegen die
  Zeitbasis (Phasenwechsel, Frame-Intervalle), nicht jedes gezeichnete Bild.

## 3. Ergebnisse (Daten aus den gespeicherten Sessions)

| Session | Muster (s) | Rate | Frames | Median-Intervall | Max | verspätete Callbacks | lange Intervalle | Phasenwechsel | Verzug max | Ergebnis |
|---|---|---|---|---|---|---|---|---|---|---|
| Classic | 4-4-4-4 | 60 Hz | 11 515 | 16,669 ms (60,0 Hz) | 50,0 ms | 0 | 2 | 48/48 | 16,41 ms | 12/12 Zyklen, 192 000 ms, abgeschlossen |
| Classic | 4-4-4-4 | 120 Hz | 22 992 | 8,335 ms (120,0 Hz) | 58,3 ms | 0 | 14 | 48/48 | 8,23 ms | 12/12 Zyklen, 192 000 ms, abgeschlossen |
| Custom | 4-0-6-2, 1 min | 120 Hz | 7 192 | 8,335 ms | 25,0 ms | 0 | 6 | 15/15 | 8,29 ms | 5/5 Zyklen, 60 000 ms, abgeschlossen |
| Custom | 3-2-5-0, 1 min | 60 Hz | 3 599 | 16,670 ms | 16,7 ms | 0 | 0 | 18/18 | 15,91 ms | 6/6 Zyklen, 60 000 ms, abgeschlossen |
| Custom | 6-6-8-6, 1 min | 120 Hz | 9 355 | 8,335 ms | 23,4 ms | 0 | 3 | 12/12 | 8,17 ms | 3/3 Zyklen, 78 000 ms, abgeschlossen |
| Hintergrund | 3-3-3-3, 2 min | 120 Hz | 2 752 | 8,335 ms | 16,7 ms | 0 | 1 | 8 | 4,51 ms | unterbrochen, gespeichert |

**Bewertung:**
- **Frequenz:** Die beobachtete Display-Link-Frequenz entspricht dem Systemmodus (60,0 bzw. 120,0 Hz). Es gab keinen
  verspäteten Callback.
- **Lange Intervalle:** Sie sind selten, höchstens 0,06 % der Frames (14 von 22 992 bei Classic mit 120 Hz). Die
  Ursache wird nicht erfasst; möglich sind Systemaktivität oder die `devicectl`-Verbindung. Sie verschieben keine
  Phase, weil die Zeit aus dem `targetTimestamp` kommt und nicht aus der Anzahl der Frames.
- **Phasenwechsel:** Jeder Wechsel wurde im ersten Frame danach erkannt: höchstens 16,41 ms bei 60 Hz, 8,29 ms bei
  120 Hz.
- **Phasenfolge:**
  - Reihenfolge und Anzahl stimmen in allen Sessions.
  - **Übersprungene Haltephasen** (4-0-6-2: Halten nach dem Einatmen; 3-2-5-0: Halten nach dem Ausatmen) erscheinen
    nicht.
  - Es entsteht weder ein zusätzlicher Zyklus noch zusätzliche Zeit: 5 × 12 s und 6 × 10 s ergeben genau 60 000 ms.
- **Dauer:** Die aktive Trainingszeit entspricht in jeder abgeschlossenen Session exakt dem Plan.

## 4. Pause und Hintergrund

| Prüfung | Ergebnis |
|---|---|
| App-Wechsel (Einstellungen per `devicectl` geöffnet) | Session sofort pausiert, Grund `appBackgrounded`, bei aktiv 22 969 ms |
| Speicherung nach Unterbrechung | gespeichert: Status „interrupted“, 1 voller Zyklus, 8 Phasenwechsel, Pause ohne Ende (noch offen) |
| Rückkehr in den Vordergrund | Die Session bleibt pausiert, die aktive Zeit wächst nicht. Die Animation läuft also nicht weiter, und es entsteht kein Zyklus. |
| Pause per Taste, Fortsetzen, Abbruch | **auf dem Gerät nicht geprüft**, weil ein Tipp nötig ist. In den Unit-Tests abgedeckt: Fortsetzen ohne wiederholten Phasenstart, Abbruch als „aborted“ mit vollen Zyklen. |

## 5. Haptik

**Nicht auf dem Gerät geprüft** (Wahrnehmbarkeit, Synchronität und Intensität sind subjektiv). Die Haptik ist
standardmäßig aus. Laut Code und Tests gibt es genau einen Impuls je Phasenbeginn und keinen in Pause, im Hintergrund
oder beim Fortsetzen.

**Variantenvergleich** (konzeptionell, an der Implementierung nichts geändert):

| | A: jeder Phasenwechsel (aktuell) | B: nur Beginn von Ein- und Ausatmen |
|---|---|---|
| Impulse Classic | 48 in 192 s (alle 4 s) | 24 (alle 8 s) |
| Orientierung | markiert auch Beginn und Ende der Haltephasen, also wann man wieder atmen darf | markiert nur die Atembewegung; das Ende des Haltens bleibt ohne Signal |
| Störung | höher, besonders bei 3-s-Phasen: ein Impuls alle 3 s | geringer |
| Haltephasen 0 s | bereits übersprungen | unverändert, da ohnehin nur Ein- und Ausatmen |
| Sicherheit | Das Signal „Halten endet“ kann Druck beim Halten senken | Ohne dieses Signal könnte man länger halten als vorgesehen |

**Empfehlung:** Für die Geräteabnahme beide Varianten mit dem Nutzer vergleichen. Vorläufig bleibt A, weil das Signal
am Ende der Haltephase zur Regel „Halten nie erzwingen“ passt.

## 6. VoiceOver

**Nicht auf dem Gerät geprüft.** Es gab keine tatsächliche Sprachausgabe, und ein Unit-Test ersetzt sie nicht.

Bekannt aus Code und Tests:
- Ansagen „Einatmen“, „Halten nach Einatmen“, „Ausatmen“, „Halten nach Ausatmen“;
- eine neue Ansage unterbricht die laufende; übersprungene Phasen haben keine Ansage.

Offene Fragen für das Gerät:
- Wird „Halten nach Einatmen“ (4 Silben plus Wort) in 3-s-Phasen vollständig gesprochen?
- Unterbrechen sich die Ansagen bei 3 s zu oft?

## 7. Reduce Motion, Schrift, Kontrast, Ausrichtung

- **Reduce Motion und sehr große Schrift:** nur im **Simulator** geprüft (B3). Statisches Quadrat, aktuelle Seite
  hervorgehoben, kein Punkt, kein Füllstand; Countdown und Phasenwort lesbar, keine Überlagerung. Auf dem Gerät nicht
  geprüft, auch nicht zusammen mit VoiceOver.
- **Kontrast** (rechnerisch, Tokens):
  - Countdown `textPrimary` #F1F3EF und Phasenwort `accentText` #B3EED8 auf Schwarz: beide deutlich über 7:1.
  - Die Linien des Quadrats sind dekorativ und müssen kein Kontrastziel erfüllen.
- **Querformat:** *Korrigiert in B5.1.* Die Aussage in B4, die App erlaube Querformat, stimmte für die Sessions nicht.
  - Die Projektdatei erlaubt Querformat, aber der App-Delegate liefert `OrientationLock.mask`, standardmäßig
    **Hochformat**. Nur einzelne Screens fordern Querformat an (Sakkaden, Peripherie, Pursuit).
  - Breathwork-Sessions laufen deshalb immer im Hochformat. Das Risiko „Überlagerung im Querformat“ betraf sie nie.
  - Das adaptive Layout aus B5.1 ist im QC-Querformat geprüft (Simulator, §11). Ob die Box-Session auf dem Gerät
    Querformat bekommen soll, ist eine offene Produktentscheidung.

## 8. Wissenschaft und Sicherheit (Texte der aktiven Session)

Geprüft gegen `docs/BREATH_002_SCIENCE.md`:
- keine CO₂-Messung;
- kein Konzentrationsversprechen;
- kein Wettbewerb, keine Rekorde, keine automatische Steigerung;
- der Füllstand ist ausdrücklich schematisch: „Das Quadrat zeigt einen modellierten Atemtakt, kein gemessenes
  Atemvolumen.“

**Befunde (Vorschläge, nicht umgesetzt):**
1. **Hinweis zum Trainingsziel:** Er stammt von BREATH-001: „Letzten Atemzyklus vollständig beenden.“ Bei Box
   Breathing kann er als Aufforderung gelesen werden, auch die letzte Haltephase ganz zu halten. Vorschlag nur für
   BREATH-002: „Der letzte Zyklus läuft noch zu Ende.“
2. **Hinweis in den Haltephasen:** In der Session fehlt ein kurzer Hinweis wie „locker – nicht pressen“; er steht nur
   in der Anleitung. Vorschlag: als Zusatzzeile unter „Halten nach dem …“ einblenden, nur in den Haltephasen.

## 9. Bekannte Designpunkte

### 9.1 Übersprungene Haltephase: Sprung des Punkts

- **Verhalten:** Bei 4-0-6-2 erreicht der Punkt am Ende des Einatmens die Ecke oben links. Das Ausatmen beginnt an der
  Ecke oben rechts, der Punkt wechselt dorthin also ohne Zeit und ohne Übergang. Zeitlich ist das korrekt (Daten:
  keine Verzögerung).
- **Visuelle Wirkung auf dem Gerät:** nicht beurteilt.
- **Konkreter Lösungsvorschlag** (ohne Timing-Änderung):
  - Die übersprungene Seite bleibt gestrichelt.
  - In ihrer Mitte steht dezent „0 s“, und die beiden Ecken sind als ein Wendepunkt markiert.
  - So ist der Sprung erklärt, ohne dass ein künstlicher Übergang Zeit verbraucht.
- **Alternative** (nicht empfohlen): eine kurze Überblendung des Punkts. Sie würde Punkt und Atemzeit kurz
  entkoppeln.

### 9.2 Hero des Science Layers: Das Quadrat überdeckt den Titel

- **Ursache:**
  - `ScienceLayerPreview.hero` legt den Titelblock unten links über `NeuroHero` (Höhe 168 pt, Verlauf von der Mitte
    nach unten).
  - `NeuroHero` zeichnet die Figur mit 28/22 pt Innenabstand; die 280 × 140 große Zeichenfläche wird dabei auf etwa
    0,89 skaliert.
  - Das Quadrat liegt mittig bei y 20–120 der Zeichenfläche, auf dem Bildschirm etwa bei y 40–128. Der Titelblock
    (Überschrift plus Titel, `trainingTitle`) liegt etwa bei y 88–148. Beide überschneiden sich um rund 40 pt.
  - Die Seufzer-Kurve fällt dort kaum auf: Sie ist eine dünne Linie nahe der Grundlinie. Das Quadrat hat dagegen
    senkrechte Kanten und einen leuchtenden Eckpunkt direkt neben dem Text.
- **Lokaler Lösungsvorschlag:**
  - Für den Science-Hero von BREATH-002 eine eigene, kleinere Variante der Figur: ein neuer Fall `boxSquareCompact` in
    `NeuroVisual`, der dieselbe Zeichenfunktion nutzt und das Quadrat oben rechts zeichnet, etwa bei x 196–256 und
    y 14–74.
  - `ScienceContent.boxBreathing` verwendet ihn als `visual`.
  - Gemeinsame Layout-Geometrie (`NeuroHero`, `ScienceLayerPreview.hero`) und andere Drills bleiben unverändert.
  - Nicht umgesetzt; wartet auf Freigabe.

## 10. Offene Punkte für die Abnahme

1. **VoiceOver:** echte Sprachausgabe, besonders bei 3-s-Phasen und den beiden Haltephasen.
2. **Haptik:** Variante A gegen B, Wahrnehmbarkeit, Intensität, Synchronität.
3. **Subjektiver Eindruck:**
   - Ist der Rhythmus angenehm?
   - Ist die Bewegung ruhig?
   - Ist der Countdown hilfreich?
   - Ist der Füllstand zu dominant?
   - Wirkt die Gestaltung hochwertig?
   - Wie wirkt der Sprung bei übersprungener Haltephase?
4. **Bedienung auf dem Gerät:** Pause per Taste, Fortsetzen, Abbruch.
5. **Reduce Motion und große Schrift auf dem Gerät,** auch zusammen mit VoiceOver.
6. **Querformat:** Das adaptive Layout ist da (B5.1). Offen ist, ob die Box-Session die bestehende Hochformat-Sperre
   aufheben soll (Produktentscheidung).
7. **Textvorschläge** aus §8 freigeben oder verwerfen.
8. **Hero des Science Layers** (§9.2) freigeben oder verwerfen.
9. **Werkstatt:** Registrierung und `modeCount` warten auf deren Commit von `DisplayNames.swift` und
   `NeuroResetTests.swift`.

## 11. Nachtrag B5.1 – Simulator-QA (eigener Simulator „Breath QC iPhone 18 Pro“, keine Geräteprüfung)

- **Hochformat:** großes Quadrat, Countdown und Phasenwort lesbar; „Locker bleiben · Nicht pressen“ unter dem Quadrat
  nur in den Haltephasen, ohne den Countdown zu überdecken; Pausentaste erreichbar.
- **Querformat** (DEBUG-Schalter `FOCUS_QC_ORIENTATION=landscape` setzt die app-eigene Sperre): kompaktes Quadrat
  links, Texte und Steuerung rechts, nichts abgeschnitten.
- **Sehr große Schrift und Reduce Motion:**
  - Im Hochformat ist der Inhalt scrollbar; Kopfzeile und Quadrat bleiben ganz sichtbar, das Trainingsziel bricht um.
  - Im Querformat liegt die runde Pausentaste im scrollbaren Bereich. Die Unterbrechen-Taste (✕) oben bleibt immer
    sichtbar.
- **Science-Hero:**
  - Bei normaler Schrift steht das kompakte Quadrat oben rechts, frei vom Titel.
  - Bei Accessibility-Schriftgrößen tritt die Figur zurück, weil der größere Titel sie sonst erreichen würde; das gilt
    nur für BREATH-002.
