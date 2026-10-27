# BREATH-002 – Box Breathing: Wissenschaftliche Grundlage

Stand 2026-10-27 · Phase A (nur Dokumentation, nichts implementiert) · Architektur: `docs/BREATH_002_ARCHITECTURE.md`

**Kennzeichnung der Quellen:**
- **[Volltext]**: Originalarbeit selbst gelesen.
- **[Abstract]**: nur die Zusammenfassung zugänglich oder gelesen.
- **[Sekundär]**: Original nicht zugänglich, Angabe aus Sekundärquelle oder Suchtreffer.
- **[Fachwissen]**: physiologisches Lehrbuchwissen, Übersichtsarbeit genannt, aber für dieses Dokument nicht erneut im
  Volltext geprüft.

Effektstärken stehen nur dort, wo sie in der Quelle selbst angegeben sind.

## 1. Kurzfazit

- **Was belegt ist:** Box Breathing ist eine einfache, gut verträgliche Form des langsamen, geführten Atmens.
  Kurzfristig gehen subjektiver Stress und Zustandsangst zurück. Das ist in kleinen RCTs gezeigt.
- **Die Einschränkung:** Gegenüber anderen aktiven Übungen (Achtsamkeit, verlängerte Ausatmung, Cyclic Sighing) zeigt
  Box Breathing bisher **keinen** gesicherten Vorteil.
- **Physiologische Marker:** Die Ergebnisse sind uneinheitlich. Für HRV und Cortisol gibt es überwiegend keine
  Änderung.
- **Konzentration:** Eine Verbesserung der Konzentrations- oder Aufmerksamkeitsleistung ist **nicht** belegt. Die
  einzigen Daten dazu sind widersprüchlich (§3.4).
- **Hubermans Protokoll** (Test → Tempo → 2–3 min, 1–2× pro Woche → erneuter Test) ist als Ganzes **nicht
  untersucht**.
- **Der CO₂-Toleranztest** (Ausatmungsdauer) ist nicht validiert und hat keine Normwerte. Seine Schwellenwerte sind
  nicht abgeleitet. Empfehlung: **NICHT IMPLEMENTIEREN** (§6).
- **Evidenzstufe für BREATH-002: E1** (§4).

## 2. Quellen

| # | Quelle | Art | Zugang |
|---|---|---|---|
| Q1 | Balban MY et al. *Brief structured respiration practices enhance mood and reduce physiological arousal.* Cell Rep Med 2023;4:100895. doi:10.1016/j.xcrm.2022.100895 | Remote-RCT, 4 Arme | [Volltext] |
| Q2 | Zaccaro A et al. *How Breath-Control Can Change Your Life: A Systematic Review on Psycho-Physiological Correlates of Slow Breathing.* Front Hum Neurosci 2018;12:353. doi:10.3389/fnhum.2018.00353 | Systematische Übersicht | [Volltext] |
| Q3 | Fincham GW et al. *Effect of breathwork on stress and mental health: A meta-analysis of randomised-controlled trials.* Sci Rep 2023;13:432. doi:10.1038/s41598-022-27247-y | Metaanalyse | [Volltext] |
| Q4 | Dujawara A, Ali K, Kumari S. *Systematic Review of Randomised Controlled Trials Evaluating Box Breathing for Stress, Autonomic, and Clinical Outcomes.* Appl Psychophysiol Biofeedback 2026. doi:10.1007/s10484-026-09812-7 | Systematische Übersicht, nur Box Breathing | [Abstract] |
| Q5 | McAllister MJ et al. *Box breathing and prolonged exhalation reduces markers of physiological stress reactivity in response to a virtual Trier Social Stress Test.* Compr Psychoneuroendocrinol 2026. doi:10.1016/j.cpnec.2026.100360 | RCT, n = 66 | [Abstract], Methodenteil [Volltext] |
| Q6 | Kasap M, Aydin GR. *Box breathing or six breaths per minute: Which strategy improves athletes post-HIIT cardiovascular recovery?* PLoS One 2025. doi:10.1371/journal.pone.0336615 | Randomisiertes Crossover, n = 40 | [Abstract] |
| Q7 | Jones ME et al. *Effectiveness of Structured Breathwork Interventions on Heart Rate Variability and Heart Rate Recovery Following Maximal Exertion in Tactical Athletes.* Med Sci Sports Exerc 2026. doi:10.1249/mss.0000000000003972 | RCT, n = 62 | [Abstract] |
| Q8 | Riedl EM et al. *Simply breathing anxiety away? … one-minute cyclic sighing versus box breathing …* Anxiety Stress Coping 2026. doi:10.1080/10615806.2026.2659809 | Präregistrierte Pilotstudie, n = 47 | [Abstract] |
| Q9 | Laborde S et al. *Effects of voluntary slow breathing on heart rate and heart rate variability: A systematic review and a meta-analysis.* Neurosci Biobehav Rev 2022. doi:10.1016/j.neubiorev.2022.104711 | Metaanalyse, 223 Studien | [Abstract] |
| Q10 | Masterarbeit (California State University) *The Use of a Timed Exhale CO2 Tolerance Test as an Index of State/Trait Anxiety in Healthy Adults* | Vorläufige Studie, n = 41 | [Sekundär] – Original gab HTTP 403 |
| Q11 | Guyenet PG, Bayliss DA. *Neural Control of Breathing and CO2 Homeostasis.* Neuron 2015. doi:10.1016/j.neuron.2015.08.001 | Übersicht | [Fachwissen] |
| Q12 | Del Negro CA, Funk GD, Feldman JL. *Breathing matters.* Nat Rev Neurosci 2018. doi:10.1038/s41583-018-0003-6 | Übersicht | [Fachwissen] |
| Q13 | Yasuma F, Hayano J. *Respiratory sinus arrhythmia: why does the heartbeat synchronize with respiratory rhythm?* Chest 2004. doi:10.1378/chest.125.2.683 | Übersicht | [Fachwissen] |
| Q14 | Yackle K et al. *Breathing control center neurons that promote arousal in mice.* Science 2017. doi:10.1126/science.aai7984 | Tierstudie (Maus) | [Fachwissen] |
| Q15 | Huberman-Newsletter „Breathwork“ (vom Nutzer eingefügt) | Populärwissenschaftlich, keine Primärquelle | eingefügter Text |

