import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 05 — VOR-Unterdrückung. Behaviour tests with synthetic, reproducible motion signals (constant, sinusoidal,
/// turning points, jerks, standstill, gaps, different sampling rates and device orientations). Numbers refer to the
/// test list of the spec.
@Suite struct VORCancellationTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    static let display = VORDisplayConfiguration()
    static let analysis = VORAnalysisConfiguration()
    /// Device upright in portrait in front of the face: gravity along −y.
    static let upright = VORVector(0, -1, 0)

    // MARK: Synthetic signals

    /// Raw sample whose rotation is `degPerSec` about the room vertical (positive = left) for gravity `g`, plus an
    /// optional rotation component about the horizontal device x axis (nodding – must not count as vertical rotation).
    static func raw(_ t: Double, degPerSec: Double, gravity g: VORVector = upright, pitchDegPerSec: Double = 0) -> VORRawMotion {
        let len = g.length
        let up = VORVector(-g.x / len, -g.y / len, -g.z / len)
        let w = degPerSec * .pi / 180, p = pitchDegPerSec * .pi / 180
        return VORRawMotion(sensorSessionMs: t, rotationRate: VORVector(up.x * w + p, up.y * w, up.z * w), gravity: g,
                            userAcceleration: VORVector(0, 0, 0))
    }

    /// Records `signal(t)` (°/s) from `from` to `to` ms at `intervalMs` (optionally jittered) as one training segment.
    static func record(_ signal: (Double) -> Double, from: Double = 0, to: Double = 40_000, intervalMs: Double = 20,
                       jitter: [Double] = [0], gravity: VORVector = upright, skip: ClosedRange<Double>? = nil,
                       recorder: inout VORMotionRecorder) {
        let token = recorder.begin()
        var t = from, k = 0
        while t < to {
            if skip?.contains(t) != true {
                recorder.ingest(raw(t, degPerSec: signal(t), gravity: gravity), generation: token, activeTrainingMs: t)
            }
            t += intervalMs + jitter[k % jitter.count]
            k += 1
        }
        recorder.stop()
    }

    static func samples(_ signal: (Double) -> Double, intervalMs: Double = 20, jitter: [Double] = [0],
                        skip: ClosedRange<Double>? = nil, gravity: VORVector = upright) -> [VORMotionSample] {
        var r = VORMotionRecorder(configuration: display.motion)
        record(signal, intervalMs: intervalMs, jitter: jitter, gravity: gravity, skip: skip, recorder: &r)
        return r.samples
    }

    static func analyze(_ s: [VORMotionSample], activeMs: Double = 40_000, sensor: VORSensorStatus = .available) -> VORMotionMetrics {
        VORMotionAnalyzer.analyze(s, activeTrainingMs: activeMs, sensor: sensor, motion: display.motion, configuration: analysis)
    }

    /// Slow, natural turning: ±45° amplitude, 4 s period → peak ≈ 70.7 °/s; 10 periods = 20 direction changes in 40 s.
    static func sine(_ t: Double) -> Double { 45 * 2 * .pi / 4 * cos(2 * .pi * t / 4000) }

    // MARK: 1–6 Registration, modes, preparation, safety

    // 1, 2, 3
    @Test func drillIsRegisteredAsFifthWithTwoModesAndOthersUnchanged() throws {
        let registry = try DrillCatalog.registry()
        let d = try #require(registry.drill(id: "neuro-vor-cancellation"))
        #expect(d.name == "VOR-Unterdrückung" && d.version == 1 && d.category == .vestibuloOcularCoordination)
        #expect(d.paradigm == .vorCancellation && !d.paradigm.isTrialBased && d.scoring == nil && d.validationIssues().isEmpty)
        #expect(d.safety.loadedModalities.contains(.vestibular))
        #expect(Array(DrillCatalog.all.map(\.id).prefix(5)) == [PreciseSaccades.drillId, Convergence.drillId, PeripheralAttention.drillId,
                                                               StroopClap.drillId, VORCancellation.drillId])
        #expect(VORMode.allCases.map(\.rawValue) == ["display", "real-world"])
        #expect(registry.drill(id: PreciseSaccades.drillId) == PreciseSaccades.drill && registry.drill(id: Convergence.drillId) == Convergence.drill)
        #expect(registry.drill(id: PeripheralAttention.drillId) == PeripheralAttention.drill && registry.drill(id: StroopClap.drillId) == StroopClap.drill)
        #expect(StroopRealWorldConfiguration().stimulusIntervalMs == 1400 && StroopDisplayConfiguration().interTrialIntervalMs == 200)
        #expect(PeripheralDisplayConfiguration().hitboxPoints == 48 && ConvergenceConfiguration().trainingDurationSeconds == 30)
    }

    // 4, 5, 6
    @Test func preparationAndSafetyTextsAreAsSpecified() {
        #expect(VORTexts.displayDescription == "Fixiere einen Punkt auf dem Smartphone, während du Kopf, Oberkörper und Gerät langsam gemeinsam bewegst.")
        #expect(VORTexts.realWorldDescription == "Fixiere deinen Daumen und bewege Kopf, Oberkörper und Hände langsam gemeinsam.")
        #expect(VORTexts.displaySteps.count == 7 && VORTexts.displaySteps[0] == "Setze dich stabil hin und stelle beide Füße auf den Boden.")
        #expect(VORTexts.displaySteps[6] == "Bei Schwindel oder Übelkeit sofort anhalten.")
        #expect(VORTexts.notSwinging == "Das Ziel ist nicht, das Smartphone unabhängig vom Kopf hin- und herzuschwenken.")
        #expect(VORTexts.realWorldSteps.count == 8 && VORTexts.realWorldSteps[2] == "Fixiere einen Daumennagel.")
        #expect(VORTexts.safety.count == 6 && VORTexts.safety[0] == "Setze dich stabil hin.")
        #expect(VORTexts.safety[4] == "Halte sofort an, wenn Schwindel, Übelkeit oder andere Beschwerden auftreten.")
        #expect(VORTexts.safetyItems.last == NeuroSafety.urgent)
        // No forced amplitude or speed, no push to stand or walk, no absolute safety claims.
        let all = VORTexts.allUserFacing.joined(separator: " ").lowercased()
        for banned in ["45 grad", "45°", "20–30", "grad pro sekunde", "schneller", "im stehen", "beim gehen", "völlig sicher",
                       "garantiert", "kleinhirn", "amygdala", "score", "diagnose stellt"] {
            #expect(!all.contains(banned), "\(banned)")
        }
    }

    // MARK: 7–15 Timing, target, no pacing

    // 7, 8, 48, 49, 50
    @Test func threeSecondPreparationFortySecondTrainingAndOneGong() {
        var e = VORSessionEngine(configuration: .display(Self.display))
        e.start(atMs: 0)
        var events: [(Double, VOREngineEvent)] = []
        var t = 0.0
        while t <= 45_000 { for ev in e.tick(atMs: t) { events.append((t, ev)) }; t += 16 }
        #expect(events.prefix(3).map(\.1) == [.preparationCountdown(3), .preparationCountdown(2), .preparationCountdown(1)])
        #expect(events.first { $0.1 == .trainingStarted }!.0 >= 3000 && events.first { $0.1 == .trainingStarted }!.0 < 3016)
        let end = events.first { $0.1 == .finished }!.0
        #expect(end >= 43_000 && end < 43_016)
        #expect(events.filter { $0.1 == .audio(.completionGong) }.count == 1 && e.audioCues == [.completionGong])
        #expect(e.trainingActiveMs(atMs: 60_000) == 40_000 && e.tick(atMs: 70_000).isEmpty)
        // Abort: no gong.
        var a = VORSessionEngine(configuration: .realWorld(.init()))
        a.start(atMs: 0)
        _ = a.tick(atMs: 10_000)
        a.abort(atMs: 12_000)
        #expect(a.isAborted && a.audioCues.isEmpty && a.tick(atMs: 60_000).isEmpty)
        #expect(VORRealWorldConfiguration().trainingDurationSeconds == 40 && VORRealWorldConfiguration().preparationSeconds == 3)
    }

    // 9, 10, 11, 12
    @Test func fixationTargetIsStaticCentredGreenAndTwentyFourPoints() throws {
        #expect(Self.display.targetDiameterPoints == 24 && Self.display.targetColorHex == "#77DD77")
        for (w, h) in [(393.0, 760.0), (375, 667), (430, 840)] {
            let c = VORFixationLayout.center(width: w, height: h)
            #expect(c.x == w / 2 && c.y == h / 2)
        }
        let views = try source("Sources/FocusUI/VOR/VORViews.swift")
        let dot = try #require(views.components(separatedBy: "struct VORFixationDot").last?.components(separatedBy: "struct VORSessionView").first)
        #expect(dot.contains(".position(x: c.x, y: c.y)") && dot.contains("$0.animation = nil"))
        for banned in ["withAnimation", "rotationRate", "attitude", "offset(", "repeatForever", "TimelineView"] {
            #expect(!dot.contains(banned), "\(banned)")
        }
    }

    // 13, 14, 15, 22 (audio)
    @Test func noPacingSoundsNoStereoNoMetronome() throws {
        for f in ["Sources/FocusUI/VOR/VORSessionController.swift", "Sources/FocusUI/VOR/VORViews.swift",
                  "Sources/FocusUI/VOR/VORIntroViews.swift", "Sources/FocusCore/Neuro/VORCancellation.swift"] {
            let s = try source(f)
            for api in ["AVAudioEngine", "AVAudioPlayerNode", ".pan", "AVSpeechSynthesizer", "UIImpactFeedbackGenerator",
                        "CHHapticEngine", "Timer.scheduledTimer", "AVAudioRecorder", "AVCaptureDevice"] {
                #expect(!s.contains(api), "\(f): \(api)")
            }
        }
        let c = try source("Sources/FocusUI/VOR/VORSessionController.swift")
        #expect(c.contains("CompletionGongPlayer()") && c.components(separatedBy: "gong.playOnce()").count == 2)
    }

    // MARK: 16–24 Sensor handling, isolation, timestamps

    // 16, 17, 18, 19, 60
    @Test func sensorAvailabilityStartStopAndFallbackWithoutFakeData() throws {
        let c = try source("Sources/FocusUI/VOR/VORSessionController.swift")
        #expect(c.contains("manager.isDeviceMotionAvailable") && c.contains("startDeviceMotionUpdates(using: .xArbitraryZVertical"))
        #expect(c.contains("stopDeviceMotionUpdates()") && c.contains("markSensorFailed("))
        // Without a sensor: no samples, metrics "unavailable", no values – the exercise itself still runs.
        let none = Self.analyze([], sensor: .unavailable)
        #expect(none.quality == .unavailable && none.meanAbsoluteDegPerSec == nil && none.peakAbsoluteDegPerSec == nil)
        let record = VORCancellationRecord(configuration: .display(Self.display), sensor: .unavailable)
        #expect(record.motion?.sensor == .unavailable && record.motion?.samples.isEmpty == true)
        var e = VORSessionEngine(configuration: .display(Self.display))
        e.start(atMs: 0)
        var t = 0.0
        while !e.isFinished { _ = e.tick(atMs: t); t += 16 }
        #expect(e.trainingActiveMs(atMs: t) == 40_000)
        // A failed sensor gives no values either.
        let failed = Self.analyze(Self.samples(Self.sine), sensor: .failed)
        #expect(failed.quality == .unavailable && failed.meanAbsoluteDegPerSec == nil)
        // No simulator dummy values anywhere.
        #expect(!c.contains("random") && !c.contains("simulated"))
    }

    // 20, 45
    @Test func samplesOfAnotherRecordingOrSessionAreRejected() {
        var r = VORMotionRecorder(configuration: Self.display.motion)
        let first = r.begin()
        #expect(r.ingest(Self.raw(0, degPerSec: 10), generation: first, activeTrainingMs: 0) == nil)
        r.stop()
        let second = r.begin()
        // Late callback of the stopped recording (e.g. before a pause): rejected.
        #expect(r.ingest(Self.raw(20, degPerSec: 10), generation: first, activeTrainingMs: 20) == .notRecording)
        #expect(r.ingest(Self.raw(40, degPerSec: 10), generation: second, activeTrainingMs: 40) == nil)
        // A new session has its own recorder; nothing carries over.
        let other = VORMotionRecorder(configuration: Self.display.motion)
        #expect(other.samples.isEmpty && r.samples.count == 2)
        // After the end (stop) nothing is processed any more.
        r.stop()
        #expect(r.ingest(Self.raw(60, degPerSec: 10), generation: second, activeTrainingMs: 60) == .notRecording)
        #expect(r.samples.count == 2 && r.rejected[.notRecording] == 2)
    }

    // 21, 22, 23, 24
    @Test func timestampsAreMonotonicAndInvalidValuesRejected() {
        var r = VORMotionRecorder(configuration: Self.display.motion)
        let g = r.begin()
        #expect(r.ingest(Self.raw(100, degPerSec: 10), generation: g, activeTrainingMs: 100) == nil)
        #expect(r.ingest(Self.raw(100, degPerSec: 10), generation: g, activeTrainingMs: 100) == .nonMonotonicTimestamp)
        #expect(r.ingest(Self.raw(80, degPerSec: 10), generation: g, activeTrainingMs: 80) == .nonMonotonicTimestamp)
        #expect(r.ingest(Self.raw(.nan, degPerSec: 10), generation: g, activeTrainingMs: 120) == .invalidValues)
        #expect(r.ingest(Self.raw(140, degPerSec: .infinity), generation: g, activeTrainingMs: 140) == .invalidValues)
        let zeroGravity = VORRawMotion(sensorSessionMs: 160, rotationRate: VORVector(0, 1, 0), gravity: VORVector(0, 0, 0),
                                       userAcceleration: VORVector(0, 0, 0))
        #expect(r.ingest(zeroGravity, generation: g, activeTrainingMs: 160) == .invalidValues)
        #expect(r.ingest(Self.raw(180, degPerSec: 10), generation: g, activeTrainingMs: nil) == .notRecording)   // outside training
        #expect(r.ingest(Self.raw(200, degPerSec: 10), generation: g, activeTrainingMs: 200) == nil)
        #expect(r.samples.map(\.sensorSessionMs) == [100, 200] && r.rejectedCount == 6)
        // Gaps are detected (samples 10 000…10 580 missing: 9 980 → 10 600 = 620 ms) and counted once.
        let gap = Self.analyze(Self.samples(Self.sine, skip: 10_000...10_590))
        #expect(gap.gapCount == 1 && abs(gap.longestGapMs - 620) < 0.001)
        #expect(gap.events.filter { $0.kind == .sensorGap }.count == 1)
        // Storage is capped.
        var capped = VORMotionRecorder(configuration: VORMotionConfiguration(maxStoredSamples: 10))
        Self.record({ _ in 20 }, to: 1000, recorder: &capped)
        #expect(capped.samples.count == 10 && capped.rejected[.capacity] == 40)
    }

    // MARK: 25–29 Coordinate system

    // 25, 26, 27, 28, 29
    @Test func gravityProjectionGivesTheRoomVerticalForAnyDeviceOrientation() {
        let orientations: [(String, VORVector)] = [("upright", VORVector(0, -1, 0)), ("flat", VORVector(0, 0, -1)),
                                                     ("landscape", VORVector(-1, 0, 0)), ("tilted 40°", VORVector(0, -0.766, -0.643)),
                                                     ("upside down", VORVector(0, 1, 0))]
        for (name, g) in orientations {
            let left = Self.raw(0, degPerSec: 30, gravity: g)
            let right = Self.raw(0, degPerSec: -30, gravity: g)
            let l = VORMotionMath.degrees(VORMotionMath.verticalAngularVelocity(rotationRate: left.rotationRate, gravity: g)!)
            let r = VORMotionMath.degrees(VORMotionMath.verticalAngularVelocity(rotationRate: right.rotationRate, gravity: g)!)
            #expect(abs(l - 30) < 1e-9 && abs(r + 30) < 1e-9, "\(name)")          // left positive, right negative
        }
        // Upright portrait: turning left = rotation about +y; rotationRate.z alone would read 0.
        let w = VORVector(0, 0.5, 0)
        #expect(abs(VORMotionMath.verticalAngularVelocity(rotationRate: w, gravity: Self.upright)! - 0.5) < 1e-12 && w.z == 0)
        // Nodding (about the horizontal x axis) is not vertical rotation.
        let nod = Self.raw(0, degPerSec: 0, pitchDegPerSec: 40)
        #expect(abs(VORMotionMath.verticalAngularVelocity(rotationRate: nod.rotationRate, gravity: Self.upright)!) < 1e-12)
        // Non-unit gravity (shaking) is normalised; too short or invalid vectors are rejected.
        #expect(abs(VORMotionMath.verticalAngularVelocity(rotationRate: w, gravity: VORVector(0, -1.3, 0))! - 0.5) < 1e-12)
        #expect(VORMotionMath.verticalAngularVelocity(rotationRate: w, gravity: VORVector(0, -0.05, 0)) == nil)
        #expect(VORMotionMath.verticalAngularVelocity(rotationRate: VORVector(.nan, 0, 0), gravity: Self.upright) == nil)
        // Sign change of a sine is reflected in the stored samples.
        let s = Self.samples(Self.sine)
        #expect(s.contains { $0.verticalDegPerSec > 60 } && s.contains { $0.verticalDegPerSec < -60 })
    }

    // MARK: 30–36 Events and filter

    // 30, 31, 32, 33
    @Test func directionChangesUseHysteresisAndAreCountedOnce() {
        // Natural sine turning: 10 periods → 20 changes (the first established direction is not a change).
        let sine = Self.analyze(Self.samples(Self.sine))
        #expect(sine.directionChanges == 19 || sine.directionChanges == 20)
        // Jitter around zero (±5 °/s, below the 8 °/s threshold) is never a change.
        let jitter = Self.analyze(Self.samples { t in 5 * sin(t / 30) })
        #expect(jitter.directionChanges == 0)
        // Brief spikes to the other side (< 150 ms) do not count; the turn is counted once.
        let spiky = Self.analyze(Self.samples { t in
            if t < 10_000 { return 30 }
            if (10_000..<10_100).contains(t) { return -30 }
            if t < 20_000 { return 30 }
            return -30
        })
        #expect(spiky.directionChanges == 1)
        // Slow turning point with a 2 s standstill: one change, no error, no abrupt event.
        let pause = Self.analyze(Self.samples { t in t < 15_000 ? 20 : (t < 17_000 ? 0 : -20) })
        #expect(pause.directionChanges == 1 && pause.abruptEvents == 0 && pause.quality == .reliable)
        // Very slow, steady movement is fine too.
        let slow = Self.analyze(Self.samples { t in 10 * cos(2 * .pi * t / 8000) })
        #expect(slow.quality == .reliable && slow.abruptEvents == 0)
    }

    // 34
    @Test func abruptChangesAreDetectedAndCountedOncePerJerk() {
        // Smooth sine: no abrupt change.
        #expect(Self.analyze(Self.samples(Self.sine)).abruptEvents == 0)
        // Three short jerks (0 → 150 °/s within one sample), far apart.
        let jerky = Self.analyze(Self.samples { t in
            for j in [8_000.0, 18_000, 28_000] where (j..<(j + 200)).contains(t) { return 150 }
            return 0
        })
        #expect(jerky.abruptEvents == 3 || jerky.abruptEvents == 6)   // onset and stop of each jerk may both count
        #expect(jerky.events.filter { $0.kind == .abruptChange }.allSatisfy { $0.value >= VORAnalysisConfiguration().abruptAccelerationDegPerSec2 })
    }

    // 35, 36
    @Test func filterIsTimeConstantBasedAndReproducible() {
        let s = Self.samples(Self.sine, jitter: [0, 7, -5, 13, -9])
        #expect(VORMotionAnalyzer.filtered(s, configuration: Self.analysis) == VORMotionAnalyzer.filtered(s, configuration: Self.analysis))
        #expect(Self.analyze(s) == Self.analyze(s))
        // Step response: after one time constant ≈ 63 % regardless of the sampling interval.
        for interval in [10.0, 20, 33] {
            let step = Self.samples({ t in t < 1000 ? 0 : 100 }, intervalMs: interval)
            let f = VORMotionAnalyzer.filtered(step, configuration: Self.analysis)
            let i = step.firstIndex { $0.sensorSessionMs >= 1100 }!
            #expect(f[i] > 50 && f[i] < 75, "\(interval) ms: \(f[i])")
        }
        // Irregular intervals and different rates give comparable speeds.
        let regular = Self.analyze(Self.samples(Self.sine)).meanAbsoluteDegPerSec!
        let irregular = Self.analyze(s).meanAbsoluteDegPerSec!
        let sixty = Self.analyze(Self.samples(Self.sine, intervalMs: 1000.0 / 60)).meanAbsoluteDegPerSec!
        #expect(abs(regular - irregular) < 2 && abs(regular - sixty) < 2)
        // Mean of |sine| with peak 70.7 °/s is ≈ 45 °/s (2/π · peak), slightly reduced by the low-pass.
        #expect(regular > 40 && regular < 46)
    }

    // MARK: 37–41 Coverage, quality, no scores

    // 37, 38
    @Test func coverageAndInsufficientDataQuality() {
        let full = Self.analyze(Self.samples(Self.sine))
        #expect(full.validSamples == 2000 && full.expectedSamples == 2000 && full.coverage == 1 && full.quality == .reliable)
        #expect(abs((full.observedRateHz ?? 0) - 50) < 0.01)
        // Half the samples missing (e.g. 25 Hz delivered): coverage 0.5 → insufficient, no values shown.
        let sparse = Self.analyze(Self.samples(Self.sine, intervalMs: 40))
        #expect(sparse.coverage == 0.5 && sparse.quality == .insufficient && sparse.meanAbsoluteDegPerSec == nil)
        // One 2 s interruption → insufficient (longest gap above 1 s).
        let gap = Self.analyze(Self.samples(Self.sine, skip: 20_000...21_990))
        #expect(gap.quality == .insufficient && gap.peakAbsoluteDegPerSec == nil && gap.longestGapMs > 1000)
    }

    // 39, 40, 41
    @Test func noFakeMetricsAndNoNeuralOrVORScores() throws {
        // Standstill with a sensor: real zeros are real measurements (reliable), not invented values.
        let still = Self.analyze(Self.samples { _ in 0 })
        #expect(still.quality == .reliable && still.meanAbsoluteDegPerSec == 0 && still.directionChanges == 0)
        let labels = Mirror(reflecting: still).children.compactMap(\.label).joined(separator: " ").lowercased()
        for banned in ["score", "index", "neural", "suppression", "stability", "inhibition", "focus", "cerebell", "vestibularperformance"] {
            #expect(!labels.contains(banned), "\(banned)")
        }
        let views = try source("Sources/FocusUI/VOR/VORViews.swift").lowercased()
        for banned in ["suppression score", "neural stability", "vestibular performance", "inhibition index", "focus score", "cerebellum"] {
            #expect(!views.contains(banned), "\(banned)")
        }
        #expect(VORTexts.motionOnly == "Diese Werte beschreiben nur die Bewegung deines Smartphones. Augenbewegungen und die tatsächliche VOR-Unterdrückung werden nicht gemessen.")
        #expect(VORTexts.insufficientData == "Für diese Session liegen nicht genügend verlässliche Bewegungsdaten vor.")
    }

    // MARK: 42–47 Pause, resume, lifecycle

    // 42, 43, 44, 46
    @Test func pausesAreSeparateSegmentsAndNeverCountAsMovement() {
        var r = VORMotionRecorder(configuration: Self.display.motion)
        // 0–10 s recorded, pause (stop) for 5 s of wall time, resume: new segment from active 10 s on.
        Self.record({ _ in 30 }, from: 0, to: 10_000, recorder: &r)
        #expect(r.ingest(Self.raw(12_000, degPerSec: 30), generation: r.generation, activeTrainingMs: nil) == .notRecording)
        let token = r.begin()
        var t = 15_000.0
        while t < 45_000 {
            r.ingest(Self.raw(t, degPerSec: -30), generation: token, activeTrainingMs: t - 5000)
            t += 20
        }
        let s = r.samples
        #expect(Set(s.map(\.segment)) == [0, 1] && s.count == 2000)
        #expect(s.allSatisfy { $0.activeTrainingMs < 40_000 })
        // The 5 s pause is not a sensor gap and is not counted as recorded time.
        let m = Self.analyze(s)
        #expect(m.gapCount == 0 && m.quality == .reliable && m.coverage == 1)
        // Direction is not carried across the pause as a change at the pause boundary only when it happens after it.
        #expect(m.directionChanges == 1)
        // Engine: active time frozen during the pause.
        var e = VORSessionEngine(configuration: .display(Self.display))
        e.start(atMs: 0)
        _ = e.tick(atMs: 8_000)
        e.pause(atMs: 8_000)
        #expect(!e.isTraining && e.tick(atMs: 20_000).isEmpty)
        e.resume(atMs: 20_000)
        #expect(e.trainingActiveMs(atMs: 21_000) == 6_000)
    }

    // 47
    @Test func appLifecyclePausesOnBackgroundAndStopsMotion() throws {
        let c = try source("Sources/FocusUI/VOR/VORSessionController.swift")
        #expect(c.contains("case .running where !isActive: pause(reason: .appBackgrounded)"))
        let pause = try #require(c.range(of: "func pause(reason:")), resume = try #require(c.range(of: "func resume()"))
        #expect(c[pause.upperBound..<resume.lowerBound].contains("stopMotion()"))
        #expect(c.contains("func viewDisappeared()") && c.contains("if engine.isTraining { startMotion() }"))
    }

    // MARK: 51–58 Cool-down, feedback, persistence, history

    // 51, 52
    @Test func optionalTenSecondCoolDown() throws {
        #expect(Self.display.relaxationSeconds == 10 && VORRealWorldConfiguration().relaxationSeconds == 10)
        #expect(VORTexts.coolDownTitle == "Zur Ruhe kommen" && VORTexts.coolDownText.contains("Richte deinen Blick auf einen festen Punkt im Raum."))
        #expect(!VORTexts.coolDownText.lowercased().contains("schließe") && !VORTexts.coolDownText.lowercased().contains("palming"))
        let v = try source("Sources/FocusUI/VOR/VORViews.swift")
        #expect(v.contains("Button(\"Überspringen\") { controller.skipRelaxation() }"))
        let c = try source("Sources/FocusUI/VOR/VORSessionController.swift")
        let finish = try #require(c.range(of: "saveFinal(at: now)\n                startRelaxation(atMs: now)"))
        #expect(!finish.isEmpty)    // active time is fixed before the cool-down starts
    }

    // 53
    @Test func feedbackIsASelfReportWithComplaints() throws {
        #expect(VORGazeAnswer.allCases.count == 4 && VORTolerance.allCases.count == 4)
        #expect(VORTexts.gazeQuestion == "Wie gut konntest du den Blick auf dem Ziel halten?")
        #expect(VORTexts.toleranceQuestion == "Wie hast du die Bewegung vertragen?")
        #expect(VORTolerance.allCases.map(VORTexts.name) == ["Leicht unangenehm", "Schwindel", "Übelkeit", "Andere Beschwerden"])
        let f = VORFeedback(gaze: .partly, complaints: [.dizziness], toleranceAnswered: true, recordedAt: Fixtures.t0)
        let back = try FocusJSON.decoder().decode(VORFeedback.self, from: FocusJSON.encoder().encode(f))
        #expect(back == f && back.isSelfReport && back.reportedComplaints)
        #expect(VORTexts.complaintNotice.contains("medizinisch beziehungsweise therapeutisch abgeklärt"))
    }

    // 54, 55, 62
    @Test func sessionDataRoundTripsAndOldSessionsStayReadable() throws {
        var s = vorBlankSession()
        var rec = VORCancellationRecord(configuration: .display(Self.display), sensor: .available)
        rec.motion?.samples = Self.samples(Self.sine)
        rec.activeTrainingMs = 40_000
        let recMetrics = rec.recomputedMetrics()
        rec.motion?.metrics = recMetrics
        rec.feedback = VORFeedback(gaze: .good, complaints: [], toleranceAnswered: true, recordedAt: Fixtures.t0)
        s.vorCancellation = rec
        let data = try FocusJSON.encoder().encode(s)
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: data)
        // Compact sample encoding: values round to 4 decimals (vertical 5), so compare after one round trip.
        let again = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(back))
        #expect(again == back && back.vorCancellation?.motion?.samples.count == 2000)
        #expect(back.vorCancellation?.recomputedMetrics()?.directionChanges == rec.motion?.metrics?.directionChanges)
        // Bounded size: ≈ 2 000 samples stay well below 1 MB.
        #expect(data.count < 1_000_000)
        // A session from before Neurodrill 05 (no key) decodes unchanged.
        var json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(vorBlankSession())) as! [String: Any]
        json.removeValue(forKey: "vorCancellation")
        let old = try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(old.vorCancellation == nil)
        // Real world: no measured rotation, no motion block.
        let real = VORCancellationRecord(configuration: .realWorld(.init()))
        #expect(real.motion == nil && real.recomputedMetrics() == nil)
    }

    // 56, 57
    @Test func autosaveCheckpointsAndRecovery() throws {
        let c = try source("Sources/FocusUI/VOR/VORSessionController.swift")
        #expect(c.contains("static let checkpointIntervalMs = 10_000.0") && c.contains("model.autosave(s)"))
        #expect(c.components(separatedBy: "persist()").count >= 6)
        // Never one write per sample: the motion callback does not persist.
        let update = try #require(c.components(separatedBy: "private func motionUpdate").last?.components(separatedBy: "private func markSensorFailed").first)
        #expect(!update.contains("persist()") && !update.contains("autosave"))
        var s = vorBlankSession()
        s.vorCancellation = VORCancellationRecord(configuration: .display(Self.display), sensor: .available)
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        #expect(SessionRecoveryPolicy.unfinished([s]).map(\.id) == [s.id])
        let ended = try SessionRecoveryPolicy.endAsIncomplete(s, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.vorCancellation == s.vorCancellation)
    }

    // 58
    @Test func historyIsSeparatedByModeWithTheSpecifiedLines() throws {
        func session(_ mode: VORModeConfiguration, sensor: VORSensorStatus?, samples: [VORMotionSample], at offset: Double) throws -> SessionRecord {
            var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                                  drill: DrillReference(drillId: VORCancellation.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                                  createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "t", device: Fixtures.device, timingClock: .simulated)
            var r = VORCancellationRecord(configuration: mode, sensor: sensor)
            r.activeTrainingMs = 40_000
            r.motion?.samples = samples
            let metrics = r.recomputedMetrics()
            r.motion?.metrics = metrics
            s.vorCancellation = r
            try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
            try s.lifecycle.complete(at: s.createdAt, sessionTimeMs: 1)
            return s
        }
        let sessions = [try session(.display(Self.display), sensor: .available, samples: Self.samples(Self.sine), at: 0),
                        try session(.display(Self.display), sensor: .unavailable, samples: [], at: 10),
                        try session(.realWorld(.init()), sensor: nil, samples: [], at: 20)]
        let d = VORHistory.entries(sessions, mode: .display), r = VORHistory.entries(sessions, mode: .realWorld)
        #expect(d.count == 2 && r.count == 1)
        #expect(VORHistory.title(.display) == "VOR-Unterdrückung – Display" && VORHistory.title(.realWorld) == "VOR-Unterdrückung – Realität")
        #expect(VORHistory.summary(d[1]) == "40 Sekunden · Gerätebewegung erfasst")
        #expect(VORHistory.summary(d[0]) == "40 Sekunden · Bewegungsdaten nicht verfügbar")
        #expect(VORHistory.summary(r[0]) == "40 Sekunden · Selbstgesteuert")
        // Sessions with and without sensor are not directly comparable; display and real world never share a key.
        #expect(d[0].comparabilityKey != d[1].comparabilityKey && !d.map(\.comparabilityKey).contains(r[0].comparabilityKey))
        var other = Self.display
        other.analysis.filterTauMs = 150
        #expect(VORCancellationRecord(configuration: .display(other), sensor: .available).comparabilityKey != d[1].comparabilityKey)
        #expect(TrainingActivity.activeSeconds(sessions[2]) == 40)
    }

    // MARK: 59, 61, 63

    // 59
    @Test func missingVideoShowsThePlaceholderAndTextInstructions() throws {
        let v = try source("Sources/FocusUI/VOR/VORIntroViews.swift")
        #expect(v.contains("InstructionVideoView(resourceName: \"vor-cancellation-real-world-demo\", fileExtension: \"mp4\")"))
        #expect(try source("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift").contains("Demonstrationsvideo noch nicht verfügbar"))
        #expect(VORTexts.realWorldSteps.count == 8)
    }

    // 61
    @Test func fixturesHoldNoPrivateData() throws {
        let tests = try source("Tests/FocusCoreTests/VORCancellationTests.swift")
        for pattern in ["0000" + "8140", "/var/" + "mobile", "@" + "icloud", "iPhone " + "von"] { #expect(!tests.contains(pattern)) }
    }
}

/// A synthetic, empty training session (no device or user data).
func vorBlankSession() -> SessionRecord {
    SessionRecord(id: Fixtures.sessionId, userId: Fixtures.userId, kind: .training, createdAt: Fixtures.t0, appVersion: "test",
                  device: Fixtures.device, timingClock: .simulated)
}
