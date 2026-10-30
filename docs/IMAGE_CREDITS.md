# Bildnachweise und Lizenzdokumentation

## Breathwork-Landschaften (V9, Stellisee)

Die Landschaften hinter den Breathwork-Sessions sind echte Fotografien vom Stellisee bei Zermatt mit dem Matterhorn.
Geprüft am 30.10.2026 auf den Wikimedia-Commons-Dateiseiten (Wikitext `{{Information|source={{own}}}}` und
`{{self|cc-by-sa-4.0}}`, Metadaten `AttributionRequired = true`).

| | Alpine Sunrise (05:00–17:59) | Alpine Sunset (18:00–04:59) |
|---|---|---|
| Titel | Sunrise on the Matterhorn | Matterhorn reflecting in Stellisee at sunset |
| Fotograf | Jean Schmitt ([User:Jschmitt7](https://commons.wikimedia.org/wiki/User:Jschmitt7)) | Giles Laurent ([User:Giles Laurent](https://commons.wikimedia.org/wiki/User:Giles_Laurent)) |
| Quelle | [Commons-Dateiseite](https://commons.wikimedia.org/wiki/File:Sunrise_on_the_Matterhorn.jpg), eigenes Werk | [Commons-Dateiseite](https://commons.wikimedia.org/wiki/File:043_Matterhorn_reflecting_in_Stellisee_at_sunset_Photo_by_Giles_Laurent.jpg), eigenes Werk, Commons *Quality Image* |
| Aufnahme | 9. 9. 2018, 06:57 (EXIF) | 19. 8. 2023, 20:28 (EXIF) |
| Original | 6016 × 4016 px JPEG, SHA-1 `dd2493e32ff7edf221a15455e317448015247230` | 6877 × 4585 px JPEG, SHA-1 `72d9783b9b99227cdd2a4f6a89c1697019dfa271` |
| Lizenz | [CC BY-SA 4.0 International](https://creativecommons.org/licenses/by-sa/4.0/) | [CC BY-SA 4.0 International](https://creativecommons.org/licenses/by-sa/4.0/) |
| App-Datei | `Sources/FocusUI/Resources/breath-landscape-sunrise.jpg` | `Sources/FocusUI/Resources/breath-landscape-sunset.jpg` |

### Bearbeitung (reproduzierbar)

`python3 design/landscapes/make_breath_landscapes.py` (Pillow nötig):

1. lädt die Originale von `upload.wikimedia.org` und bricht ab, wenn die SHA-1 nicht zur Dateiseite passt;
2. schneidet einen Hochformat-Ausschnitt über die **volle Bildhöhe** im Seitenverhältnis 1320 : 2868 (iPhone 18 Pro
   Max), mittig auf Matterhorn und Spiegelung (Sunrise 1848 × 4016 px ab x = 2084, Sunset 2110 × 4585 px ab x = 2384);
3. verkleinert auf 1320 × 2868 px (Lanczos) und speichert als JPEG (Qualität 82, ca. 230–320 KB). Der JPEG-Kommentar
   enthält Titel, Fotograf, Quelle, Lizenz und den Änderungshinweis.

Keine Farbfilter, keine Retusche, keine generativen Ergänzungen, keine Verzerrung. Die Abdunklung für die
Lesbarkeit legt die App als eigene Ebene darüber. Sie ist nicht Teil der Bilddatei.

### Erfüllung der Lizenzbedingungen (CC BY-SA 4.0)

| Bedingung | Umsetzung |
|---|---|
| Namensnennung (Titel, Urheber, Quelle, Lizenz mit Link) | In der App unter **Profil › Über & Sicherheit › Bildnachweise der Breathwork-Landschaften** (vollständig, zugänglich). Seit 30.10.2026 **keine** Zeile mehr auf dem Session-Bildschirm (Produktentscheidung); die Option „Landschaft“ auf den Start-Bildschirmen nennt den Ort der Bildnachweise |
| Hinweis auf Änderungen | Bildnachweis-Seite, Abschnitt „Bearbeitung“, und JPEG-Kommentar |
| Weitergabe unter gleichen Bedingungen (bearbeitete Fassungen) | Die zugeschnittenen Dateien stehen unter CC BY-SA 4.0 (in der App und hier vermerkt) |
| Keine zusätzlichen Einschränkungen | Die Bildnachweis-Seite stellt klar, dass die Bildlizenz nur für die Fotos gilt und die App-Lizenz nicht für die Bilder. Die Bilddateien liegen unverschlüsselt im App-Bundle (FairPlay schützt nur das Programm) |
| Keine Andeutung einer Unterstützung durch die Urheber | Keine Werbung mit den Namen, nur der Nachweis |

**Offen vor einer öffentlichen Veröffentlichung im App Store:** rechtliche Bestätigung dieser Umsetzung, besonders
zu App-Store-Bedingungen und CC-BY-SA-Klausel 2(a)(5)(C) – und ausdrücklich, ob die Namensnennung nur auf der
Bildnachweis-Seite (ohne Hinweis im Session-Bildschirm) als „angemessene Weise“ nach Abschnitt 3(a)(2) genügt. Die App ist derzeit nicht veröffentlicht. Bis dahin ist
die Integration auf private Test-Builds beschränkt. Optional: die bearbeiteten Fassungen zusätzlich als eigene Dateien
auf Commons hochladen (mit Verweis auf die Originale), damit sie unabhängig von der App frei verfügbar sind.

## Weitere Bildnachweise

- Anatomische Abbildung auf Home: siehe „Über & Sicherheit › Bildnachweis“ (MNI Colin 27, docs/design/A1_1_ANATOMIE_PRUEFUNG.md).
