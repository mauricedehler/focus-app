#if canImport(UIKit)
import SwiftUI
import FocusCore

/// The radar of the seven focus skills (Summit design). It draws only what is measured: a point per skill with a value, a
/// closed shape only when every skill has one, and – while nothing is measured – just the quiet web. Values are never
/// invented or merged; VoiceOver reads every skill with its value or "noch nicht gemessen".
struct SkillRadar: View {
    let profile: FocusSkillProfile
    /// Labels around the web; off at accessibility sizes, where the list below carries the names.
    var showsLabels = true

    var body: some View {
        GeometryReader { g in
            let size = min(g.size.width, g.size.height)
            let center = CGPoint(x: g.size.width / 2, y: g.size.height / 2)
            let radius = size * (showsLabels ? 0.3 : 0.44)
            let skills = FocusSkillProfile.skills
            ZStack {
                ForEach(1...4, id: \.self) { ring in
                    polygon(skills.count, center, radius * CGFloat(ring) / 4)
                        .stroke(Color.white.opacity(ring == 4 ? 0.26 : 0.12), lineWidth: ring == 4 ? 1 : 0.75)
                }
                Path { p in
                    for i in skills.indices { p.move(to: center); p.addLine(to: point(i, skills.count, center, radius)) }
                }
                .stroke(Color.white.opacity(0.12), lineWidth: 0.75)
                if profile.isComplete {
                    let shape = Path { p in
                        for (i, skill) in skills.enumerated() {
                            let pt = point(i, skills.count, center, radius * CGFloat(profile.value(skill) ?? 0))
                            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                        }
                        p.closeSubpath()
                    }
                    shape.fill(Summit.mint.opacity(0.22))
                    shape.stroke(Summit.mint, lineWidth: 1.5)
                }
                ForEach(Array(skills.enumerated()), id: \.offset) { i, skill in
                    if let v = profile.value(skill) {
                        Circle().fill(Summit.mint).frame(width: 7, height: 7)
                            .position(point(i, skills.count, center, radius * CGFloat(v)))
                    }
                }
                if showsLabels {
                    ForEach(Array(skills.enumerated()), id: \.offset) { i, skill in
                        Text(skill.radarLabel)
                            .font(.caption2)
                            .foregroundStyle(profile.value(skill) == nil ? Color.white.opacity(0.85) : Color.white)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                            .frame(width: size * 0.3)
                            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                            .position(point(i, skills.count, center, radius + size * 0.13))
                    }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Fokus-Fähigkeiten, Netzdiagramm")
        .accessibilityValue(Self.spoken(profile))
    }

    static func spoken(_ profile: FocusSkillProfile) -> String {
        if profile.isEmpty { return "Noch keine Fähigkeit gemessen" }
        return FocusSkillProfile.skills.map { skill in
            let name = skill.summitName
            return profile.value(skill).map { "\(name) \(Int(($0 * 100).rounded())) von 100" } ?? "\(name) noch nicht gemessen"
        }.joined(separator: ", ")
    }

    private func point(_ i: Int, _ count: Int, _ center: CGPoint, _ r: CGFloat) -> CGPoint {
        let angle = -Double.pi / 2 + 2 * Double.pi * Double(i) / Double(count)
        return CGPoint(x: center.x + r * CGFloat(cos(angle)), y: center.y + r * CGFloat(sin(angle)))
    }

    private func polygon(_ count: Int, _ center: CGPoint, _ r: CGFloat) -> Path {
        Path { p in
            for i in 0..<count {
                let pt = point(i, count, center, r)
                if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
            p.closeSubpath()
        }
    }
}

extension AttentionSkill {
    /// The skill's name on one line (lists and VoiceOver); the radar uses `radarLabel` with its line breaks.
    var summitName: String {
        switch self {
        case .arousalControl: "Aktivierung & Erregung"
        case .selectiveAttention: "Selektive Aufmerksamkeit"
        case .sustainedAttention: "Daueraufmerksamkeit"
        case .inhibitoryControl: "Inhibitionskontrolle"
        case .workingMemory: "Arbeitsgedächtnis"
        case .cognitiveFlexibility: "Kognitive Flexibilität"
        case .focusRecovery: "Fokus-Rückgewinnung"
        }
    }
}
#endif
