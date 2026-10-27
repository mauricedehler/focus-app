# V6 · Home · Schritt 2: Umsetzung und Prüfung

Stand 27.10.2026 · **noch kein Commit.**
- Grundlage: [V6_HOME_LAYOUT.md](V6_HOME_LAYOUT.md) mit den Entscheidungen D1–D5 vom 27.10.
- Referenz: `Drafts/design-reference-v6-home.webp`.
- Screenshots: `docs/design/screenshots/v6/` (nicht in Git).

## 1. Geänderte Dateien

| Datei | Änderung |
|---|---|
| `FocusCore/Product/TrainingOverview.swift` | neu: `HomeQuickPicks` (D1), `TrainingWeek` / `TrainingWeekDay`. Nur lesend; bestehende Berechnungen unverändert. |
| `FocusCore/QC/QCFixture.swift` (nur DEBUG) | neue Fixtures `v6-home-saccades`, `-convergence`, `-stroop`, `-pursuit`, `-empty` |
| `FocusUI/Screens/HomeView.swift` | V6-Header (ein Profil-Button), Wochenkalender, Hero, Liste, Aktivität, „Zuletzt trainiert“. Readiness-Karte und `InsightCard` entfernt (D2). |
| `FocusUI/Screens/HomeSections.swift` (neu) | `HomeWeekStrip`, `HomeQuickList` |
| `FocusUI/Screens/TodaysFocusCard.swift` | V6-Hero: zustandsloses Layout, gemeinsame Geometrie für Spalte und Gehirn (`HeroSlot`), Kapsel „Starten“ |
| `FocusUI/Support/DisplayNames.swift` | `homeTitle` (D3), `homeDescription` (D5), `homeSymbol`. Nur Darstellung. |
| `FocusUI/Design/FocusTheme.swift` | neue Schriftstufen `homeGreeting` 28, `heroTitle` 26, `heroDescription` 15, `sectionTitle` 20. Bestehende Stufen unverändert. |
| `FocusUI/Design/FocusComponents.swift` | Tab-Symbole 18 pt; aktives Label halbfett (D4) |

**Nicht berührt:**
- Timing-Engine, Stimuli, Parameter, Scoring, Protokolle, Datenformat, Persistenz, Papierkorb, Ereignisprotokoll
- `TodaysFocus.suggestion`
- Drill-Namen und -IDs
- A1-Asset (SHA-256 `d17e47a1…31bb7`, auch im Release-Bundle geprüft)

## 2. D5 · Beschreibungen, geprüft gegen die Drill-Definitionen

| Drill | Home-Satz | Abgleich |
|---|---|---|
| Präzise Sakkaden | Blicksprünge zwischen zwei Zielen. | Display: zwei Punkte; Real: zwei Daumennägel ✔ |
| Unendlicher Daumen-Kreis | Einer liegenden Acht mit dem Blick folgen. | Display: Punkt auf liegender Acht; Real: Daumen zeichnet sie ✔ |
| Konvergenz & Divergenz | Fingerspitze zur Nase und zurück fixieren. | einziger Modus, Fingerspitze oder Stift ✔ |
| Peripheres Sehen & Tippen | Zentral fixieren, den Rand wahrnehmen. | Display: Kreuz + Randziele; Real: Wandpunkt + Handbewegung ✔ |
| VOR-Unterdrückung | Ziel fixieren und mit dem Kopf mitdrehen. | Ziel bewegt sich mit Kopf und Rumpf ✔ |
| Stroop-Klatschen | Wort und Schriftfarbe vergleichen. | Entscheidung „passt / Konflikt“ ✔ |

**Korrigiert gegenüber dem Entwurf aus Schritt 1:**
- „Auf die Farbe achten, nicht aufs Wort“ passt nicht zum Protokoll. Die Aufgabe vergleicht Wort und Schriftfarbe, sie ignoriert das Wort nicht.
- Weitere Sätze habe ich gekürzt, damit sie bei Standardschrift höchstens zwei Zeilen brauchen.

## 3. Angepasste Design-Tests

Es ist kein Test gelöscht und keine Aussage ohne Ersatz entfernt. Jede Änderung ersetzt eine V5-Gestaltungsregel durch die
freigegebene V6-Regel.

| Test | vorher | jetzt |
|---|---|---|
| `NeuroDesignV3Tests.homeFollowsTheApprovedCardSystem` | Reihenfolge `greeting → TodaysFocusCard → activityCard → LastTrainedCard → readinessCard`; `InsightCard` + `role: .measurement` vorhanden | Reihenfolge `greeting → HomeWeekStrip → TodaysFocusCard → HomeQuickList → activityCard → LastTrainedCard`. Neu: **kein** `InsightCard`, `readinessCard` oder „Readiness“ auf Home (D2). Übrige Aussagen unverändert. |
| `NeuroDesignV2Tests.lineArtIsUniformAndReplaceable` | `TodaysFocusSurface(visual: drill.neuroVisual ?? .brain` | `TodaysFocusVisual(visual: drill.neuroVisual ?? .brain)`, dieselbe Aussage nach Umbenennung; Asset-Fallback weiter geprüft |
| `NeuroDesignV4Tests.todaysFocusCardUsesStoredDataOnly` | `static let stageHeight: CGFloat = 150` | `static let minHeight: CGFloat = 268` (V6: konsistente Höhe); übrige Aussagen unverändert |
| `TrainingOverviewTests.homeAndProgressShowNoInventedValues` | Home enthält „Noch keine Messung“ | Fortschritt behält „Noch nicht verfügbar“. Home enthält **weder** „Readiness“ noch „Noch keine Messung“ (strenger). |
| `NeuroResetTests.homeIsNeutralAndDebugToolsStayDebugOnly` | Home enthält „Noch keine Messung“ | Home enthält kein „Readiness“; `TrainingActivity.buckets` und `TodaysFocus.suggestion` weiter geprüft |
| `HomeHeroIntegrationTests.textReserveFollowsTheBrain` | A1.4-Formel (Seite 190–236 pt, feste Textreserve, max. 3 Zeilen) und deren Rechnung für 358/370/408 pt | V6-Formel:<br>• Spalte `max(0,44·w − 8, längstes Wort)` ≤ `0,56·w − 20`<br>• Gehirn ≥ 300 pt<br>• Abstand exakt 12 pt<br>• ≥ 40 % sichtbares Gehirn, gerechnet für drei Breiten × drei Wortbreiten (inkl. „Unterdrückung“)<br>• Messung mit Laufweite<br>• kein `@State`, kein `blendMode`, kein `minimumScaleFactor`<br>• Gehirn wird vor dem Text gezeichnet |
| `QCFixtureTests.fixtureVariantsSuggestDifferentDrills` | drei Fixtures | zusätzlich: die Fixtures decken alle sechs Empfehlungen ab; leere Historie → erster Drill |

