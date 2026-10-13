import Foundation

/// Items of the short readiness check (brief §32). Not a medical questionnaire.
public enum ReadinessItemID: String, Codable, Sendable, CaseIterable {
    case sleepQuality
    case fatigue
    case stress
    case motivation
    case currentFocus
}

/// A single 1...5 self-report item. Prompt texts live in the UI layer.
public struct ReadinessItem: Codable, Sendable, Hashable {
    public let id: ReadinessItemID
    public let scale: ClosedRange<Int>
    /// What a high value means — items differ in direction, so no naive summing.
    public let highValueMeans: String

    public init(id: ReadinessItemID, scale: ClosedRange<Int> = 1...5, highValueMeans: String) {
        self.id = id
        self.scale = scale
        self.highValueMeans = highValueMeans
    }
}

/// Versioned item set. Raw answers only — no composite readiness score until one is validated.
public struct ReadinessModel: Codable, Sendable, Hashable {
    public let version: Int
    public let items: [ReadinessItem]

    public init(version: Int, items: [ReadinessItem]) {
        self.version = version
        self.items = items
    }

    public static let v1 = ReadinessModel(version: 1, items: [
        ReadinessItem(id: .sleepQuality, highValueMeans: "very good sleep"),
        ReadinessItem(id: .fatigue, highValueMeans: "very tired"),
        ReadinessItem(id: .stress, highValueMeans: "very tense / highly aroused"),
        ReadinessItem(id: .motivation, highValueMeans: "highly motivated"),
        ReadinessItem(id: .currentFocus, highValueMeans: "feels very focused"),
    ])

    public func item(_ id: ReadinessItemID) -> ReadinessItem? { items.first { $0.id == id } }

    /// Builds a response only when every item is answered within its scale.
    public func makeResponse(answers: [ReadinessItemID: Int], recordedAt: Date) throws -> ReadinessResponse {
        for item in items {
            guard let value = answers[item.id] else { throw ReadinessError.missingAnswer(item.id) }
            guard item.scale.contains(value) else { throw ReadinessError.outOfScale(item.id, value) }
        }
        let extra = Set(answers.keys).subtracting(items.map(\.id))
        if let unknown = extra.first { throw ReadinessError.unknownItem(unknown) }
        return ReadinessResponse(
            modelVersion: version,
            answers: items.map { ReadinessAnswer(item: $0.id, value: answers[$0.id]!) },
            recordedAt: recordedAt
        )
    }
}

public struct ReadinessAnswer: Codable, Sendable, Hashable {
    public let item: ReadinessItemID
    public let value: Int
}

public struct ReadinessResponse: Codable, Sendable, Hashable {
    public let modelVersion: Int
    public let answers: [ReadinessAnswer]
    public let recordedAt: Date

    public func value(for item: ReadinessItemID) -> Int? { answers.first { $0.item == item }?.value }
}

public enum ReadinessError: Error, Equatable {
    case missingAnswer(ReadinessItemID)
    case outOfScale(ReadinessItemID, Int)
    case unknownItem(ReadinessItemID)
}
