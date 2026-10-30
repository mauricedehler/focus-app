# FOCUS V7.4 – Trainingsaktivität & „Zuletzt trainiert“ (Designstudie)

Stand 29.10.2026 · Status: **Variante B freigegeben und produktiv umgesetzt** (Abschnitt 10). Die Abschnitte 1–9
dokumentieren die Designstudie. Die DEBUG-Vorschau (`HomeActivityPreview.swift`, `FOCUS_QC_ACTIVITY`,
`FOCUS_QC_SCROLL`) ist wieder entfernt.

Screenshots (nicht im Repo): Studie `docs/design/screenshots/v7-4/`, Umsetzung `docs/design/screenshots/v7-4-prod/`.

## 1. Ist-Zustand (V7.3.1)

Unter „Dein Training“ stehen zwei Karten:

1. **„Deine Trainingsaktivität“** mit Zeitraum-Menü (Woche/Monat/…), großer Gesamtzeit („15 min 50 s“),
   „9 Sessions · 5 Tage“ und einem Balkendiagramm über die **rollierenden letzten 7 Tage** (23.–29. Okt.).
2. **„Zuletzt trainiert“**: eigene Karte mit Icon, vollem Drill-Namen („Unendlicher Daumen-Kreis“), „gestern · 40 s“.

Beobachtungen:
- Die Aktivitätskarte ist die größte Fläche der zweiten Ebene. Optisch wirkt sie wie ein Dashboard-Ausschnitt
  (Zahlen in zwei Größen, dünne Balken, Datumsachse) und weniger wie der Rest der V7-Home.
- Das Zeitraum-Menü ist auf Home selten nützlich; dieselbe Karte mit allen Zeiträumen gibt es im Tab „Fortschritt“.
- „Zuletzt trainiert“ belegt eine ganze Karte für eine Zeile Information.

## 2. Tatsächlich verfügbare Daten

| Quelle | Inhalt | Verlässlichkeit |
|---|---|---|
| `TrainingActivity.activeSeconds(s)` | aktive Trainingszeit je Session aus `activeTrainingMs` der Drill-Engine (inkl. Breathwork) | gemessen; Pausen und Vorbereitung nicht enthalten |
| `TrainingActivity.buckets(range:)` / `summary` | Summen je Tag, Sessions mit Zeit > 0, verschiedene Tage | abgeleitet, keine Schätzung |
| `TrainingWeek.days` | Kalenderwoche Mo–So, „trainiert“ = Tag mit Zeit > 0 | wie oben |
| `TrainingActivity.lastCompleted` | letzte Session mit `phase == .completed` | gemessen |
| `BreathworkActivity.isBreathwork` | Aufteilung Neurodrills / Breathwork | eindeutig je Session |
| `TodaysFocusStatus` | Status nur des empfohlenen Drills (Hero) | – |

Wichtige Regeln aus den Daten:
- Vorzeitig beendete Sessions (`aborted`) zählen mit ihrer **echten** Zeit. Unterbrochene Sessions laufen über die
  Wiederaufnahme. Abgeschlossen mit 0 s ist möglich; diese Session zählt dann weder bei der Zeit noch bei den Tagen.
- Es gibt **keine** Schätzung einer Trainingsdauer. „Abgeschlossen“ ≠ „x Minuten trainiert“. Beide Varianten
  zeigen nur gemessene Sekunden.
- Nicht vorhanden (und deshalb nicht gezeigt): Ziele, Wochenziele, Serien, Scores, Vergleich mit anderen.

## 3. Dopplungen und Inkonsistenzen

1. **Welche Tage trainiert wurden** steht schon im Wochenkalender oben (Punkte je Tag). Das Balkendiagramm zeigt es
   ein zweites Mal.
2. **Unterschiedliche Wochen**: Der Kalender zeigt die Kalenderwoche Mo–So, die Aktivitätskarte die rollierenden
   7 Tage. Beispiel-Fixture am Donnerstag: Kalender 3 Tage, Karte „5 Tage“ und 15 min 50 s statt 9 min 20 s.
   Für Nutzer:innen ist das nicht nachvollziehbar.
