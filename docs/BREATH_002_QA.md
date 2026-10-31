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

## 12. Geräteabnahme B5.1 (2026-10-28, iPhone 16 Pro, iOS 27.0.1, Build `e35c055` + QC-Schalter)

Der Debug-Build stammt aus `e35c055` und enthält zusätzlich den DEBUG-QC-Schalter `FOCUS_QC_BOX_HAPTICS=1`, der die
optionale Haptik für den Test einschaltet; die Haptiklogik selbst ist unverändert. Gemessen wurde nur im isolierten
QC-Fixture-Modus. **Subjektive Angaben stammen vom Nutzer und sind als solche gekennzeichnet.**

**Bedienung (gemessen, Custom 3-3-3-3, 2 min, Haptik an):**

| Prüfung | Ergebnis |
|---|---|
| Pause per Taste | `userPaused` bei 16,9 s, Dauer 1,6 s |
| Fortsetzen | danach lief die Session weiter |
| ✕ → Beenden | zweite Pause (1,2 s), dann gespeichert als „aborted“ |
| Zeit in der Pause | läuft nicht weiter: 26,86 s Wandzeit − 2,81 s Pausen = 24 053 ms aktiv, exakt so gespeichert |
| Doppelzählung | 9 Phasenwechsel, 0 Duplikate; nach dem Fortsetzen keine wiederholte Phase |
| Ergebnisseite, „Fertig“, Rückkehr zur Übung | laut Nutzer wie erwartet |

**Hinweis:** Ein erster Durchgang (Classic mit Haptik) lief laut Daten vollständig ohne Pause durch (12/12 Zyklen),
obwohl die Rückmeldung „alles funktioniert“ lautete. Er zählt deshalb nicht als Bedientest. Die Bedienung wurde
anschließend wiederholt, siehe oben.

**Haptik A** (Impuls bei jedem Phasenwechsel), *subjektiv, Nutzer:* angenehm und passend. Variante A bleibt; B wurde
nicht implementiert und nicht verglichen.

**Visueller Eindruck** (Classic, normale Einstellungen), *subjektiv, Nutzer:* ruhig und hochwertig.

**VoiceOver – nicht bestanden:**
- Gemessen: 3-3-3-3 und 4-0-6-2 liefen je vollständig (5/5 Zyklen, 120 Hz, 0 verspätete Callbacks). Bei 4-0-6-2 gibt
  es keinen Phasenwechsel „hold-full“.
- *Subjektiv, Nutzer:* **keine einzige Ansage gehört**, in beiden Sessions.
- **Ursache unbekannt.** Die gespeicherte Umgebung erfasst VoiceOver nicht, daher lässt sich nicht prüfen, ob
  `UIAccessibility.isVoiceOverRunning` während der Session wahr war.
- Mögliche Ursachen, keine davon belegt:
  - VoiceOver war nicht aktiv;
  - iOS verwirft Ansagen, während VoiceOver ein fokussiertes Element liest;
  - die Ansage-Schwelle `isVoiceOverRunning` oder `applicationState`;
  - die Ansage wird gar nicht ausgelöst.
- **BREATH-001 nutzt denselben Mechanismus** und ist auf dem Gerät ebenfalls nie mit echter Sprachausgabe geprüft
  worden.
- **Diagnosevorschlag:**
  1. In einem Debug-Lauf protokolliert ein DEBUG-only-Log je Phasenstart `isVoiceOverRunning`, `applicationState` und
     den Ansagetext.
  2. Der Lauf wird über `devicectl … --console` mitgeschnitten, und VoiceOver ist nachweislich aktiv: Der Nutzer hört
     die Bedienelemente vorgelesen.
  3. Danach wird entschieden, ob die Ansage robuster werden muss, z. B. per `UIAccessibility.post` mit
     Wiederholungslogik oder als Fokusänderung.

**Reduce Motion und große Schrift auf dem Gerät:** keine Rückmeldung, daher **offen**. Im Simulator sind beide
geprüft (§11).

## 13. VoiceOver-Diagnose und Produktentscheidung (2026-10-28)

- **Systemweit:** VoiceOver spricht; der Nutzer hat das auf dem Home-Bildschirm bestätigt.
- **Diagnose:** Es gibt eine DEBUG-only-Konsolenzeile je Phasenstart (`BREATH-VO`). Test A (Classic 4-4-4-4) ergab:
  - Die App erkennt VoiceOver (`voiceOver=true`, `foreground=true`).
  - Sie fordert jede Phasenansage an (`requested=true`).
  - Gehört hat der Nutzer alle vier Ansagen, vollständig. „Angefordert“ belegt dabei nicht, dass iOS gesprochen hat;
    gehört wurde es laut Nutzer.
- **Ursprüngliches „nichts gehört“ (§12):** nicht reproduzierbar, Ursache nicht belegt. Wahrscheinlich war VoiceOver
  damals nicht aktiv.
- **Nicht mehr geprüft:** 3-s-Phasen, übersprungene Haltephase, BREATH-001 mit VoiceOver. Der Nutzer hat abgebrochen.
- **Produktentscheidung (Nutzer):** keine weitere VoiceOver-Arbeit. Später entsteht eine eigene, zur App passende
  Stimme, **ganz am Ende** des Projekts. VoiceOver ist deshalb kein Release-Blocker mehr. Die bestehenden Ansagen
  bleiben unverändert.

