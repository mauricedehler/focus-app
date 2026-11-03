#if DEBUG
import Foundation

// DEBUG-only synthetic data sets for visual QC (`FOCUS_QC_FIXTURE=<rawValue>`). Built from the real FocusCore types
// (same records, same lifecycle, same schema version) – no hand-written JSON, so the session format can never drift.
// Fully deterministic for a given reference day: fixed ids, fixed day/time offsets, no randomness, no device data.
// The whole file is excluded from release builds.

public enum QCFixture: String, CaseIterable, Sendable {
    /// Home V5: one week of mixed training across five drills, last session yesterday evening, one ended early.
    case v5Home = "v5-home"
    /// Every drill trained; "Peripheres Sehen & Peripheres Tippen" (longest title) is the longest untrained → suggested.
    case v5HomeLongTitle = "v5-home-long"
    /// Every drill trained; "VOR-Unterdrückung" (short title) is the longest untrained → suggested.
    case v5HomeVOR = "v5-home-vor"
    /// V6: every drill trained, the named drill is the longest untrained → suggested (with the two above: all six).
    case v6Saccades = "v6-home-saccades"
    case v6Convergence = "v6-home-convergence"
    case v6Stroop = "v6-home-stroop"
    case v6Pursuit = "v6-home-pursuit"
    /// V7: every drill trained, Blickstabilisation is the longest untrained → suggested (with the ones above: all seven).
    case v7GazeStab = "v7-home-gaze"
    /// V8: every drill trained, Zungen-Kreis is the longest untrained → suggested (with the ones above: all eight).
    case v8Tongue = "v8-home-tongue"
    /// V9: every drill trained, Anti-Sakkaden is the longest untrained → suggested (with the ones above: all nine).
    case v9AntiSaccade = "v9-home-antisaccade"
    /// V10: every drill trained, Neuro Ball Control is the longest untrained → suggested (with the ones above: all ten).
    case v10BallControl = "v10-home-ballcontrol"
    /// V11: every drill trained, Thumb–Pinky Switch is the longest untrained → suggested (with the ones above: all eleven).
    case v11ThumbPinky = "v11-home-thumbpinky"
    /// V6: empty history (first start) – no sessions, the first catalog drill is suggested as "Neu für dich".
    case v6Empty = "v6-home-empty"
    /// V7.4 activity states: exactly one session (today) / training only in an earlier week (none this week).
    case v74One = "v74-home-one"
    case v74LastWeek = "v74-home-lastweek"
    /// V8 Progress: neurodrills and breathwork (Physiologischer Seufzer, Box Breathing; one ended early) across this
    /// and earlier weeks and months, so week, month, year and stepping back show real-looking volume.
    case v8Progress = "v8-progress"

    /// Name requested via `FOCUS_QC_FIXTURE` (nil = normal app start with real data).
    public static func requestedName(environment: [String: String] = ProcessInfo.processInfo.environment) -> String? {
        environment["FOCUS_QC_FIXTURE"]
    }

