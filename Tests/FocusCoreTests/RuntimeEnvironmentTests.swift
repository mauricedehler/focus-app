import Foundation
import Testing
@testable import FocusCore

@Suite struct RuntimeEnvironmentTests {
    @Test func captureRecordsVersionsAndState() {
        var env = RuntimeEnvironment.capture()
        #expect(env.timingArchitectureVersion == timingArchitectureVersion)
        #expect(env.buildConfiguration == "debug" || env.buildConfiguration == "release")
        #expect(env.lowPowerModeAtEnd == nil && env.thermalStateAtEnd == nil)
        env.captureEnd()
        #expect(env.lowPowerModeAtEnd != nil && env.thermalStateAtEnd != nil)
    }

    @Test func thermalStateMapping() {
        #expect(RuntimeEnvironment.thermalState(.nominal) == .nominal)
        #expect(RuntimeEnvironment.thermalState(.critical) == .critical)
    }

    @Test func v3FilesWithoutEnvironmentStillDecode() throws {
        var s = SessionRecord(userId: UUID(), kind: .training, createdAt: Fixtures.t0, appVersion: "0.1.0",
                              device: Fixtures.device, timingClock: .simulated)
        s.environment = nil
        let json = String(decoding: try FocusJSON.encoder().encode(s), as: UTF8.self)
        #expect(!json.contains("\"environment\""))
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: Data(json.utf8))
        #expect(decoded == s && decoded.environment == nil)
    }

    @Test func environmentRoundTripsInSessionAndDiagnosticRun() throws {
        var env = RuntimeEnvironment(buildConfiguration: "release", appVersion: "0.1.0", appBuild: "7",
                                     lowPowerModeAtStart: true, thermalStateAtStart: .fair)
        env.lowPowerModeAtEnd = false
        env.thermalStateAtEnd = .serious
        var s = SessionRecord(userId: UUID(), kind: .training, createdAt: Fixtures.t0, appVersion: "0.1.0",
                              device: Fixtures.device, timingClock: .simulated)
        s.environment = env
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s)) == s)

        var run = TimingDiagnosticRun(startedAt: Fixtures.t0, device: Fixtures.device, maximumFramesPerSecond: 120,
                                      isSimulator: false, configuration: .standard,
                                      clockStart: ClockReading(sessionMs: 0, wallClock: Fixtures.t0))
        run.environment = env
        #expect(try FocusJSON.decoder().decode(TimingDiagnosticRun.self, from: FocusJSON.encoder().encode(run)) == run)
    }
}
