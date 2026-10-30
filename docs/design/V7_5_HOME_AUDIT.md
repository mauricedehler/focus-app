# FOCUS V7.5 – Abschließendes Home-Qualitätsaudit

Stand 29.10.2026 · Basis: V7.4 (`6abb48f`) + kleine Korrektur (Zusatz „X nicht abgeschlossen“ entfernt).
Status: **Audit freigegeben, P0/P1/P2 und Router-Fallback umgesetzt (Abschnitt 8).** Keine neue Designrunde.

Screenshots (nicht im Repo): `docs/design/screenshots/v7-5/`. Aufnahme mit einer QA-Kopie (temporärer
Scroll-Anker nur in der Kopie, nicht im Code). Geräte: iPhone 17e, 18 Pro, 18 Pro Max (nacheinander, je ein
Simulator).

## 1. Kleine Korrektur

`HomeActivityCard`: Zählzeile und VoiceOver nennen nur noch Sessions und Trainingstage. `WeekActivity` ist
unverändert: Vorzeitig beendete Sessions zählen weiter mit ihrer echten aktiven Zeit, `notCompletedSessions`
bleibt berechnet und getestet. Die Session-Semantik ist unverändert. Regressionstest: Die Karte enthält weder
„nicht abgeschlossen“ noch `notCompletedSessions`.

## 2. Gesamtbewertung

Der Homescreen ist konsistent und ruhig. Die Hierarchie stimmt: Die Hero-Karte mit dem B5-Gehirn ist auf allen
drei Geräten der klare Mittelpunkt. Die Liste und die Aktivitätskarte sind deutlich leiser (dunklere Flächen,
kleinere Typo, kein Glow).

| Bereich | Bewertung |
|---|---|
| Header + Profil | sauber, Datum klein und gedämpft, Begrüßung kräftig; Profilbutton 44 pt, bei AX unter die Begrüßung verschoben |
| Wochenkalender | ruhig, heute als Mint-Kachel, echte Trainingstage als Punkte; bei AX gedeckelt (VoiceOver-Text vollständig) |
| Hero / B5 | visueller Mittelpunkt; Licht wirkt hochwertig; Text-/Gehirn-Aufteilung auf allen sechs Empfehlungen stabil |
| Trainingsliste | sechs Signature Icons einheitlich in Strichstärke und Kachel; Zeilen 66 pt, klare Chevrons |
| Aktivitätskarte | ruhig, gleiche Kartenfamilie wie die Liste, Mint nur für Balken und „heute“ |
| Tab-Leiste | unverändert, gut lesbar, gedeckelt bei großen Schriften |
| Abstände | einheitlicher 16-pt-Rhythmus, „Dein Training“ mit 24 pt Abstand zum Hero |
| Scrollen | Inhalt blendet unter der Statusleiste aus (V7.1), keine Überlagerung mit der Uhr |

## 3. Vergleich mit der V6-Referenz

**Übernommen:** Aufbau (Begrüßung + Profil, Wochenstreifen mit heutiger Mint-Kachel und Trainingspunkten, Hero
„Heute im Fokus“ mit Gehirn rechts und Mint-Pille „Starten“, „Dein Training“ mit drei Zeilen, fünf Tabs inkl.
Breathwork), dunkelgrüne Flächen, Mint-Akzent, Kartenradien.

**Heute besser:** echte Werte statt erfundener Dauern („8 min“ in der Referenz, real 30–45 s); eigene Icons je Drill
statt generischer Symbole (Auge/Kreis); echte Wochenaktivität; Barrierefreiheit (eigene Layouts für AX);
Scroll-Schutz unter der Statusleiste; Datumszeile.

**Referenz wirkt noch hochwertiger:**
- Gehirn: wärmerer, goldener Lichtkern und stärkere Tiefe; es ragt oben leicht über die Karte hinaus. B5 ist
  kühler und flächiger (bewusst gewählt, siehe unten).
- Icon-Kacheln: leicht unterschiedlich getönte Kachelflächen (oliv/petrol) geben der Liste mehr Farbtiefe.
- Header: zweistufige, leichtere Typo („Guten Morgen“ light + Name semibold) wirkt eleganter als unsere eine
  fette Zeile.
- Auf dem 17e passt in der Referenz die Liste vollständig auf den ersten Bildschirm. Bei uns ist der Hero höher,
  die dritte Zeile liegt hinter der Tab-Leiste.

