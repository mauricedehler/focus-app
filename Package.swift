// swift-tools-version:6.0
import PackageDescription

// FocusCore: pure domain (models, lifecycle, metrics, persistence) — no UI imports.
// FocusUI:   SwiftUI app shell; depends on FocusCore, never the other way round.
// The iOS app target (App/) is a thin @main wrapper around FocusUI.
let package = Package(
    name: "FocusApp",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "FocusCore", targets: ["FocusCore"]),
        .library(name: "FocusUI", targets: ["FocusUI"]),
    ],
    targets: [
        .target(name: "FocusCore"),
        .target(name: "FocusUI", dependencies: ["FocusCore"], resources: [.process("Resources")]),
        .testTarget(name: "FocusCoreTests", dependencies: ["FocusCore"], exclude: ["Fixtures"]),
    ]
)