## 14. Abschlussstand der Geräte-QA (2026-10-28)

**Technisch auf dem Gerät nachgewiesen** (gespeicherte Session-Daten, iPhone 16 Pro, iOS 27.0.1):
- Classic bei 60 Hz und 120 Hz: 12/12 Zyklen, 192 000 ms; Custom 4-0-6-2, 3-2-5-0, 6-6-8-6 und 3-3-3-3 jeweils
  vollständig; keine verspäteten Callbacks; übersprungene Haltephasen ohne Phasenwechsel und ohne Zusatzzyklus (§3, §12).
- Pause per Taste, Fortsetzen, ✕ → Beenden (Custom 3-3-3-3, §12):
  - Die Zeit lief in der Pause nicht weiter (24 053 ms aktiv = Wandzeit minus Pausen).
  - Es gab keine Doppelzählung, und die Session ist als „aborted“ gespeichert.
- Unterbrechung durch Hintergrund: sofort pausiert und gespeichert (§4, §12).
- VoiceOver-Erkennung und Anforderung der Ansagen (DEBUG-Diagnose, Test A Classic; §13).

**Vom Nutzer manuell oder subjektiv bestätigt:**
- VoiceOver: alle vier Phasenansagen im Classic-Test vollständig gehört (§13).
- Haptik A (Impuls bei jedem Phasenwechsel): angenehm und passend.
- Visueller Eindruck bei normalen Einstellungen: ruhig und hochwertig.
- Reduce Motion: wie erwartet. Statisches Quadrat, aktuelle Seite hervorgehoben, Countdown und Phase lesbar.
- Große Accessibility-Schrift: wie erwartet; Bedienelemente erreichbar, nichts abgeschnitten.
- Ergebnisseite, „Fertig“, Rückkehr zur Übung (§12).

**Nicht technisch belegt:**
- Die beiden letzten Durchgänge mit Reduce Motion und großer Schrift (11:35:58 und 21:07:22) wurden nach 25 s bzw.
  1,3 s unterbrochen (`appBackgrounded`), weder fortgesetzt noch beendet. Für **diese Durchgänge** gibt es keinen
  gespeicherten Nachweis von Pause, Fortsetzen, Abbruch oder Ergebnis.
- Die visuelle Bestätigung von Reduce Motion und großer Schrift beruht daher auf der Nutzerangabe. Die Bedienung selbst
  ist im früheren Durchgang technisch belegt (siehe oben).

**Nicht getestet:**
- VoiceOver bei 3-s-Phasen, bei übersprungener Haltephase und bei BREATH-001 (vom Nutzer abgebrochen).
- Haptik B (nur Beginn von Ein- und Ausatmen): nicht implementiert, nicht verglichen.
- Querformat auf dem Gerät: Die App bleibt im Hochformat (Produktentscheidung); nur im Simulator per QC geprüft.

**Bewusst verschoben:**
- Eine eigene, zur App passende Stimme statt VoiceOver-Ansagen (Produktentscheidung, ganz am Projektende). Die
  bestehenden VoiceOver-Ansagen bleiben unverändert.

**Aufgeräumt:** Die temporäre VoiceOver-Diagnose (`BREATH-VO`) ist wieder entfernt. Der Haptik-QC-Schalter
`FOCUS_QC_BOX_HAPTICS` bleibt im DEBUG-Block von `RootView.swift`. Das Release-Binary enthält keinen QC-Schalter, keine
Diagnose und keine Box-Screens.

## 15. Finale Integrationsabnahme B5.2B (2026-10-28, nicht committet)

Die Aussage in §14, das Release-Binary enthalte „keine Box-Screens“, gilt für `36c95fe`. Seit B5.2A ist BREATH-002 im
Katalog, und die Box-Screens sind im Release enthalten und erreichbar.

### 15.1 Simulator (Release-Build, eigener Simulator „Breath QC iPhone 18 Pro“, iOS-Simulator)

Bedingungen: Die App wurde vorher deinstalliert, startete also ohne Daten. Es gab keine QC-Route, keinen Fixture-Modus
und keine Verkürzung. Navigiert wurde nur über die reguläre Oberfläche.

**Classic Box, vollständig:**
- Breathwork-Tab → Karte „Box Breathing · Atmen im Quadrat · Classic 3 Min · Custom 1–5 Min“ → Einführung ohne
  Science-Link → „Training vorbereiten“ → Moduswahl → Classic „Anleitung ansehen“ → 6 Pflichtschritte → „Zur
  Vorbereitung“ → Bereit („Classic Box · 3:12 min · 12 Atemzyklen“) → „Training starten“.
- Session, per Stichproben-Screenshots geprüft:
  - Einatmen: Füllung steigt, Punkt links aufwärts.
  - Halten: Punkt oben, Hinweis „Locker bleiben · Nicht pressen“.
  - Ausatmen: Füllung sinkt, Punkt rechts abwärts.
  - Countdown 3-2-1, Fortschrittsbalken, Trainingsziel 3:00 Min.
