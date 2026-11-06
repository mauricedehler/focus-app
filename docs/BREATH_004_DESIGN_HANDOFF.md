# Übergabe an die Design-Werkstatt: BREATH-004 „4-7-8 Breathing“

Von: BREATH-Session (Datenmodell, Logik, Schnittstellen). An: Design-Werkstatt (visuelle Gestaltung).
Stand: 2026-11-05, `main` = `0d938e1`. Architektur und Sicherheit: [BREATH_004_ARCHITECTURE.md](BREATH_004_ARCHITECTURE.md).

**Die Werkstatt entscheidet die Optik. Diese Übergabe beschreibt Zweck, Ort, Daten, Zustände und Grenzen.** Ich ändere
keine Werkstatt-Dateien; gemeinsame Dateien nur nach Abstimmung.

## 1. Ort und Navigation

- **Breathwork → Sleep & Recovery** (bestehende Karte, bestehende Bereichsseite) → **4-7-8 Breathing**.
- Es gibt **keine neue Hauptkarte**. Der Leerzustand „Neue Inhalte in Vorbereitung“ von Sleep & Recovery entfällt in
  B4.4.
- Dann steht dort eine Übungszeile (wie die Modi von Daily Regulation), z. B. „4-7-8 Breathing · 4 Zyklen · ca. 1 Min“.
  Über `BreathworkCategory.sleepRecovery.modes = [.fourSevenEight]` erscheint die Anzahl „1 Übung“ automatisch auf der
  Startseiten-Karte.
- Ablauf: Zeile → Einführung → (erstes Mal: Pflichtanleitung) → Bereit → Session → Ergebnis. Den funktionalen Aufbau
  liefert die BREATH-Session in B4.3 mit den bestehenden Bausteinen. Die Werkstatt verfeinert danach.

## 2. Gestaltungsrahmen

- dunkelgrüne Premium-Oberfläche, dezentes Liquid Glass (euer einheitliches Kartenrezept);
- ruhige Mint-Akzente, hochwertige Typografie;
- keine Cartoon-Elemente, keine überladenen Animationen.
- **Gold bleibt der BREATH-001-Kurve vorbehalten** (bisherige Regel). Wenn 4-7-8 Gold als „Abend“-Akzent nutzen soll,
  bitte ausdrücklich mit Maurice entscheiden.
- Sleep & Recovery bedeutet Abend und Bett: sehr dunkle Fläche, geringe Helligkeit während der Session, kein
  Weißblitz beim Phasenwechsel.

## 3. Atemfigur: bitte mehrere ruhige Varianten konzipieren (Mockups zuerst, kein Code)

Die Figur muss die drei Phasen **Einatmen → Halten → Ausatmen** klar unterscheiden, und zwar nicht nur über die Farbe
(Form, Position, Text).

| Phase | Dauer | Daten aus dem Core |
|---|---|---|
| Einatmen | 4 s | Fortschritt 0 → 1, Pegel 0 → 1 |
| Halten | 7 s | Fortschritt 0 → 1, Pegel konstant |
| Ausatmen | 8 s | Fortschritt 0 → 1, Pegel 1 → 0 |

**Pflichtregeln für jede Variante:**
1. **Keine Aufforderung zu tiefem oder angestrengtem Atmen.** Die Figur füllt sich beim Einatmen sichtbar **nicht bis zum
   Rand**, zum Beispiel bis höchstens 80 %, wie BREATH-001. Kein Pumpen, kein Pulsieren.
2. **Halten ohne Stress:**
   - sichtbar ruhig, ohne Sekunden-Ticks und ohne schrumpfenden Druckbalken in Warnfarbe;
   - der Countdown 7 → 1 klein und weich;
   - darunter der Hinweis „Locker halten · Nicht pressen“.
3. Das Ausatmen ist das längste Segment und sieht „lang und leicht“ aus, nicht „auspressen“.
4. Die Bewegung kommt **ausschließlich** aus dem Frame des Cores (ein Wert pro Display-Frame). Es gibt keine eigene
   Animation und keinen eigenen Timer, damit Pause, Hintergrund und Bildrate exakt stimmen.