    /// Separate preferences for fixture runs (e.g. completed instructions), cleared per run; `.standard` stays untouched.
    public static func isolatedDefaults(for name: String) -> UserDefaults {
        let suite = "focus.qc-fixture.\(name)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    /// Synthetic owner of every fixture session (never a real local user id).
    public static let userId = UUID(uuidString: "0C0C0C0C-0000-4000-8000-0000000F1A5E")!
    public static let device = DeviceContext(model: "qc-fixture", osVersion: "0", inputMethod: .touch, displayRefreshRateHz: 60)
    public static let appVersion = "qc-fixture"

    /// One planned session: day offset from the reference day (0 = that day), time of day, drill, trained seconds.
    struct Entry {
        let day: Int, hour: Int, minute: Int
        let drillId: String
        let activeSeconds: Double
        let completed: Bool
    }

    var entries: [Entry] {
        switch self {
        case .v5Home: [
            Entry(day: -5, hour: 8, minute: 10, drillId: PreciseSaccades.drillId, activeSeconds: 120, completed: true),
            Entry(day: -5, hour: 8, minute: 15, drillId: Convergence.drillId, activeSeconds: 90, completed: true),
            Entry(day: -4, hour: 19, minute: 30, drillId: PeripheralAttention.drillId, activeSeconds: 180, completed: true),
            Entry(day: -3, hour: 7, minute: 45, drillId: VORCancellation.drillId, activeSeconds: 60, completed: true),
            Entry(day: -3, hour: 7, minute: 50, drillId: PreciseSaccades.drillId, activeSeconds: 120, completed: true),
            Entry(day: -2, hour: 12, minute: 0, drillId: SmoothPursuit.drillId, activeSeconds: 40, completed: true),
            Entry(day: -2, hour: 12, minute: 5, drillId: PeripheralAttention.drillId, activeSeconds: 60, completed: false),
            Entry(day: -1, hour: 20, minute: 15, drillId: PreciseSaccades.drillId, activeSeconds: 240, completed: true),
            Entry(day: -1, hour: 20, minute: 25, drillId: SmoothPursuit.drillId, activeSeconds: 40, completed: true),
        ]
        case .v5HomeLongTitle: Self.allDrillsTrained(oldest: PeripheralAttention.drillId)
        case .v5HomeVOR: Self.allDrillsTrained(oldest: VORCancellation.drillId)
        case .v6Saccades: Self.allDrillsTrained(oldest: PreciseSaccades.drillId)
        case .v6Convergence: Self.allDrillsTrained(oldest: Convergence.drillId)
        case .v6Stroop: Self.allDrillsTrained(oldest: StroopClap.drillId)
        case .v6Pursuit: Self.allDrillsTrained(oldest: SmoothPursuit.drillId)
        case .v7GazeStab: Self.allDrillsTrained(oldest: GazeStabilization.drillId)
        case .v8Tongue: Self.allDrillsTrained(oldest: TongueCircles.drillId)
        case .v9AntiSaccade: Self.allDrillsTrained(oldest: AntiSaccades.drillId)
        case .v10BallControl: Self.allDrillsTrained(oldest: NeuroBallControl.drillId)
        case .v11ThumbPinky: Self.allDrillsTrained(oldest: ThumbPinkySwitch.drillId)
        case .v6Empty: []
        case .v74One: [Entry(day: 0, hour: 7, minute: 30, drillId: PreciseSaccades.drillId, activeSeconds: 30, completed: true)]
        case .v8Progress: [
            Entry(day: -40, hour: 8, minute: 0, drillId: PreciseSaccades.drillId, activeSeconds: 120, completed: true),
            Entry(day: -33, hour: 19, minute: 0, drillId: PhysiologicalSigh.drillId, activeSeconds: 300, completed: true),
            Entry(day: -12, hour: 7, minute: 30, drillId: Convergence.drillId, activeSeconds: 90, completed: true),
            Entry(day: -9, hour: 20, minute: 0, drillId: BoxBreathing.drillId, activeSeconds: 240, completed: true),
            Entry(day: -8, hour: 8, minute: 0, drillId: StroopClap.drillId, activeSeconds: 45, completed: true),
            Entry(day: -3, hour: 7, minute: 45, drillId: PreciseSaccades.drillId, activeSeconds: 120, completed: true),
            Entry(day: -3, hour: 21, minute: 0, drillId: PhysiologicalSigh.drillId, activeSeconds: 300, completed: true),
            Entry(day: -2, hour: 18, minute: 0, drillId: PeripheralAttention.drillId, activeSeconds: 180, completed: true),
            Entry(day: -1, hour: 7, minute: 30, drillId: SmoothPursuit.drillId, activeSeconds: 40, completed: true),
            Entry(day: -1, hour: 21, minute: 30, drillId: BoxBreathing.drillId, activeSeconds: 96, completed: false),
            Entry(day: 0, hour: 7, minute: 15, drillId: VORCancellation.drillId, activeSeconds: 40, completed: true),
        ]
        case .v74LastWeek: [
            Entry(day: -9, hour: 18, minute: 0, drillId: Convergence.drillId, activeSeconds: 60, completed: true),
            Entry(day: -11, hour: 8, minute: 0, drillId: StroopClap.drillId, activeSeconds: 45, completed: true),
        ]
        }
    }

    /// All eleven neuro drills completed within the week; `oldest` was trained first, so Today's Focus suggests it.
    static func allDrillsTrained(oldest: String) -> [Entry] {
        let order = [PreciseSaccades.drillId, Convergence.drillId, PeripheralAttention.drillId, StroopClap.drillId,
                     VORCancellation.drillId, SmoothPursuit.drillId, GazeStabilization.drillId,
                     TongueCircles.drillId, AntiSaccades.drillId, NeuroBallControl.drillId, ThumbPinkySwitch.drillId].filter { $0 != oldest }
        return [Entry(day: -6, hour: 8, minute: 0, drillId: oldest, activeSeconds: 90, completed: true)]
            + order.enumerated().map { i, id in
                // Ten further drills, two per day from the oldest's day on (12:00 and 18:30) – never in the future.
                Entry(day: -6 + i / 2, hour: i % 2 == 0 ? 12 : 18, minute: 30, drillId: id,
                      activeSeconds: [120, 90, 45, 60, 40, 30, 40, 30, 45, 30][i], completed: true)
            }
    }

    /// Deterministic session id: the fixture prefix plus the entry index.
    static func sessionId(_ index: Int) -> UUID {
        UUID(uuidString: String(format: "0C0C0C0C-0000-4000-8000-%012d", index + 1))!
    }

    /// The sessions of this fixture, dated relative to the start of the calendar day containing `referenceDay`.
    /// Same reference day → identical sessions (ids, dates, records).
    public func sessions(referenceDay: Date, calendar: Calendar = .current) throws -> [SessionRecord] {
        let start = calendar.startOfDay(for: referenceDay)
        return try entries.enumerated().map { index, entry in
            let date = calendar.date(byAdding: DateComponents(day: entry.day, hour: entry.hour, minute: entry.minute), to: start)!
            let version = DrillCatalog.all.first { $0.id == entry.drillId }?.version ?? 1
            var s = SessionRecord(id: Self.sessionId(index), userId: Self.userId, kind: .training,
                                  drill: DrillReference(drillId: entry.drillId, drillVersion: version, difficultyLevel: nil, stimulusSeed: nil),
                                  createdAt: date, appVersion: Self.appVersion, device: Self.device, timingClock: .machAbsoluteTime)
            let activeMs = entry.activeSeconds * 1000
            switch entry.drillId {
            case PreciseSaccades.drillId:
                var r = PreciseSaccadesRecord(configuration: .realWorld(RealWorldSaccadeConfiguration()))
                r.activeTrainingMs = activeMs
                s.preciseSaccades = r
            case Convergence.drillId:
                var r = ConvergenceRecord(configuration: ConvergenceConfiguration())
                r.activeTrainingMs = activeMs
                s.convergence = r
            case PeripheralAttention.drillId:
                var r = PeripheralAttentionRecord(configuration: .realWorld(.init()))
                r.activeTrainingMs = activeMs
                s.peripheralAttention = r
            case VORCancellation.drillId:
                var r = VORCancellationRecord(configuration: .realWorld(.init()))
                r.activeTrainingMs = activeMs
                s.vorCancellation = r
            case SmoothPursuit.drillId:
                var r = PursuitRecord(configuration: .realWorld(.init()))
                r.activeTrainingMs = activeMs
                s.smoothPursuit = r
            case ThumbPinkySwitch.drillId:
                var r = ThumbPinkyRecord(configuration: ThumbPinkyConfiguration(level: .control))
                r.activeTrainingMs = activeMs
                s.thumbPinkySwitch = r
            case NeuroBallControl.drillId:
                var r = BallControlRecord(configuration: BallControlConfiguration(variant: .ballControl))
                r.activeTrainingMs = activeMs
                s.ballControl = r
            case AntiSaccades.drillId:
                var r = AntiSaccadeRecord(configuration: AntiSaccadeConfiguration(mode: .realWorld), seed: 0, trials: [])
                r.activeTrainingMs = activeMs
                s.antiSaccades = r
            case TongueCircles.drillId:
                var r = TongueRecord(configuration: TongueConfiguration(variant: .quickReset))
                r.activeTrainingMs = activeMs
                s.tongueCircles = r
            case GazeStabilization.drillId:
                var r = GazeStabRecord(configuration: GazeStabConfiguration(mode: .realWorld))
                r.activeTrainingMs = activeMs
                s.gazeStabilization = r
            case StroopClap.drillId:
                var r = StroopClapRecord(configuration: .realWorld(.init()), seed: 0, plannedSequence: [], sequenceRulesRelaxed: false)
                r.activeTrainingMs = activeMs
                s.stroopClap = r
            case PhysiologicalSigh.drillId, BoxBreathing.drillId:
                // Breathing volume only (time and full cycles); protocols, timing and audio are not simulated.
                var r = BreathRecord(configuration: entry.drillId == BoxBreathing.drillId ? .classicBox(.classic()) : .dailyRegulation(.init()))
                r.activeTrainingMs = activeMs
                r.completedCycles = Int(entry.activeSeconds / (entry.drillId == BoxBreathing.drillId ? 16 : 8.8))
                s.breathwork = r
            default:
                preconditionFailure("QC fixture without record builder: \(entry.drillId)")
            }
            let durationMs = entry.activeSeconds * 1000 + 10_000
            try s.lifecycle.run(at: date, sessionTimeMs: 0)
            if entry.completed {
                try s.lifecycle.complete(at: date.addingTimeInterval(durationMs / 1000), sessionTimeMs: durationMs)
            } else {
                try s.lifecycle.abort(at: date.addingTimeInterval(durationMs / 1000), sessionTimeMs: durationMs, reason: .userCancelled)
            }
            return s
        }
    }

    /// A fresh, isolated data directory for this fixture: `<temporary>/FocusQCFixture/<rawValue>/<run>/FocusData` –
    /// never inside Application Support, so the real `FocusData` is neither read nor written. Every run gets a new,
    /// empty directory (nothing is ever deleted; the system clears the temporary directory).
    public static func isolatedDirectory(for fixture: QCFixture, temporaryRoot: URL = FileManager.default.temporaryDirectory) throws -> URL {
        let directory = temporaryRoot.appendingPathComponent("FocusQCFixture", isDirectory: true)
            .appendingPathComponent(fixture.rawValue, isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
            .appendingPathComponent("FocusData", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    /// Repository for the fixture: isolated directory, seeded with the synthetic sessions only.
    public func seededRepository(referenceDay: Date, temporaryRoot: URL = FileManager.default.temporaryDirectory) throws -> FileSessionRepository {
        let directory = try Self.isolatedDirectory(for: self, temporaryRoot: temporaryRoot)
        let applicationSupport = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                             appropriateFor: nil, create: false)
        // Hard guard: the fixture directory must never lie inside Application Support (the real data location).
        precondition(!directory.standardizedFileURL.path.hasPrefix(applicationSupport.standardizedFileURL.path),
                     "QC fixture directory inside Application Support")
        let repository = FileSessionRepository(directory: directory)
        for session in try sessions(referenceDay: referenceDay) { try repository.save(session) }
        return repository
    }
}
#endif