- Ergebnis: „Atemübung abgeschlossen“, Classic Box, 12 vollständige Zyklen, tatsächliche Dauer 3:12 min.
- Gespeichert (v3): `modeId classic-box`, 12/12 Zyklen, `activeTrainingMs` 192 000 (geplant 192 000),
  48 Phasenwechsel, 0 Pausen, Lebenszyklus `completed`.
- Verlauf: Classic „12 Atemzyklen · 3:12 min“; Custom getrennt („Noch keine Sessions“).

**BREATH-001 Quick Reset, 1 Zyklus (Regression):**
- Einführung, Moduswahl (Quick Reset / Daily Regulation), Anleitung mit 5 Schritten, Bereit und Session sind
  unverändert. Die Session zeigt die goldene Kurve, „Zyklus 1 von 1“, Einatmen und Ausatmen; es gibt keine Box-Texte
  und keine Box-Grafik.
- „Nachatmen“ wurde im Screenshot nicht eingefangen (Phase 0,8 s). In den Daten ist es belegt: 3 Phasenwechsel.
- Ergebnis: Quick Reset, 1 Zyklus, 9 s, mit dem Kurven-Hinweis („modellierter Atemverlauf“).
- Gespeichert (v3): `modeId quick-reset`, 1/1 Zyklus, `activeTrainingMs` 8 800.
- Verlauf: Quick Reset „1 Atemzyklus · 9 Sekunden“; Daily Regulation getrennt.

**Parallele Daten und Persistenz (nach hartem Beenden und Neustart der App):**
- Zwei Session-Dateien mit getrennten `drillId` (`breath-box-breathing`, `breath-physiological-sigh`) und getrennten
  `modeId`; keine Vermischung.
- Fortschritt:
  - Woche 3 min 21 s (192 s + 9 s), 2 Sessions, 1 Trainingstag.
  - Verteilung: „Breathwork · Box Breathing 3:12 min“ und „Breathwork · Physiologischer Seufzer 9 s“.
  - Breathwork-Sektion: 2 Sessions, 13 Atemzyklen, „Trainingsvolumen, kein Leistungswert“.
- Aus B5.2A (gleicher Simulator, frühere Installation): Custom abgebrochen nach 1 von 12 Zyklen mit 30 s aktiv, im
  Verlauf als „Abgebrochen“ gespeichert und nach dem Neustart erhalten.

### 15.2 Gerät

In B5.2B gab es keine neue Geräteprüfung. Es gelten die Gerätenachweise aus §3, §12–§14 (Build `e35c055`/`36c95fe`
mit DEBUG-QC). Die Release-Integration (Katalog und Navigation) ist **nur im Simulator** geprüft.

### 15.3 Unit- und Integrationstests, Builds

- `swift test`: 590 Tests in 62 Suites bestanden, darunter:
  - Golden-Test BREATH-001 (`quick3`, `daily`, `dailyAbort`, `customSigh`), bit-identisch;
  - `BoxBreathingIntegrationTests` (Registrierung, Erreichbarkeit, Sessions je Übung und Modus, Fortschritt für beide,
    BREATH-001-Karte unverändert, Trennung Debug/Release).
- `xcodebuild` Debug und Release (iOS Simulator): beide `BUILD SUCCEEDED`, keine Compiler-Warnungen; nur der bekannte
  Hinweis `appintentsmetadataprocessor`.
- Strings im Release-Binary:
  - **0 Treffer:** `FOCUS_QC_`, `xstart`, `xmodes`, `xsteps`, `xready`, `bstart`, `science:`, `v5-home`, `BREATH-VO`,
    `VoiceOverDiagnosis`, `ScienceLayerPreview`.
  - **Vorhanden:** `BoxSquareView`, `BoxModeSelection`, `BoxSessionLayout`, „Atmen im Quadrat“, „Classic 3 Min“,
    „Locker bleiben“.
- **Hinweis:** Die Science-*Texte* (`BoxBreathingScience`, FocusCore-Daten) liegen seit B2 im Binary. Ohne die
  DEBUG-only-Ansicht sind sie nicht erreichbar.

### 15.4 Offen

- `DisplayNames.swift` hat weiterhin offene Werkstatt-Änderungen. Die BREATH-002-Einträge (`neuroVisual`, `modeCount`,
  `equipment`) sind deshalb zurückgestellt; sie werden derzeit nirgends angezeigt (Architektur §13).
- Release-Integration auf dem Gerät: nicht geprüft (siehe 15.2).

## 16. Abschlussprüfung BREATH-002 (2026-10-28)

Code-Stand der Prüfung: `9c95e67` (nach `afae4c1`, `2acc49b`, `c35c84b`).

### 16.1 Unit- und Integrationstests, Builds

- `swift test`: **592 Tests in 62 Suites bestanden.**
  - Golden-Test BREATH-001 (`quick3`, `daily`, `dailyAbort`, `customSigh`) bit-identisch.
  - Neu seit B5.2B:
    - Science-Daten sind nur in DEBUG enthalten (Quelltextprüfung).
    - DisplayNames-Einträge für BREATH-002.
    - Bereit-Punkte je Muster.
    - Faktenzeilen bei Accessibility-Schriftgrößen.