3. **„Zuletzt“** gibt es zweimal mit unterschiedlicher Bedeutung: Hero-Statuszeile („Zuletzt vor X Tagen“) gilt nur
   dem empfohlenen Drill, die Karte „Zuletzt trainiert“ der letzten Session überhaupt.
4. Der Tab **„Fortschritt“** enthält dieselbe Aktivitätskarte (mit allen Zeiträumen) plus Verteilung je Drill.

## 4. Variante A – Minimal Activity

Eine ruhige Karte „Diese Woche“: Gesamtzeit groß, daneben „6 Sessions · 3 Trainingstage“. **Kein Diagramm**, weil
der Wochenkalender die Tage schon zeigt. Darunter eine Fußzeile „Zuletzt · Daumen-Kreis · gestern · 40 s ›“.

- Zeitraum = Kalenderwoche, dieselbe wie im Kalender oben (behebt Inkonsistenz 2).
- Kein Zeitraum-Menü auf Home (Detail im Tab „Fortschritt“).
- Vorteil: kleinste Fläche, keine Dopplung, sehr ruhig. Nachteil: verteilt sich die Zeit auf die Tage, sieht man das
  nicht.

## 5. Variante B – Premium Progress

Wie A, zusätzlich:
- Datumsbereich der Woche rechts oben („26. Okt. – 1. Nov.“).
- Sieben Kapsel-Balken (56 pt hoch) mit den **echten Sekunden je Tag**. Höhe relativ zum stärksten Tag der Woche.
  Keine Ziellinie und kein „Soll“.
- Heute: Balken mit Minz-Verlauf, **fetter Buchstabe und Unterstrich** (Form statt nur Farbe). Künftige Tage
  schwächer.
- Liegen Neurodrills **und** Breathwork vor: „Neurodrills x · Breathwork y · …“; sonst nur Sessions und Tage.
- Dieselbe „Zuletzt“-Fußzeile.

Vorteil: wertiger, zeigt die Verteilung mit echten Werten, passt zur V7-Optik. Nachteil: die Tage stehen weiterhin
zweimal (Kalender als Punkte, hier als Minuten). Die zweite Darstellung beantwortet aber eine andere Frage („wie
viel“ statt „ob“).

## 6. Leerzustände (beide Varianten)

| Zustand | A | B |
|---|---|---|
| noch nie trainiert | „Hier erscheint deine Trainingszeit, sobald du eine Übung abgeschlossen hast.“ Keine Zuletzt-Zeile. | gleicher Satz, ohne Balken |
| eine Session | „30 s · 1 Session · 1 Trainingstag“ + Zuletzt | „30 s“, ein Balken an heute |
| mehrere Tage | Summe + Zähler | Summe + Balken je Tag |
| nur Vorwoche trainiert | „Diese Woche noch keine Trainingszeit.“ + Zuletzt (letzte Woche) | derselbe Satz, leere Balken, **keine große „0 s“** + Zuletzt |

Keine Aufforderung, kein „Du hast …verpasst“, keine Serie, keine Prozentangaben.

## 7. Empfehlung „Zuletzt trainiert“

Die eigene Karte entfällt. „Zuletzt“ wird **eine leise Fußzeile in der Aktivitätskarte**:
`Zuletzt · <Kurztitel> · <relatives Datum> · <Dauer> ›`, tippbar zur Drill-Historie, Mindesthöhe 44 pt.
VoiceOver liest den vollen Namen („Zuletzt trainiert: Unendlicher Daumen-Kreis, gestern · 40 s“).
Die Hero-Statuszeile bleibt unverändert (Hero ist geschützt). Die Doppeldeutigkeit von „Zuletzt“ wird dadurch
kleiner, aber nicht ganz aufgelöst. Ggf. später „Zuletzt trainiert“ im Hero konkretisieren (eigene Freigabe).

**Gesamtempfehlung:** Variante **B** mit der Fußzeile. Variante A ist die sichere Rückfalloption, falls die
zweite Tagesdarstellung als zu viel empfunden wird. In beiden Fällen: Kalenderwoche statt rollierender 7 Tage,
kein Zeitraum-Menü auf Home.

