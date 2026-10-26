import Foundation

// Breathwork library (v1: overview and detail only). Exercises are data, like drills – no session, no timing, no
// metrics yet. The breathing guide and the explanations follow in a separate, approved step.

public enum BreathworkCategory: String, Sendable, Codable, CaseIterable {
    case stressRegulation = "stress-regulation"

    public var displayName: String {
        switch self {
        case .stressRegulation: "Stressregulation"
        }
    }
}

public struct BreathworkExercise: Sendable, Codable, Hashable, Identifiable {
    public let id: String
    public let name: String
    /// Original (English) name, shown as subtitle.
    public let originalName: String
    public let category: BreathworkCategory
    /// Format label of the duration, e.g. "Quick Reset".
    public let format: String
    public let durationMinutes: Int
    /// SF Symbol of the card and the detail page.
    public let symbol: String
    /// Functional description of the breathing pattern only – no physiological claims (see CLAUDE.md).
    public let summary: String

    public init(id: String, name: String, originalName: String, category: BreathworkCategory, format: String,
                durationMinutes: Int, symbol: String, summary: String) {
        self.id = id
        self.name = name
        self.originalName = originalName
        self.category = category
        self.format = format
        self.durationMinutes = durationMinutes
        self.symbol = symbol
        self.summary = summary
    }

    /// e.g. "Quick Reset · 5 Min".
    public var durationText: String { "\(format) · \(durationMinutes) Min" }
}

public enum BreathworkCatalog {
    public static let physiologicalSighId = "breathwork.physiological-sigh"

    public static let physiologicalSigh = BreathworkExercise(
        id: physiologicalSighId,
        name: "Physiologischer Seufzer",
        originalName: "Physiological Sigh",
        category: .stressRegulation,
        format: "Quick Reset",
        durationMinutes: 5,
        symbol: "wind",
        summary: "Zweimal durch die Nase einatmen – ein tiefer Atemzug, dann ein kurzer zweiter obendrauf – und anschließend langsam und vollständig durch den Mund ausatmen.")

    public static let all: [BreathworkExercise] = [physiologicalSigh]

    public static func exercise(id: String) -> BreathworkExercise? { all.first { $0.id == id } }
}
