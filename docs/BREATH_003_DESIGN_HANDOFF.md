# Übergabe an die Design-Werkstatt: Karte „Breath & Focus“ (BREATH-003)

Von: BREATH-003-Session (Datenmodell, Logik, Schnittstellen). An: Design-Werkstatt (visuelle Umsetzung).
Stand: 2026-11-04, `main` = `9026cb3`. Gesamtarchitektur: [BREATH_003_ARCHITECTURE.md](BREATH_003_ARCHITECTURE.md).

**Die Design-Werkstatt entscheidet die konkrete Optik im bestehenden Stil der Breathwork-Startseite. Keine
Neugestaltung des gesamten Breathwork-Tabs.** Diese Übergabe beschreibt nur Zweck, Inhalt, Daten, Zustände, Navigation
und Verantwortlichkeiten.

## 1. Zweck der Karte

Einstieg in eine **eigenständige Trainingsfamilie für atembasierte Aufmerksamkeitsübungen**. Sie ist keine weitere
Atemtechnik und kein fünfter Atem-Regulationsbereich. Die Familie wird später mehrere Übungen enthalten; die erste ist
„Interoceptive Focus“ (Arbeitstitel, 17 min, Atmung wird nicht verändert).

## 2. Position

`BreathworkHomeView` → Abschnitt „Atem-Protokolle“ → **direkt unter der Karte „Performance & Activation“**, vor dem
Abschnitt „Dein Verlauf“.
- Die vier bestehenden Karten (`BreathProtocolCard.all`) bleiben unverändert.
- Ob die Karte einen eigenen kleinen Abschnittstitel bekommt, entscheidet die Design-Werkstatt. Sie soll erkennbar zu
  einer anderen Familie gehören, aber im selben visuellen System bleiben.
- In „Alle anzeigen“ (Bibliothek der vier Atem-Bereiche) erscheint sie in v1 **nicht** (offene Entscheidung E7).

## 3. Navigation

- Tippen auf die Karte öffnet `AppRoute.breathFocusFamily`, die **Familienseite** mit der Liste der Übungen der Familie.
- Tippen auf eine Übung öffnet `AppRoute.neuroDrill(exercise.drillId)` (Einführung). Von dort geht es zu Pflichtanleitung,
  Bereit und Session. Diese Screens liefert die BREATH-003-Session funktional; die Optik folgt in Abstimmung.
- Die Karte startet **nie** direkt eine Session (wie die vier Bereichskarten).

## 4. Inhalte (vorläufig)

| Feld | Inhalt |
|---|---|
| Titel | „Breath & Focus“ (Arbeitstitel, Konstante `BreathFocusFamily.title`) |
| Untertitel | „Trainiere deine Aufmerksamkeit mit deinem Atem.“ (`BreathFocusFamily.subtitle`) |
| Detail | Anzahl der Übungen: „1 Übung“, bei leerer Familie „In Vorbereitung“ (`BreathFocusFamily.countText`) |

Texte bitte nicht im View fest einbauen, sondern aus FocusCore lesen, damit Wortlaut und Tests an einer Stelle liegen.

## 5. Datenfelder (Schnittstelle, liefert die BREATH-003-Session in B3.2)

```swift
public enum BreathFocusFamily {
    public static let id: String                    // "breath-focus" (auch accessibilityIdentifier)
    public static let title: String
    public static let subtitle: String
    public static let exercises: [BreathFocusExercise]
    public static var countText: String?            // "1 Übung" / nil
    public static var isAvailable: Bool             // !exercises.isEmpty
}

public enum BreathFocusExercise {                   // je Übung, für die Familienseite
    var drillId: String; var title: String; var subtitle: String
    var durationText: String                        // z. B. "17 Min"
    var accessibilitySummary: String                // vollständiger Satz für VoiceOver
}
```

Fotos und Assets wählt die Design-Werkstatt, inklusive Bildnachweis wie bisher. Eine eigene Illustration ist nicht
nötig.

## 6. Zustände der Karte

| Zustand | Bedingung | Darstellung |
|---|---|---|
| verfügbar | `isAvailable` | wie die anderen Karten, tippbar |
| in Vorbereitung | keine Übung (nur theoretisch, z. B. in Tests) | wie die leeren Bereiche („In Vorbereitung“), tippbar, Familienseite mit Hinweis |
| gedrückt | Tap | `PressableCardStyle` wie bestehend |
| Dynamic Type AX | große Schrift | Titel und Untertitel brechen um, nichts abgeschnitten, Karte wächst in der Höhe (keine feste Höhe bei AX) |
| Dark/Light | – | wie die bestehende Startseite |

Kein Fortschritt, keine Zahlen, kein Streak und kein Score auf der Karte.

## 7. Accessibility

- Ein Element: `accessibilityLabel` = „Breath & Focus. Trainiere deine Aufmerksamkeit mit deinem Atem. 1 Übung“,
  `accessibilityHint` = „Öffnet die Übungen dieser Trainingsfamilie“, Trait `.button`.
- Fokusreihenfolge: nach „Performance & Activation“, vor „Dein Verlauf“.
- Kontrast mindestens WCAG AA für Text auf Foto (Abdunklung wie bei den bestehenden Karten).
- Tippfläche mindestens 44 × 44 pt; Dynamic Type bis AX5.
- Reduce Motion: keine eigene Animation der Karte (Standard-Press-Feedback ist in Ordnung).

## 8. Technische Integrationspunkte

| Punkt | Datei | Wer |
|---|---|---|
| Karte auf der Startseite | `FocusUI/Breathwork/BreathworkHomeView.swift` | **Design-Werkstatt** |
| Familienseite (Optik) | neu `FocusUI/BreathFocus/BreathFocusFamilyView.swift` | **Design-Werkstatt** (die BREATH-003-Session liefert vorher eine funktionale Minimalfassung, falls nötig) |
| Route `breathFocusFamily` | `FocusUI/Navigation/AppRouter.swift`, `RootView.swift` | **BREATH-003-Session** (nach Abstimmung, weil gemeinsame Datei) |
| Daten und Texte | neu `FocusCore/Breath/BreathFocus.swift`, `BreathFocusContent.swift` | **BREATH-003-Session** |
| Einführung / Anleitung / Bereit / Session / Ergebnis | neu `FocusUI/BreathFocus/BreathFocusViews.swift`, `BreathFocusSessionController.swift` | **BREATH-003-Session** funktional; visueller Feinschliff in Abstimmung |
| Katalog, Verlauf, Fortschritt, DisplayNames | `DrillCatalog.swift`, `TrainingOverview.swift`, `DisplayNames.swift` | **BREATH-003-Session** |

## 9. Regeln der Zusammenarbeit

1. Vor jeder Änderung `git status` und die letzten Commits prüfen.
2. Keine fremden, uncommitteten Änderungen überschreiben oder stagen.
3. Gemeinsame Dateien (`BreathworkHomeView.swift`, `AppRouter.swift`, `RootView.swift`) nur nach kurzer Abstimmung
   bearbeiten (Cross-Session-Nachricht „Ich ändere jetzt X“ → „OK“).
4. BREATH-001/-002-Dateien bleiben unberührt (Nutzervorgabe).
5. Reihenfolge: Zuerst liefert die BREATH-003-Session die Core-Schnittstelle (§5, Phase B3.2). Danach baut die
   Design-Werkstatt die Karte; in B3.4 kommt die Route dazu.
6. Geräteinstallationen auf dem geteilten iPhone nur nach Absprache.