**Neu `HomeV6Tests`** (8 Tests):
- Woche Montag bis Sonntag, unabhängig von der Region; Wochen- und Jahreswechsel; Zeitumstellung.
- Trainingstage nur aus Sessions mit Trainingszeit; Sessions an verschiedenen Wochentagen; nichts aus der Vorwoche.
- D1-Regel inklusive Umbruch am Katalogende.
- Kurztitel eindeutig, volle Namen und IDs unverändert, Bibliothek, Verlauf und Einführung ohne Kurztitel.
- Beschreibungen ohne Wirkungs- oder Hirnbegriffe.
- Home-Struktur, Navigationswege, keine Blau-, Violett- oder Goldtöne in Liste und Home.
- Aktiver Tab erkennbar an Punkt, Farbe und Label.

## 4. Prüfung

| | Ergebnis |
|---|---|
| `swift test` | **522 / 522** grün |
| `swift build` · Xcode Debug · Xcode Release (clean) | alle erfolgreich; Release ohne Fixture-Code, Asset byte-identisch |
| Hero-Höhe (DEBUG-Log, Standardschrift, alle 6 Empfehlungen) | 17e / 18 Pro / 18 Pro Max: **268 pt**, nur „Peripheres Sehen & Tippen“ 270,3 pt (+0,9 %). A1.4 vorher: 265–388 pt (+46 %). |
| `.xxLarge` | gestapelt: Gehirn oben, Text und Button volle Breite, nichts abgeschnitten |
| AX-Größe (Accessibility XL) | gestapelt; Profil-Button unter der Begrüßung; Kalender auf `.xxxLarge` begrenzt |
| Reduced Motion | keine neuen Animationen; Darstellung identisch |
| VoiceOver (Code-Ebene) | Kalender als ein Element mit Wochentext; Titel und Start-Button nennen den vollen Drill-Namen; Listenzeilen mit Name, Dauer, Kategorie und Hinweis |
| Leere Historie | Präzise Sakkaden „Neu für dich“, keine Kalenderpunkte, Aktivität 0 |

**Während der Prüfung gefunden und behoben:**
- „VOR-Unterdrückung“ wurde auf dem 17e bei Standardschrift gestapelt (341 pt).
- Ursache: Die Wortbreite war ohne die Laufweite des Titels gemessen worden.
- Behebung: Messung mit derselben Laufweite, maximale Spalte 0,56·w. Seitdem 268 pt.

## 5. Verbleibende Abweichungen zur Referenz

1. **Gehirn-Bildwirkung:** Die Referenz leuchtet (Netz, Goldpunkte). A1 ist matt und ruhig, so die bisherige Vorgabe.
   → wird mit „Luminous Neuroscience“ (V6, neue Entscheidung) bearbeitet.
2. **Gehirngröße:**
   - Breite ≈ 49–50 % der Karte wie in der Referenz.
   - Das Gehirn füllt aber nicht die volle Kartenhöhe. Die Referenz ist oben und unten stärker angeschnitten.
3. **Titel 26 statt ≈ 30 pt:** Bei 30 pt passt „Unterdrückung“ nicht neben das Gehirn, ohne das Gehirn zu verkleinern.
4. **Header ohne Name:** Die große Zeile ist die Begrüßung (E5). Es gibt keine Wochen-Seitenpunkte, weil kein Wischen eingebaut ist.
5. **Icon-Kacheln einfarbig:** Die Referenz nutzt Oliv, Blau und Petrol. Blau ist bei uns für Messung reserviert.
6. **Listen-Unterzeilen:** echte Dauer (30–45 s) und Kategorie. Lange Kategorien brechen auf dem 17e um, z. B. „Fokussierte / Selektive Aufmerksamkeit“.
7. **Tab-Leiste:** Punkt über dem aktiven Tab (D4); SF-Symbole statt eigener Icons.
8. **Seitenrand 16 statt ≈ 12–14 pt:** App-Raster.
9. **Pro Max:** Unter der Liste ragt bereits die Aktivitätskarte ins Bild. Die Referenz zeigt dort nichts.
10. **Start-Kapsel:** Die Referenz hat einen helleren Mint-Verlauf mit Schimmer; unsere Kapsel nutzt den App-Verlauf ohne Glow.