- `xcodebuild` Debug und Release (iOS Simulator): beide `BUILD SUCCEEDED`, keine Compiler-Warnungen.
- Release-Binary:
  - **0 Treffer:** `FOCUS_QC_`, `xstart`, `xmodes`, `xsteps`, `xready`, `bstart`, `science:`, `v5-home`, `QCFixture`,
    `QCLaunch`, `BREATH-VO`, `VoiceOverDiagnosis`, `TimingDiagnostics`, `ScienceLayerPreview`, `BoxBreathingScience`,
    `BreathScienceItem` und Science-Quellen wie „Del Negro“.
  - **Vorhanden (produktiv):** Box-Screens, Atemquadrat, Sicherheits-, Anleitungs- und Bereit-Texte.
  - **Weiterhin enthalten, beabsichtigt:** die Evidenz-Referenzen der `DrillDefinition`. Das sind Katalog-Metadaten wie
    bei jedem Drill und wie bei BREATH-001, nicht der Science Layer.
- DEBUG: Der Science Layer von BREATH-002 öffnet über den QC-Pfad `science:breath-box-breathing` weiterhin
  (5 untersucht / 2 plausibel / 4 offen).

### 16.2 Simulator (Release-Build `9c95e67`, eigener Simulator „Breath QC iPhone 18 Pro“, App neu installiert, ohne QC-Route)

| Prüfung | Ergebnis (aus der Oberfläche und den gespeicherten v3-Daten) |
|---|---|
| Classic vollständig | 12/12 Zyklen, `activeTrainingMs` 192 000, 48 Phasenwechsel, `completed`; Ergebnis 3:12 |
| Custom 4-0-6-2, 1 min, mit Pause | Pflichtanleitung mit 5 Schritten (Haltephase entfällt), obere Seite gestrichelt; 5/5 Zyklen, 60 000 ms aktiv, 15 Phasenwechsel ohne `hold-full`, 1 Pause; Ergebnis 1:00, mit Pausen 1:08 |
| Pause → Fortsetzen | Pause-Overlay, Fortsetzen ohne verlorene oder doppelte Phase |
| Bereit-Punkt Custom | „Einatmen, ausatmen, halten – im ruhigen Takt“; zuvor wurde fälschlich jede Haltephase genannt, behoben in `c35c84b` |
| BREATH-001 Quick Reset | goldene Kurve, „Zyklus 1 von 1“, 1 Zyklus, 9 s (8 800 ms); keine Box-Elemente |
| Reduce Motion + größte Schrift (AX5), Classic | statisches Quadrat, aktuelle Seite hervorgehoben, kein Punkt, keine Füllung; Inhalt scrollbar, ✕ immer sichtbar, Pausentaste per Scrollen erreichbar; ✕ → „Training beenden“: „Atemübung beendet · Classic Box · 1 von 12“, gespeichert als `aborted` |
| AX5 Moduswahl und Custom-Karte | Bezeichnung und Wert untereinander, kein Umbruch mitten im Wort mehr (behoben in `9c95e67`) |
| Verlauf | Classic und Custom getrennt; BREATH-001 getrennt nach Quick Reset und Daily Regulation |
| Neustart, Persistenz, Fortschritt | 4 Sessions erhalten; Fortschritt 4:46 gesamt, „Breathwork · Box Breathing 4:38 min“ (192 + 60 + 25,7 s) und „Physiologischer Seufzer 9 s“ |

Danach sind die Einstellungen des QC-Simulators zurückgesetzt (Schrift „large“, Reduce Motion aus).

**Simulator-Artefakt:** Im Simulator zählt die Rendering-Statistik fast jeden Display-Callback als verspätet. Das
betrifft alle Sessions, auch BREATH-001, und ist kein Befund für das Gerät. Auf dem iPhone 16 Pro waren es
0 verspätete Callbacks (§3, §12).

**Kleinigkeiten, nicht behoben** (gemeinsame Komponenten, außerhalb von BREATH-002):
- Bei AX5 trennt das System sehr lange Wörter in Fließtexten, z. B. „Achtsamkeitsübungen“.
- Im Pause-Overlay füllt „FORTSETZEN“ die Taste fast ganz aus.
- Abgeschnitten ist nichts. BREATH-001 verhält sich gleich.

### 16.3 Gerät

In dieser Abschlussprüfung gab es **keine neue Geräteprüfung**. Es gelten die Nachweise aus §3 und §12–§14 (Build
`e35c055`/`36c95fe` mit DEBUG-QC). **Release-Integration, Bereit-Punkte und AX-Faktenzeilen sind nur im Simulator
geprüft.**

### 16.4 VoiceOver

- Die Ansage-Logik der Sonderfälle ist durch Unit-Tests abgedeckt: Bei übersprungener Haltephase gibt es keine Ansage,
  die beiden Haltephasen werden unterschieden, Ansagen werden nicht gestapelt.
- Die echte Sprachausgabe für 3-s-Phasen, übersprungene Haltephase und BREATH-001 ist **nicht geprüft**: Der Simulator
  hat keine VoiceOver-Sprachausgabe, und auf dem Gerät wurde die Prüfung vom Nutzer beendet (§13).