Nicht berücksichtigt: Studien, in denen Box Breathing nur ein Teil eines Mehrkomponenten-Programms war. Dazu gehören
die Mastektomie-Studie (Kontrolle „routine care“) und Studien zu Achtsamkeit in der Natur bzw. zu COVID-Reha. Sie
lassen keine Aussage zu Box Breathing selbst zu.

## 3. Evidenz im Einzelnen

### 3.1 Balban et al. 2023 (Q1) – der Box-Arm

- **Protokoll Box Breathing:**
  - 5 min täglich über 28 Tage, sitzend oder liegend, möglichst durch die Nase.
  - Die Phasendauer stammt aus einem „CO₂-Toleranztest“ mit Nachschlagetabelle: 0–20 s Ausatmung → 3–4 s je Phase,
    25–45 s → 5–6 s, 50–75 s und mehr → 8–10 s.
  - Anweisung: Wer sich anstrengen muss, um die Zeiten zu erreichen, macht alle Phasen kürzer.
- **Gruppen:** Achtsamkeit (Kontrolle), Cyclic Sighing, Box Breathing (21 randomisiert, 19 in der
  Atemfrequenz-Auswertung) und Cyclic Hyperventilation mit Atemanhalten.
- **Ergebnisse innerhalb der Gruppen** (vorher/nachher): In **allen** Gruppen stieg der positive Affekt, und
  negativer Affekt und Zustandsangst sanken. Mittlere tägliche Änderung bei Box Breathing: negativer Affekt
  −0,83 ± 1,09, Zustandsangst −3,75 ± 2,83.
- **Box Breathing vs. Achtsamkeit:**
  - Positiver Affekt: höher, aber **nicht signifikant**. Nur Cyclic Sighing unterschied sich signifikant.
  - Atemfrequenz: Signifikant war nur Cyclic Sighing gegenüber Achtsamkeit.
- **Ruhepuls und HRV** (gemessen in der Nacht mit WHOOP): keine signifikanten Änderungen, in keiner Gruppe.
- **Schlaf:** keine signifikanten Änderungen, in keiner Gruppe.
- **Verträglichkeit:** 10 % der Teilnehmenden berichteten von negativen Erfahrungen mit den Übungen, ohne
  Aufschlüsselung im Haupttext.
