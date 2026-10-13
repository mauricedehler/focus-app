# MASTER PROJECT BRIEF — FOCUS / ATTENTION TRAINING APP

> Kanonische Produktvorgabe (Stand 2026-10-13). Änderungen am wissenschaftlichen Modell
> oder an der Architektur nur nach Rücksprache.

This application is a completely separate product from the "Performance App".
Do not merge the two projects, architectures, brands, features or concepts.

## 1. Product vision

A world-class focus training application that helps people regain deliberate control over their attention —
at the intersection of cognitive performance, neuroscience-informed training, neuroathletics, mental performance,
deep work, digital wellbeing, attention training, behavioral self-regulation, high performance, learning,
productivity, sport performance and longevity / cognitive health.

Problem: smartphones, endless scrolling, notifications, short-form content, constant novelty, rapid context
switching, digital interruptions, competing stimuli. People reach for their phone in every moment without stimulation.
As AI makes knowledge accessible, the ability to focus deeply, stay with difficult tasks, resist distraction,
deliberately control attention, recover quickly after interruptions and tolerate low stimulation becomes more valuable.

The mission is NOT to maximize time in the app. Internal philosophy:
**"Success is when the user closes our app and focuses on life."**
As users improve: less guidance, fewer artificial drills, more real-world focus, more autonomy, less app interaction.
The app must never become another attention-hijacking product.

## 2. Core product principle

Strongly neuroathletic / neuroscience-informed — but neuroathletics must never be marketing only.
**"BEST DRILL WINS."** For every capability: (1) is there a neuroathletic / sensory / oculomotor / auditory /
vestibular / proprioceptive drill that directly trains the target function? (2) If yes, prioritize it.
(3) If a cognitive/behavioral drill is clearly more direct, better validated, safer or more effective, use that.

Neuro classification: Neuro Core · Neuro Primer · Neuro Support · Experimental / Exploratory · No meaningful neuro drill.

## 3. Scientific principles

Do NOT implement or communicate claims such as "this drill activates the frontal lobe", "your prefrontal cortex is
underactive", "this activates your midbrain", "this resets your dopamine", "this contact point activates the pons",
"you have ADHD", "your nervous system is dysfunctional".

Attention emerges from distributed networks (prefrontal cortex, frontoparietal, dorsal/ventral attention, salience,
ACC, DMN coordination, thalamus/pulvinar, basal ganglia, LC-noradrenaline, acetylcholine, dopamine, orexin,
brainstem arousal, visual, auditory, sensorimotor). Behavioral app data does NOT allow diagnosing region dysfunction.

OK: "This drill trains visual target stability." / "Your reaction times were less stable today."
Not OK: "This drill activates your frontal cortex." / "Your brain is dysregulated."

## 4. Influences: INPUT FIRST and Z-Health

Keep: Assess → Train → Re-assess; specificity; individual response; sensory input matters; visual / vestibular /
proprioceptive systems are trainable; progressive overload; quality before quantity; re-test after interventions.
Do NOT treat proprietary claims as established science; do NOT assume contact points selectively activate deep
brain structures. Contact-point concepts are not core consumer features; sensory stimulation, if ever used, is
described functionally and experimentally.

## 5. Global focus performance model (seven abilities)

1. Activation / Arousal Control 2. Selective Attention 3. Sustained Attention 4. Inhibitory Control
5. Working Memory 6. Cognitive Flexibility / Switching 7. Focus Recovery.
They overlap neurologically but stay functionally separable for assessment, scoring, training and personalization.

## 6. Development status

First capability developed in detail: **Sustained Attention**. Build a high-quality vertical slice around it;
it becomes the template for later capabilities. Do not build the seven-skill platform at once.

## 7. Sustained attention — definition

