import Foundation

/// Version of the timing path (scheduler, state machine, runner, presentation estimate).
/// Bump whenever any of them changes behavior, so device measurements stay attributable.
/// v1: Phase 3/4 architecture (CADisplayLink, PresentationTiming with next-frame estimate for late callbacks).
public let timingArchitectureVersion = 1

/// Conditions under which a session or diagnostic run was recorded (device validation context).
/// Optional on records, so files written before it existed still decode.
public struct RuntimeEnvironment: Codable, Sendable, Hashable {
    public enum ThermalState: String, Codable, Sendable {
        case nominal, fair, serious, critical, unknown
    }

    public var buildConfiguration: String
    public var appVersion: String
    public var appBuild: String
    public var timingArchitectureVersion: Int
    public var lowPowerModeAtStart: Bool
    public var thermalStateAtStart: ThermalState
    public var lowPowerModeAtEnd: Bool?
    public var thermalStateAtEnd: ThermalState?

    public init(buildConfiguration: String, appVersion: String, appBuild: String,
                lowPowerModeAtStart: Bool, thermalStateAtStart: ThermalState) {
        self.buildConfiguration = buildConfiguration
        self.appVersion = appVersion
        self.appBuild = appBuild
        self.timingArchitectureVersion = FocusCore.timingArchitectureVersion
        self.lowPowerModeAtStart = lowPowerModeAtStart
        self.thermalStateAtStart = thermalStateAtStart
    }

    public static func thermalState(_ state: ProcessInfo.ThermalState) -> ThermalState {
        switch state {
        case .nominal: .nominal
        case .fair: .fair
        case .serious: .serious
        case .critical: .critical
        @unknown default: .unknown
        }
    }

    /// Snapshot of the current process environment.
    public static func capture(bundle: Bundle = .main) -> RuntimeEnvironment {
        #if DEBUG
        let configuration = "debug"
        #else
        let configuration = "release"
        #endif
        let info = ProcessInfo.processInfo
        return RuntimeEnvironment(
            buildConfiguration: configuration,
            appVersion: bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?",
            appBuild: bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?",
            lowPowerModeAtStart: info.isLowPowerModeEnabled,
            thermalStateAtStart: thermalState(info.thermalState)
        )
    }

    /// Records the end-of-run state.
    public mutating func captureEnd() {
        let info = ProcessInfo.processInfo
        lowPowerModeAtEnd = info.isLowPowerModeEnabled
        thermalStateAtEnd = Self.thermalState(info.thermalState)
    }
}
