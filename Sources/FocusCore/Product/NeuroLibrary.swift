import Foundation

// Neuro Library 2.0 (docs/design/NEURO_LIBRARY_AUDIT.md, Step C): the Training tab groups the neuro-athletic drills into
// four training areas and offers "Weitertrainieren" from the last completed session. Derived only from the drill catalog
// and the stored sessions – no new stored data, no counters, no invented values.

/// The four training areas of the library. Grouping for orientation only – not a claim that a drill trains one isolated
/// brain function. Texts follow the product rule for user-facing language (no anatomy terms, no effect promises).
public enum NeuroTrainingArea: String, CaseIterable, Sendable, Identifiable {
    case visual, vestibular, cognitive, sensorimotor

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .visual: "Visuelle Kontrolle"
        case .vestibular: "Vestibuläre Kontrolle"
        case .cognitive: "Kognitive Kontrolle"
        case .sensorimotor: "Sensomotorische Kontrolle"
        }
    }

    public var subtitle: String {
        switch self {
        case .visual: "Blick, Fokus und visuelle Präzision"
        case .vestibular: "Stabiler Blick bei Kopfbewegung"
        case .cognitive: "Aufmerksamkeit, Reaktion und Steuerung"
        case .sensorimotor: "Wahrnehmung und Bewegung verbinden"
        }
    }

    /// Area of a drill category (Phase A assignment); nil = not part of the neuro library (breathwork).
    public static func area(for category: DrillCategory) -> NeuroTrainingArea? {
        switch category {
        case .oculomotorControl, .visualControl, .visualAttentionControl: .visual
        case .vestibuloOcularCoordination: .vestibular
        case .orofacialSensorimotor, .visuomotorCoordination, .fingerCoordination: .sensorimotor
        case .breathRegulation: nil
        case .attentionEndurance, .vigilance, .attentionStability, .focusedAttention, .auditoryAttentionControl,
             .distractionResistance, .focusRecovery, .realWorldDeepFocus: .cognitive
        }
    }

    /// The drills of this area, in the order given (the catalog order).
    public func drills(in drills: [DrillDefinition]) -> [DrillDefinition] {
        drills.filter { Self.area(for: $0.category) == self }
    }
}

public enum NeuroLibraryActivity {
    /// The most recent regularly completed session of one of the given drills. Ended early or aborted sessions do not
    /// count; sessions in the trash are not part of `sessions`.
    public static func lastCompleted(drillIds: Set<String>, sessions: [SessionRecord]) -> SessionRecord? {
        sessions.filter { $0.phase == .completed && drillIds.contains($0.drill?.drillId ?? "") }
            .max { $0.createdAt < $1.createdAt }
    }

    /// Date of the last regularly completed session per drill id.
    public static func lastCompletedDates(sessions: [SessionRecord]) -> [String: Date] {
        var result: [String: Date] = [:]
        for s in sessions where s.phase == .completed {
            guard let id = s.drill?.drillId else { continue }
            result[id] = max(result[id] ?? .distantPast, s.createdAt)
        }
        return result
    }

    /// "Heute", "Gestern", "vor 3 Tagen", otherwise the date ("12. Okt.", with the year when it is not this year).
    public static func dayLabel(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
        switch days {
        case ...0: return "Heute"
        case 1: return "Gestern"
        case 2...6: return "vor \(days) Tagen"
        default:
            let f = DateFormatter()
            f.locale = Locale(identifier: "de_DE")
            f.calendar = calendar
            f.timeZone = calendar.timeZone
            f.dateFormat = calendar.isDate(date, equalTo: now, toGranularity: .year) ? "d. MMM" : "d. MMM yyyy"
            return f.string(from: date)
        }
    }
}