- Das Thema bleibt Produktentscheidung: Eine eigene App-Stimme kommt ganz am Ende.

### 16.5 Offen bis zur externen Veröffentlichung

1. Finale End-to-End-Geräteabnahme des Release-Builds: Classic, Custom mit 0-s-Haltephase, Pause, Abbruch, Verlauf,
   Fortschritt, BREATH-001.
2. Accessibility-Abnahme auf dem Gerät: Reduce Motion, große Schrift und die VoiceOver-Sonderfälle aus 16.4.

## 17. Finale Geräteabnahme (2026-10-29, iPhone 16 Pro, iOS 27.0.1) – teilweise durchgeführt

**Status (Zwischenstand 20:50): DEVICE QA PARTIAL – abgelöst durch §18.** „DEVICE QA PASSED“ ist **nicht** vergeben. Auf dem Gerät
fehlen noch Accessibility, BREATH-001 und Verlauf/Fortschritt nach einem Neustart (siehe 17.5).

### 17.1 Testgerät und Installation

- **Gerät:** iPhone 16 Pro (iPhone17,1), iOS 27.0.1 (24A446), ProMotion. Per USB verbunden, gekoppelt, Entwicklermodus an.
- **Release-Build ohne QC-Pfade:** gebaut aus einem sauberen `git archive` des jeweiligen Commits, damit keine
  Werkstatt-Arbeitsstände mitkommen.
- **Isolierte Test-Bundle-ID** `de.mauricedehler.focusapp.qa` („Fokus QA“): nur als Build-Parameter gesetzt, ohne
  Projektänderung. Die App hat keine Entitlements und keine App Group, daher hat sie einen eigenen Sandbox-Container.
- **Die bestehende App `de.mauricedehler.focusapp` („Fokus“)** wurde weder gelöscht noch überschrieben noch verändert.
  Von ihr wurde nur lesend die Dateiliste abgefragt.
- **Binary:** Strings-Prüfung des Geräte-Binarys mit 0 Treffern für QC, Fixture, Diagnose und Science Layer.

### 17.2 Auf dem iPhone geprüft – automatisch gemessen (gespeicherte v3-Sessions, `buildConfiguration: release`)

| Session | Ergebnis |
|---|---|
| Classic 4-4-4-4 | 12/12 Zyklen, `activeTrainingMs` 192 000, 48 Phasenwechsel, 0 Duplikate, keine Pause, `completed` |
| Custom A 3-3-3-3, 1 min, Pause | 5/5 Zyklen, 60 000 ms aktiv, 20 Wechsel, 0 Duplikate; Pause 10,5 s (`userPaused`). Wandzeit minus Pause = aktive Zeit, also keine aktive Zeit in der Pause |
| Custom B 4-0-6-2, Pause, Abbruch | `aborted` nach 3/5 Zyklen, 45 510 ms aktiv = Wandzeit minus 2 Pausen (5,5 s und 2,2 s für ✕); 11 Wechsel, **kein `hold-full`** (0-s-Haltephase übersprungen), 0 Duplikate |
| Custom 3-2-4-1, Haptik an, Pause | 18/18 Zyklen (3 min), 180 000 ms aktiv, 72 Wechsel, 0 Duplikate, `hapticCues: true` |
| Rendering, alle Sessions | 120 Hz, **0 verspätete Callbacks**, längstes Intervall 8,4 ms, Median 8,33 ms; Thermik `nominal`, Energiesparmodus aus |
| Persistenz | Alle vier Sessions waren nach dem Update der Test-App (Neuinstallation über die bestehende Installation mit dem Fix) unverändert vorhanden |

### 17.3 Auf dem iPhone gefunden und behoben

**Fehler:** Die Haptik-Wahl ging verloren.
- Beim ersten Start eines Musters führt „Training starten“ durch die Pflichtanleitung zurück auf einen neu aufgebauten
  Bereit-Screen. Dieser setzte Haptik und Endton auf „aus“ zurück.
- Nachweis: Custom A und B wurden mit `hapticCues: false` gespeichert, obwohl der Nutzer die Haptik eingeschaltet hatte.
- In B5.1 lief die Haptik auf dem Gerät nur über den DEBUG-Schalter `FOCUS_QC_BOX_HAPTICS`. Der Weg über den Schalter in
  der App war deshalb nie geprüft.

**Fix:** `f1d22b8`. Der Bereit-Screen übernimmt Haptik und Endton aus der Konfiguration; dazu gibt es einen Test.

**Nachtest auf dem Gerät:** Custom 3-2-4-1 ist mit `hapticCues: true` gespeichert. Laut Nutzer blieb der Schalter nach
der Anleitung an, und die Vibration war spürbar.

Kein sicherheitsrelevanter Fehler: Die Haptik ist optional, standardmäßig aus und für die Sicherheit nicht nötig.

### 17.4 Vom Nutzer subjektiv bestätigt

- Classic: Darstellung korrekt (Quadrat, Punkt, Füllung, Countdown, Phasen; Ergebnis, Verlauf, Fortschritt).
- Custom A und B: Ablauf korrekt (gestrichelte obere Seite, Pause, Fortsetzen, Beenden).
- Haptik nach dem Fix: Schalter blieb an, Vibration gespürt.