## 8. Barrierefreiheit (geprüft im Simulator)

- **Große Schrift (.xxLarge)**: A und B ohne Abschneiden. B-Wochentage sind ab `.xxxLarge` gedeckelt (Balken bleiben
  lesbar), alle anderen Texte skalieren mit.
- **AX (accessibility-extra-large)**: A stapelt Summe und Zähler (`ViewThatFits`). B: „Diese Woche“ bricht neben dem
  Datum um, das ist noch lesbar. Ggf. bei AX das Datum unter den Titel stellen (bei der Umsetzung).
  Die Zuletzt-Zeile bricht zweizeilig um.
- **Kontrast erhöhen**: Kartenrand wird zur Haarlinie. Heute ist zusätzlich durch Fettung und Unterstrich markiert.
- **VoiceOver**: Summe als ganzer Satz („Trainingszeit diese Woche: 9 Minuten, 20 Sekunden“); Balken als **ein**
  Element („Trainingszeit pro Tag: Montag 2 min 20 s, …“); die Zuletzt-Zeile als Button mit vollem Namen.
- **Reduzierte Bewegung**: keine Animation in beiden Varianten.
- **Nie nur Farbe**: Heute = Form + Fettung; Werte stehen immer als Text daneben (Summe, Zähler, VoiceOver je Tag).

## 9. Technische Risiken

1. **Wochenbeginn/Locale**: `TrainingWeek` nutzt Mo–So. Die Buchstaben in B kommen aus dem Wochentag des Datums,
   sind also auch bei anderem `firstWeekday` korrekt. Der Datumsbereich ist auf `de_DE` fixiert, das muss bei der
   Umsetzung lokalisiert werden.
2. **Tagesgrenze/Zeitzone**: Sessions werden über `createdAt` dem Tag zugeordnet, nicht über das Ende. Eine Session
   über Mitternacht zählt am Starttag. Gleiches Verhalten wie heute.
3. **Abweichung zum Tab „Fortschritt“**: Dort bleiben die rollierenden Zeiträume. Home zeigt künftig die
   Kalenderwoche. Beschriftung muss eindeutig sein („Diese Woche“ vs. „Letzte 7 Tage“).
4. **Dauerformat**: Die Zuletzt-Zeile nutzt das bestehende `lastTrainedLine` („1:00 min“). Die Summe nutzt
   „1 min“. Bei der Umsetzung vereinheitlichen.
5. **Performance**: Die Vorschau berechnet die Daten bei jedem Render über alle Sessions (O(n·7)). Bei der
   Umsetzung als Wert im `AppModel` cachen oder an `sessions` binden.
6. **0-s-Sessions**: zählen weder bei Sessions noch bei Tagen, „Zuletzt“ zeigt sie aber (abgeschlossen). Das ist
   korrekt, kann aber überraschen („Zuletzt: heute · 0 s“, Woche leer). Entscheidung bei der Umsetzung.
7. **Entfernen der Karten**: `LastTrainedCard` und `activityCard` werden auf Home ersetzt. Der Tab „Fortschritt“ nutzt
   seine eigene Karte weiter und ist nicht betroffen.

## 10. Produktive Umsetzung (Variante B)

Dateien: `FocusCore/Product/WeekActivity.swift` (Aggregation + `ActivityDuration`), `FocusUI/Screens/HomeActivityCard.swift`
(Karte), `AppModel.weekActivity(now:calendar:)` (Zwischenspeicher). Auf Home ersetzt die Karte „Diese Woche“ die
bisherige Aktivitätskarte und die Karte „Zuletzt trainiert“. Der Tab „Fortschritt“ ist unverändert (eigene,
beschriftete Zeiträume „Woche/Monat/…“ = rollierend).

### Definitionen (verbindlich, getestet in `HomeV74ActivityTests`)