Maintaining attention on a task, stream or goal over an extended period while keeping performance stable despite
time-on-task, monotony, fatigue, internal thoughts and external distraction.
**Sustained Attention = Duration + Performance Stability + Mental Task Binding.**
Distinctions: Selective = WHAT to attend to; Inhibitory Control = suppress competing responses; Working Memory =
hold/manipulate; Vigilance = readiness for rare/unpredictable signals; Focus Recovery = return after loss.

## 8. Functional profiles (not diagnoses)

1. Low Arousal (slow, fatigue, lapses, poor start, improves after activation)
2. Underload / Boredom (awake but under-engaged, declines in monotony, more mind wandering)
3. Overload / Fast Fatigue (starts well, deteriorates under excessive load)
4. Mind-Wandering Dominant (internal distraction, variable performance)
5. External Distractibility (good in clean conditions, worse with distractors)
6. Inhibition-Limited (notices urge but acts on it; commissions, phone-check impulses)
7. State Instability / Fast Lapse (normal performance alternating with brief large lapses; high RT variability)
Mixtures are possible.

## 9. Sustained attention assessment

Not one test, not one average. Architecture: Focus Readiness · pure sustained attention · attention stability ·
internal vs external distraction · time-on-task performance · functional profile.

Custom task **F-CPT (Focus Continuous Performance Task)** — inspired by validated CPT principles, not a copy of any
proprietary implementation. Possible structure: 60–90 s readiness · 60–90 s practice/calibration · optional short
PVT-like arousal task · 8–10 min clean sustained task · short break · 3–5 min distractor condition · short self-report.
Large baseline ≈ 18–23 min; daily check ≈ 2–4 min; full reassessment every few weeks (to be validated).

## 10. Core metrics

Store trial-level data. Measures: median RT, RT variability, CV, IQR, slow RT tail, omissions, commissions, hit rate,
false-alarm rate, d′, response bias, accuracy, speed–accuracy trade-off, time-on-task slope, lapse frequency /
severity / clustering, mind wandering, distractor cost, recovery latency. Never rely only on mean RT.

Trial fields: session_id, user_id, drill_id, drill_version, trial_id, stimulus_id, stimulus_type, target_class,
planned_stimulus_onset, actual_stimulus_onset, response_timestamp, reaction_time_ms, correct, omission, commission,
block, difficulty_level, distractor_present, distractor_type, time_since_session_start, device_model, input_method,
readiness_data, optional_thought_probe, optional_self_caught_lapse. Must enable research-quality analysis later.

## 11. Subscores

Attention Stability · Attention Endurance · Lapse Control · Internal Focus Control · Distraction Resistance ·
Response Control · Focus Recovery. **No final weighting formulas yet** — validate empirically.
Separate **Established Capacity** vs **Today's Performance** vs **Focus Readiness Today**
(one bad night must not destroy long-term capacity).

## 12. Training philosophy

Loop: REGULATE → STABILIZE → SUSTAIN → RESIST → RECOVER → TRANSFER. No hundreds of random mini-games.
Every drill has: clear target variable, primary skill, secondary skills, evidence tier, exact dosage, progression,
regression, measurement, safety criteria, transfer logic.

## 13. Sustained attention drill families

- **A. Attention Endurance:** Continuous Shapes, Continuous Numbers, Sustained Category Detection, Continuous Matching,
  Continuous Classification. Quality before duration; progress only with stable accuracy, acceptable RT stability,
  controlled time-on-task deterioration.
- **B. Vigilance:** Rare Target Detection, Random-Wait Detection, Slow Change Detection, Auditory Vigilance, Monotony
  Challenge. Variables: event density, target frequency, inter-target interval, temporal predictability, signal
  strength, monotony.
- **C. Attention Stability:** Stable Response, Precision Window, Adaptive Pacing, Stability Challenge, Lapse Recovery
  Stability. Neuro: Central Fixation Stability (Primer/Support), Fixation + Peripheral Detection (Support),
  Saccade → Lock → Stabilize (Support), Smooth Pursuit Stability (Support).