- **Einschränkungen** (laut Autor:innen): Remote-Studie, Adhärenz nur selbst berichtet, kleine Gruppen mit geringer
  Power für Vergleiche einzelner Arme, nachträglich registriert, 4 Wochen ohne Nachbeobachtung.
- **Testwerte:** Die Werte des CO₂-Tests werden im Haupttext nicht berichtet; das Supplement habe ich nicht geprüft.
  Die Studie validiert den Test **nicht**, sie nutzt ihn nur zur Einteilung.

### 3.2 Übersichtsarbeiten

- **Zaccaro 2018 (Q2):** 15 Studien zu langsamem Atmen (< 10 Atemzüge pro Minute) bei Gesunden.
  - Langsames Atmen erhöht die HRV und die respiratorische Sinusarrhythmie (RSA).
  - Dazu kommen Änderungen im EEG (mehr Alpha-, weniger Theta-Aktivität) und eine einzige fMRT-Studie.
  - Die Autor:innen konnten wegen der Unterschiede in Methoden und Messgrößen **keine Metaanalyse** rechnen; es fehlt
    eine standardisierte Methodik.
  - Die Erklärungsmodelle (Interozeption, Mechanorezeptoren der Nase) sind ausdrücklich **Hypothesen**.
  - Box Breathing wird nicht gesondert untersucht.
- **Fincham 2023 (Q3):** Atemübungen allgemein gegenüber Kontrollen ohne Atemübung.
  - Subjektiver Stress (k = 12, n = 785): g = −0,35 [95 %-KI −0,55; −0,14].
  - Angst (k = 20): g = −0,32.
  - Depressive Symptome (k = 18): g = −0,40.
  - Die meisten Studien haben ein mittleres Verzerrungsrisiko, drei ein hohes.
  - **Keine Untergruppen nach Atemtechnik**, keine Dosis-Wirkungs-Analyse. Daraus lässt sich nicht auf Box Breathing im
    Speziellen schließen.
  - Keine berichteten anhaltenden Nebenwirkungen. Bei schneller Atemtechnik (Ravindran) gab es Hitzewallungen,
    Atemnot und Schwitzen.
- **Laborde 2022 (Q9):** Langsames willkürliches Atmen erhöht die vagal vermittelte HRV, und zwar während der Übung,
  direkt danach und nach Übungsprogrammen (223 Studien). Box Breathing ist nicht gesondert ausgewertet. Die
  Größenordnungen aus dem Volltext habe ich nicht geprüft.
- **Dujawara 2026 (Q4):** die einzige Übersicht nur zu Box Breathing; nur der Abstract war lesbar.
  - Box Breathing bringt kurzfristige Vorteile für wahrgenommenen Stress, Angst und Stimmung, aber „nicht einheitlich“.
  - Physiologisch gemischt: bei akutem Stress weniger Herzfrequenzanstieg, weniger Zustandsangst und weniger
    Speichel-Alpha-Amylase, aber keine Änderung bei HRV und Cortisol.
  - Wenige Studien, verschiedene Protokolle, kaum Langzeitdaten. Keine Metaanalyse, weil die Studien zu heterogen
    sind.
  - **Hinweis:** Der Abstract nennt erst „acht“, dann „29“ RCTs. Das ist ohne Volltext nicht auflösbar.

### 3.3 Einzelstudien speziell zu Box Breathing

- **McAllister 2026 (Q5):** RCT mit n = 66: normales Atmen, verlängerte Ausatmung oder Box 4-4-4-4 mit sichtbarem
  Zähler, jeweils kurz vor einem virtuellen Stresstest.
  - Box Breathing **und** verlängerte Ausatmung dämpften den Anstieg von Herzfrequenz, Zustandsangst und
    Alpha-Amylase im Vergleich zum normalen Atmen.
  - HRV, Cortisol und kognitive Leistung (Stroop, Kopfrechnen) blieben unverändert.
  - Kein Vorteil von Box gegenüber der verlängerten Ausatmung berichtet.
- **Kasap 2025 (Q6):** Crossover mit n = 40, Erholung nach intensivem Intervalltraining.
  - Box 4-4-4-4 führte zu einer **höheren** Herzfrequenz nach der Belastung (164,7 ± 9,4 vs. 154,8 ± 12,2 Schläge
    pro Minute bei 6 Atemzügen pro Minute; d = 0,91) und zu höherer empfundener Anstrengung.
  - **Folgerung:** Unmittelbar nach starker Belastung ist Box Breathing ungeeignet; ruhiges 6-Atemzüge-Atmen ist dort
    besser.
