#if DEBUG && canImport(UIKit)
import SwiftUI
import FocusCore

// Neuro Library 2.0, step B (DEBUG only, `FOCUS_QC_PATH=nl2assets`): every approved artwork in the format it is planned
// for – library hero, "Weitertrainieren" card, the four area cards, the exercise detail hero – plus each motif whole,
// to judge crop, sharpness, edge blending and text contrast in the simulator. No navigation, no data, nothing saved.

struct NeuroLibraryAssetPreview: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero
                VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                    label("Weitertrainieren · Kartenformat")
                    ContinueCardPreview()
                    label("Trainingsbereiche · Kartenformat")
                    ForEach(AreaPreview.all) { AreaCardPreview(area: $0) }
                    label("Übungsdetail · Hero-Format")
                    detailHero
                    label("Motive vollständig (Qualitätsprüfung)")
                    ForEach(NeuroArtwork.allCases, id: \.self) { art in
                        VStack(alignment: .leading, spacing: 6) {
                            art.image.resizable().interpolation(.high).aspectRatio(art.aspectRatio, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            Text(art.rawValue).focusFont(.rowDetail).foregroundStyle(FocusColor.textMuted)
                        }
                    }
                }
                .padding(.horizontal, FocusSpacing.screen)
                .padding(.bottom, FocusSpacing.xl)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    /// Library hero: the brain on the right, sky and mountains behind the title, fading into the screen at the bottom.
    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            NeuroArtworkView(artwork: .libraryHero, focus: UnitPoint(x: 0.78, y: 0.42), fade: [.bottom], fadeLength: 0.4)
                .frame(height: 360)
            VStack(alignment: .leading, spacing: FocusSpacing.s) {
                Text("Neuro\nLibrary").font(.system(size: 38, weight: .bold)).tracking(-0.8).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Gezieltes Training für Wahrnehmung,\nKontrolle und Fokus.")
                    .focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                Text("Asset-Vorschau · nur DEBUG").focusFont(.rowDetail).foregroundStyle(FocusColor.warning)
            }
            .padding(.horizontal, FocusSpacing.screen + 4)
            .padding(.bottom, FocusSpacing.l)
        }
    }

    private var detailHero: some View {
        ZStack(alignment: .bottomLeading) {
            NeuroArtworkView(artwork: .saccades, focus: UnitPoint(x: 0.55, y: 0.42), fade: [.bottom], fadeLength: 0.45)
                .frame(height: 300)
            VStack(alignment: .leading, spacing: 4) {
                Text("Sakkaden").font(.system(size: 32, weight: .bold)).tracking(-0.6).foregroundStyle(FocusColor.textPrimary)
                Text("Schnelle, präzise Blicksprünge").focusFont(.body).foregroundStyle(FocusColor.textSecondary)
            }
            .padding(FocusSpacing.card)
        }
        .clipShape(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous))
    }

    private func label(_ text: String) -> some View {
        Text(text).focusFont(.eyebrow).foregroundStyle(FocusColor.textMuted).padding(.top, FocusSpacing.m)
    }
}

private struct ContinueCardPreview: View {
    var body: some View {
        NeuroGlassCard(minHeight: 104) {
            HStack(spacing: 0) {
                NeuroArtworkView(artwork: .saccades, focus: UnitPoint(x: 0.62, y: 0.4), zoom: 1.1, fade: [.trailing], fadeLength: 0.25)
                    .frame(width: 176)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Präzise Sakkaden").focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                    Text("Beispieltext der Vorschau").focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                }
                Spacer(minLength: FocusSpacing.s)
                Image(systemName: "chevron.right").font(.system(size: 15, weight: .bold)).foregroundStyle(FocusColor.ctaText)
                    .frame(width: 40, height: 40).background(FocusColor.accentBright, in: Circle())
                    .padding(.trailing, FocusSpacing.card)
            }
        }
        .overlay(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous)
            .strokeBorder(FocusColor.accentPrimary.opacity(0.55), lineWidth: 1))
    }
}

/// A training area as planned for the library: its artwork, the area name, what it trains and its drills.
struct AreaPreview: Identifiable {
    let id: String
    let artwork: NeuroArtwork
    let title: String
    let subtitle: String
    let drills: [String]
    let focus: UnitPoint

    static let all: [AreaPreview] = [
        AreaPreview(id: "visual", artwork: .visualControl, title: "Visuelle Kontrolle", subtitle: "Blick, Fokus und visuelle Präzision",
                    drills: ["Präzise Sakkaden", "Unendlicher Daumen-Kreis", "Konvergenz & Divergenz", "Peripheres Sehen"],
                    focus: UnitPoint(x: 0.5, y: 0.45)),
        AreaPreview(id: "vestibular", artwork: .vestibularControl, title: "Vestibuläre Kontrolle", subtitle: "Stabilität, Orientierung und Balance",
                    drills: ["VOR-Unterdrückung", "Blickstabilisation"], focus: UnitPoint(x: 0.3, y: 0.42)),
        AreaPreview(id: "cognitive", artwork: .cognitiveControl, title: "Kognitive Kontrolle", subtitle: "Aufmerksamkeit, Reaktion und Steuerung",
                    drills: ["Stroop-Klatschen"], focus: UnitPoint(x: 0.5, y: 0.35)),
        AreaPreview(id: "sensorimotor", artwork: .sensorimotorControl, title: "Sensomotorische Kontrolle", subtitle: "Wahrnehmung und Bewegung verbinden",
                    drills: ["Zungen-Kreis"], focus: UnitPoint(x: 0.45, y: 0.4)),
    ]
}

private struct AreaCardPreview: View {
    let area: AreaPreview

    var body: some View {
        NeuroGlassCard(minHeight: 112) {
            HStack(spacing: 0) {
                NeuroArtworkView(artwork: area.artwork, focus: area.focus, fade: [.trailing], fadeLength: 0.45)
                    .frame(width: 168)
                VStack(alignment: .leading, spacing: 4) {
                    Text(area.title).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(area.subtitle).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(area.drills.count) \(area.drills.count == 1 ? "Übung" : "Übungen")")
                        .focusFont(.rowDetail).foregroundStyle(FocusColor.accentText)
                }
                .padding(.vertical, FocusSpacing.s)
                Spacer(minLength: FocusSpacing.s)
                Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).padding(.trailing, FocusSpacing.card)
            }
        }
    }
}
#endif