**Hinweis:** Mehrere Rückmeldungen kamen vor der eigentlichen Durchführung. Classic und Custom A wurden erst nach einer
Nachfrage wirklich ausgeführt. Gewertet sind nur Läufe, deren Daten auf dem Gerät vorliegen.

### 17.5 Nicht auf dem Gerät geprüft

- **Reduce Motion und große Schrift:** Der Nutzer hat geantwortet „alles lesbar und bedienbar“, auf dem Gerät gibt es
  aber **keine Session dieses Laufs**, auch nicht in der normalen App. Deshalb gilt das als **nicht belegt**. Im
  Simulator ist beides geprüft (§16.2).
- **VoiceOver:** nicht geprüft. Weder die vier Classic-Phasen noch die 3-s-Phasen, die übersprungene Haltephase oder
  BREATH-001.
- **BREATH-001 Quick Reset** auf dem Gerät: nicht durchgeführt. Im Simulator ist er geprüft, die Golden-Tests sind
  bit-identisch.
- **Verlauf und Fortschritt nach einem bewussten App-Neustart** auf dem Gerät: nicht durchgeführt. Die Speicherung
  über ein App-Update ist belegt (17.2).

### 17.6 Abschlussprüfung (Code-Stand `f1d22b8`, aus `git archive`)

- `swift test`: 595 Tests in 62 Suites bestanden (inkl. neuer Werkstatt-Tests), Golden-Test BREATH-001 bit-identisch.
- `xcodebuild` Debug und Release (iOS Simulator) sowie Release (iPhone): `BUILD SUCCEEDED`, keine Compiler-Warnungen.
- Release-Binary: 0 Treffer für `FOCUS_QC_`, `xstart`, `xmodes`, `bstart`, `science:`, `v5-home`, `QCFixture`,
  `QCLaunch`, `BREATH-VO`, `TimingDiagnostics`, `ScienceLayerPreview`, `BoxBreathingScience`, `BreathScienceItem`,
  „Del Negro“.

### 17.7 Bis „DEVICE QA PASSED“ fehlt noch (Gerät, „Fokus QA“)

1. Reduce Motion und größte Schrift: Classic starten, etwa 20 s zusehen, ✕ → „Training beenden“. Das erzeugt eine
   `aborted`-Session als Nachweis.
2. BREATH-001 Quick Reset mit 1 Zyklus.
3. App schließen, neu öffnen, Verlauf und Fortschritt ansehen.
4. Optional: VoiceOver-Sonderfälle (bleibt Produktentscheidung, eigene App-Stimme später).

Die Test-App „Fokus QA“ kann danach vom Nutzer gelöscht werden. Sie hat keinen Einfluss auf „Fokus“.

## 18. Geräteabnahme abgeschlossen (2026-10-29, 22:15–22:33, iPhone 16 Pro, iOS 27.0.1, „Fokus QA“, Build `f1d22b8`)

**Status: IMPLEMENTATION COMPLETE – DEVICE QA PASSED**, mit einer ausdrücklichen Ausnahme:

- Die VoiceOver-Sonderfälle sind nicht auf dem Gerät geprüft.
- Das ist eine Produktentscheidung des Nutzers (§13): Eine eigene App-Stimme kommt später, VoiceOver ist kein
  Release-Blocker.
- Die bestehenden Ansagen sind unverändert und durch Unit-Tests abgedeckt.

Alle Nachweise dieses Abschnitts sind **Screenshots vom Gerät** (`devicectl device capture`) und **gespeicherte
Session-Daten**. Die offenen Punkte aus §17.5 sind damit geschlossen.

### 18.1 Ablauf, Fehlbedienung und Bewertung

- Zu Beginn öffnete der Nutzer die normale App „Fokus“. Dort ist ein älterer Stand ohne Box Breathing installiert.
- Das ist eine Verwechslung, kein Fehler: Ein Geräte-Screenshot zeigte nur eine Breathwork-Karte.
- Ab dann lief jeder Schritt in „Fokus QA“ und wurde per Screenshot kontrolliert.

### 18.2 BREATH-001 auf dem Gerät

Quick Reset mit 1 Zyklus über die reguläre Navigation:
- Gespeichert sind 1/1 Zyklus, 8 800 ms aktiv und die Phasen `inhale`, `top-up`, `exhale` (Einatmen, Nachatmen,
  Ausatmen). Status `completed`, 120 Hz, 0 verspätete Callbacks.
- Der Ergebnis-Screen zeigt: „Atemübung abgeschlossen“, 0:09, Quick Reset, 1 Zyklus, Kurven-Hinweis.
- Die goldene Kurve und den Verlauf habe ich in diesem Lauf nicht per Screenshot festgehalten. Im Simulator sind beide
  geprüft (§16.2), und die Golden-Tests sind bit-identisch.

### 18.3 Persistenz nach Neustart

App beendet und neu gestartet (`devicectl process launch --terminate-existing`):
- **Fortschritt (Screenshot):** 5 Sessions, 8 min 6 s, 1 Trainingstag. Verteilung „Breathwork · Box Breathing 7:58 min“
  (192 + 60 + 45,5 + 180 s) und „Breathwork · Physiologischer Seufzer 9 s“. Kein Leistungswert.
