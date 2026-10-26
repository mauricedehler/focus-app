# A1 · Home-Hero – Produktions-Briefing

Stand 26.10.2026 · Grundlage: [`FOCUS_V5_ASSETS.md`](FOCUS_V5_ASSETS.md) (A1), Nutzerentscheidungen E1/E4, gemessener
App-Slot (`NeuroAsset.homeHero` in `NeuroLineArt.swift`, Komposition in `TodaysFocusCard.swift › homeHero`).
Ziel: ein eigenes, anatomisch glaubwürdiges 3D-Gehirn, dessen Bild- und Materialqualität der V5-Referenz nahekommt –
**ohne** deren Leuchtpunkte.

---

## 1. Auf einen Blick

| | |
|---|---|
| Datei | `neuro-home-hero.png` (+ `@2x`/`@3x` oder eine 3×-Datei) in `Sources/FocusUI/Resources/` |
| Format | PNG, sRGB, 8 bit, **mit Alphakanal** (Hintergrund transparent oder reines Schwarz) |
| Größe | quadratisch, **@3x 720 × 720 px** (@2x 480 × 480) – Anzeige bis 236 pt |
| Gewicht | ≤ 300 KB @3x (verlustfrei komprimiert, Sichtprüfung) |
| Motiv | linke Hemisphäre lateral (Frontallappen zeigt nach links), 10–15° von vorn oben; Kleinhirn und Hirnstamm sichtbar |
| Stil | ruhig, plastisch, medizinisch-hochwertig; Graphit-Grün matt, feines türkisgrünes Randlicht ≤ 15 % |
| Verboten | Lichtpunkte, „Aktivierungs“-Areale, Netzwerk-/Neuronen-Fäden, Neon, Bloom, Lens Flares, Gold in der Anatomie, Personen/Gesichter |

## 2. Wie die App das Bild zeigt (gemessen)

| Gerät | Kartenbreite | Bildkante (Anzeige) | sichtbar ohne Ausblendung |
|---|---|---|---|
| iPhone 17e | 358 pt | 200 pt | rechte ~60 % des Bildes, ab ~14 % Kartenhöhe |
| iPhone 18 Pro | 370 pt | 207 pt | dito |
| iPhone 18 Pro Max | 408 pt | 228 pt | dito |
| Große Schrift (alle) | – | ~157 pt, zentriert über dem Text | radial ausgeblendet ab ~62 % Radius |

- Das Bild sitzt **rechtsbündig** und ist ~8 % über den rechten Kartenrand angeschnitten.
- Die App blendet nach **links** (zur Textspalte, 30 → 70 % der Kartenbreite), nach **oben** (erste 14 %) und nach
  **unten** (zum Button) aus. Kein Rahmen, keine eigene Bühne.
- Mischmodus `lighten`: Alles, was **dunkler als die Karte** (`#0E1814`–`#13221B`) ist, verschwindet in der Karte.
  → Der Hintergrund darf transparent oder schwarz sein, **aber modellierende Schatten müssen heller als `#18241F`
  bleiben**, sonst „fressen“ sie die Form. Plastizität über Mitteltöne und Randlicht, nicht über Tiefschwarz.

## 3. Komposition im Quadrat

```
┌──────────────────────────┐  0 %
│      (Luft, ~10 %)       │
│   ╭───────────────╮      │  Gehirn-Oberkante ~12 %
│  ╱ Frontal  Parietal ╲   │
│ │                     │  │  Objekt: 78–85 % der Breite,
│  ╲ Temporal  Okzipital╱  │  Schwerpunkt leicht rechts (55 %)
│   ╰──── Kleinhirn ───╯   │
│          Hirnstamm       │  Unterkante ~88 %, Stamm läuft weich aus
└──────────────────────────┘ 100 %
```

- Linkes Drittel darf dunkel/leer auslaufen (dort liegt die Ausblendung zur Textspalte).
- Keine Elemente in den oberen 10 % (Optionen-Button der Karte sitzt rechts oben).
- Auf 157 pt (große Schrift) muss die Silhouette klar bleiben: Test in Graustufen bei 50 % Größe.

## 4. Licht und Material (verbindlich, E1)

| Ebene | Wert |
|---|---|
| Key | oben links, kühl-neutral (≈ 5600 K), weich |
| Fill | sehr schwach, Mitteltöne nicht absaufen lassen |
| Rim | von hinten rechts, türkisgrün `#6AB98D`–`#7FC9A8`, ≤ 15 % Intensität, nur an Konturen |
| Oberfläche | Graphit-Grün `#1A2420`–`#2B3A34` (s. Hinweis Schatten ≥ `#18241F`), Roughness 0,6–0,7, leichte Subsurface-Streuung |
| Anatomie | Sulci/Gyri realistisch und eindeutig, Proportionen eines Erwachsenengehirns, keine Gefäße/Gore |
| Farben | nur Grautöne + Grün; **kein Gold, kein Blau/Violett** im Asset |

## 5. Herkunft und Rechte (E4)

- Eigene oder beauftragte 3D-Produktion (Blender/Cycles o. ä.) mit vollständigen kommerziellen Nutzungsrechten.
- Basismodell mit nachweisbarer Lizenz; CC-BY-SA nur nach rechtlicher Prüfung. **Keine Stockbilder, keine generischen
  KI-Bilder als finales Asset.**
- Pro Datei dokumentieren (in `docs/neuro-hero-assets.md` §5): Urheber, Quelle/Modell, Lizenz, Datum, Bearbeitung.
- Eine Szene für alle Folge-Assets (A2/A3): Material- und Licht-Preset einfrieren und mitliefern.

## 6. Prüfen ohne Einbau (DEBUG)

Kandidaten werden **nicht** ins Bundle gelegt, sondern direkt von der Festplatte in den Simulator geladen:

```bash
SIMCTL_CHILD_FOCUS_QC_TAB=home SIMCTL_CHILD_FOCUS_QC_HERO_IMAGE=/Pfad/zu/kandidat.png xcrun simctl launch booted de.mauricedehler.focusapp
```

Nur in DEBUG-Builds wirksam (Test `FocusV5DesignTests.homeHeroSlotPreviewIsDebugOnly`).

## 7. Abnahme-Checkliste

- [ ] Auf iPhone 17e, 18 Pro, 18 Pro Max (Standard + große Schrift) kein sichtbarer Bildkasten, keine harte Kante.
- [ ] Textspalte links bleibt ruhig und lesbar (Kontrast Titel ≥ 4,5 : 1 auch über dem auslaufenden Bild).
- [ ] Form ohne Leuchtpunkte/Areale eindeutig als Gehirn lesbar, auch bei 157 pt und in Graustufen.
- [ ] Wissenschafts-Direktor: keine Aktivierungs- oder Wirkungsaussage im Bild.
- [ ] Datei ≤ 300 KB, Herkunft dokumentiert.
- [ ] Erst nach Freigabe: Datei nach `Sources/FocusUI/Resources/`; dann den Test „kein `neuro-`-Asset gebündelt“
      in `NeuroDesignV4Tests` bewusst anpassen.
