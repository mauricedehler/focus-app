# Gerätevalidierung — Ablauf

Ziel: das aktuelle Timing (Architektur v1, siehe docs/TIMING.md) auf echter iPhone-Hardware charakterisieren,
bevor Reaktionszeiten als wissenschaftlich interpretierbar gelten.

> „Geschätzter Onset“ ist die Schätzung der Anzeigezeit des Frames mit der Reiz-Änderung — **kein**
> gemessener Pixel-Onset. Ohne externe Hardware (z. B. Fotodiode) werden Pixel-Leuchten, Display-Scanout-
> Latenz und Touchscreen-Latenz **nicht** gemessen.

## Status

| Klasse | Gerät | Status |
|---|---|---|
| 60 Hz | – | ausstehend |
| 120 Hz ProMotion | – | ausstehend |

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
