import SwiftUI
import FocusCore

#if canImport(UIKit)

/// Short self-report before a drill (ReadinessModel v1). Raw answers only — no score, no interpretation.
struct ReadinessView: View {
    let controller: TrialDrillController
    @State private var answers: [ReadinessItemID: Int] = [:]
    @State private var error: String?

    private var complete: Bool { ReadinessModel.v1.items.allSatisfy { answers[$0.id] != nil } }

    var body: some View {
        List {
            Section {
                Text("Fünf kurze Fragen zu deinem momentanen Zustand. Es gibt keine richtigen oder falschen Antworten.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            ForEach(ReadinessModel.v1.items, id: \.id) { item in
                let texts = ReadinessTexts.forItem(item.id)
                Section {
                    Picker(texts.question, selection: binding(for: item.id)) {
                        ForEach(Array(item.scale), id: \.self) { value in
                            Text("\(value)").tag(Optional(value))
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    HStack {
                        Text(texts.low)
                        Spacer()
                        Text(texts.high)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                } header: {
                    Text(texts.question)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .textCase(nil)
                }
            }
            if let error {
                Section { Text(error).foregroundStyle(.red) }
            }
            Section {
                Button("Weiter") {
                    do {
                        try controller.submitReadiness(answers)
                    } catch {
                        self.error = "Bitte alle Fragen beantworten."
                    }
                }
                .disabled(!complete)
                Button("Überspringen", role: .cancel) { controller.skipReadiness() }
                    .font(.footnote)
            }
        }
        .navigationTitle("Zustand")
    }

    private func binding(for id: ReadinessItemID) -> Binding<Int?> {
        Binding(get: { answers[id] }, set: { answers[id] = $0 })
    }
}
#endif

/// German prompt and scale anchors per readiness item. Everyday language, no medical terms.
struct ReadinessTexts {
    let question: String
    let low: String
    let high: String
    /// Short label for result and history screens.
    let label: String

    static func forItem(_ id: ReadinessItemID) -> ReadinessTexts {
        switch id {
        case .sleepQuality:
            ReadinessTexts(question: "Wie hast du letzte Nacht geschlafen?", low: "sehr schlecht", high: "sehr gut", label: "Schlaf")
        case .fatigue:
            ReadinessTexts(question: "Wie müde fühlst du dich gerade?", low: "gar nicht", high: "sehr müde", label: "Müdigkeit")
        case .stress:
            ReadinessTexts(question: "Wie angespannt oder aufgedreht fühlst du dich?", low: "sehr ruhig", high: "sehr angespannt", label: "Anspannung")
        case .motivation:
            ReadinessTexts(question: "Wie motiviert bist du für die Aufgabe?", low: "gar nicht", high: "sehr motiviert", label: "Motivation")
        case .currentFocus:
            ReadinessTexts(question: "Wie fokussiert fühlst du dich gerade?", low: "gar nicht", high: "sehr fokussiert", label: "Fokusgefühl")
        }
    }
}