5. **Reduce Motion:** statische Figur, nur die aktuelle Phase hervorgehoben, kein bewegtes Element; Countdown und
   Phasenwort bleiben.
6. Pause: Die Figur bleibt exakt stehen (gedimmt), wie bei BREATH-001/-002.

**Ideen für die Varianten, ohne Vorgabe:**
- ein weicher Bogen oder Ring in drei Segmenten (4 : 7 : 8 als Längen) mit wanderndem Punkt;
- ein ruhiger „Horizont“, der steigt, ruht und lang sinkt;
- drei leise Stufen bzw. Textfelder, in denen die aktive Phase aufleuchtet (auch die Basis für Reduce Motion).

**Bitte nicht:** Lungen- oder Organbilder, Schlaf-Klischees (Schäfchen, Sterne mit Cartoon-Gesichtern), Partikelstürme.

## 4. Schnittstelle (liefert die BREATH-Session in B4.2/B4.3)

```swift
// Pro Display-Frame, aus BreathFrame abgeleitet (Core, testbar):
struct FourSevenEightPresentation {
    var phase: BreathPhase?          // .inhale / .holdFull / .exhale; nil in Vorbereitung und Ende
    var phaseProgress: Double        // 0 … 1 innerhalb der Phase
    var level: Double                // 0 … 1 (modellierter Atem; Anzeige ≤ ~0.8 der Figur)
    var phaseSecondsLeft: Int?       // 4…1 / 7…1 / 8…1
    var cycle: Int?                  // 1 … 4
    var style: Style                 // .animated / .reducedMotion / .paused (gedimmt)
}
// Die Figur implementiert das bestehende Protokoll `BreathFigureView` (UIView, render(frame, style)).
```

## 5. Screens und Zustände

| Screen | Inhalt (vorläufig) | Hinweis |
|---|---|---|
| Zeile auf der Bereichsseite | „4-7-8 Breathing“, „Einatmen 4 · Halten 7 · Ausatmen 8“, „4 Zyklen · ca. 1 Min“ | ruhig, ohne Versprechen |
| Einführung | Was die Übung ist, das Verhältnis 4 : 7 : 8, die Sicherheitskarte, optional die Zungenposition | keine Einschlafgarantie |
| Pflichtanleitung | Schritte: Position (sitzen oder liegen) → ruhig einatmen → locker halten → langsam ausatmen → „Du musst den Rhythmus nicht schaffen“ → Sicherheit | Kernsatz sichtbar hervorheben |
| Bereit | Tempo (Standard / Ruhiger Einstieg, falls freigegeben), Haptik, Endton, Hinweis zu geschlossenen Augen | |
| Session | Figur, Phasenwort, kleiner Countdown, „Zyklus 1 von 4“, Pause, ✕ | dunkel, wenig Licht |
| Ergebnis | „Atemübung abgeschlossen“ bzw. „beendet“, Zyklen, Dauer | kein Score, kein Fokuswert |

## 6. Accessibility-Anforderungen an die Gestaltung

- Kontrast mindestens WCAG AA auch auf sehr dunkler Fläche (Mint auf Dunkelgrün prüfen).
- Dynamic Type bis AX5 ohne Abschneiden; die Session scrollt; nur der große Countdown darf verkleinern.
- Tippflächen mindestens 44 pt.
- Die Phase ist nie nur an der Farbe erkennbar.
- Die Figur ist für VoiceOver verborgen; Phase und Countdown tragen die Information.

## 7. Dateien und Abstimmung

- **BREATH-Session:** Core (`FourSevenEight.swift`), funktionale Views (`FourSevenEightViews.swift`), Routen (nach
  Abstimmung), Katalog und `BreathworkLibrary`.
- **Werkstatt:** finale Figur und Optik der Screens; die Bereichsseite und `BreathworkHomeView.swift` (dort liegt
  `BreathworkStart`; bitte vorab klären, ob ihr es in eine eigene Datei auslagern möchtet).
- Gemeinsame Dateien nur nach kurzer Cross-Session-Abstimmung. Auf dem geteilten iPhone wird nur nach Absprache
  installiert.