- **Jones 2026 (Q7):** RCT mit n = 62 nach einem Ausbelastungstest. Box Breathing und Cyclic Sighing
  beschleunigten laut Fazit die HF-HRV-Erholung gegenüber spontanem Atmen. Die einzelnen Gruppenwerte waren im
  Abstract abgeschnitten.
- **Riedl 2026 (Q8):** präregistrierte Pilotstudie mit n = 47, eine Minute Übung in akuten Stresssituationen im Alltag.
  - Box Breathing und Cyclic Sighing senkten die Zustandsangst stärker als eine passive Kontrolle.
  - Nach Box Breathing gab es weniger Hemmungsfehler, aber **längere Reaktionszeiten** nach beiden Atemübungen.
  - Klein, nur ein Pilot.

### 3.4 Konzentration und Aufmerksamkeit

Es gibt keinen Beleg für eine bessere Konzentrations- oder Aufmerksamkeitsleistung:
- In Q5 blieb die kognitive Leistung unverändert.
- In Q8 gab es weniger Hemmungsfehler, aber langsamere Reaktionen. Das ist widersprüchlich und eine Pilotstudie.

Das bestätigt die harte Regel aus CLAUDE.md: **keine** Aussage zu Fokus- oder Konzentrationsleistung.

## 4. Evidenzbewertung für BREATH-002

| Kriterium | Bewertung |
|---|---|
| Wirkung auf die eigene Funktion (subjektive Stress- und Erregungsregulation) gegenüber passiver oder fehlender Kontrolle | wenige kleine RCTs, überwiegend positiv, kurzfristig |
| gegenüber aktiver Vergleichsübung | kein gesicherter Vorteil (Q1, Q5) |
| physiologische Marker | uneinheitlich; Herzfrequenz eher, HRV und Cortisol eher nicht |
| Dauerhaftigkeit | unbekannt |
| unsere Umsetzung | nicht validiert |

**Einstufung: E1** (`e1Mechanistic`). Die Definition im Code für E2 lautet „Es gibt kontrollierte Forschung für eine
ähnliche Funktion“. Formal ist das erfüllt, aber die Studien sind klein und uneinheitlich, und im direkten Vergleich
mit aktiven Übungen fehlt ein Vorteil. E2 würde die Lage für ein Produkt, das funktional und ehrlich formulieren
will, überzeichnen. **Zur Entscheidung:** E2 wäre vertretbar, wenn man nur gegen passive Kontrollen wertet. Das ist
E2 in §11.

Zum Vergleich: BREATH-001 ist E2. Dort gibt es einen signifikanten Vorteil gegenüber der aktiven Vergleichsübung
(positiver Affekt, Atemfrequenz; Q1).

## 5. Neurophysiologie – getrennt nach Belegstärke

**A. Direkt nachgewiesen (beim Menschen, in Studien zu langsamem oder Box-Atmen):**
- Langsames, gleichmäßiges Atmen erhöht während der Übung die RSA und die vagal vermittelte HRV (Q2, Q9). **Bei Box
  Breathing selbst** sind die HRV-Befunde uneinheitlich (Q4, Q5).
- Kurz vor einem Stressor gedämpfter Anstieg von Herzfrequenz, Zustandsangst und Alpha-Amylase (Q5; eine Studie).
- Kurzfristige Abnahme von subjektivem Stress und Zustandsangst (Q1 innerhalb der Gruppe, Q4, Q8).
- Unmittelbar nach starker Belastung keine Erholungshilfe, eher das Gegenteil (Q6).

**B. Physiologisch plausibel (gut belegte Grundmechanismen, aber nicht für Box Breathing als Ursache gezeigt):**
- **Atemrhythmus:** Netzwerke im Hirnstamm erzeugen ihn, besonders der Prä-Bötzinger-Komplex für das Einatmen. Er
  wird willkürlich überlagert, wenn wir bewusst langsamer atmen (Q12).
- **CO₂ und pH:** Zentrale Chemorezeptoren (u. a. im retrotrapezoiden Nukleus) und periphere Chemorezeptoren
  (Glomus caroticum) regeln die Atmung vor allem über CO₂ und pH (Q11). Beim Atemanhalten steigt CO₂ an, und das
  erzeugt den **Atemdrang**. Das ist normal und ein Warnsignal, keine Fähigkeit, die man „überwinden“ soll.