- **Verlauf Box Breathing (Screenshot):**
  - Classic: 12 Zyklen · 3:12.
  - Custom getrennt: 18 Zyklen · 3:00; 3 Zyklen · 46 s „Abgebrochen“; 5 Zyklen · 1:00, jeweils mit „Andere
    Konfiguration – nicht direkt vergleichbar“.
- **Daten:** `drillId` und `modeId` sind sauber getrennt, keine Vermischung.

### 18.4 Reduce Motion auf dem Gerät

Screenshots aus der laufenden Classic-Session:
- Kein bewegter Punkt, kein Füllstand.
- Die jeweils aktuelle Seite ist ganz hervorgehoben (Ausatmen rechts, Halten unten).
- Countdown, Phasenwort und „Locker bleiben · Nicht pressen“ sind lesbar.
- Gespeichert ist die Session als `aborted` nach 2/12 Zyklen, 38 252 ms aktiv, 1 Pause (✕), 0 verspätete Callbacks.

### 18.5 Große Schrift (Accessibility-Größe) mit Reduce Motion auf dem Gerät

Screenshots:
- **Breathwork-Übersicht:** beide Karten umbrochen, nichts abgeschnitten. Lange Wörter trennt das System
  („Physiologisch-er“), wie in §16.2 beschrieben.
- **Moduswahl, Custom-Karte:** vollständig lesbar.
- **Custom-Einstellungen:** Bezeichnung über Wert („Ruhig einatmen / 4 s“), Plus und Minus erreichbar, „Training
  starten“ sichtbar.
- **Session:** statisches Quadrat, Countdown „3“, „HALTEN“, „Halten nach dem Einatmen“, Halte-Hinweis, Trainingsziel;
  ✕ sichtbar.
- **Ergebnis:** „Atemübung beendet · Custom Box“, „Vollständige Atemzyklen 10 von 12“; „Fertig“ erreichbar.
- **Gespeichert:** `aborted` nach 10/12 Zyklen, 163 283 ms aktiv, 1 Pause, 0 Duplikate, 0 verspätete Callbacks.

### 18.6 Gesamtbilanz Gerät (7 Sessions, alle `release`, 120 Hz, 0 verspätete Callbacks, 0 doppelte Phasen)

| Prüfung | Ergebnis |
|---|---|
| Classic vollständig | bestanden (12/12, 192 000 ms) |
| Custom 3-3-3-3 mit Pause | bestanden (5/5, 60 000 ms, Pause nicht als aktive Zeit gezählt) |
| Custom 4-0-6-2: 0-s-Haltephase, Pause, Abbruch | bestanden (kein `hold-full`, `aborted`, aktiv = Wandzeit − Pausen) |
| Haptik | nach Fix `f1d22b8` bestanden (`hapticCues: true`; Vibration laut Nutzer spürbar) |
| Reduce Motion | bestanden (Screenshots) |
| Große Schrift | bestanden (Screenshots) |
| BREATH-001 Quick Reset | bestanden (Daten und Ergebnis-Screenshot) |
| Persistenz, Verlauf, Fortschritt nach Neustart | bestanden (Screenshots und Daten) |
| VoiceOver-Sonderfälle | **nicht geprüft** (Produktentscheidung, s. o.) |

**Fehlgeschlagen und behoben:** Haptik ging über die Pflichtanleitung verloren (§17.3, `f1d22b8`).
**Kein sicherheitsrelevanter Fehler.**

### 18.7 Aufräumen durch den Nutzer

- Bedienungshilfen zurückstellen: Bewegung reduzieren aus, Textgröße normal, Auto-Sperre wie vorher.
- Die Test-App „Fokus QA“ kann gelöscht werden; die App „Fokus“ und ihre Daten wurden nicht berührt.
- Kein App-Store-Upload ausgelöst.

## 19. V9 Stellisee – neue Geräteprüfung offen (2026-10-30)

§17–18 gelten für den Stand `f1d22b8`. Seitdem ändert V9 die **Darstellung** der Breathwork-Sessions
(docs/design/V9_DESIGN_STUDY.md §11–12, docs/IMAGE_CREDITS.md):

- Hintergrund: echtes Foto vom Stellisee, Sonnenaufgang 05:00–17:59, Sonnenuntergang 18:00–04:59 (Gerätezeit),
  einmal beim Start der Session gewählt, bleibt über Pause/Fortsetzen und Tageszeitwechsel gleich.
  Option „Landschaft“ (aus = dunkler Hintergrund wie bisher) auf beiden Start-Bildschirmen, App-Einstellung,
  nicht Teil der Session-Daten.
- Figuren: `PremiumBreathWaveView` (BREATH-001) und `PremiumBoxSquareView` (BREATH-002, Sage/Mint, kein Gold),
  gezeichnet allein über `render(frame, style)` des bestehenden Controllers – kein eigener Takt, keine impliziten
  Animationen. Reduce Motion: statische Figur, aktuelle Phase/Seite hervorgehoben, kein Punkt.
