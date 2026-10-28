import Foundation
import Testing
@testable import FocusCore

/// BREATH-002 Phase B2: DISCOVER, UNDERSTAND, mode choice and configuration, mandatory instructions – content and
/// wiring. The screens are DEBUG-only until the session exists (checked as source text; FocusUI is not a test target).
@Suite struct BoxBreathingIntroTests {
    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    private static let forbiddenClaims = ["verbessert deine konzentration", "steigert", "fokus", "nervensystem", "vagus", "aktiviert",
                                          "nachweislich", "garantiert", "heilt", "therapie", "dopamin", "cortisol", "adrenalin",
                                          "zwerchfell", "gehirn", "maximal ein", "so lange wie möglich", "durchhalten", "score"]

    // MARK: DISCOVER

    @Test func discoverExplainsWhatWhyHowAndTheLimits() {
        #expect(BoxBreathing.name == "Box Breathing" && BoxBreathingTexts.subtitle == "Atmen im Quadrat")
        #expect(BoxBreathingTexts.goal == "Bewusste Atemregulation" && BoxBreathingTexts.possibleBenefit == "Kurzfristig weniger Stress")
        // What it is, why four phases, how conscious breathing helps, holds never forced, no concentration claim.
        #expect(BoxBreathingTexts.introDescription.contains("vier Phasen") && BoxBreathingTexts.introDescription.contains("Quadrat"))
        #expect(BoxBreathingTexts.whyFourPhasesTitle == "Warum vier Phasen?" && BoxBreathingTexts.whyFourPhases.contains("Rhythmus"))
        #expect(BoxBreathingTexts.selfRegulation.contains("Selbstregulation") && BoxBreathingTexts.selfRegulation.contains("ohne klaren Vorteil"))
        #expect(BoxBreathingTexts.holdsTitle == "Atempausen nie erzwingen"
            && BoxBreathingTexts.holdsNote.contains("nur so lange, wie es angenehm ist") && BoxBreathingTexts.holdsNote.contains("verkürzen oder auslassen"))
        #expect(BoxBreathingTexts.evidenceNote == "Eine direkte Verbesserung der Konzentrationsleistung ist nicht nachgewiesen.")
        #expect(BoxBreathing.allPhases.map(BoxBreathingTexts.phaseTitle)
            == ["Ruhig einatmen", "Halten nach dem Einatmen", "Ruhig ausatmen", "Halten nach dem Ausatmen"])
    }

    @Test func discoverScreenUsesTheSharedComponentsWithoutGold() throws {
        let v = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        #expect(v.hasPrefix("#if canImport(UIKit)") && v.hasSuffix("#endif\n") && !v.hasPrefix("#if DEBUG"))  // B5.2A: in release builds
        #expect(v.contains("DrillDiscoverView(") && v.contains("subtitle: BoxBreathingTexts.subtitle") && v.contains("visual: .boxSquare"))
        for t in ["whyFourPhases", "selfRegulation", "holdsNote", "evidenceNote"] { #expect(v.contains("BoxBreathingTexts.\(t)"), "\(t)") }
        // B3: the session layout reads the shared controller; no own clock, no gold, no curve here.
        #expect(!v.contains("warmGold") && !v.contains("BreathCurveView") && !v.contains("CADisplayLink"))
        let art = try text("Sources/FocusUI/Design/NeuroLineArt.swift")
        #expect(art.contains("case boxSquare, boxInhale, boxHoldFull, boxExhale, boxHoldEmpty")
            && art.contains("NeuroLineArtCanvas(visual: visual, tint: FocusColor.accentPrimary, skippedPhases: skipped)"))
        let discover = try text("Sources/FocusUI/Design/DrillIntroComponents.swift")
        #expect(discover.contains("var subtitle: String? = nil") && discover.contains("var startUnavailableNote: String? = nil")
            && discover.contains(".disabled(startUnavailableNote != nil)") && discover.contains(".opacity(startUnavailableNote != nil ? 0.38 : 1)"))
    }

    // MARK: UNDERSTAND

    @Test func understandCoversTheSixTopicsInThreeLevels() {
        let items = BoxBreathingScience.items
        #expect(BoxBreathingScience.topics == ["Bewusste Atemsteuerung", "Atemrhythmus und Atempausen", "CO₂ und Atemregulation",
                                               "Respiratorische Sinusarrhythmie", "Autonome Regulation", "Aufmerksamkeit auf den Atemrhythmus"])
        for topic in BoxBreathingScience.topics { #expect(items.contains { $0.topic == topic }, "\(topic)") }
        for level in BreathScienceItem.Level.allCases { #expect(items.contains { $0.level == level }, "\(level)") }
        #expect(BreathScienceItem.Level.allCases.map(BoxBreathingScience.levelTitle)
            == ["Wissenschaftlich untersucht", "Physiologisch plausibel", "Nicht ausreichend belegt"])
        // What is not established stays there: concentration, CO2 tolerance, HRV / stress hormones, optimal hold.
        let open = items.filter { $0.level == .insufficient }.map(\.statement)
        #expect(open.contains("Eine Verbesserung der Konzentrationsleistung") && open.contains("Eine verbesserte CO₂-Toleranz durch Box Breathing")
            && open.contains("Eine optimale Dauer der Atempausen") && open.contains { $0.contains("Herzfrequenzvariabilität") })
        // The interoception / attention mechanism is plausible, never "studied".
        #expect(items.first { $0.topic == "Aufmerksamkeit auf den Atemrhythmus" && $0.level != .insufficient }?.level == .plausible)
        // Results of studies keep their limits (no advantage over active practices).
        #expect(items.contains { $0.level == .studied && $0.detail.contains("kein klarer Vorteil") })
        #expect(BoxBreathingScience.notMeasured.contains("Atemfrequenz") && BoxBreathingScience.notMeasured.contains("CO₂-Werte"))
    }

    @Test func understandMatchesTheScienceDocAndTheDrillSources() throws {
        let doc = try text("docs/BREATH_002_SCIENCE.md")
        for anchor in ["10.1016/j.xcrm.2022.100895", "10.1016/j.cpnec.2026.100360", "10.1007/s10484-026-09812-7", "10.1016/j.neubiorev.2022.104711",
                       "10.3389/fnhum.2018.00353", "10.1378/chest.125.2.683", "10.1016/j.neuron.2015.08.001", "10.1038/s41583-018-0003-6",
                       "10.1080/10615806.2026.2659809"] {
            #expect(doc.contains(anchor), "doc lacks \(anchor)")
            #expect(BoxBreathingScience.items.contains { $0.reference.contains(anchor) }, "science lacks \(anchor)")
        }
        #expect(BoxBreathing.drill.evidence.tier == .e1Mechanistic && doc.contains("**Einstufung: E1**"))
        let lower = BoxBreathingScience.items.flatMap { [$0.statement, $0.detail] }.joined(separator: " ").lowercased()
        for phrase in ["nachweislich", "aktiviert", "garantiert", "heilt", "dopamin", "cortisol", "vagus", "nervensystem", "steigert"] {
            #expect(!lower.contains(phrase), "forbidden: \(phrase)")
        }
        let preview = try text("Sources/FocusUI/Screens/ScienceLayerPreview.swift")
        #expect(preview.hasPrefix("#if DEBUG && canImport(UIKit)") && preview.contains("case BoxBreathing.drillId: boxBreathing")
            && preview.contains("BoxBreathingScience.items.map") && preview.contains("levelNames: names"))
    }

    // MARK: Modes and configuration

    @Test func classicShowsTheFullProtocolAndTheActualDuration() {
        let c = BoxBreathingConfiguration.classic()
        #expect(BoxBreathingTexts.protocolRows(c.pattern).map(\.value) == ["4 Sekunden", "4 Sekunden", "4 Sekunden", "4 Sekunden"])
        #expect(BoxBreathingTexts.cycleDuration(c.pattern) == "16 Sekunden")
        #expect(BoxBreathingTexts.targetDuration(c) == "3:00 min" && BoxBreathingTexts.actualDuration(c) == "3:12 min" && c.plannedCycles == 12)
        #expect(BoxBreathingTexts.endExplanation(c)
            == "Nach 12 Atemzyklen endet die Übung: 3:12 min bei 3:00 min Trainingsziel. Der letzte Zyklus wird vollständig beendet.")
        #expect(BoxBreathingTexts.configurationTitle(.classicBox(c)) == "Classic Box" && BreathTexts.timing(.classicBox(c))
            == "Einatmen 4 s · Halten 4 s · Ausatmen 4 s · Halten 4 s")
    }

    @Test func customShowsCycleAndActualTotalForEveryValue() {
        for i in BoxPattern.inhaleSeconds {
            for h in BoxPattern.holdFullSeconds {
                for e in BoxPattern.exhaleSeconds {
                    for m in BoxBreathingConfiguration.customDurationMinutes {
                        let c = BoxBreathingConfiguration.custom(inhaleSeconds: i, holdFullSeconds: h, exhaleSeconds: e, holdEmptySeconds: 6 - h,
                                                                 durationMinutes: m)
                        let cycle = Double(i + h + e + (6 - h))
                        #expect(c.pattern.cycleMs == cycle * 1000 && c.targetDurationSeconds == Double(m) * 60)
                        let total = Double(c.plannedCycles) * cycle
                        // Never shorter than the target, never a whole extra cycle.
                        #expect(total >= Double(m) * 60 && total - cycle < Double(m) * 60)
                        #expect(BoxBreathingTexts.actualDuration(c) == BreathTexts.duration(total))
                    }
                }
            }
        }
        let c = BoxBreathingConfiguration.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 2, durationMinutes: 2)
        #expect(BoxBreathingTexts.cycleDuration(c.pattern) == "12 Sekunden" && BoxBreathingTexts.actualDuration(c) == "2:00 min")
        #expect(BoxBreathingTexts.configurationTitle(.customBox(c)) == "Eigener Rhythmus")
        #expect(BoxBreathingTexts.configurationTitle(.customBox(.custom(inhaleSeconds: 5, holdFullSeconds: 5, exhaleSeconds: 5, holdEmptySeconds: 5)))
            == "Custom Box")
    }

    @Test func inputLimitsAreEnforced() {
        #expect(BoxPattern.inhaleSeconds == 3...6 && BoxPattern.holdFullSeconds == 0...6 && BoxPattern.exhaleSeconds == 3...8
            && BoxPattern.holdEmptySeconds == 0...6 && BoxBreathingConfiguration.customDurationMinutes == 1...5)
        let low = BoxBreathingConfiguration.custom(inhaleSeconds: 2, holdFullSeconds: -1, exhaleSeconds: 2, holdEmptySeconds: -1, durationMinutes: 0)
        let high = BoxBreathingConfiguration.custom(inhaleSeconds: 9, holdFullSeconds: 9, exhaleSeconds: 9, holdEmptySeconds: 9, durationMinutes: 9)
        #expect(low.pattern == BoxPattern(inhaleMs: 3000, holdFullMs: 0, exhaleMs: 3000, holdEmptyMs: 0) && low.targetDurationSeconds == 60)
        #expect(high.pattern == BoxPattern(inhaleMs: 6000, holdFullMs: 6000, exhaleMs: 8000, holdEmptyMs: 6000) && high.targetDurationSeconds == 300)
        // The UI steppers use exactly these ranges; the configuration clamps again.
        let v = try? text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        #expect(v?.contains("secondsStepper(.holdFull, $holdFull, BoxPattern.holdFullSeconds)") == true
            && v?.contains("Stepper(value: $minutes, in: BoxBreathingConfiguration.customDurationMinutes)") == true)
        // No score, no record, no automatic extension anywhere in the configuration.
        let labels = Mirror(reflecting: high).children.compactMap(\.label).map { $0.lowercased() }
        #expect(!labels.contains { $0.contains("score") || $0.contains("record") || $0.contains("progress") || $0.contains("best") })
        #expect(BoxBreathingTexts.noScoreNote.contains("verlängert sie nie von selbst"))
    }

    // MARK: Instructions

    @Test func instructionsCoverTheSixPointsWithSafetyLast() {
        let steps = BoxBreathingInstructions.steps(.classic)
        #expect(steps.map(\.title) == ["Position", "Ruhig einatmen", "Halten nach dem Einatmen", "Ruhig ausatmen", "Halten nach dem Ausatmen", "Sicher üben"])
        #expect(steps.last?.isSafety == true && steps.dropLast().allSatisfy { !$0.isSafety })
        let all = steps.flatMap(\.paragraphs).joined(separator: " ")
        // 1 position, 2 calm inhale, 3 hold only while comfortable, 4 calm exhale, 5 second hold not forced, 6 pause or stop.
        for phrase in ["bequem", "ohne Anstrengung", "nur so lange, wie es angenehm ist", "ruhig und gleichmäßig aus",
                       "Auch diese Pause wird nicht erzwungen", "jederzeit pausieren oder die Übung beenden"] {
            #expect(all.contains(phrase), "\(phrase)")
        }
        #expect(BoxBreathingTexts.safetyItems.contains { $0.contains("ärztlich abklären") }
            && BoxBreathingTexts.safetyItems.contains { $0.contains("Autofahren") && $0.contains("Wasser") })
        let lower = all.lowercased()
        for phrase in Self.forbiddenClaims { #expect(!lower.contains(phrase), "forbidden: \(phrase)") }
    }

    @Test func zeroSecondHoldsAreNotPartOfTheInstructions() {
        let noFull = BoxBreathingInstructions.steps(.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 2))
        #expect(noFull.map(\.title) == ["Position", "Ruhig einatmen", "Ruhig ausatmen", "Halten nach dem Ausatmen", "Sicher üben"])
        let none = BoxBreathingInstructions.steps(.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 0))
        #expect(none.map(\.title) == ["Position", "Ruhig einatmen", "Ruhig ausatmen", "Sicher üben"])
        #expect(!none.dropLast().flatMap(\.paragraphs).joined().contains("Atempause"))        // no hold mentioned as part of it
        #expect(BoxBreathingInstructions.phases(.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 2))
            == [.inhale, .exhale, .holdEmpty])
        // The square of these steps draws the skipped hold faint; the shown sides follow the phases.
        let v = try? text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        #expect(v?.contains(".boxSquare(highlight: i == 0 ? nil : phases[i - 1], skipped: skipped)") == true)
        #expect(BoxBreathingTexts.protocolRows(.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 2))[1].value == "entfällt")
    }

    @Test func instructionsAreMandatoryPerPattern() throws {
        let classic = BoxBreathingInstructions.instructionProtocol(.classicBox(.classic()))
        #expect(classic.drillId == BoxBreathing.drillId && classic.mode == "classic-box" && classic.drillVersion == 1)
        // Durations are not part of the texts: other seconds, same instructions (done stays done).
        let a = BoxBreathingInstructions.instructionProtocol(.customBox(.custom(inhaleSeconds: 3, holdFullSeconds: 2, exhaleSeconds: 8, holdEmptySeconds: 5)))
        let b = BoxBreathingInstructions.instructionProtocol(.customBox(.custom(inhaleSeconds: 6, holdFullSeconds: 6, exhaleSeconds: 4, holdEmptySeconds: 1)))
        #expect(a == b && a.mode == "custom-box" && a.fingerprint == classic.fingerprint && a.key != classic.key)
        // Switching a hold on or off changes the protocol: the instructions are required again.
        let noHold = BoxBreathingInstructions.instructionProtocol(.customBox(.custom(holdFullSeconds: 0)))
        let noHolds = BoxBreathingInstructions.instructionProtocol(.customBox(.custom(holdFullSeconds: 0, holdEmptySeconds: 0)))
        #expect(Set([a.key, noHold.key, noHolds.key]).count == 3)
        // Stored completion: done for one pattern, open for the next, never by skipping.
        let defaults = try #require(UserDefaults(suiteName: "box-b2-\(UUID().uuidString)"))
        let store = InstructionCompletionStore(defaults: defaults)
        #expect(!store.isCompleted(classic))
        store.markCompleted(classic)
        #expect(store.isCompleted(classic) && !store.isCompleted(a) && !store.isCompleted(noHold))
        // The screens gate with exactly this protocol; skipping is allowed only after completion.
        let v = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        #expect(v.contains("InstructionGate.store.isCompleted(BoxBreathingInstructions.instructionProtocol(c))")
            && v.contains("allowsSkip: BoxIntro.isCompleted(configuration)")
            && v.contains("onFinish: { BoxIntro.markCompleted(configuration); router.show(.boxReady(configuration)) }")
            && v.contains("router.show(classic && !done ? .boxInstructions(c) : .boxReady(c))"))
        // BREATH-001 fingerprints stay (see BreathSequenceTests): its flow is untouched.
        #expect(BreathInstructions.instructionProtocol(.quickReset).drillId == PhysiologicalSigh.drillId)
    }

    // MARK: Modes per drill, reachability, BREATH-001

    @Test func modeListsArePerDrillAndBoxIsReachable() throws {
        #expect(BreathMode.modes(forDrill: BoxBreathing.drillId) == [.classicBox, .customBox])
        #expect(BreathMode.modes(forDrill: PhysiologicalSigh.drillId) == [.quickReset, .dailyRegulation])
        let v = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        #expect(v.contains("ForEach(BreathMode.modes(forDrill: BoxBreathing.drillId)"))
        let sigh = try text("Sources/FocusUI/Breathwork/BreathworkIntroViews.swift")
        #expect(sigh.contains("ForEach(BreathMode.modes(forDrill: PhysiologicalSigh.drillId)") && !sigh.contains("BoxBreathing"))
        // B5.2A: in the catalog (Breathwork-tab card); the box routes are regular routes, outside the debug-only block.
        #expect(DrillCatalog.breathworkDrillIds.contains(BoxBreathing.drillId))
        let router = try text("Sources/FocusUI/Navigation/AppRouter.swift")
        let regular = router.components(separatedBy: "#if DEBUG && canImport(UIKit)")[0]
        let debugRoutes = router.components(separatedBy: "#if DEBUG && canImport(UIKit)")[1].components(separatedBy: "#endif")[0]
        #expect(regular.contains("case boxModeSelection") && regular.contains("case boxInstructions(BreathModeConfiguration)")
            && regular.contains("case boxReady(BreathModeConfiguration)") && !debugRoutes.contains("case box"))
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        let destinations = root.components(separatedBy: "private func destination(")[1].components(separatedBy: "#if DEBUG && canImport(UIKit)")[0]
        #expect(destinations.contains("case .neuroDrill(BoxBreathing.drillId): BoxIntroductionView()")
            && destinations.contains("case .boxReady(let configuration): BoxReadyView(configuration: configuration)")
            && destinations.components(separatedBy: "case .neuroDrill(BoxBreathing.drillId)")[0].components(separatedBy: "#if DEBUG\n").count == 1)
        // Start only after the instructions of exactly this pattern.
        #expect(v.contains("router.show(BoxIntro.isCompleted(c) ? .breathSession(c) : .boxInstructions(c))")
            && !v.contains("startUnavailableNote: BoxBreathingTexts.sessionPending"))
        // The Breathwork tab lists the catalog; the box card has its own subtitle, metadata and square symbol.
        let tab = try text("Sources/FocusUI/Breathwork/BreathworkViews.swift")
        #expect(tab.contains("ForEach(model.breathworkDrills)") && tab.contains("case BoxBreathing.drillId: BoxBreathingTexts.subtitle")
            && tab.contains("var breathworkSymbol: String { id == BoxBreathing.drillId ? \"square\" : \"wind\" }"))
    }

    @Test func breath001DetailAndHistoryTextsStayTheSame() throws {
        #expect(BreathTexts.figureNote(.quickReset) == BreathTexts.curveNote && BreathTexts.figureNote(.dailyRegulation) == BreathTexts.curveNote)
        #expect(BreathTexts.stopRule(.quickReset) == BreathTexts.safetyItems[3])
        #expect(BreathTexts.figureNote(.classicBox) == BoxBreathingTexts.figureNote && BreathTexts.stopRule(.customBox) == BoxBreathingTexts.safetyItems[3])
        let detail = try text("Sources/FocusUI/Screens/SessionDetailView.swift")
        #expect(detail.contains("taskNote = BreathTexts.figureNote(r.modeId)") && detail.contains("safetyText = BreathTexts.stopRule(r.modeId)"))
        let views = try text("Sources/FocusUI/Breathwork/BreathworkSessionViews.swift")
        #expect(views.contains("var drillId = PhysiologicalSigh.drillId") && views.contains("ForEach(BreathMode.modes(forDrill: drillId)"))
    }

    // MARK: Accessibility

    @Test func screensStayAccessible() throws {
        let v = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        // Steppers say the value in words (a 0-s hold says "entfällt"); the square has one label with the whole pattern.
        #expect(v.contains(".accessibilityValue(value.wrappedValue == 0 ? \"0 Sekunden, \\(BoxBreathingTexts.skipped)\" : \"\\(value.wrappedValue) Sekunden\")"))
        #expect(v.contains(".accessibilityValue(\"\\(minutes) Minuten\")"))
        #expect(v.contains(".accessibilityLabel(\"Atemquadrat\")") && v.contains(".accessibilityValue(BoxBreathingTexts.spokenPattern(box.pattern))"))
        #expect(v.contains(".accessibilityHint(") && v.contains(".frame(minHeight: 44)"))
        #expect(BoxBreathingTexts.spokenPattern(.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 2))
            == "Ruhig einatmen 4 Sekunden, Halten nach dem Einatmen entfällt, Ruhig ausatmen 6 Sekunden, Halten nach dem Ausatmen 2 Sekunden")
        // The static figure is decorative where the text already says everything; no animation, so Reduce Motion is met.
        let art = try text("Sources/FocusUI/Design/NeuroLineArt.swift")
        let figure = art.components(separatedBy: "struct BoxSquareFigure: View {")[1].components(separatedBy: "\n}\n")[0]
        #expect(figure.contains(".accessibilityHidden(true)") && !figure.contains("withAnimation") && !figure.contains("TimelineView"))
        // Phase rows are one element each ("Phase 1, …").
        let sigh = try text("Sources/FocusUI/Breathwork/BreathworkIntroViews.swift")
        #expect(sigh.contains(".accessibilityLabel(\"Phase \\(number), \\(title): \\(text)\")"))
    }
}