- **RSA:** Beim Einatmen steigt die Herzfrequenz, beim Ausatmen sinkt sie. Der Effekt läuft über den Vagusnerv und
  über mechanische Kopplung (Q13). Gleich lange Ein- und Ausatmung hat ein ausgeglichenes Verhältnis. Box Breathing
  setzt **nicht** gezielt auf die Ausatmung, anders als der Seufzer.
- **Autonome Regulation:** Langsames Atmen verschiebt das Gleichgewicht zwischen Sympathikus und Parasympathikus
  (vagal) messbar während der Übung (Q2, Q9). Wie lange das nachwirkt, ist offen.

**C. Hypothesen ohne ausreichende direkte Evidenz:**
- **Interozeption:** Bewusst auf den Atem zu achten, verbessert die Wahrnehmung des eigenen Körpers und darüber die
  Emotionsregulation. Zaccaro nennt das ausdrücklich als Hypothese.
- **Rhythmische Atemführung bindet Aufmerksamkeit:** Zählen und ein fester Takt binden Aufmerksamkeit und lenken von
  Grübeln ab. Plausibel, aber nicht als Wirkweg gezeigt.
- **Hirnstamm und Wachheit:** Neuronen des Atemzentrums beeinflussen die Wachheit (Locus coeruleus). Das ist **nur
  bei Mäusen** gezeigt (Q14); eine Übertragung auf Box Breathing beim Menschen ist Spekulation.
- **Nach Huberman (Q15):** mehr CO₂-Toleranz, bessere Zwerchfellkontrolle, weniger „Überatmen“ im Ruhezustand und
  bessere Leistung beim Sport durch Box Breathing. Für keine dieser Aussagen gibt es Belege speziell für Box
  Breathing.

**Für die App gilt:** keine Aussagen über die Aktivierung einzelner Hirnareale, über Vagus- oder Nervensystem-„Resets“,
über CO₂-Toleranz oder über Konzentration.

## 6. Hubermans CO₂-Toleranztest – kritische Einordnung

| Frage | Antwort |
|---|---|
| Was misst die Ausatmungsdauer? | Wie lange jemand nach maximaler Einatmung langsam ausatmen kann. Das hängt ab von Lungenvolumen (Vitalkapazität), Kontrolle des Luftstroms (Lippen, Kehle), Atemdrang und Motivation. Eine **reine CO₂-Toleranz** ist das nicht. |
| Einflussfaktoren | Körpergröße, Geschlecht, Alter und Fitness (Lungenvolumen), Übung mit dem Test (Lerneffekt), Tageszeit, vorangehende Belastung, Nervosität, Atemweg (Nase/Mund), Haltung, wie man das „Leersein“ beurteilt, Stoppuhr-Bedienung |
| Wissenschaftliche Validierung | **Keine**, die ich finden konnte. Die einzige gefundene Arbeit (Q10, Masterarbeit, n = 41, Original nicht zugänglich) untersucht den Test als Angst-Index, nicht als CO₂-Maß. Laut Sekundärangabe sagen die Autor:innen selbst, dass es keinen validierten Test und keinen Standard für CO₂-Toleranz gibt. Zur Ausatmungsdauer fand ich keine Werte für Wiederholbarkeit und keinen Abgleich mit dem Goldstandard (hyperkapnische Atemantwort). Bei der verwandten Atemanhaltezeit ist der Zusammenhang mit der Chemosensitivität in der Literatur uneinheitlich. |
| Aussagekraft für die Phasendauer | Nicht belegt. Die Zuordnung „Ausatemzeit → Sekunden je Phase“ ist eine Faustregel. |
| Normwerte | Keine veröffentlichten. Zahlen auf kommerziellen Seiten (z. B. „die meisten 15–35 s“) haben keine Quelle. |
| Schwellenwerte (0–20 / 25–45 / 50–75 s) | Nicht abgesichert. Sie wurden in Q1 nur zur Einteilung benutzt, nicht geprüft. Zudem hat die Tabelle **Lücken** (20–25 s, 45–50 s). |

**Empfehlung: NICHT IMPLEMENTIEREN** – weder als Test noch als Einstufung.

