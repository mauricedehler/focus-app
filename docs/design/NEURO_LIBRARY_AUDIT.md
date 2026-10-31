# FOCUS – Neuro Library & Training Experience: Audit

Stand 31.10.2026 · Code-Stand `main` 68adadb (Breathwork V9 abgeschlossen bei 68603a3) · Neuro-Worktree
`feat/neuro-08-tongue-circles` berücksichtigt. Nur Analyse – keine Umsetzung.

**Kurzfassung:** Die vollständige Anleitung ist schon heute nur beim ersten Mal Pflicht. Der größte Hebel ist der Weg
für Wiederholer: Er ist mit vier Bildschirmen und vier bis fünf Tipps vor dem Start lang. Vor jedem Redesign sollte
Drill 08 nach `main` integriert werden, weil er dieselben Kerndateien berührt.

Screenshots (Simulator, synthetische Daten, nicht im Repo): `docs/design/screenshots/neuro-audit/` (27 Ansichten).

## 1. Aktuelle Screen-Architektur

- **Navigation:** 5 Tabs (Home, Training, Breathwork, Fortschritt, Profil), je ein eigener Navigationsstapel. Die
  Navigation läuft zentral über den `AppRouter`; in Übungsabläufen ist die Tab-Leiste ausgeblendet.
- **Pro Übung:** ein eigener Ordner mit `…IntroViews` (Einführung und Anleitungsschritte), `…Views` (Moduswahl,
  Bereit-Bildschirm, Training, Abschluss, Verlauf) und einem Session-Controller. Jede Übung braucht eigene Routen:
  7 Neuro-Übungen mal etwa 5 Routen, dazu Breathwork.
- **Gemeinsame Bausteine** (`DrillIntroComponents.swift`): Einführung `DrillDiscoverView` (DISCOVER),
  Schrittanleitung `DrillInstructionsView` (UNDERSTAND), Bereit-Bildschirm `DrillReadyLayout` (READY),
  Phasenleiste „Kennenlernen · Verstehen · Trainieren“.
- **PREPARE** gibt es nicht als eigene Phase; seine Rolle übernehmen Moduswahl und Bereit-Bildschirm.

## 2. Vollständiger Nutzerfluss

**Neuro:**