- **D. Focused Attention / Mind Wandering:** Central Fixation Focus (Neuro Primer), Breath Focus (Core), Breath
  Counting (Core), Sensory Anchor (Core/Support), proprioceptive/tactile anchor (Neuro Support), Catch & Return (Core),
  Focus → Distract → Return (Advanced Core). Process: Focus → Drift → Awareness → Return.
- **E. Visual Attention Control:** Neuro Core: Fixation + Peripheral Detection, Saccade Accuracy & Lock, Peripheral
  Awareness Field. Neuro Core/Support: Smooth Pursuit Target Control. Cognitive Core: Visual Search, Distractor
  Filtering Search. Neuro Support: Near/Far → Reacquire, VOR Gaze Stability, OPK/OKN Advanced.
  Do not assume vergence training improves attention.
- **F. Auditory Attention Control:** Neuro Core: Spatial Sound Localization, Spatial Auditory Select, Dichotic
  Attention. Core: Target Tone Stream, Cocktail Party Tracking, Auditory Distractor Filtering, Auditory Sustained
  Tracking. Neuro Support: Audio → Visual Reorientation. No invented ear-contact or brainstem drills.
- **G. Distraction Resistance:** Fixation + Salient Distractors (Neuro Primer), Peripheral Distractor Suppression
  (Neuro Core/Support), Visual / Auditory Distractor Filtering (Core), Notification Resistance Task (Core), Urge Delay /
  Response Inhibition (Core), Phone-Free Focus Challenge (Real-World Core), Distraction Recovery (Advanced Core).
- **H. Focus Recovery:** Saccade → Lock → Reacquire (Neuro Core for visual re-entry), Goal Bookmark, Controlled
  Interruption, Re-entry Choice, Recovery Stability (Core), Reading Re-entry, Deep Work Resume (Real-World Core),
  Reset Strategy Test (Neuro/State Support). Sequence: Lapse Awareness → Goal Reactivation → Task Reorientation →
  Performance Restabilization. Recovery quality matters more than raw speed.
- **I. Real-World Deep Focus:** READY → PRIME → FOCUS → REVIEW. Neuro primer 0–4 min only when useful. Tasks: Reading,
  Study, Writing, Creation, Conversation Presence, Low-Stimulation / No-Input Practice, Smartphone-Free Focus.
  Real-world focus is the eventual priority.

## 14. Deep work

Deep Work Capacity ≠ Sustained Attention. It depends on sustained/selective attention, inhibition, working memory,
recovery, motivation, expertise, task clarity, environment, readiness — a real-world performance outcome.
Dimensions: focus duration, continuity, interruptions, recovery, task progress, output quality, subjective effort.

## 15. Adaptive training engine

ASSESS → PROFILE → PRIORITIZE → PRIME → TRAIN → TRANSFER → RE-ASSESS → ADAPT.
Inputs: established capacity, functional profile, today's readiness, recent performance, drill response, neuro primer
response, user goal, context, adherence, real-world transfer, measurement confidence.
Conceptual Training Need = Weakness × Importance × Trainability × Goal Relevance × Measurement Confidence —
**not** a hard-coded final formula.

## 16. Neuro priority engine

1. Meaningful Neuro Core? → prioritize. 2. Otherwise useful Neuro Primer? → test whether it improves subsequent
training/performance. 3. Primer repeatedly shows no benefit → remove it.
Personalize; never classify people as "visual type", "vestibular type", "dopamine type". Store per-primer responses:
positive / neutral / unclear.

## 17. Daily training structure

Readiness 30–60 s · Neuro Primer 1–2 min · Primary Drill 4–6 min · optional Secondary Drill 2–4 min ·
Real-World Transfer 10–30+ min. Modes: QUICK 3–5 min · TRAIN 8–12 min · PERFORM (short primer + real focus session;
may become the most important mode).

## 18. Progression