- **Unverändert:** Atemprotokolle, Phasendauern, Timer- und Engine-Logik (`Sources/FocusCore/Breath/*`,
  `BreathworkSessionController`), Haptik, Endton, Session-Speicherung, Sicherheitslogik. Golden-Tests grün.

**Status: Simulator-QA durchgeführt; erneute Geräteprüfung auf dem iPhone OFFEN** (Lesbarkeit über dem Foto bei
Tageslicht, große Schrift, erhöhter Kontrast, Reduce Motion, Pause/Fortsetzen, Haptik, Bildrate auf 120 Hz).

### 19.1 Simulator-QA V9 (2026-10-30; iPhone 17e, 18 Pro, 18 Pro Max, iOS 27.0)

Beide Landschaften × Seufzer/Box, Grenzen 04:59/05:00/17:59/18:00 (simulierte Uhr nur in einer QA-Kopie),
„Ohne Landschaft“, AX-Schrift, erhöhter Kontrast, Reduce Motion, Unterbrechung (App im Hintergrund → Pause,
Bild eingefroren → Fortsetzen, Landschaft bleibt), Abschluss Seufzer und Custom Box (4 Zyklen, 1:04).
In der QA behoben: gekürzte Seitennamen am Quadrat („Halt…“), Lesbarkeit der Modellnotiz über dem See,
Bildnachweis überdeckte bei AX-Schrift gescrollten Text (jetzt eigener Bereich mit dunklem Band).
Simulator-Messung (18 Pro Max): Speicher +11 MB mit Landschaft; CPU im Simulator ~15–25 % statt ~5–8 %
(Software-Compositing des Simulators, auf dem Gerät mit Instruments **offen**).

### 19.2 Designentscheidungen nach der Geräteprüfung (2026-10-30)

- Breathing Wave: die gespiegelte zweite Kurve unter der Grundlinie ist entfernt; das dezente Tiefen-Echo bleibt.
- Kein Bildnachweis mehr auf dem Session-Bildschirm; vollständig unter Profil › Über & Sicherheit › Bildnachweise,
  die Option „Landschaft“ nennt den Ort. Rechtliche Bestätigung vor App-Store-Release offen (docs/IMAGE_CREDITS.md).
- Geräte-Vergleichsmessung ohne Landschaft: **offen**.

### 19.3 Performance-Prüfung V9 auf dem Gerät – BESTANDEN (2026-10-30, iPhone 16 Pro, iOS 27.0.1, Build `68603a3`)

Instruments (Animation Hitches, Activity Monitor), je 20 s, synthetische QC-Daten, Installation vor und nach jeder
Messung geprüft (gleicher Installationspfad), Gerät während der Messung unbenutzt, Auto-Lock „Nie“. Nur Messungen
derselben Version; ungültige Läufe (Display-Dimming 60 Hz, fremde Vordergrund-App, fremde Installation einer
parallelen Session um 23:09) verworfen und kontrolliert wiederholt.

| | Wave ohne | Wave mit Landschaft | Square ohne | Square mit Landschaft |
|---|---|---|---|---|
| Bildrate (Median) | 120 Hz | 120 Hz | 120 Hz | 120 Hz |
| Ausgelassene Frames / 20 s | 2 | 2 | 5 (Phasenwechsel) | 5 (Phasenwechsel) |
| App-Zeit je Frame p50 / p95 / max | 1,65 / 2,72 / 13,3 ms | 1,80 / 2,69 / 15,4 ms | 2,23 / 3,09 / 19,0 ms | 1,96 / 2,70 / 22,3 ms |
| CPU (Median) | 19,1 % | 19,4 % | 25,2 % | 23,7 % |
| Speicher (Median) | 23,9 MiB | 29,6 MiB | 24,0 MiB | 29,9 MiB |

Ergebnis: Die Landschaft verursacht keinen relevanten Performance-Nachteil (Bildrate, Frame-Zeiten und Hitches gleich,
CPU im Rahmen der Streuung, +6 MiB Speicher für das dekodierte Foto). Der einzelne ausgelassene Frame je
Box-Phasenwechsel (alle 4 s) tritt identisch ohne Landschaft auf (Text-/Layout-Aktualisierung beim Phasenwechsel);
keine Optimierung vorgenommen.

**Weiterhin OFFEN – vollständige Geräte- und Accessibility-Abnahme V9:** Bildqualität auf dem OLED, Haptik,
Abschlusston, Pause/Fortsetzen durch echte Berührung, VoiceOver, AX-Pause-Leiste auf dem Gerät (manuelle Prüfung
durch den Nutzer). Navigationsbeobachtung (Custom-Box-Startbildschirm, 16:03) nicht reproduziert; vermutlich
Nutzereingabe während der Automatisierung.

### 19.4 Designstand Breathwork V9 abgeschlossen (2026-10-31)

Das Session-Design ist mit `68603a3` abgeschlossen (Übersicht: docs/design/V9_DESIGN_STUDY.md §13). Offene QA-Punkte
unverändert: OLED-Bildqualität, Haptik, Abschlusston, Pause/Fortsetzen durch Berührung, VoiceOver, AX-Pause-Leiste
auf dem Gerät.
