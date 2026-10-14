import Foundation
import FocusCore

extension DeviceContext {
    /// Device info for new sessions. The display refresh rate is filled in by the drill runtime
    /// (Phase 2) from the actual screen, so it is nil here.
    public static func current(inputMethod: InputMethod = .touch) -> DeviceContext {
        let resolved = resolveModel(environment: ProcessInfo.processInfo.environment,
                                    hardwareIdentifier: hardwareIdentifier())
        return DeviceContext(
            model: resolved.model,
            osVersion: ProcessInfo.processInfo.operatingSystemVersionString,
            inputMethod: inputMethod,
            displayRefreshRateHz: nil,
            isSimulator: resolved.isSimulator
        )
    }

    /// e.g. "iPhone16,2" — the precise model, unlike the marketing name.
    private static func hardwareIdentifier() -> String {
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
    }
}
