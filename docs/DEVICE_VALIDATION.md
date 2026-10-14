# Gerätevalidierung — Ablauf

Ziel: das aktuelle Timing (Architektur v1, siehe docs/TIMING.md) auf echter iPhone-Hardware charakterisieren,
bevor Reaktionszeiten als wissenschaftlich interpretierbar gelten.

> „Geschätzter Onset“ ist die Schätzung der Anzeigezeit des Frames mit der Reiz-Änderung — **kein**
> gemessener Pixel-Onset. Ohne externe Hardware (z. B. Fotodiode) werden Pixel-Leuchten, Display-Scanout-
> Latenz und Touchscreen-Latenz **nicht** gemessen.

## Status

| Klasse | Gerät | Status |
|---|---|---|
| 60 Hz | – | **ausstehend** |
| 120 Hz ProMotion | iPhone 16 Pro (`iPhone17,1`), iOS 27.0 | **durchgeführt 14.10.2026** (Ergebnis unten) |

## Voraussetzungen (einmalig)

1. iPhone per USB (oder im selben WLAN, nach erstem Kabel-Pairing) mit dem Mac verbinden, „Vertrauen“ bestätigen.
2. Auf dem iPhone: *Einstellungen → Datenschutz & Sicherheit → Entwicklermodus* einschalten (Neustart).
3. In Xcode: *Settings → Accounts* → Apple-ID hinzufügen (kostenloses „Personal Team“ genügt).
4. `App/FocusApp.xcodeproj` öffnen → Target *FocusApp* → *Signing & Capabilities* → Team wählen
   (Bundle-ID ggf. eindeutig machen).
5. Gerät als Ziel wählen → **Release-Konfiguration für Timing-Messungen?** Nein: die Diagnose ist nur im
   DEBUG-Build enthalten. Messungen erfolgen im Debug-Build; das wird in jedem Lauf als `buildConfiguration`
   gespeichert. (Ein späterer Vergleich Debug vs. Release ist ein eigener Prüfpunkt.)

## Protokoll pro Gerät

Vor jedem Lauf: Akku > 50 %, nicht laden falls möglich, Helligkeit fix, keine anderen Apps im Vordergrund,
Benachrichtigungen aus (Fokus „Nicht stören“). Energiesparmodus und Thermik werden automatisch erfasst.

| # | Lauf (Timing-Diagnose) | Konfiguration |
|---|---|---|
| 1 | Standard, 3 × wiederholen | 120 Trials · Foreperiod 500–1 500 · Reiz 200 · Fenster 400 · fester Seed |
| 2 | Pro-Gerät mit Energiesparmodus an | wie 1, 1 × |
| 3 | dichte Taktung wie Continuous Shapes | 240 Trials · Foreperiod 150–350 · Reiz 250 · Fenster 900 |
| 4 | Unterbrechung (Home, Kontrollzentrum) | 60 Trials, Standard |
| 5 | mit Antippen im Takt | 60 Trials, Standard |

### Automatisierung (nur Debug-Build)

Läufe ohne Antippen startet der Mac ohne Bedienung am iPhone (App wird neu gestartet, öffnet die Diagnose
und startet einen Lauf mit festem Seed; während eines Diagnoselaufs bleibt der Bildschirm an):

```bash
xcrun devicectl device process launch --terminate-existing --device <UDID> \
  -e '{"FOCUS_DIAG_AUTORUN":"120,500,1500,200,400"}' de.mauricedehler.focusapp
```

Format: `Trials,Foreperiod min,Foreperiod max,Reizdauer,Fenster`. Für Lauf 4 lässt sich das Wechseln in den
Hintergrund per `devicectl … launch com.apple.Preferences` und Rückkehr per erneutem Launch (ohne
`--terminate-existing`) auslösen; Kontrollzentrum, Energiesparmodus und echte Taps bleiben manuell.

Danach mindestens **eine Stable-Response-Session mit echtem Finger** (Testmodus aus) auf demselben Gerät —
nur als Technik-Test (Touch-Pfad, Klassifikation, Speicherung, Abschluss, Timing-Metadaten), **keine**
Interpretation der kognitiven Leistung.

## Daten holen

- Diagnoseläufe: in der App *Rohdaten exportieren (JSON)* → per AirDrop/Dateien an den Mac.
- Oder per Kabel: `xcrun devicectl device copy from --device <UDID> --domain-type appDataContainer
  --domain-identifier de.mauricedehler.focusapp --source "Library/Application Support/FocusData" --destination ./device-data`

Auswertung:

```bash
python3 -I tools/analyze_timing_runs.py device-data/diagnostics/*.json
```

## Erfassen je Gerät