| Wert | Definition |
|---|---|
| Woche | lokale Kalenderwoche **Montag–Sonntag** (wie der Wochenkalender, unabhängig vom regionalen Wochenbeginn), Zeitzone des Geräts |
| Aktive Trainingszeit | Summe von `TrainingActivity.activeSeconds` aller gespeicherten Sessions der Woche (bis Ende heute), jeder Phase – unverändert wie in allen Aktivitätsansichten |
| Sessions | **abgeschlossene** Sessions (`phase == .completed`) der Woche, inkl. 0-s-Sessions |
| nicht abgeschlossen | vorzeitig beendete oder offene Sessions **mit** Trainingszeit: zählen mit ihrer Zeit, nie als abgeschlossen. Seit V7.5 kein eigener Zusatz auf Home mehr (Wert bleibt in `WeekActivity.notCompletedSessions`) |
| Trainingstag | Tag mit **positiver** aktiver Trainingszeit (eine 0-s-Session allein macht keinen Trainingstag) |
| Zeit pro Tag | Summe der Sessions, die an diesem lokalen Kalendertag **erstellt** wurden |
| Aufteilung | „Neurodrills x · Breathwork y“ nur, wenn beide > 0 |
| Zuletzt | letzte **abgeschlossene** Session insgesamt (jede Woche, jeder Drill); öffnet `SessionDetailView`. Der Hero-Hinweis „Zuletzt“ bleibt beim empfohlenen Drill |

Die Semantik von „abgeschlossen“/„abgebrochen“ im Datenmodell ist unverändert.

### Mitternacht und Zeitzonen

Gespeichert sind je Session `createdAt`, die Lebenszyklus-Ereignisse (Start, Unterbrechung, Ende) und die
**summierte** aktive Zeit (`activeTrainingMs`). Wann innerhalb der Session diese aktive Zeit lag, ist nicht für alle
Drills gespeichert: Vorbereitung, Countdown und Drill-Pausen liegen innerhalb der Phase „running“. Eine
Aufteilung über Mitternacht wäre daher eine Schätzung und wird **nicht** gemacht. Regel: Die ganze aktive Zeit
zählt am lokalen Starttag (`createdAt`). Das ist dieselbe Regel wie beim Wochenkalender und in „Fortschritt“. Eine
genaue Aufteilung bräuchte eine Datenmodell-Erweiterung (aktive Intervalle mit Wanduhrzeit) und nur nach Rücksprache.
Zeitzonen: Die Zuordnung geschieht im aktuellen Kalender des Geräts. Nach einem Zeitzonenwechsel werden alle
Sessions in der neuen Zone einsortiert (es wird keine Zone pro Session gespeichert).

### Zeitformat

`ActivityDuration.text`: „45 s“, „1 min“, „1 min 30 s“, „12 min“, ab einer Stunde „1 h 5 min“ (ganze Sekunden bzw. ab
1 h ganze Minuten, gerundet). Gilt für Summe, Aufteilung und Zuletzt-Zeile. VoiceOver nutzt die lokalisierten
`Duration`-Einheiten („9 Minuten, 20 Sekunden“). Wochentage und Datum kommen aus den Systemformatierern
(`veryShortStandaloneWeekdaySymbols`, `Date.FormatStyle`, `RelativeDateTimeFormatter`), nicht fest auf Deutsch.
Bestehende Formate in Verlauf/Fortschritt („4:30 min“) sind unverändert.

### Aktualisierung

`AppModel` speichert das Ergebnis pro Session-Stand, lokalem Tag und Zeitzone (`@ObservationIgnored`). Jede
Änderung von `sessions` leert den Speicher. Die Karte aktualisiert ihre Referenzzeit bei Mitternacht,
Zeitzonen-/Uhrzeitwechsel (`significantTimeChangeNotification`) und wenn die App aktiv wird. Sessions, die später
am selben Tag gespeichert werden, zählen sofort (Fenster bis Ende des heutigen Tages).

### Leerzustände

Noch nie trainiert → nur der Hinweissatz, keine Balken, keine Zuletzt-Zeile. Woche ohne Trainingszeit → Satz
„Diese Woche noch keine Trainingszeit.“, ggf. Anzahl abgeschlossener 0-s-Sessions, leere Balken, Zuletzt-Zeile.
Keine große „0 s“.