**Bewusste Unterschiede:** kein Vorname (Privacy-Entscheidung V5), keine Seitenpunkte unter dem Wochenstreifen
(der Streifen ist nicht blätterbar, die Punkte würden Interaktion vortäuschen), B5 statt Gold-Gehirn (Freigabe
V6), realistische Dauern, zusätzliche Aktivitätskarte, Status „Neu für dich“/„Zuletzt vor X Tagen“ im Hero.

## 4. Priorisierte Liste

### P0 – Funktionale Fehler

1. **Datum/Begrüßung/Wochenstreifen veralten über Mitternacht, die Aktivitätskarte nicht.** `HomeView` liest
   `Date.now` nur beim Rendern und reagiert weder auf den Tageswechsel noch auf die Rückkehr in die App. Die
   Aktivitätskarte (V7.4) aktualisiert sich dagegen. Wird die App morgens aus dem Hintergrund geholt, zeigen
   Header und Wochenstreifen noch den Vortag als „heute“, die Karte schon den neuen Tag (am Montag sogar
   unterschiedliche Wochen). Vorschlag: die Referenzzeit (`now`, inkl. `significantTimeChangeNotification` und
   Aktivierung) von der Karte nach `HomeView` verschieben und an Header, Wochenstreifen und Karte weitergeben.
   Klein, keine Architekturänderung.

### P1 – Sichtbare Qualitätsmängel

1. **Worttrennung ohne Bindestrich bei AX-Größen:** In der Liste bricht „Blickfolgebewegung“ als
   „Blickfolgebewegu / ng“ (AX L und XXXL). Vorschlag: weiches Trennzeichen
   („Blickfolge\u{00AD}bewegung“) wie bei „VOR-Unter\u{00AD}drückung“. Andere Kategorien prüfen.

### P2 – Kleinere Verbesserungen

1. Zuletzt-Fußzeile bei AX XXXL: „Zuletzt“ steht neben vier Zeilen Text. Vorschlag: bei AX-Größen „Zuletzt“
   über den Text stellen (wie den Datumsbereich).
2. Zweimal „Zuletzt“ auf einem Bildschirm (Hero: empfohlener Drill; Fußzeile: letzte Session insgesamt). Die
   Bedeutungen sind getrennt, das Wort ist gleich. Optional im Hero „Zuletzt trainiert vor X Tagen“ ausschreiben
   (VoiceOver liest bereits den vollen Kontext).

### P3 – Optionale Verfeinerungen

1. Header-Typo leichter (Datum + Begrüßung zweistufig wie in der Referenz) – nur, falls gewünscht.
2. Leichte Tönung der Icon-Kacheln je Kategorie (Referenz) – nur mit Kontrastprüfung, kein Farbcode als
   einzige Information.
3. Wochenstreifen nutzt feste deutsche Wochentagsbuchstaben, die Aktivitätskarte die des Systems. Für
   eine spätere Lokalisierung vereinheitlichen.
4. Navigation: Unbekannte Drill-IDs fallen im Router auf die Sakkaden-Einführung zurück (heute korrekt für
   Sakkaden; bei neuen Drills eigene Fälle ergänzen).
5. Performance: Home berechnet Empfehlung, Wochenstreifen und Hero-Status bei jedem Rendern (je O(n) über die
   Sessions). Home rendert selten (keine Timer/Animationen), bei Hunderten Sessions unkritisch. Die
   Aktivitätskarte ist zwischengespeichert. Erst bei Bedarf weiter cachen.

## 5. Barrierefreiheit

| Prüfung | Ergebnis |
|---|---|
| Standardschrift | sauber, keine Überlappung |
| .xxLarge | Hero wechselt ins gestapelte Layout, alles lesbar |
| AX L / AX XXXL | Header stapelt Profil unter die Begrüßung, Hero gestapelt, Datumsbereich unter „Diese Woche“; **P1** Worttrennung „Blickfolgebewegu-ng“; **P2** Zuletzt-Zeile |
| Erhöhter Kontrast | Haarlinien statt Mint-Rand, Schatten der Heute-Kachel aus |
| Reduzierte Bewegung | Home hat keine Daueranimationen; der Start-Button-Druckeffekt respektiert Reduce Motion |
| VoiceOver (Code/Tests) | Wochenstreifen und Balken je ein Satz-Element, Listenzeilen mit Name/Dauer/Kategorie, Fußzeile als Button mit vollem Namen und Hinweis, Profil beschriftet. Nicht mit eingeschaltetem VoiceOver am Gerät geprüft. |
| Touch-Targets | Profil 44×44, „Alle Übungen“ 44, Listenzeilen 66, Starten 50, Fußzeile 44 – alle ≥ 44 pt |
| Farbe allein | heute = Kachel/Fettung/Unterstrich, Training = Punkt bzw. Balken + Text/VoiceOver |