Multidimensional difficulty: duration, stimulus rate, target frequency, stimulus similarity, distractor load, rule
complexity, cognitive load, temporal predictability, environmental realism, physical load.
Prefer **one-variable progression**. Mastery-based, not repetition-based. Adapt block-by-block, not trial-by-trial.

## 19. Capacity vs session difficulty

Long-term Capacity Level ≠ Today's Session Level (e.g. capacity 7, poor sleep → session 5).

## 20. Training levels

Stages: Foundation · Stability · Endurance · Resistance · Integration · Deep Focus — with separate sublevels per ability
(e.g. Stability 5, Endurance 4, Vigilance 3, Distraction Resistance 2, Recovery 4, Visual Control 5).
The weakest relevant ability becomes a priority.

## 21. Shift toward real life

Beginner: more neuro + cognitive drills. Advanced: more real-world performance. Deep Focus: minimal app intervention.
The app becomes smaller as the user becomes better.

## 22. Real-world transfer

Three levels: Near Transfer (similar untrained task) · Cognitive Transfer (independent attention test) ·
**Real-World Transfer** (most important). Domains: Reading (continuity + comprehension + recall), Learning (focus +
active recall + goal completion), Writing (clear next action + focus + goal completion), Deep Work (continuity +
quality + goal progress), Smartphone (intentional vs automatic use, unplanned checks, focus-block exits, phone-free
duration, urge resistance), Sport (sport-specific transfer, no generic claims).

## 23. Smartphone / digital self-control

Lower screen time ≠ success. Focus on **intentional vs automatic use**. Metrics: unplanned checks, rapid repeated
checks, focus-block exits, intentional sessions, phone-free blocks, urges, urges resisted.
Goal: use technology intentionally instead of automatically.

## 24. Re-testing and validation

Distinguish TASK vs CONSTRUCT vs REAL-WORLD improvement. Example: fixation +30 %, independent test and reading
unchanged → "Fixation performance improved", not "Attention improved by 30 %".
Use familiarization, multiple baselines, alternate forms, rolling estimates, periodic reassessment, independent
transfer tests; eventually reliable-change evaluation with real reliability data.

## 25. N-of-1 personalization

Randomized A/B across comparable sessions (e.g. A = no primer, B = fixation primer: A B B A …). Compare focus duration,
interruptions, RT variability, output, subjective effort. Keep what reliably helps this user; drop what doesn't.

## 26. Evidence tiers

E0 Experimental · E1 Mechanistic/Indirect · E2 Research Supported · E3 App Validated.
Plus individual response: positive / neutral / unclear. Evidence level controls marketing language.

## 27. Safety

Performance/training product — NOT medical diagnosis, treatment, post-concussion rehab replacement or ADHD diagnostic.
Conservative Green Zone training. Stop/regress visual or vestibular drills on meaningful dizziness, nausea, double
vision, strong headache, significant visual discomfort, unusual neurological symptoms, worsening wellbeing.
No aggressive symptom provocation. No extreme VOR protocols, rapid saccades, vestibular rotation, breath holds,
hyperventilation, nerve tensioning, stroboscopic training in V1.
Never while driving, cycling in traffic, operating machinery, or in unsafe movement environments.

## 28. UX philosophy

The app protects attention. Avoid endless feeds, excessive animation, mystery/slot-machine rewards, aggressive
notifications, guilt-based streaks, attention-hijacking gamification, unnecessary social comparison, public
leaderboards. Prefer calm, minimal, purposeful UI; clear information; feedback after sessions; little or no feedback
during focus tasks; minimal notifications. During real-world focus: **zero interaction unless necessary**
(start → phone away → work → review).

## 29. Privacy

Privacy by design. Behavioral metadata over content ("app switch happened", not what was read). Avoid access to
messages, emails, document contents. Eye tracking optional, transparent, ideally on-device. Must work without camera.

## 30. Technical direction

Native iOS first: Swift, SwiftUI, Xcode, GitHub, Claude Code / Cursor. Local-first storage. Supabase possibly later
(accounts, sync, longitudinal analytics, remote programs, research datasets, coach functionality).
Do not over-engineer backend infrastructure in the first prototype.

