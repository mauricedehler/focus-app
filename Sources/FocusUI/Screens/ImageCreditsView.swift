import SwiftUI
import FocusCore

/// The photographs behind breathwork (V9 Stellisee, docs/IMAGE_CREDITS.md): title, author, source and licence of each
/// original plus the change made for the app. Also used for the short credit line on the session screen.
struct BreathworkLandscapeCredit: Identifiable {
    let landscape: BreathworkLandscape
    let use: String
    let title: String
    let author: String
    let place: String
    let source: URL
    var id: BreathworkLandscape { landscape }

    /// Resource name of the adapted portrait file (`Sources/FocusUI/Resources`).
    var assetName: String { "breath-landscape-\(landscape.rawValue)" }
    /// Short credit on the photo itself.
    var shortLine: String { "Foto: \(author) · Wikimedia Commons · CC BY-SA 4.0" }

    static let license = URL(string: "https://creativecommons.org/licenses/by-sa/4.0/deed.de")!

    static let all: [BreathworkLandscapeCredit] = [
        BreathworkLandscapeCredit(landscape: .sunrise, use: "Alpine Sunrise · 05:00–17:59 Uhr", title: "Sunrise on the Matterhorn",
                                  author: "Jean Schmitt", place: "Stellisee bei Zermatt · 9. September 2018",
                                  source: URL(string: "https://commons.wikimedia.org/wiki/File:Sunrise_on_the_Matterhorn.jpg")!),
        BreathworkLandscapeCredit(landscape: .sunset, use: "Alpine Sunset · 18:00–04:59 Uhr", title: "Matterhorn reflecting in Stellisee at sunset",
                                  author: "Giles Laurent", place: "Stellisee bei Zermatt · 19. August 2023",
                                  source: URL(string: "https://commons.wikimedia.org/wiki/File:043_Matterhorn_reflecting_in_Stellisee_at_sunset_Photo_by_Giles_Laurent.jpg")!),
    ]

    static func credit(_ landscape: BreathworkLandscape) -> BreathworkLandscapeCredit {
        all.first { $0.landscape == landscape }!
    }
}

/// Profil › Über & Sicherheit › Bildnachweise: the complete notice for every photograph (TASL: title, author, source,
/// licence) and what was changed. Links are 44 pt targets; text wraps left-aligned at every text size.
struct ImageCreditsView: View {
    var body: some View {
        List {
            Section {
                Text("Die Landschaften in Breathwork sind echte Fotografien vom Stellisee bei Zermatt. Sie stehen unter der Lizenz Creative Commons Namensnennung – Weitergabe unter gleichen Bedingungen 4.0 International (CC BY-SA 4.0).")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .listRowBackground(FocusColor.surfacePrimary)

            ForEach(BreathworkLandscapeCredit.all) { c in
                Section(c.use) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("„\(c.title)“").font(.headline).fixedSize(horizontal: false, vertical: true)
                        Text("Foto: \(c.author)").fixedSize(horizontal: false, vertical: true)
                        Text(c.place).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                    Link(destination: c.source) { linkLabel("Originaldatei auf Wikimedia Commons") }
                        .accessibilityHint("Öffnet die Dateiseite im Browser")
                    Link(destination: BreathworkLandscapeCredit.license) { linkLabel("Lizenz: CC BY-SA 4.0") }
                        .accessibilityHint("Öffnet den Lizenztext im Browser")
                }
                .listRowBackground(FocusColor.surfacePrimary)
            }

            Section("Bearbeitung") {
                Text("Für die App wurde aus jedem Foto ein Hochformat-Ausschnitt mit Berg und Spiegelung gewählt und auf die Bildschirmgröße verkleinert. Farben und Bildinhalt sind unverändert. Die Abdunklung für die Lesbarkeit entsteht erst in der App und ist nicht Teil der Bilddatei.")
                    .fixedSize(horizontal: false, vertical: true)
                Text("Die bearbeiteten Bilddateien stehen ebenfalls unter CC BY-SA 4.0.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .listRowBackground(FocusColor.surfacePrimary)

            Section("Geltungsbereich") {
                Text("Die Bildlizenz gilt nur für diese Fotografien und ihre bearbeiteten Fassungen – nicht für die übrige App, ihren Code oder andere Inhalte.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .listRowBackground(FocusColor.surfacePrimary)
        }
        .navigationTitle("Bildnachweise")
        .focusListStyle()
    }

    /// Left-aligned at every text size (no centred continuation lines); the arrow stays at the end of the row.
    private func linkLabel(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(text).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            Image(systemName: "arrow.up.right").font(.footnote.weight(.semibold)).accessibilityHidden(true)
        }
        .foregroundStyle(FocusColor.accentText)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}