## 6. Daten und Funktion

- **Sechs Empfehlungen:** alle sechs im Hero korrekt (Bild `V75_sechs_empfehlungen.png`). Status „Neu für dich“ bzw.
  „Zuletzt vor 6 Tagen“ aus echten Sessions. Navigation: Hero und Listenzeilen öffnen `.neuroDrill(id)`. Der
  Router hat für alle sechs Drills ein Ziel (Sakkaden über den Standardfall).
- **Trainingszeiten, Wochenwechsel, neue Sessions, Zuletzt, Leerzustände:** abgedeckt durch `HomeV74ActivityTests`
  (12 Tests) und die Screenshots (leer, eine Session, nur Vorwoche aus V7.4).
- **App-Neustart:** Sessions kommen aus dem Repository, der Wochen-Cache ist nur im Speicher. Nach Neustart wird neu
  berechnet, nichts Veraltetes wird gespeichert.
- **Release:** keine QC-Schalter und keine Fixture-Namen im Release-Binary (`FOCUS_QC`, `v5-home`, `v6-home`,
  `v74-home` je 0 Treffer). Der QA-Scroll-Anker existiert nur in der temporären Kopie.

## 7. Empfehlung für den V7-Abschluss

1. P0 (gemeinsame Referenzzeit für Home) und P1 (weiches Trennzeichen) beheben – beides klein und klar.
2. Danach Abschluss-Commit für V7.5 (Korrektur + Fixes + Audit-Doku).
3. P2/P3 nur nach Wunsch. Keine weiteren Designänderungen für V7 nötig.

## 8. Umsetzung (V7.5 final)

**P0 – gemeinsame Referenzzeit.** `HomeView` hält genau ein `now` (`@State`). Datumszeile, Begrüßung, Wochenstreifen,
Hero-Status und Aktivitätskarte bekommen dieses `now`. Keine Home-Komponente liest `Date.now` selbst. Erneuert wird
es:
- zum nächsten Zeitpunkt, an dem sich ein Text ändern kann (`HomeClock.nextRefresh`: 00:00, 05:00, 11:00, 18:00 –
  ein geplantes Aufwachen per `.task(id: now)`, kein Polling-Timer),
- bei `UIApplication.significantTimeChangeNotification` (Mitternacht, Zeitzone, Uhrzeit),
- bei Rückkehr in die App, wenn sich Tag oder Tageszeit geändert haben (`HomeClock.isStale`).

Alle Werte entstehen im aktuellen Kalender/der aktuellen Zeitzone des Geräts. Der Wochen-Cache in `AppModel` ist
nach Tag und Zeitzone geschlüsselt. Der Wochenstreifen zählt Sessions bis Ende des heutigen Tages (wie
`WeekActivity`), damit eine Session, die nach der Referenzzeit gespeichert wird, heute sofort markiert. Hero-Status
und Zuletzt-Zeile sind tagesgenau (`HomeClock.dayText`: „heute“, „gestern“, „vor 3 Tagen“, sonst Datum).

**P1 – Trennung.** `homeCategory` von Daumen-Kreis = „Blickfolge\u{00AD}bewegung“ (weiches Trennzeichen,
unsichtbar in einer Zeile, VoiceOver liest es nicht).

**P2 – Zuletzt.** Hero: „Diese Übung zuletzt: gestern“ (nur der empfohlene Drill). Aktivitätskarte: „Zuletzt
trainiert“ (letzte abgeschlossene Session insgesamt), bei AX-Größen über den Session-Angaben. Datenlogik
unverändert.

**Router.** Sakkaden haben eigene Einträge (`.neuroDrill`/`.neuroDrillHistory(PreciseSaccades.drillId)`). Jede
unbekannte ID zeigt `UnavailableDrillView` („Übung nicht verfügbar“) mit normaler Zurück-Navigation. Es wird nichts
gestartet oder gespeichert. Ein Test erzwingt für jede aktive Katalog-Übung einen eigenen Eintrag.

Tests: `HomeV75Tests` (Tageswechsel, Hintergrund, Sonntag → Montag, Zeitzone, gemeinsame Referenzzeit, Texte,
Trennung, Router). Screenshots: `docs/design/screenshots/v7-5-final/`.