Begründung:
- **Wäre das Ergebnis eine Zahl mit Stufe**, stünde da eine erfundene Bewertung; CLAUDE.md verbietet unvalidierte
  Formeln.
- **Schon „nur als subjektive Übung“** lädt zum Übertreffen des letzten Werts ein, also zu Wettbewerb, und belohnt
  Atemanstrengung. Das widerspricht dem Sicherheitskonzept (§7).
- **Der Nutzen** der Studie (Tempo an die Person anpassen) lässt sich ohne Test erreichen: Man wählt das Tempo selbst,
  und es gilt die Studienregel „bei Anstrengung kürzer“ (§8).

Wenn später gewünscht, wäre höchstens eine reine Wahrnehmungsübung ohne gespeicherte Zahl denkbar. Dafür braucht es
eine eigene Freigabe.

## 7. Sicherheitskonzept (drillspezifisch)

**Grundsatz:** Box Breathing enthält bewusste Atempausen. Atemdrang ist dabei ein normales Signal und kein Ziel. Jede
Atempause darf jederzeit verkürzt oder ausgelassen werden. Die Übung lässt sich jederzeit beenden.

| Situation | Verhalten der App (Text und Ablauf) |
|---|---|
| Unangenehmer Atemdrang | „Wenn der Atemdrang unangenehm wird: früher weiteratmen oder ein kürzeres Tempo wählen.“ Nie „durchhalten“. |
| Schwindel, Benommenheit | Sofort normal weiteratmen, Übung beenden, sitzen bleiben, bis es vorbei ist. |
| Kribbeln (Hände, Lippen) | Normal weiteratmen und beenden. Hinweis: Das kann durch zu tiefes oder zu schnelles Atmen entstehen. Dabei keine physiologische Diagnose geben. |
| Atemnot, Enge, Herzklopfen | Beenden, normal atmen; bei anhaltenden Beschwerden ärztlich abklären. |
| Übermäßige Atemanstrengung | Keine maximalen Atemzüge: „ruhig und nicht bis zum Maximum einatmen“. Halten ohne Pressen, Kehle und Schultern locker (kein Pressatmen). |
| Atempausen werden schlecht vertragen | Haltezeiten kürzer stellen oder auf 0 s (Custom). Die App wertet das nie ab. |
| Gefährliche Umgebung | Nicht beim Autofahren, Schwimmen, Baden, in oder am Wasser, beim Bedienen von Maschinen, im Stehen auf erhöhten Flächen. Übliche Position: sitzend oder liegend. |
| Unmittelbar nach intensiver Belastung | Nicht empfohlen, besser zuerst normal ausatmen und erholen (Q6). |
| Medizinische Abklärung | „Bei Herz-, Lungen- oder Atemwegserkrankungen, in der Schwangerschaft, bei Panikattacken in der Vorgeschichte oder wenn du unsicher bist: vorher ärztlich abklären.“ Das ist ein Hinweis, keine Diagnose. |

Produktregeln:
- **Keine Bestwerte**, keine Haltezeit-Rekorde, keine Streaks.
- **Keine automatische oder vorgeschlagene Steigerung** der Haltezeiten.
- Die Haltezeiten erscheinen im Verlauf nur als Teil der Konfiguration, nie als Leistung.
- **Obergrenzen** für die Haltezeiten in der App (§8). Es gibt keine langen Pausen, keine Pause nach Hyperventilation
  und keine Kombination mit schnellem Atmen.

Datenmodell (`SafetyMetadata`):
- Abbruchkriterien wie BREATH-001: `meaningfulDizziness`, `nausea`, `unusualNeurologicalSymptoms`,
  `worseningWellbeing`.
- `neverDuring: UnsafeContext.allCases`.
- Die übrigen Zeichen (Atemdrang, Kribbeln, Atemnot) stehen in `notes`, wie bei BREATH-001. Das gemeinsame Enum
  `SafetyStopCriterion` bleibt unverändert.

## 8. Empfohlenes Trainingsprotokoll

**Modus 1 – Classic Box:** 4 s einatmen · 4 s halten · 4 s ausatmen · 4 s halten. Ein Zyklus dauert 16 s, das sind
3,75 Atemzüge pro Minute. Ziel 3 min. Da die Übung nur nach vollen Zyklen endet, sind das **12 Zyklen = 192 s**; das
Ende liegt 12 s nach dem Ziel.