## 31. First development goal — FOCUS APP v0.1 — SUSTAINED ATTENTION LAB

1. App shell 2. Local user/session model 3. Readiness Check 4. Short F-CPT-style assessment
5. Central Fixation Neuro Primer 6. Stable Response core drill 7. Continuous Shapes core drill
8. Simple real-world focus session 9. Results screen 10. Trial-level local data logging.
Proves ASSESS → PRIME → TRAIN → TRANSFER → MEASURE.

## 32. v0.1 Readiness

Sleep quality, fatigue, stress/arousal, motivation, current focus feeling. Short; not a medical questionnaire.

## 33. v0.1 Central Fixation Primer

Simple visual target, ~30–60 s, goal: stable gaze / target maintenance. No frontal-cortex claims.
Later: peripheral distractors.

## 34. v0.1 Stable Response

Simple stimulus-response; goal is NOT maximum speed. Instruction: fast enough + accurate + consistent.
Slightly variable inter-stimulus intervals. Measure median RT, RT variability, CV, omissions, premature responses,
lapses, time progression.

## 35. v0.1 Continuous Shapes

Continuous visual sustained-attention task, e.g. circle = respond, triangle = do not respond. Continuous or controlled
presentation. Metrics: accuracy, median RT, RT variability, omissions, commissions, time-on-task slope, lapse rate, d′.
Not visually flashy.

## 36. v0.1 Real-world focus session

Types: Reading, Studying, Writing, Other. User selects task + planned duration (10 / 20 / 30 min). Minimal UI during.
Short review after: goal completed? how focused? unplanned interruptions? strong mind wandering? effort?

## 37. Initial results screen

No fake neuroscience. Behavioral metrics: Attention Stability, RT Consistency, Accuracy, Lapses, Focus Duration,
Interruptions. Avoid hard normative claims; compare against personal baseline. No "worse than 73 % of people"
unless validated norms exist.

## 38. Software architecture requirements

Modular and scalable; drills are not independent hard-coded screens. Reusable systems: DrillProtocol /
DrillDefinition, SessionEngine, StimulusEngine, ResponseRecorder, DifficultyConfiguration, MetricCalculator,
ReadinessModel, AssessmentSession, TrainingSession, TransferSession, TrialRecord, SessionRecord, EvidenceMetadata,
SafetyMetadata, ProgressionRules. Drill config: id, name, category, primarySkill, secondarySkills, neuroRole,
evidenceTier, duration, difficulty, stimulusParameters, progressionParameters, safetyRules.
New drills without rewriting the app.

## 39. Timing quality

Mind animation timing, display timing, touch timestamps, planned vs actual onset, frame timing, interruptions,
backgrounding, device differences. Store planned AND actual onset. Don't pretend phones have lab-grade timing;
minimize and quantify timing error.

## 40. Data-first development

Priority: 1. correct task logic 2. reliable event logging 3. clean data models 4. reproducible sessions
5. metric computation 6. safe progression 7. UX 8. visual polish.
A performance / research-capable training platform, not a casual game.

## 41. Development behavior for Claude

Do not invent neuroscience claims; do not silently change the scientific model; do not collapse all abilities into
"focus"; do not over-engineer; do not build all seven capabilities at once; no social/gamification unless requested;
no random features; preserve trial-level data; explainable algorithms; evidence-aware neuro drills; prioritize
real-world transfer; ask before major product-architecture changes.
Test question: *"Will this help the user gain more deliberate control over attention in the real world?"*

## 42. North star

Not: daily active minutes, games played, taps, streak length.
But: longer high-quality focus, fewer unnecessary interruptions, better recovery, better learning/work/performance,
more intentional smartphone behavior, more autonomy over attention, less dependence on the app.

**Train the brain. Measure behavior. Validate transfer. Return the user to real life.**
