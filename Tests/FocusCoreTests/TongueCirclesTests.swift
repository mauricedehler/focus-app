import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 08 — Zungen-Kreis. Behaviour tests of the three variants (phases, durations), the timing engine (pause,
/// resume, abort, phase changes, tones, gong), cool-down, feedback, records, recovery, history and the scientific
/// limits (nothing measured, no ARAS / concentration claims). Numbers refer to the spec test list.
@Suite struct TongueCirclesTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    static func run(_ e: inout TongueSessionEngine, from: Double = 0, until: Double, step: Double = 16.67)
        -> [(Double, TongueEngineEvent)] {
        var out: [(Double, TongueEngineEvent)] = []
        var t = from
        while t <= until { for ev in e.tick(atMs: t) { out.append((t, ev)) }; t += step }
        return out
    }

    static func phaseChanges(_ events: [(Double, TongueEngineEvent)]) -> [(Double, TonguePhaseKind)] {
        events.compactMap { if case .phaseChanged(let k) = $0.1 { ($0.0, k) } else { nil } }
    }

    // MARK: 01–05 Registration, variants, classification, safety

    @Test func drillIsRegisteredAsEighthRealWorldOnlyExperimentalDrill() throws {
        let registry = try DrillCatalog.registry()
        let d = try #require(registry.drill(id: "neuro-tongue-circles"))
        #expect(d.name == "Zungen-Kreis" && d.version == 1 && d.paradigm == .tongueCircles && d.scoring == nil)
        #expect(d.validationIssues().isEmpty && !d.paradigm.isTrialBased && TongueCircles.englishName == "Tongue Circles")
        #expect(d.category == .orofacialSensorimotor && d.evidence.tier == .e0Experimental && d.evidence.neuroRoles == [.neuroSupport])
        #expect(DrillCatalog.all.last?.id == TongueCircles.drillId && DrillCatalog.all.count == 8)
        for drill in [PreciseSaccades.drill, Convergence.drill, PeripheralAttention.drill, StroopClap.drill, VORCancellation.drill,
                      SmoothPursuit.drill, GazeStabilization.drill] {
            #expect(registry.drill(id: drill.id) == drill)
        }
    }

    @Test func threeVariantsWithTheirNamesAndDurations() {
        #expect(TongueVariant.allCases.map(\.rawValue) == ["quick-reset", "neural-warm-up", "cognitive-control"])
        #expect(TongueVariant.allCases.map(TongueTexts.variantName) == ["Quick Reset", "Neural Warm-up", "Cognitive Control"])
        #expect(TongueVariant.allCases.map(TongueHistory.title)
                == ["Zungen-Kreis – Quick Reset", "Zungen-Kreis – Neural Warm-up", "Zungen-Kreis – Cognitive Control"])
        #expect(TongueProtocol(variant: .quickReset).trainingDurationMs == 40_000)
        #expect(TongueProtocol(variant: .neuralWarmUp).trainingDurationMs == 60_000)
        #expect(TongueProtocol(variant: .cognitiveControl).trainingDurationMs == 45_000)
        for v in TongueVariant.allCases {
            let p = TongueProtocol(variant: v)
            #expect(p.version == 1 && p.preparationSeconds == 3 && p.relaxationSeconds == 10)
            // Contiguous phases from 0 to the end.
            #expect(p.phases.first?.startMs == 0)
            for (a, b) in zip(p.phases, p.phases.dropFirst()) { #expect(a.endMs == b.startMs, "\(v)") }
        }
    }

    @Test func scientificClassificationStaysWithinTheLimits() {
        let rationale = TongueCircles.drill.evidence.rationale
        #expect(rationale.contains("does not show a targeted activation of the ascending reticular activating system"))
        #expect(TongueTexts.scienceBackground.contains("Hirnstammstrukturen beteiligt"))
        #expect(TongueTexts.scienceLimit == "Ein direkter Effekt auf die allgemeine Wachheit oder Konzentrationsleistung ist nicht nachgewiesen.")
        let text = TongueTexts.allUserFacing.joined(separator: " ").lowercased()
        for banned in ["aras", "aktiviert", "schaltet den fokus", "neuronale energie", "steigert", "verbessert nachweislich",
                       "muskeltonus", "hirnnerv", "behandelt", "therapie", "heilt", "score", "garantiert"] {
            #expect(!text.contains(banned), "\(banned)")
        }
    }

    @Test func safetyAndInstructionTextsAreAsSpecified() {
        #expect(TongueTexts.steps.count == 10 && TongueTexts.steps[1] == "Schließe deine Lippen locker.")
        #expect(TongueTexts.steps[3] == "Bewege deine Zungenspitze langsam im Raum zwischen Zähnen und Lippen beziehungsweise Wangen.")
        #expect(TongueTexts.safety == ["Führe die Bewegung langsam und mit leichtem Kontakt aus.", "Presse die Zähne nicht zusammen.",
                                       "Übe keinen starken Druck auf Zähne oder Zahnfleisch aus.", "Dein Kiefer bleibt möglichst locker.",
                                       "Atme normal weiter.", "Bei Schmerzen, Krämpfen oder anderen Beschwerden beende die Übung."])
        #expect(TongueTexts.existingComplaintsNote.contains("nicht durch Schmerzen hindurch") && TongueTexts.existingComplaintsNote.contains("keine Behandlung"))
        let all = TongueTexts.allUserFacing.joined(separator: " ").lowercased()
        for banned in ["schneller", "maximal", "so weit wie möglich", "kräftig", "fest drücken", "weit öffnen"] {
            #expect(!all.contains(banned), "\(banned)")
        }
        #expect(TongueTexts.paceNote.contains("zählt keine Kreise") && TongueTexts.fixationNote.contains("nicht auf dem Bildschirm"))
    }

    // MARK: 06–11 Phases, direction changes, fixation

    @Test func phasePlansMatchTheSpec() {
        func plan(_ v: TongueVariant) -> [String] {
            TongueProtocol(variant: v).phases.map { "\($0.kind.rawValue)@\(Int($0.startMs / 1000))-\(Int($0.endMs / 1000))" }
        }
        #expect(plan(.quickReset) == ["clockwise@0-20", "counterClockwise@20-40"])
        #expect(plan(.neuralWarmUp) == ["clockwise@0-20", "counterClockwise@20-40", "fixationClockwise@40-50", "fixationCounterClockwise@50-60"])
        #expect(plan(.cognitiveControl) == ["fixationSetup@0-5", "clockwise@5-20", "counterClockwise@20-35", "relaxAndReturn@35-45"])
        #expect(TongueProtocol(variant: .quickReset).phases.compactMap(\.suggestedCircles) == [5, 5])
        #expect(TongueProtocol(variant: .neuralWarmUp).phases.compactMap(\.suggestedCircles) == [5, 5, 3, 3])
        #expect(TongueProtocol(variant: .cognitiveControl).phases.compactMap(\.suggestedCircles) == [4, 4])
        #expect(!TongueProtocol(variant: .quickReset).usesFixation && TongueProtocol(variant: .neuralWarmUp).usesFixation)
        let p = TongueProtocol(variant: .cognitiveControl)
        #expect(p.phase(atTrainingMs: 4_999).kind == .fixationSetup && p.phase(atTrainingMs: 5_000).kind == .clockwise)
        #expect(p.phase(atTrainingMs: 19_999).kind == .clockwise && p.phase(atTrainingMs: 20_000).kind == .counterClockwise)
        #expect(p.phase(atTrainingMs: 35_000).kind == .relaxAndReturn && p.phase(atTrainingMs: .nan).kind == .fixationSetup)
    }

    @Test func engineAnnouncesEachPhaseChangeOnceAtTheExactActiveTime() throws {
        for v in TongueVariant.allCases {
            let p = TongueProtocol(variant: v)
            var e = TongueSessionEngine(configuration: TongueConfiguration(variant: v))
            e.start(atMs: 0)
            let events = Self.run(&e, until: 3000 + p.trainingDurationMs + 2000)
            #expect(events.prefix(3).map(\.1) == [.preparationCountdown(3), .preparationCountdown(2), .preparationCountdown(1)], "\(v)")
            let changes = Self.phaseChanges(events)
            #expect(changes.map(\.1) == p.phases.dropFirst().map(\.kind), "\(v)")
            for (t, kind) in changes {
                let planned = try #require(p.phases.first { $0.kind == kind }).startMs + 3000
                #expect(t >= planned && t < planned + 17, "\(v) \(kind)")
            }
            let end = try #require(events.first { $0.1 == .finished }).0
            #expect(end >= 3000 + p.trainingDurationMs && end < 3000 + p.trainingDurationMs + 17, "\(v)")
            #expect(events.filter { $0.1 == .audio(.completionGong) }.count == 1 && e.audioCues == [.completionGong], "\(v)")
            #expect(e.trainingActiveMs(atMs: 999_999) == p.trainingDurationMs)
        }
    }

    // MARK: 12–18 Pause, resume, background, abort, gong

    @Test func pauseFreezesThePhaseAndResumeContinuesWithoutDrift() throws {
        var e = TongueSessionEngine(configuration: TongueConfiguration(variant: .neuralWarmUp, audio: .phaseTones))
        e.start(atMs: 0)
        var events = Self.run(&e, until: 3000 + 18_000)
        e.pause(atMs: 21_000)                                          // 18 s trained, clockwise phase
        #expect(e.frame(atMs: 21_000).stage == .paused && e.frame(atMs: 81_000).trainingMs == 18_000)
        #expect(e.frame(atMs: 81_000).phaseIndex == 0)
        #expect(Self.run(&e, from: 21_000, until: 81_000, step: 50).isEmpty)   // 60 s in the background: nothing
        e.resume(atMs: 81_000)
        events += Self.run(&e, from: 81_000, until: 150_000)
        let changes = Self.phaseChanges(events)
        #expect(abs(changes[0].0 - (3000 + 20_000 + 60_000)) < 17)       // pause excluded
        let end = try #require(events.first { $0.1 == .finished }).0
        #expect(abs(end - (3000 + 60_000 + 60_000)) < 17)
        // Phase tones: one per phase change, none during the pause.
        let tones = events.filter { $0.1 == .audio(.phaseChange) }
        #expect(tones.count == 3 && e.phaseTones == 3 && !tones.contains { $0.0 > 21_000 && $0.0 < 81_000 })
    }

    @Test func abortEndsWithoutGongAndKeepsTheTrainedTime() {
        var e = TongueSessionEngine(configuration: TongueConfiguration(variant: .quickReset))
        e.start(atMs: 0)
        _ = Self.run(&e, until: 3000 + 25_000)
        e.abort(atMs: 28_000)
        #expect(Self.run(&e, from: 28_000, until: 90_000).isEmpty && e.audioCues.isEmpty && e.isAborted)
        #expect(abs(e.trainingActiveMs(atMs: 90_000) - 25_000) < 1 && e.frame(atMs: 90_000).stage == .aborted)
    }

    @Test func silentModeHasNoPhaseTonesAndOverdueTonesAreSkipped() {
        var silent = TongueSessionEngine(configuration: TongueConfiguration(variant: .neuralWarmUp))
        silent.start(atMs: 0)
        let events = Self.run(&silent, until: 70_000)
        #expect(!events.contains { $0.1 == .audio(.phaseChange) } && Self.phaseChanges(events).count == 3)
        var tones = TongueSessionEngine(configuration: TongueConfiguration(variant: .quickReset, audio: .phaseTones))
        tones.start(atMs: 0)
        _ = Self.run(&tones, until: 3000 + 19_000)
        let late = tones.tick(atMs: 3000 + 21_000)                       // 1 s frame stall over the phase change
        #expect(late.contains(.phaseChanged(.counterClockwise)) && !late.contains(.audio(.phaseChange)))
        #expect(tones.skippedLateTones == 1 && tones.phaseTones == 0)
        // Repeated identical frames: never a second announcement.
        #expect(tones.tick(atMs: 3000 + 21_000).isEmpty && tones.tick(atMs: 3000 + 21_000).isEmpty)
    }

    // MARK: 19–20 Cool-down

    @Test func coolDownHasTwoFiveSecondPartsAndCanBeSkipped() {
        #expect(TongueCoolDownPart.at(elapsedMs: 0) == .releaseJaw && TongueCoolDownPart.at(elapsedMs: 4_999) == .releaseJaw)
        #expect(TongueCoolDownPart.at(elapsedMs: 5_000) == .breatheAndRelax && TongueCoolDownPart.at(elapsedMs: 10_000) == .breatheAndRelax)
        #expect(TongueTexts.coolDownText(.releaseJaw) == "Beende die Zungenbewegung und lass deinen Kiefer locker.")
        #expect(TongueTexts.coolDownText(.breatheAndRelax) == "Atme ruhig weiter und entspanne deine Gesichtsmuskulatur.")
        var r = TongueRecord(configuration: TongueConfiguration(variant: .quickReset))
        r.activeTrainingMs = 40_000
        r.relaxation = ConvergenceRelaxation(plannedSeconds: 10, outcome: .skipped, elapsedMs: 2_000)
        #expect(r.activeTrainingMs == 40_000 && r.relaxation?.outcome == .skipped)
    }

    // MARK: 21–22 Feedback

    @Test func feedbackIsOptionalAndTheAttentionSnapshotIsNoMeasurement() throws {
        let empty = TongueFeedback(control: nil, relaxation: nil, complaints: [], complaintsAnswered: false, attentionNow: nil,
                                   recordedAt: Fixtures.t0)
        #expect(empty.control == nil && empty.relaxation == nil && empty.attentionNow == nil && !empty.complaintsAnswered)
        let json = String(decoding: try FocusJSON.encoder().encode(empty), as: UTF8.self)
        #expect(!json.contains("\"attentionNow\" : 0") && !json.contains("\"attentionNow\":0"))
        #expect(TongueFeedback(control: nil, relaxation: nil, complaints: [], complaintsAnswered: false, attentionNow: 13,
                               recordedAt: Fixtures.t0).attentionNow == 10)
        let sore = TongueFeedback(control: .difficult, relaxation: .no, complaints: [.jawTension, .pain], complaintsAnswered: false,
                                  attentionNow: nil, recordedAt: Fixtures.t0)
        #expect(sore.reportedComplaints && sore.complaintsAnswered && sore.isSelfReport)
        #expect(TongueControlAnswer.allCases.map(TongueTexts.name) == ["Sehr kontrolliert", "Überwiegend kontrolliert", "Teilweise ungleichmäßig", "Schwierig"])
        #expect(TongueRelaxationAnswer.allCases.map(TongueTexts.name) == ["Ja", "Überwiegend", "Teilweise", "Nein"])
        #expect([TongueTexts.noComplaints] + TongueComplaint.allCases.map(TongueTexts.name)
                == ["Keine", "Kieferspannung", "Zungenkrampf", "Schmerzen", "Andere Beschwerden"])
        #expect(TongueTexts.attentionNote.contains("keine Messung") && TongueTexts.complaintNotice.contains("nicht durch Schmerzen"))
    }

    // MARK: 23–26 Persistence, recovery, history

    @Test func persistenceRoundTripsRecoveryEndsIncompleteAndOldSessionsStayReadable() throws {
        var s = tongueBlankSession()
        var r = TongueRecord(configuration: TongueConfiguration(variant: .cognitiveControl, audio: .phaseTones))
        r.activeTrainingMs = 45_000
        r.pauses = [ConvergencePause(reason: .appBackgrounded, atActiveMs: 9_000, startedAtSessionMs: 9_000, durationMs: 4_000)]
        r.lastPhaseIndex = 3
        r.audioCues = [.completionGong]
        r.feedback = TongueFeedback(control: .mostlyControlled, relaxation: .mostly, complaints: [], complaintsAnswered: true,
                                    attentionNow: 6, recordedAt: Fixtures.t0)
        s.tongueCircles = r
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s))
        #expect(back == s && TrainingActivity.activeSeconds(back) == 45)
        var json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(pursuitBlankSession())) as! [String: Any]
        json.removeValue(forKey: "tongueCircles")
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json)).tongueCircles == nil)
        var u = tongueBlankSession()
        u.tongueCircles = TongueRecord(configuration: TongueConfiguration(variant: .quickReset))
        try u.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(u, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.tongueCircles == u.tongueCircles)
    }

    @Test func historyIsSeparatedByVariantAndComparesOnlySameConfigurations() throws {
        func session(_ c: TongueConfiguration, at offset: Double) throws -> SessionRecord {
            var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                                  drill: DrillReference(drillId: TongueCircles.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                                  createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "t", device: Fixtures.device, timingClock: .simulated)
            var r = TongueRecord(configuration: c)
            r.activeTrainingMs = c.protocolConfiguration.trainingDurationMs
            s.tongueCircles = r
            try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
            try s.lifecycle.complete(at: s.createdAt, sessionTimeMs: 1)
            return s
        }
        let sessions = [try session(TongueConfiguration(variant: .quickReset), at: 10),
                        try session(TongueConfiguration(variant: .quickReset, audio: .phaseTones), at: 0),
                        try session(TongueConfiguration(variant: .neuralWarmUp), at: 20)]
        let q = TongueHistory.entries(sessions, variant: .quickReset), w = TongueHistory.entries(sessions, variant: .neuralWarmUp)
        #expect(q.count == 2 && w.count == 1 && TongueHistory.entries(sessions, variant: .cognitiveControl).isEmpty)
        #expect(TongueHistory.summary(q[0]) == "40 Sekunden · Selbstgesteuert" && TongueHistory.summary(w[0]) == "60 Sekunden · Selbstgesteuert")
        #expect(TongueHistory.differsFromLatest(q[1], in: q) && !TongueHistory.differsFromLatest(q[0], in: q))
        #expect(!q.map(\.comparabilityKey).contains(w[0].comparabilityKey))
        #expect(TongueHistory.entries([gazeBlankSession()], variant: .quickReset).isEmpty)
    }

    // MARK: 27–31 Nothing invented, missing assets

    @Test func recordsHoldNoCircleCountsOrNeuralValues() throws {
        var r = TongueRecord(configuration: TongueConfiguration(variant: .neuralWarmUp))
        r.feedback = TongueFeedback(control: .veryControlled, relaxation: .yes, complaints: [], complaintsAnswered: true, attentionNow: 7,
                                    recordedAt: Fixtures.t0)
        // All keys of the stored record (recursively): nothing that claims a measurement.
        func keys(_ v: Any) -> [String] {
            if let d = v as? [String: Any] { return d.keys.map { $0.lowercased() } + d.values.flatMap(keys) }
            if let a = v as? [Any] { return a.flatMap(keys) }
            return []
        }
        let all = keys(try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(r)))
        for word in ["count", "done", "completedcircles", "aras", "brainstem", "concentration", "alertness", "score",
                     "quality", "precision", "speed", "neural", "accuracy"] {
            #expect(!all.contains { $0.contains(word) }, "\(word)")
        }
        // The only number of circles is the suggestion in the protocol – never confirmed.
        #expect(all.contains("suggestedcircles") && !all.contains("circles"))
        #expect(TongueCircles.drill.scoring == nil && TongueHistory.summary(TongueHistory.Entry(
            id: UUID(), date: Fixtures.t0, variant: .quickReset, activeSeconds: 40, completed: true, comparabilityKey: "", feedback: nil))
            .contains("Kreis") == false)
    }

    @Test func missingAudioAndIllustrationAssetsFallBackWithoutInventedFiles() throws {
        let resources = try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent("Sources/FocusUI/Resources").path)
        #expect(!resources.contains { $0.contains("tongue") && ($0.hasSuffix(".mp3") || $0.hasSuffix(".m4a") || $0.hasSuffix(".wav") || $0.hasSuffix(".png")) })
        let controller = try source("Sources/FocusUI/Tongue/TongueSessionController.swift")
        #expect(!controller.contains("forResource") && !controller.contains("AVSpeechSynthesizer"))
        #expect(TongueTexts.noVoiceNote.contains("keine Sprachansagen"))
        // Illustration: the line-art pictogram (drawn in code) is used; a rendering can be added later without code change.
        let art = try source("Sources/FocusUI/Design/NeuroLineArt.swift")
        #expect(art.contains("case tongueCircle, tongueCircleReverse, tongueFixation") && art.contains("never passes through the teeth"))
    }

    // MARK: 35 Private data

    @Test func fixturesHoldNoPrivateData() throws {
        let tests = try source("Tests/FocusCoreTests/TongueCirclesTests.swift")
        for pattern in ["0000" + "8140", "/var/" + "mobile", "@" + "icloud", "iPhone " + "von"] { #expect(!tests.contains(pattern)) }
    }
}

/// A synthetic, empty Zungen-Kreis session (no device or user data).
func tongueBlankSession() -> SessionRecord {
    SessionRecord(id: Fixtures.sessionId, userId: Fixtures.userId, kind: .training,
                  drill: DrillReference(drillId: TongueCircles.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                  createdAt: Fixtures.t0, appVersion: "test", device: Fixtures.device, timingClock: .simulated)
}
