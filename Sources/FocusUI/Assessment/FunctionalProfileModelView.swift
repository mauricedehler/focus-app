#if DEBUG
import SwiftUI
import FocusCore

/// Developer view of the static functional profile model (definitions and measurability only).
/// Never shown in Release builds and never evaluated against a session: there is no profile assignment.
struct FunctionalProfileModelView: View {
    var body: some View {
        List {
            Section {
                Text("Statische Definitionen v\(FunctionalProfileCatalog.definitionsVersion). Keine Zuordnung zu Sessions oder Personen.")
                    .font(.footnote)
            }
            ForEach(FunctionalProfileCatalog.all, id: \.profileType) { p in
                Section(p.displayName) {
                    Text(p.functionalDefinition).font(.footnote)
                    LabeledContent("Messbarkeit (F-CPT v1)", value: p.currentMeasurability.rawValue)
                    LabeledContent("Evidenz", value: p.evidenceStrength.rawValue)
                    LabeledContent("Regel-Reife", value: p.futureRuleReadiness.rawValue)
                    LabeledContent("Subdimensionen", value: p.relevantSubdimensions.map(\.rawValue).joined(separator: ", "))
                    ForEach(Array(p.evidenceLines.enumerated()), id: \.offset) { _, line in
                        Text("\(line.role.rawValue) · \(line.family.rawValue) · \(line.source.rawValue) · \(p.independence(of: line)?.rawValue ?? "counterIndicator")\n\(line.indicator)")
                            .font(.caption2)
                    }
                    Text("Gegenhinweise: " + p.conflictingIndicators.joined(separator: "; ")).font(.caption2)
                    Text(minimums(p.minimumDataRequirements)).font(.caption2)
                    Text("Alternativen: " + p.alternativeExplanations.joined(separator: "; ")).font(.caption2)
                    Text("Grenzen: " + p.limitations.joined(separator: "; ")).font(.caption2)
                    Text("Künftig nötig: " + p.futureDataNeeded.joined(separator: "; ")).font(.caption2)
                }
            }
        }
        .navigationTitle("Profilmodell")
    }

    private func minimums(_ r: ProfileDataRequirements) -> String {
        let items = r.minimums.map { m in
            "\(m.kind.rawValue) \(m.limitedAt)/\(m.sufficientAt)\(m.required ? "" : " (optional)")\(m.kind.availableInFCPTv1 ? "" : " – in v1 nicht erfasst")"
        }
        return "Mindestdaten (begrenzt ab / ausreichend ab): " + items.joined(separator: "; ")
            + "\nPflicht-Familien: " + r.requiredFamilies.map(\.rawValue).joined(separator: ", ")
            + "\nBegrenzt: " + r.limitedWhen + "\nNicht ableitbar: " + r.notDerivableWhen
    }
}
#endif