Gerätemodell · iOS · nominale Bildrate (max FPS) · beobachtete Rate und Frame-Intervall-Verteilung ·
Energiesparmodus · Thermik (Start/Ende) · Build-Typ · App-/Drill-Version · Timing-Architektur-Version ·
geschätzt − geplant (Median, Mittel, SD, IQR, Min, Max, p90/p95/p99) · ±1 / >1 / >2 Frames ·
späte Callbacks · verpasste Frames · Unterbrechungen · Uhren-Drift · Host-Clock-Offset ·
Run-zu-Run-Konsistenz (Tabelle des Skripts).

Entscheidungskriterien: siehe docs/TIMING.md, Abschnitt „Ausstehend: Messungen auf echten iPhones“.

## Ergebnis 120 Hz — iPhone 16 Pro, 14.10.2026

Gerät `iPhone17,1`, iOS 27.0 (24A437) · Debug-Build 0.1.0 (1) · Timing-Architektur v1 · Commit `fd93f90` +
Automatisierungs-Hook · Thermik `nominal` → `nominal` in allen Läufen · per USB verbunden (lädt).
Rohdaten lokal unter `validation-data/2026-10-14-iphone16pro/` (nicht versioniert), Skript-Ausgabe in
`docs/validation/2026-10-14-iphone16pro-analysis.txt`. Tabelle der Diagnoseläufe: docs/TIMING.md.

| Lauf | Datei | Energiesparen | Besonderheit |
|---|---|---|---|
| A, B, C | `timing-…T110901`, `…T111202`, `…T111457` | aus | 3 × 120 Trials, ohne Berührung, automatisch gestartet |
| D | `timing-…T160432` | **an** (Start und Ende) | Rate 60 Hz |
| E | `timing-…T111757` | aus | 240 Trials, dichte Taktung |
| F | `timing-…T161059` | aus | Hintergrund 20,7–31,4 s (automatisch), Kontrollzentrum 63,7–72,8 s (manuell) |
| G | `timing-…T161906` | aus | 60 Trials mit echten Taps |
| Stable Response | Session `770446E6…` | aus | vollständige Session mit dem Finger, 120 Hz |

Nicht verwendet: 10-Trial-Prüflauf `…T105334` (Verifikation des 120-Hz-Fixes) und die Stable-Response-
Sessions `8F3F9336…` (abgebrochen) und `010292A9…` — beide liefen **vor** dem Fix mit 60 Hz.

- **A/B/C:** Median geschätzt − geplant −0,27 / 0,11 / −0,13 ms (SD über die Läufe 0,19 ms), p99 3,91–3,95 ms,
  alle 360 Onsets innerhalb ±½ Frame, 0 späte Callbacks, 1–2 verpasste Frames je ~20 300 (fast alle in den
  ersten 0,4 s).
- **D:** Energiesparmodus drosselt auf 60,0 Hz; Fehler entsprechend ±½ Frame (−8,07 … 8,16 ms), 0 verpasste
  Frames, 0 späte Callbacks. `maximumFramesPerSecond` meldet dabei weiterhin 120.
- **E:** 240 Trials ohne Auffälligkeit (p99 3,86 ms, 1 verpasster Frame beim Start, Callback-Vorlauf min. 8,93 ms).
- **F:** 2 Unterbrechungen erkannt; Trial 13 (Reiz bereits gezeigt) und Trial 37 (vor dem Reiz) als
  `invalid`/`interrupted` mit Rohzeitstempeln; 60 Trials lückenlos, keine Duplikate; keine falschen
  Frame-Drops über die Pausen.
- **G:** 60/60 Treffer, Eingabe `touch`, 64 Touches (4 vorzeitig), keine Antwort < 100 ms, 0 `beforeTrialStart`.
  App-RT (Touch-Zeitstempel − geschätzte Anzeigezeit) Median 208,5 ms, SD 36,9 ms.
- **Stable Response:** abgeschlossen (189 s), 5 Übungs- + 60 Haupttrials, Datenqualität `usable` ohne Gründe,
  0 späte Callbacks, alle 65 Onsets innerhalb ±½ Frame.

### Geltungsbereich und Messgrenzen

- Validiert ist **nur die 120-Hz-Klasse** auf einem Gerät (iPhone 16 Pro). Die **60-Hz-Klasse bleibt offen**.
- **Nicht gemessen:** tatsächlicher Pixel-Onset, Display-Scanout, isolierte Touchscreen-Latenz.
  „Geschätzt“ ist die Anzeigezeit des Frames laut System, nicht das Leuchten der Pixel.
- Reaktionszeiten (Lauf G, Stable Response) sind **app-erfasste RTs**: `UITouch`-Zeitstempel minus geschätzte
  Anzeigezeit. Sie enthalten eine unbekannte Display- und Touch-Latenz und sind keine Leistungsbewertung.
- Für absolute Display- bzw. Touch-Latenz wäre **externe Messhardware** nötig (Fotodiode,
  Hochgeschwindigkeitskamera oder ein vergleichbarer Hardware-Aufbau).