Begründung:
- 4-4-4-4 ist der übliche Standard und wurde so auch in Q5 und Q6 verwendet.
- In Q1 liegt das im unteren Tempobereich (3–4 s).
- 3 min entspricht Hubermans Empfehlung (2–3 min). Das Studienprotokoll Q1 hatte 5 min täglich; Custom erlaubt
  5 min.

**Modus 2 – Custom Box:** alle vier Phasen und die Dauer einstellbar, 1-Sekunden-Schritte.

| Wert | Bereich | Standard | Begründung |
|---|---|---|---|
| Einatmen | 3–6 s | 4 s | ab 3 s ruhig, ohne Hast; bis 6 s ohne maximales Einatmen |
| Halten nach Einatmen | **0**–6 s | 4 s | 0 erlaubt („Pause auslassen“). Höchstens 6 s: Das liegt im oberen Bereich der zweiten Studienstufe in Q1. Die Stufe 8–10 s gab es in Q1 nur nach dem Test, den wir nicht übernehmen. |
| Ausatmen | 3–8 s | 4 s | darf länger sein als das Einatmen. Länger ausatmen ist gut verträglich und ein bekanntes Prinzip (RSA). |
| Halten nach Ausatmen | **0**–6 s | 4 s | wie oben. Halten mit leerer Lunge wird oft als unangenehmer erlebt, daher nie über 6 s. |
| Trainingsdauer | 1–5 min | 3 min | 5 min ist die längste untersuchte Tagesdosis (Q1). Kurze Einheiten sind möglich. |

Ein Zyklus dauert dann 6 bis 26 s, also 2,3 bis 10 Atemzüge pro Minute. Das bleibt immer im Bereich langsamen
Atmens (höchstens 10 pro Minute, Q2), und es gibt kein schnelles Atmen.

**Darstellung:** Sind nicht alle vier Phasen gleich lang, heißt die Konfiguration „Eigener Rhythmus“ und nicht „Box“
(siehe Architektur §5).

**Häufigkeit:** Die App schreibt keine Häufigkeit vor.
- Huberman: 1–2× pro Woche.
- Q1: täglich.
- Beides ist nicht als optimale Dosis belegt, deshalb höchstens als neutrale Information.

**Ausdrücklich nicht:**
- Kein automatisch steigendes Tempo.
- Kein „Wiederholungstest nach 1–2 Wochen“.
- Keine Empfehlung, die Haltezeiten zu verlängern.

## 9. Hubermans Protokoll – Bewertung

| Schritt (Q15) | Bewertung |
|---|---|
| 1. Ausatmungstest | nicht validiert (§6) – nicht übernehmen |
| 2. Individuelle Phasendauer aus Tabelle | Faustregel, nicht abgeleitet; Tabelle mit Lücken – ersetzen durch Selbstwahl und die Regel „kürzer bei Anstrengung“ |
| 3. Box mit vier Phasen | übernehmen (Classic) |
| 4. 2–3 min | übernehmen als Classic-Ziel 3 min; 5 min (Studiendosis) über Custom |
| 5. 1–2× pro Woche | nicht untersucht; nicht vorschreiben |
| 6. Erneuter Test nach 1–2 Wochen, „Fortschritt“ längere Haltezeiten | nicht untersucht; widerspricht dem Sicherheitskonzept (keine Steigerung der Haltezeiten) – nicht übernehmen |
| Behauptete Wirkungen (Zwerchfellkontrolle, CO₂-Abatmung, weniger Überatmen, Sportleistung, weniger Angst) | für Box Breathing nicht belegt. Kurzfristig weniger Zustandsangst ist gezeigt, alles Übrige nicht. |

**Erlaubte Formulierungen in der App:**
- „Gleichmäßiges, langsames Atmen mit kurzen Pausen.“
- „Wurde in kleinen Studien als kurze Übung untersucht.“
- „Kurzfristig berichteten Teilnehmende weniger Anspannung – im Vergleich zu anderen aktiven Übungen aber ohne
  klaren Vorteil.“
- „Die Zeiten sind Designparameter.“

**Nicht erlaubt:**
- Nervensystem, Vagus, CO₂-Toleranz, Zwerchfell trainieren, Adrenalin;
- „beruhigt nachweislich“;
- Fokus, Konzentration, Leistung, Schlaf, Herzfrequenz senken;
- Angst oder Panik behandeln.
