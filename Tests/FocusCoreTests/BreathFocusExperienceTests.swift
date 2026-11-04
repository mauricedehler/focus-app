import Foundation
import Testing
@testable import FocusCore

/// BREATH-003 Interoceptive Focus – B3.3: texts (instructions, safety, lock notice, reflection), mandatory instructions
/// and their completion, the duration choice, the screen-awake rule, end signals, background, VoiceOver, Dynamic Type,
/// Reduce Motion, the breathwork classification independent of the catalog, the checked sources (retraction) and the
/// release boundary. UI behaviour is checked in the sources (the package tests run without UIKit); the timing itself is
/// covered deterministically in `BreathFocusTests`.
@Suite struct BreathFocusExperienceTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }
    private var views: String { get throws { try source("Sources/FocusUI/BreathFocus/BreathFocusViews.swift") } }
    private var controller: String { get throws { try source("Sources/FocusUI/BreathFocus/BreathFocusSessionController.swift") } }

    static func session(drillId: String, breathFocus: BreathFocusRecord? = nil, kind: SessionKind = .training) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: kind,
                              drill: DrillReference(drillId: drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: Fixtures.t0, appVersion: "t", device: Fixtures.device, timingClock: .simulated)
        s.breathFocus = breathFocus
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        try s.lifecycle.complete(at: Fixtures.t0, sessionTimeMs: 1)
        return s
    }

    // MARK: Instructions (mandatory, repeatable, stored)

    @Test func instructionStepsFollowTheSpecWithTheKeyMessageAndASafetyStep() {
        let steps = BreathFocusTexts.steps
        #expect(steps.map { $0.paragraphs[0] }.prefix(6) == [
            "Nimm eine bequeme Position ein.", "Schließe deine Augen, wenn es angenehm ist.", "Atme natürlich weiter.",
            "Richte deine Aufmerksamkeit auf die Empfindungen deiner Atmung.", "Wenn Gedanken abschweifen, erkenne es.",
            "Führe deine Aufmerksamkeit ruhig zur Atmung zurück.",
        ])
        #expect(BreathFocusTexts.keyMessage == "Abschweifen ist kein Fehler. Das Zurückkehren ist Teil des Trainings.")
        #expect(steps[5].paragraphs.contains(BreathFocusTexts.keyMessage) && BreathFocusTexts.wandering.contains(BreathFocusTexts.keyMessage))
        #expect(steps.count == 7 && steps.last?.isSafety == true && steps.last?.paragraphs == BreathFocusTexts.safetyItems)
        #expect(steps.dropLast().allSatisfy { !$0.isSafety })
    }

    @Test func firstInstructionCompletionIsStoredPerProtocolAndRequiredAgainAfterTextChanges() {
        let suite = "bf-instructions-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = InstructionCompletionStore(defaults: defaults)
        let p = BreathFocusTexts.instructionProtocol
        #expect(p.drillId == InteroceptiveFocus.drillId && p.mode == "single" && p.drillVersion == 1 && !store.isCompleted(p))
        store.markCompleted(p)
        #expect(store.isCompleted(p) && InstructionCompletionStore(defaults: defaults).isCompleted(BreathFocusTexts.instructionProtocol))
        // Changed instruction texts give a new protocol – the instructions are required again.
        let changed = InstructionProtocol(drillId: p.drillId, mode: p.mode, drillVersion: p.drillVersion,
                                          texts: BreathFocusTexts.steps.flatMap { [$0.title] + $0.paragraphs } + ["neu"])
        #expect(changed.key != p.key && !store.isCompleted(changed))
    }

    @Test func instructionsAreMandatoryBeforeTheFirstSessionAndRepeatable() throws {
        let v = try views
        // Start goes through the instructions until they were worked through; only reaching the end records completion.
        #expect(v.contains("router.show(BreathFocusIntro.isCompleted ? .breathFocusSession(c) : .breathFocusInstructions(c))"))
        #expect(v.contains("BreathFocusIntro.markCompleted()") && v.components(separatedBy: "markCompleted()").count == 3)  // def + 1 call
        #expect(!v.contains("Überspringen"))                                         // no skip in the instructions
        // Repeatable: from the introduction and from the ready screen.
        #expect(v.contains("router.show(.breathFocusInstructions(.standard))") && v.contains("instructionsRoute: .breathFocusInstructions(c)"))
        // The ready screen is rebuilt from the configuration after the instructions: duration and end signals survive.
        #expect(v.contains("router.show(.breathFocusReady(configuration))") && v.contains("_minutes = State(initialValue: configuration.durationMinutes)")
            && v.contains("_sound = State(initialValue: configuration.completionSound)") && v.contains("_haptic = State(initialValue: configuration.completionHaptic)"))
    }

    // MARK: Safety, lock notice, wording

    @Test func safetyCoversTheRequiredPointsWithoutAlarmOrTherapy() {
        let s = BreathFocusTexts.safetyItems.joined(separator: " ")
        for required in ["keine Atempausen", "Autofahren", "Schwindel", "Angst", "Unwohlsein", "unangenehmen Wahrnehmungen", "Augen jederzeit öffnen",
                         "keine Behandlung"] {
            #expect(s.contains(required), "\(required)")
        }
        #expect(BreathFocusTexts.lockNotice == "Lass dein iPhone während der Übung entsperrt. Beim Sperren oder Verlassen der App pausiert das Training automatisch.")
        #expect(BreathFocusTexts.durationNote.contains("keine wissenschaftlich belegte optimale Dauer") && BreathFocusTexts.durationNote.contains("Huberman"))
        #expect(BreathFocusTexts.evidence.contains("nicht nachgewiesen"))
    }

    @Test func noClaimsScoresOrPacingInAnyUserFacingText() {
        let all = BreathFocusTexts.allUserFacing.joined(separator: " ").lowercased()
        for forbidden in ["gehirn", "adhs", "heilt", "verdrahtet", "steigert", "aktiviert", "%", "punkte", "konzentrationswert", "therapie",
                          "einatmen", "ausatmen", "atemzyklus", "halte den atem", "tief einatmen"] {
            #expect(!all.contains(forbidden), "\(forbidden)")
        }
        #expect(BreathFocusTexts.noScoreNote.contains("keinen Fokuswert") && BreathFocusTexts.noScoreNote.contains("misst deine Aufmerksamkeit nicht"))
    }

    // MARK: Duration choice

    @Test func readyScreenOffersAllFiveDurationsWithSeventeenAsDefault() throws {
        #expect(BreathFocusConfiguration.durationMinutes.map(BreathFocusTexts.durationLabel)
            == ["5 Min", "10 Min", "13 Min", "17 Min · Standard", "20 Min"])
        #expect(BreathFocusTexts.spokenDuration(17) == "17 Minuten, Standard" && BreathFocusTexts.spokenDuration(5) == "5 Minuten")
        let v = try views
        #expect(v.contains("ForEach(BreathFocusConfiguration.durationMinutes, id: \\.self)") && v.contains("ChoiceChip(title: BreathFocusTexts.durationLabel(m), selected: minutes == m)"))
        #expect(v.contains("BreathFocusConfiguration(durationMinutes: minutes, completionSound: sound, completionHaptic: haptic)"))
        #expect(v.contains("Label(BreathFocusTexts.lockNotice") && v.contains("BreathFocusTexts.endSignalNote"))
        #expect(v.contains("router.show(.breathFocusReady(.standard))"))         // the introduction opens the 17-minute default
    }

    // MARK: Session control, background, display

    @Test func screenStaysAwakeOnlyWhileTheSessionIsActive() throws {
        var r = BreathFocusRun(configuration: .standard, userId: Fixtures.userId, appVersion: "t", device: Fixtures.device, createdAt: Fixtures.t0)
        #expect(!r.keepsScreenAwake)                                                 // idle
        try r.start(at: Fixtures.t0)
        #expect(r.keepsScreenAwake)                                                  // preparing
        _ = r.advance(toMs: 11_000, at: Fixtures.t0)
        #expect(r.state == .running && r.keepsScreenAwake)
        r.pause(atMs: 20_000, reason: .userPaused, at: Fixtures.t0)
        #expect(!r.keepsScreenAwake)
        r.resume(atMs: 30_000, at: Fixtures.t0)
        #expect(r.keepsScreenAwake)
        r.appLeftForeground(atMs: 40_000, at: Fixtures.t0)
        #expect(!r.keepsScreenAwake)
        r.cancel(atMs: 50_000, at: Fixtures.t0)
        #expect(!r.keepsScreenAwake)
        // The guard restores exactly the previous value and never touches it while not held; every path releases.
        let c = try controller
        let guardCode = try #require(c.components(separatedBy: "final class ScreenAwakeGuard {").last)
        #expect(guardCode.contains("previous = UIApplication.shared.isIdleTimerDisabled") && guardCode.contains("UIApplication.shared.isIdleTimerDisabled = previous")
            && guardCode.contains("guard previous == nil else { return }") && guardCode.contains("guard let previous else { return }"))
        #expect(c.components(separatedBy: "isIdleTimerDisabled").count == 4)          // only inside the guard (doc + 2 uses + 1 restore)
        for path in ["func pause(", "func resume(", "func scenePhaseChanged(", "private func saveFinal("] {
            let body = try #require(c.components(separatedBy: path).last?.components(separatedBy: "\n    }\n").first)
            #expect(body.contains("syncScreenAwake()"), "\(path)")
        }
        #expect(c.contains("screenAwake.release()\n            return") && c.components(separatedBy: "func viewDisappeared()").last?.contains("screenAwake.release()") == true)
    }

    @Test func backgroundPausesAndOnlyTheUserResumes() throws {
        let c = try controller
        let scene = try #require(c.components(separatedBy: "func scenePhaseChanged(").last?.components(separatedBy: "\n    }\n").first)
        #expect(scene.contains("run.appLeftForeground(atMs: now, at: .now)") && scene.contains("guard !active") && !scene.contains("resume"))
        #expect(c.components(separatedBy: "run.resume(").count == 2)                  // exactly one place: the user's resume()
        let v = try views
        #expect(v.contains(".onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }"))
        #expect(v.contains("TrainingPausedOverlay(backgrounded: c.stage == .paused(.appBackgrounded), onResume: { c.resume() }, onEnd: { c.cancel() })"))
    }

    @Test func endSignalsPlayOnceFromTheRunAndNoSecondHapticOnTheResult() throws {
        let c = try controller
        #expect(c.contains("case .endSignal(.completionGong):\n                gong.playOnce()")
            && c.contains("case .endSignal(.completionHaptic):\n                haptic.notificationOccurred(.success)"))
        #expect(c.components(separatedBy: "notificationOccurred(").count == 2 && c.components(separatedBy: "gong.playOnce()").count == 2)
        #expect(c.contains("UINotificationFeedbackGenerator()") && c.contains("if configuration.completionSound { gong.prepare() }"))
        // The completion is handled once (the run's state, not a second timer).
        #expect(c.contains("if run.state == .completed, stage != .completed {"))
        // An audio interruption is recorded (the gong may not have played); the session itself goes on.
        #expect(c.contains("AVAudioSession.interruptionNotification") && c.contains("self?.markAudioUnavailable()"))
        // The result header without the arrival haptic (it would be a second success haptic).
        let v = try views
        #expect(v.contains("ResultHeader(completed: completed,") && !v.contains("arrival: true"))
        // The gong player follows the silent switch (.ambient) – never bypassed.
        let gong = try source("Sources/FocusUI/Neuro/CompletionGongPlayer.swift")
        #expect(gong.contains("setCategory(.ambient") && !c.contains("setCategory("))
        #expect(BreathFocusTexts.endSignalNote.contains("sofern Ton und Haptik") && BreathFocusTexts.hapticNote.contains("Nicht auf jedem Gerät"))
    }

    @Test func sessionScreenHasNoBreathFigureRhythmOrScore() throws {
        let v = try views
        let layout = try #require(v.components(separatedBy: "struct BreathFocusTrainingLayout: View {").last?.components(separatedBy: "// MARK: Completion").first)
        for forbidden in ["BreathCurve", "BoxSquare", "Figure", "withAnimation", ".animation(", "repeatForever", "scaleEffect", "ProgressTrack", "score"] {
            #expect(!layout.contains(forbidden), "\(forbidden)")
        }
        #expect(layout.contains(".transaction { $0.animation = nil }") && layout.contains("RoundPauseButton(action: { controller.pause() })"))
        let c = try controller
        #expect(c.contains("CAFrameRateRange(minimum: 10, maximum: 15, preferred: 15)"))   // text only
    }

    // MARK: Reflection

    @Test func reflectionIsOptionalWithTheExactQuestionsAndASafetyNoticeForUnpleasant() throws {
        #expect(BreathFocusTexts.returnQuestion == "Wie leicht fiel es dir, deine Aufmerksamkeit zurückzuführen?")
        #expect(BreathFocusTexts.feelingQuestion == "Wie hast du dich während der Übung gefühlt?")
        #expect(BreathFocusReflection.ReturnEase.allCases.map(BreathFocusTexts.label) == ["Leicht", "Mittel", "Schwer"])
        #expect(BreathFocusReflection.Feeling.allCases.map(BreathFocusTexts.label) == ["Angenehm", "Neutral", "Unangenehm"])
        #expect(BreathFocusTexts.unpleasantNotice.contains("öffne die Augen") && BreathFocusTexts.unpleasantNotice.contains("beende die Übung"))
        let v = try views
        #expect(v.contains("if feeling == .unpleasant {") && v.contains("Label(BreathFocusTexts.unpleasantNotice"))
        // Both answers can stay empty (tap again to deselect); "Fertig" works without any answer.
        #expect(v.contains("returnEase = returnEase == a ? nil : a") && v.contains("feeling = feeling == f ? nil : f"))
        #expect(v.contains("controller.saveReflection(returnEase: returnEase, feeling: feeling)"))
        #expect(BreathFocusTexts.reflectionTitle.contains("freiwillig"))
    }

    // MARK: Accessibility

    @Test func voiceOverAnnouncesOnlyStartAndEndAndTheTimerInWholeMinutes() throws {
        let c = try controller
        #expect(c.components(separatedBy: "UIAccessibility.post(").count == 2)        // one helper
        #expect(c.components(separatedBy: "announce(BreathFocusTexts.").count == 3)   // start + end, nothing per second
        #expect(c.contains("announce(BreathFocusTexts.announcementStart)") && c.contains("announce(BreathFocusTexts.announcementEnd)"))
        #expect(BreathFocusTexts.spokenRemaining(seconds: 1020) == "Noch etwa 17 Minuten" && BreathFocusTexts.spokenRemaining(seconds: 61) == "Noch etwa 2 Minuten")
        #expect(BreathFocusTexts.spokenRemaining(seconds: 59) == "Noch weniger als eine Minute")
        let v = try views
        #expect(v.contains(".accessibilityValue(preparing ? \"Die Übungszeit beginnt gleich\"") && v.contains("BreathFocusTexts.spokenRemaining(seconds: controller.remainingSeconds)"))
        #expect(!v.contains(".updatesFrequently"))
        // Two-finger double tap (Magic Tap) pauses / continues; escape pauses.
        #expect(v.contains(".accessibilityAction(.magicTap) { controller.togglePause() }") && v.contains(".accessibilityAction(.escape) { controller.pause() }"))
        #expect(c.contains("func togglePause() { isPaused ? resume() : pause() }"))
        #expect(v.contains(".accessibilityLabel(\"Training unterbrechen\")") && v.contains(".accessibilityLabel(BreathFocusTexts.spokenDuration(m))"))
    }

    @Test func dynamicTypeAndReduceMotionAreRespected() throws {
        let v = try views
        // Text scales (focusFont), wraps, and the session scrolls with large text; only the big timer may shrink to fit.
        #expect(v.components(separatedBy: "lineLimit(1)").count == 2 && v.contains(".minimumScaleFactor(0.5).lineLimit(1)"))
        #expect(v.contains("ScrollView {\n                VStack(spacing: FocusSpacing.m) {") && v.contains(".scrollBounceBehavior(.basedOnSize)"))
        #expect(v.components(separatedBy: ".frame(minHeight: 44)").count >= 3)        // text buttons keep a 44 pt target
        // No motion anywhere: no animations; the step change has none either.
        for forbidden in ["withAnimation", "repeatForever", ".animation(.", "matchedGeometryEffect"] { #expect(!v.contains(forbidden), "\(forbidden)") }
        #expect(v.components(separatedBy: ".transaction { $0.animation = nil }").count == 3)
        #expect(v.components(separatedBy: ".steadySideways()").count == 5)            // pushed pages stay steady sideways
    }

    // MARK: Breathwork classification (independent of the catalog)

    @Test func breathFocusCountsAsBreathworkWithoutACatalogEntry() throws {
        #expect(!DrillCatalog.breathworkDrillIds.contains(InteroceptiveFocus.drillId))   // not findable yet (B3.4) …
        #expect(BreathworkActivity.domainDrillIds == DrillCatalog.breathworkDrillIds.union([InteroceptiveFocus.drillId]))
        var record = BreathFocusRecord(configuration: .standard)
        record.activeTrainingMs = 600_000
        let withRecord = try Self.session(drillId: InteroceptiveFocus.drillId, breathFocus: record)
        let idOnly = try Self.session(drillId: InteroceptiveFocus.drillId)
        let recordOnly = try Self.session(drillId: "unknown-drill", breathFocus: record)
        let neuro = try Self.session(drillId: ThumbPinkySwitch.drillId)
        // … yet classified as breathwork by domain, everywhere training is aggregated.
        for s in [withRecord, idOnly, recordOnly] {
            #expect(BreathworkActivity.isBreathwork(s) && ProgressSessionRole.of(s) == .breathwork)
        }
        #expect(!BreathworkActivity.isBreathwork(neuro) && ProgressSessionRole.of(neuro) == .neuroTraining)
        #expect(BreathworkActivity.distributionName(InteroceptiveFocus.drill) == "Breathwork · Interoceptive Focus")
        let week = CompletedWeek([withRecord, neuro], now: Fixtures.t0)
        #expect(week.breathworkSeconds == 600 && week.neuroSeconds == 0)
        // An assessment never becomes breathwork training.
        #expect(ProgressSessionRole.of(try Self.session(drillId: InteroceptiveFocus.drillId, breathFocus: record, kind: .assessment)) == .assessment)
        // BREATH-001 / BREATH-002 stay breathwork exactly as before.
        let sigh = try BreathSessionRunFixtures.completedSigh()
        #expect(BreathworkActivity.isBreathwork(sigh) && ProgressSessionRole.of(sigh) == .breathwork)
    }

    // MARK: Science and release boundary

    @Test func scienceSourcesAreCheckedTheRetractedStudyIsNeverEvidenceAndStayDebugOnly() throws {
        #if DEBUG
        let sources = BreathFocusScience.sources
        for name in ["Lutz", "Hasenkamp", "Basso", "Quek", "Zainal", "Slagter", "Colzato"] {
            #expect(sources.contains { $0.reference.contains(name) }, "\(name)")
        }
        let retracted = try #require(sources.first { $0.reference.contains("Colzato") })
        #expect(retracted.status == .retracted && retracted.reference.contains("ZURÜCKGEZOGEN") && retracted.reference.contains("10.1016/j.concog.2022.103371"))
        #expect(retracted.supports.hasPrefix("Nichts"))
        #expect(sources.filter { $0.status == .retracted }.count == 1)
        let basso = try #require(sources.first { $0.reference.contains("Basso") })
        #expect(basso.limits.contains("13 statt 17 min"))
        #endif
        let content = try source("Sources/FocusCore/Breath/BreathFocusContent.swift")
        let science = try #require(content.components(separatedBy: "// MARK: Science").last)
        #expect(science.contains("#if DEBUG\n/// The checked sources") && science.hasSuffix("#endif\n"))
        // Retracted work never appears in the drill's evidence references or in any visible text.
        #expect(!InteroceptiveFocus.drill.evidence.references.joined().contains("Colzato"))
        #expect(!BreathFocusTexts.allUserFacing.joined().contains("Colzato") && !BreathFocusTexts.allUserFacing.joined().contains("Attentional"))
    }

    @Test func screensAreReachableOnlyThroughTheirRoutesAndQCUntilB34() throws {
        let router = try source("Sources/FocusUI/Navigation/AppRouter.swift")
        let regular = router.components(separatedBy: "#if DEBUG && canImport(UIKit)")[0]
        for route in ["case breathFocusInstructions(BreathFocusConfiguration)", "case breathFocusReady(BreathFocusConfiguration)",
                      "case breathFocusSession(BreathFocusConfiguration)"] {
            #expect(regular.contains(route), "\(route)")
        }
        let root = try source("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("case .neuroDrill(InteroceptiveFocus.drillId): BreathFocusIntroductionView()")
            && root.contains("case .neuroDrillHistory(InteroceptiveFocus.drillId): BreathFocusHistoryView()"))
        #expect(root.contains(".breathFocusInstructions, .breathFocusReady, .breathFocusSession:"))   // non-UIKit list stays exhaustive
        let qc = try #require(root.components(separatedBy: "enum QCLaunch {").last)
        #expect(qc.contains("case \"bfocus\"") && qc.contains("case \"bfintro\""))
        // No card, no catalog entry, no Breathwork-page link yet.
        for path in ["Sources/FocusUI/Breathwork/BreathworkHomeView.swift", "Sources/FocusUI/Breathwork/BreathworkLibraryView.swift",
                     "Sources/FocusCore/Drills/DrillCatalog.swift", "Sources/FocusCore/Breath/BreathworkLibrary.swift"] {
            let s = try source(path)
            #expect(!s.contains("BreathFocus") && !s.contains("InteroceptiveFocus"), "\(path)")
        }
    }
}