1. Einstieg über Home (Today's Focus, Schnellliste) oder die Karte im Training-Tab.
2. DISCOVER (Einführung), dann „Training vorbereiten“.
3. Moduswahl: Display-Modus oder Realitätsmodus (Konvergenz & Divergenz hat nur einen Modus).
4. UNDERSTAND (Schrittanleitung) beim ersten Mal; ab dem zweiten Mal entfällt dieser Schritt.
5. READY (Bereit-Bildschirm).
6. EXECUTE, teils mit übungseigenen Vorstufen, z. B. dem Farbcheck bei Stroop-Klatschen.
7. Abschluss: Ankommen-Moment, Fakten, Selbstauskunft, Beschwerdefrage.

Verlauf gibt es pro Übung (über eine eigene Zeile auf der Karte), als Journal über alle Übungen und als Detailansicht
je Session.

**Breathwork:** dasselbe Muster. Karte → DISCOVER → Moduswahl → UNDERSTAND (beim ersten Mal Pflicht, ohne
„Überspringen“) → READY → Session → Abschluss.

**Wiederholer:** mindestens 4 Bildschirme und 4–5 Tipps bis zum Trainingsstart.

## 3. Bestehende Einführungslogik

- **Schritte:** 4 pro Modus (Peripheres Sehen 5). Der Sicherheitsschritt steht immer zuletzt.
- **Dauerhaft gespeichert:** ein Merker „Anleitung durchgearbeitet“ pro Übung × Modus × Protokollversion, in
  UserDefaults, nicht in den Sessions. Er wird nur gesetzt, wenn der letzte Schritt abgeschlossen ist;
  „Überspringen“ zählt nicht. Die Protokollversion wird aus der Übungsversion und allen Schritttexten berechnet,
  **einschließlich der Schritttitel**. Jede Textänderung macht die Anleitung wieder Pflicht.
- **Wiederholung:** UNDERSTAND wird nicht wiederholt. DISCOVER, die Moduswahl und die vollständige Sicherheitskarte
  auf READY kommen jedes Mal.
- **Uneinheitlich:** Bei Neuro ist „Überspringen“ schon beim ersten Mal möglich, bei Breathwork nicht.
- **Erstes oder wiederholtes Training erkennen:** ohne neue Speicherung möglich. Jede Session speichert Übungs-ID und
  Modus, abgeschlossene Sessions pro Übung × Modus lassen sich also zählen.
- **Offene Fragen dazu:**
  - Zählt eine vorzeitig beendete Session?
  - Zählt eine Session im Papierkorb?
  - Wird pro Modus oder pro Übung gezählt?
  - Was passiert, wenn Merker und Sessions nicht zusammenpassen (z. B. nach einem Zurücksetzen)?
- **Ziellogik (1. vollständig · 2. kompakt · ab 3. direkt zu READY):** technisch machbar.
  - Die vollständige Anleitung gibt es schon („Anleitung erneut ansehen“).
  - Für die kompakte Erinnerung braucht es eine neue Komponente aus der vorhandenen Checkliste (`ReadyChecklist`)
    und der vorhandenen Sicherheitskarte.
  - Sicherheitsregel: Vor jedem Start müssen die Abbruchkriterien mindestens kurz sichtbar bleiben.

## 4. Wichtigste UX-Probleme

1. **Langer Weg für Wiederholer.** Die Karte öffnet immer DISCOVER; einen direkten Einstieg „Trainieren“ oder
   „Zuletzt“ gibt es nicht.
2. **READY beginnt mit der langen Sicherheitskarte.** Sie füllt bei jedem Training den ersten Bildschirm,
   Checkliste und Optionen rutschen außer Sicht. Durch die Wiederholung wird sie leicht überlesen.
3. **Die Moduswahl** ist ein eigener, textlastiger Bildschirm mit technischen Bezeichnungen (Display-Modus,
   Realitätsmodus).
4. **Trainingsbibliothek:**
   - eine lange Liste mit 7 gleich großen Karten, ohne Gruppierung nach Ziel und ohne Status (neu / zuletzt
     trainiert);
   - „Verlauf“ als eigene Zeile auf jeder Karte;
   - ein leerer Bereich „Assessments“ und der Satz „Hier entstehen…“ wirken unfertig.
5. **Verlauf:**
   - technische Zeilen („240 Sekunden - Selbstgesteuert“) mit Bindestrich statt Gedankenstrich;
   - leere Modus-Abschnitte („Noch keine Sessions.“);
   - kein Gefühl für Fortschritt.
6. **Bedienelemente der Trainingsbildschirme sind uneinheitlich:**
   - Blickstabilisation: kleiner grauer Text „Pause / Beenden“ in den Ecken;
   - Konvergenz & Divergenz: runder Pause-Knopf;
   - Stroop-Klatschen: pillenförmiges „Zurück“.

## 5. Wichtigste Designprobleme

- **Textlastig und technisch:**
  - DISCOVER von Blickstabilisation hat einen langen Absatz mit „Drill 05“ und „VOR-Unterdrückung“.
  - Der Hinweis „Ohne Eye-Tracking …“ steht auf DISCOVER, der Moduswahl und in den Schritten.
  - Hinweise in 11–13 pt Grau sind schwer lesbar.
- **Optisch flach im Vergleich zu V9:**
  - Neuro nutzt fast nur Salbeigrün auf Dunkelgrau mit kleinen Strichzeichnungen (190 pt).
  - Es gibt keine Tiefe, keine Schichtung und keine echte anatomische oder neuroathletische Visualisierung.
  - Breathwork V9 hat Vollbild-Fotos und Premium-Figuren; der Qualitätsunterschied ist jetzt deutlich sichtbar.
- **Hierarchie:** Die Titel wechseln zwischen großer Überschrift und kleinem Navigationstitel. Die Phasenleiste ist
  winzige Großschrift. Die Fakten als Kacheln oder Zeilen wirken wie eine Tabelle.
- **Stärken, die bleiben sollten:**
  - einheitliche Abstände und Farbwerte;
  - 44-pt-Touchflächen, AX-Layouts, erhöhter Kontrast, Reduce Motion;
  - die ehrliche, ruhige Sprache und der Ankommen-Moment beim Abschluss.
- **Wichtige Grenze:** Die Trainingsbildschirme der Sehübungen bleiben neutral (schwarz, kein Foto, keine Bewegung
  hinter dem Reiz). Das Redesign gehört um sie herum (Bedienelemente, Rahmen), nicht in die Reizdarstellung.

## 6. Wiederverwendbare Komponenten

- **Einführung:** `DrillDiscoverView`, `DrillInstructionsView`, `DrillReadyLayout`, `StepProgressHeader`,
  `SafetyStepCard`, `ReadyChecklist`, `InfoTileRow`, `StickyActionBar`, `FocusSegmentedChoice`.
- **Visualisierung:** `NeuroHero` und `NeuroIllustration` (die Strichzeichnungen), `SaccadeDemo` und `StagedDemo`
  (schrittweise Demos), `DrillZoomTransition`.
- **Abschluss und Verlauf:** `ResultHeader` (Ankommen-Moment), `FactsCard`, `ChoiceSection`, `SessionTimeline`.
- **Training:** `CountdownTrainingLayout`, `TrainingPausedOverlay`, `RoundPauseButton`.
- **Aus Breathwork V9:** Hintergrund mit fester Abdunkelung, feste AX-Pause-Leiste, Premium-Figuren als
  Stilreferenz.
- **Logik:** `InstructionGate` und `InstructionCompletionStore` (Erstnutzung, Protokollversion).

## 7. Technische Risiken

1. **Neuro-Worktree** (`focus-app-drill08`, 29 uncommittete Dateien). Er ändert genau die Kerndateien, die ein
   Redesign anfassen würde: `AppRouter`, `RootView`, `InstructionGate`, `DrillCatalog`, `SessionRecord`,
   `QCFixture`, `DisplayNames`, `NeuroLineArt`. Bei parallelem Arbeiten sind Konflikte wahrscheinlich.
2. **Viele Routen pro Übung:** Ein adaptiver Einstieg müsste in jede Übung eingebaut werden. Besser ist ein
   gemeinsames, datengetriebenes Ablaufmodell (CLAUDE.md: Übungen als Daten).
3. **Fingerabdruck über Schritttexte und Titel:** Jede Textänderung im Redesign schickt alle wieder durch die
   Anleitung. Das braucht eine bewusste Entscheidung.
4. **Quelltext-Tests:** Viele Tests prüfen exakte Zeichenketten (`FocusV5DesignTests`, `NeuroDesignV2Tests`,
   `InstructionCompletionTests`, Home-Tests). Ein Redesign bricht sie in Serie; die Testanpassungen müssen eingeplant
   werden.
5. **Zeitkritische Trainingsbildschirme** (Display-Link, Reizdarstellung): nicht anfassen.
6. **Sicherheitslogik:** Abbruchkriterien vor jedem Start, Green Zone, keine Diagnose.
7. **Geteiltes iPhone:** Geräteinstallationen mehrerer Sessions abstimmen.

## 8. Priorisierte Empfehlung

1. **Zuerst Drill 08 nach `main` integrieren**, damit das Redesign auf einer stabilen Basis aufsetzt.
2. **Ablaufregeln festlegen:** was als Training zählt, pro Modus oder pro Übung, was in die kompakte Erinnerung
   gehört. Dann einen gemeinsamen, datengetriebenen Einstieg bauen: ab dem dritten Training direkt zu READY, die
   vollständige Anleitung bleibt jederzeit erreichbar. Neue gespeicherte Daten sind nicht nötig.
3. **READY neu gestalten:** kurzer Sicherheitshinweis für Wiederholer, Start sofort im Blick.
4. **Bibliothek:** Gruppierung, Status („Neu“, „Zuletzt“), Schnellstart, Verlauf in der Übung statt auf jeder Karte,
   leere Bereiche entfernen.
5. **DISCOVER und UNDERSTAND:** weniger Text, stärkere Visualisierung auf V9-Niveau, verständliche Sprache statt
   Fachbegriffe.
6. **Abschluss und Verlauf:** menschliche Sprache, Fortschritt auf einen Blick.
7. **Trainingsbildschirme:** nur die Bedienelemente vereinheitlichen (Pause, Beenden), die Reize unverändert lassen.
