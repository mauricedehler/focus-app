import SwiftUI
import FocusCore

/// Detail view of one stored session. Read-only: shows what the session stored, never changes it.
/// Neurodrill sessions get a drill-specific layout (training, task, self-report); sessions of the earlier drills keep
/// the generic metadata list, where trials and readiness still mean something.
struct SessionDetailView: View {
    @Environment(AppModel.self) private var model
    let sessionId: UUID

    var body: some View {
        if let session = model.session(id: sessionId) {
            #if canImport(UIKit)
            if let detail = NeuroSessionDetail(session) {
                NeuroSessionDetailView(session: session, detail: detail)
            } else {
                LegacySessionDetailView(session: session)
            }
            #else
            LegacySessionDetailView(session: session)
            #endif
        } else {
            ContentUnavailableView("Session nicht gefunden", systemImage: "questionmark.folder")
        }
    }
}

/// Generic metadata of sessions from the earlier drills (unchanged content).
private struct LegacySessionDetailView: View {
    @Environment(AppModel.self) private var model
    let session: SessionRecord

    var body: some View {
        List {
            Section("Übersicht") {
                LabeledContent("Art", value: session.kind.displayName)
                LabeledContent("Status", value: session.phase.displayName)
                LabeledContent("Erstellt") {
                    Text(session.createdAt, format: .dateTime)
                }
                if let drill = session.drill {
                    LabeledContent("Drill", value: model.drillRegistry.drill(id: drill.drillId)?.name ?? drill.drillId)
                }
                LabeledContent("Trials", value: "\(session.trials.count)")
                LabeledContent("Unterbrechungen", value: "\(session.lifecycle.interruptionCount)")
                LabeledContent("Zustand erfasst", value: session.readiness == nil ? "nein" : "ja")
                LabeledContent("Gerät", value: session.device.model)
                LabeledContent("Bildrate", value: SessionDetailText.refreshRate(session.device))
            }.listRowBackground(FocusColor.surfacePrimary)

            Section("Technische Details") {
                if let drill = session.drill {
                    LabeledContent("Drill-Kennung", value: "\(drill.drillId) v\(drill.drillVersion)")
                }
                LabeledContent("Session-ID", value: session.id.uuidString.prefix(8) + "…")
            }.listRowBackground(FocusColor.surfacePrimary)
            Section("Ablauf") {
                ForEach(Array(session.lifecycle.events.enumerated()), id: \.offset) { _, event in
                    HStack {
                        Text(event.phase.displayName)
                        Spacer()
                        Text(event.at, format: .dateTime.hour().minute().second())
                            .foregroundStyle(.secondary)
                    }
                }
            }.listRowBackground(FocusColor.surfacePrimary)
        }
        .navigationTitle(session.kind.displayName)
        .focusListStyle()
    }
}

enum SessionDetailText {
    static func refreshRate(_ device: DeviceContext) -> String {
        device.observedRefreshRateHz.map { "\(Int($0.rounded())) Hz (beobachtet)" }
            ?? device.displayRefreshRateHz.map { "max. \($0) Hz" } ?? "–"
    }

    static func seconds(_ ms: Double) -> String { "\(Int((ms / 1000).rounded())) Sekunden" }
}

#if canImport(UIKit)

/// What a neurodrill session stored, reduced to the facts that belong to that drill. Only values that exist in the
/// record are listed; nothing is derived beyond counting and rounding.
struct NeuroSessionDetail {
    let drillName: String
    let mode: String
    let training: [(String, String)]
    /// Peripheral display mode only: task metrics.
    let task: [(String, String)]?
    let selfReport: [(String, String)]?
    let reportedSymptoms: Bool
    let safetyText: String
    let noMeasurement: String
    /// Display modes: the refresh rate is relevant for the on-screen targets.
    let usesDisplay: Bool
    /// Note shown once under the task metrics (drill-specific wording).
    var taskNote: String = PeripheralTexts.taskOnly
    /// false: the drill has no self-report at all (breathwork) – the section is hidden instead of showing "none saved".
    var hasSelfReport = true

    init?(_ s: SessionRecord) {
        let status = SessionStatusText.line(s)
        if let r = s.preciseSaccades {
            drillName = "Präzise Sakkaden"
            mode = r.modeId.displayName
            var facts = [("Trainingsmodus", mode), ("Status", status),
                         ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                         ("Geplante Dauer", SessionDetailText.seconds(r.plannedDurationSeconds * 1000))]
            facts.append(("Rhythmus", r.configuration.display?.legacyPacing?.bpm.map { "\($0) BPM (frühere Version)" } ?? "Selbstgesteuert"))
            facts.append(("Pausen", Self.pauses(r.pauses.count)))
            training = facts
            task = nil
            selfReport = r.feedback.map { f in
                [("Blickziel klar fixiert", f.fixationClarity?.displayName ?? "Nicht beantwortet"),
                 ("Beschwerden", Self.symptoms(f.symptomsAnswered, f.symptoms.map(\.displayName)))]
            }
            reportedSymptoms = r.feedback?.reportedSymptoms ?? false
            safetyText = "Mach eine Pause und steigere das Training nicht. Bei anhaltenden oder ausgeprägten Beschwerden lass sie bitte medizinisch abklären."
            noMeasurement = SaccadeTexts.noMeasurement
            usesDisplay = r.modeId == .display
        } else if let r = s.nearFarFocus {
            drillName = "\(Convergence.name) – \(NearFarTexts.name)"
            mode = "Realitätsmodus"
            training = [("Variante", "\(NearFarTexts.name) · \(NearFarTexts.subtitle)"), ("Status", status),
                        ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                        ("Geplante Dauer", SessionDetailText.seconds(r.plannedDurationSeconds * 1000)),
                        ("Abgeschlossene Zyklen", "\(r.completedCycles) von \(r.configuration.cycles)"),
                        ("Pausen", Self.pauses(r.pauses.count))]
            task = nil
            selfReport = r.feedback.map { f in
                [("Wechsel zwischen Nah und Fern", f.comfort.map(NearFarTexts.name) ?? "Nicht beantwortet"),
                 ("Beschwerden", Self.symptoms(f.symptomsAnswered, f.symptoms.map(\.displayName)))]
            }
            reportedSymptoms = r.feedback?.reportedSymptoms ?? false
            safetyText = NearFarTexts.complaintNotice
            noMeasurement = NearFarTexts.noMeasurement
            usesDisplay = false
        } else if let r = s.convergence {
            drillName = Convergence.name
            mode = "Realitätsmodus"
            training = [("Trainingsmodus", mode), ("Status", status),
                        ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                        ("Geplante Dauer", SessionDetailText.seconds(r.plannedDurationSeconds * 1000)),
                        ("Rhythmus", "Selbstgesteuert"), ("Pausen", Self.pauses(r.pauses.count))]
                + Self.relaxation(r.relaxation)
            task = nil
            selfReport = r.feedback.map { f in
                [("Fingerkuppe fixiert", f.fixation?.displayName ?? "Nicht beantwortet"),
                 ("Beschwerden", Self.symptoms(f.symptomsAnswered, f.symptoms.map(\.displayName)))]
            }
            reportedSymptoms = r.feedback?.reportedSymptoms ?? false
            safetyText = "Mach eine Pause und steigere das Training nicht. Lass wiederholt auftretende oder anhaltende Beschwerden bitte fachlich abklären."
            noMeasurement = ConvergenceInstructions.noMeasurement
            usesDisplay = false
        } else if let r = s.peripheralAttention {
            drillName = PeripheralHistory.title(r.modeId)          // the variant that ran, as in the history
            mode = r.modeId.displayName
            training = [("Trainingsmodus", mode), ("Status", status),
                        ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                        ("Geplante Dauer", SessionDetailText.seconds(r.plannedDurationSeconds * 1000)),
                        ("Ausführung", "Selbstgesteuert"), ("Pausen", Self.pauses(r.pauses.count))]
                + Self.relaxation(r.relaxation)
            task = r.display.map { [("Gültige Berührungen", "\($0.hitCount)"), ("Timeouts", "\($0.timeoutCount)")] }
            selfReport = r.feedback.map { f in
                [("Fixationspunkt im Blick", f.fixation?.displayName ?? "Nicht beantwortet"),
                 ("Beschwerden", Self.symptoms(f.symptomsAnswered, f.symptoms.map(\.displayName)))]
            }
            reportedSymptoms = r.feedback?.reportedSymptoms ?? false
            safetyText = "Mach eine Pause und steigere das Training nicht. Lass wiederholt auftretende oder anhaltende Beschwerden bitte fachlich abklären."
            noMeasurement = PeripheralTexts.resultFootnote(r.modeId)
            usesDisplay = r.modeId == .display
        } else if let r = s.stroopNaming {
            drillName = StroopNamingHistory.title(r.variant)
            mode = StroopNamingHistory.title(r.variant)
            training = [("Variante", mode), ("Status", status),
                        ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                        ("Geplante Dauer", SessionDetailText.seconds(r.configuration.trainingDurationMs)),
                        ("Bewegung", r.movement.map(StroopNamingTexts.movementName) ?? "Keine"),
                        ("Pausen", Self.pauses(r.pauses.count)), ("Übungsdurchgänge", "\(r.practiceRuns)")]
                + Self.relaxation(r.relaxation)
            task = [("Wörter geplant", "\(r.plannedCount) (\(r.plannedIncongruent) Konflikt, \(r.plannedCongruent) passend)"),
                    ("Wörter gezeigt", "\(r.trials.filter { $0.presentation != nil }.count)"),
                    ("Vollständig gezeigt", "\(r.timing?.regular ?? 0)"),
                    ("Verspätet / übersprungen / durch Pause unterbrochen",
                     "\(r.timing?.frameDelayed ?? 0) / \(r.timing?.skipped ?? 0) / \(r.timing?.pauseInterrupted ?? 0)")]
            taskNote = StroopNamingTexts.noMeasurement
            selfReport = r.feedback.map { f in
                var rows = [("Farben benannt", f.naming.map(StroopNamingTexts.name) ?? "Nicht beantwortet")]
                if r.variant == .movement { rows.append(("Bewegung gleichzeitig", f.movement.map(StroopNamingTexts.name) ?? "Nicht beantwortet")) }
                rows.append(("Anstrengung (0–10)", f.exertion.map(String.init) ?? "Nicht beantwortet"))
                rows.append(("Bemerkte Fehler (Selbsteinschätzung)", f.errors.map(StroopNamingTexts.name) ?? "Nicht beantwortet"))
                return rows
            }
            reportedSymptoms = false
            safetyText = ""
            noMeasurement = StroopNamingTexts.noMeasurement
            usesDisplay = true
        } else if let r = s.stroopClap {
            drillName = "\(StroopClap.name) · \(StroopHistory.title(r.modeId))"
            mode = r.modeId.displayName
            let check: String = {
                guard let c = r.colorCheck else { return "–" }
                if c.skipped { return "Übersprungen" }
                return c.allDistinguished ? "Alle vier Farben zugeordnet" : "\(c.mismatches) von \(c.order.count) nicht zugeordnet"
            }()
            training = [("Trainingsmodus", mode), ("Status", status),
                        ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                        ("Geplante Dauer", SessionDetailText.seconds(r.plannedDurationSeconds * 1000)),
                        ("Pausen", Self.pauses(r.pauses.count)), ("Farbprüfung", check),
                        ("Übungsdurchgänge", "\(r.practice?.runs ?? 0)")]
                + Self.relaxation(r.relaxation)
            if let d = r.display {
                let m = StroopDisplayMetrics(trials: d.trials, anticipationThresholdMs: r.configuration.display?.anticipationThresholdMs ?? 100)
                task = StroopResultText.displayTask(m)
                    + [("Streuung (SD) Match", StroopResultText.ms(m.match.sdRTMs)), ("Streuung (SD) Konflikt", StroopResultText.ms(m.conflict.sdRTMs)),
                       ("Gezeigter Konflikt-Anteil", StroopResultText.percent(m.presentedConflictShare))]
                taskNote = StroopTexts.taskOnly
                noMeasurement = StroopTexts.rtNote
            } else {
                task = StroopResultText.realWorldTask(r)
                taskNote = StroopTexts.realWorldNoMeasurement
                noMeasurement = "Sie wird nicht mit dem Display-Modus verglichen."
            }
            selfReport = r.feedback.map { f in
                [("Regel umgesetzt", f.rule.map(StroopTexts.name) ?? "Nicht beantwortet"),
                 ("Anspruch der Übung", f.demand.map(StroopTexts.name) ?? "Nicht beantwortet")]
            }
            reportedSymptoms = false
            safetyText = ""
            usesDisplay = true
        } else if let r = s.vorCancellation {
            drillName = VORHistory.title(r.modeId)
            mode = r.modeId.displayName
            training = [("Trainingsmodus", mode), ("Status", status),
                        ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                        ("Geplante Dauer", SessionDetailText.seconds(r.plannedDurationSeconds * 1000)),
                        ("Ausführung", "Selbstgesteuert, sitzend"), ("Pausen", Self.pauses(r.pauses.count))]
                + Self.relaxation(r.relaxation)
            if let m = r.motion {
                if m.sensor != .available {
                    task = [("Bewegungsdaten", "Nicht verfügbar")]
                } else if let metrics = m.metrics ?? r.recomputedMetrics() {
                    task = VORResultText.motionFacts(metrics)
                } else {
                    task = nil
                }
                taskNote = VORTexts.motionOnly
            } else {
                task = nil
            }
            selfReport = r.feedback.map { f in
                [("Blick auf dem Ziel", f.gaze.map(VORTexts.name) ?? "Nicht beantwortet"),
                 ("Verträglichkeit", Self.symptoms(f.toleranceAnswered, f.complaints.map(VORTexts.name)))]
            }
            reportedSymptoms = r.feedback?.reportedComplaints ?? false
            safetyText = VORTexts.complaintNotice
            noMeasurement = r.modeId == .display ? VORTexts.motionOnly : VORTexts.realWorldNoMeasurement
            usesDisplay = r.modeId == .display
        } else if let r = s.smoothPursuit {
            drillName = PursuitHistory.title(variant: r.configuration.variant)
            mode = PursuitTexts.variantName(r.configuration.variant)
            training = [("Trainingsmodus", mode), ("Status", status),
                        ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                        ("Geplante Dauer", SessionDetailText.seconds(r.plannedDurationSeconds * 1000)),
                        ("Pausen", Self.pauses(r.pauses.count))]
                + Self.relaxation(r.relaxation)
            if let d = r.display {
                var t = [("Dargestellte Bahn", "\(d.presentedCycles) von \(d.plannedCycles) " + PursuitTexts.cycleUnit(r.configuration.variant, plural: true)),
                         ("Zyklusdauer", "\(PursuitTexts.seconds(d.cycleMs / 1000)) Sekunden")]
                if let rate = d.rendering?.observedRateHz {
                    t.append(("Beobachtete Bildrate", "\(Int(rate.rounded())) Hz"))
                    t.append(("Verlängerte Frame-Intervalle", "\(d.rendering?.longIntervals ?? 0)"))
                }
                task = t
                taskNote = PursuitTexts.displayNoMeasurement
            } else {
                task = nil
            }
            selfReport = r.feedback.map { f in
                [("Dem Ziel gefolgt", f.tracking.map(PursuitTexts.name) ?? "Nicht beantwortet"),
                 ("Augenbelastung (0–10)", f.eyeStrain.map(String.init) ?? "Nicht beantwortet"),
                 ("Beschwerden", Self.symptoms(f.complaintsAnswered, f.complaints.map(PursuitTexts.name)))]
            }
            reportedSymptoms = r.feedback?.reportedComplaints ?? false
            safetyText = PursuitTexts.complaintNotice
            noMeasurement = r.modeId == .display ? PursuitTexts.displayNoMeasurement : PursuitTexts.realWorldNoMeasurement
            usesDisplay = r.modeId == .display
        } else if let r = s.antiSaccades {
            drillName = AntiSaccadeHistory.title(r.modeId)
            mode = r.modeId.displayName
            training = [("Trainingsmodus", mode), ("Status", status),
                        ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                        ("Geplante Dauer", SessionDetailText.seconds(r.plannedDurationSeconds * 1000)),
                        ("Pausen", Self.pauses(r.pauses.count))]
                + Self.relaxation(r.relaxation)
            if let d = r.display {
                task = [("Reize geplant", "\(d.presentations.count)"), ("Reize gezeigt", "\(d.shownCues)"),
                        ("Davon gekennzeichnet (verspätet oder unterbrochen)", "\(d.flaggedCues)"),
                        ("Übungsrunden", "\(d.practiceRuns)")]
                taskNote = AntiSaccadeTexts.displayNoMeasurement
            } else {
                task = nil
            }
            selfReport = r.feedback.map { f in
                [("Versehentlich zum bewegten Ziel geschaut (Selbsteinschätzung)", f.mistakes.map(AntiSaccadeTexts.name) ?? "Nicht beantwortet")]
            }
            reportedSymptoms = false
            safetyText = ""
            noMeasurement = r.modeId == .display ? AntiSaccadeTexts.displayNoMeasurement : AntiSaccadeTexts.realWorldNoRating
            usesDisplay = r.modeId == .display
        } else if let r = s.thumbPinkySwitch {
            drillName = ThumbPinkySwitch.name
            mode = ThumbPinkyTexts.levelLabel(r.level)
            training = [("Trainingslevel", mode), ("Status", status),
                        ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                        ("Geplante Dauer", SessionDetailText.seconds(r.plannedDurationSeconds * 1000)),
                        ("Ausführung", "Selbstgesteuert, ohne Messung"), ("Pausen", Self.pauses(r.pauses.count))]
            task = nil
            selfReport = r.feedback.map { [("Bewegung (Selbsteinschätzung)", ThumbPinkyTexts.name($0.control))] }
            reportedSymptoms = false
            safetyText = ""
            noMeasurement = ThumbPinkyTexts.noMeasurement
            usesDisplay = false
        } else if let r = s.ballControl {
            drillName = BallControlHistory.title(r.variant)
            mode = BallControlTexts.variantName(r.variant)
            training = [("Variante", mode + (r.isLegacy ? " (frühere Version)" : "")), ("Status", status),
                        ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                        ("Geplante Dauer", SessionDetailText.seconds(r.plannedDurationSeconds * 1000)),
                        ("Ausführung", "Selbstgesteuert, ohne Messung"), ("Pausen", Self.pauses(r.pauses.count))]
            if let sections = r.sections, !sections.isEmpty {
                task = sections.map { l in
                    let name = r.configuration.protocolConfiguration.map { BallControlTexts.planLine($0.sections[l.index]) } ?? "\(l.number)"
                    let outcome = switch l.outcome { case .completed: "abgeschlossen"; case .skipped: "übersprungen"; case .aborted: "beendet" }
                    return (name, "\(Int((l.activeMs / 1000).rounded())) s · \(outcome)"
                        + (l.stance == .bothFeet && r.configuration.protocolConfiguration?.sections[l.index].stance.isOneLeg == true ? " · Zweibeinstand" : ""))
                } + [("Bestätigte Wechsel", "\(r.transitions?.filter { $0.outcome == .confirmed }.count ?? 0) · "
                        + SessionDetailText.seconds(r.transitionDurationMs) + " außerhalb der Übungszeit")]
                taskNote = BallControlTexts.noMeasurement
            } else if r.cueOutput != .none {
                task = [("Ansagen geplant", "\(r.plannedCues.count)"), ("Ansagen ausgelöst", "\(r.firedCues.count)")]
                taskNote = "Frühere Version mit gesprochenen Hinweisen – nicht mehr verfügbar."
            } else {
                task = nil
            }
            selfReport = r.feedback.map { f in
                [("Ball kontrolliert gefangen", f.catchControl.map(BallControlTexts.name) ?? "Nicht beantwortet"),
                 ("Anspruch (0–10, Selbstauskunft)", f.exertion.map(String.init) ?? "Nicht beantwortet"),
                 ("Ball heruntergefallen (Schätzung)", f.drops.map(BallControlTexts.name) ?? "Nicht beantwortet")]
                    + (f.cueFollowing.map { [("Ansagen gefolgt (frühere Version)", BallControlTexts.name($0))] } ?? [])
            }
            reportedSymptoms = false
            safetyText = ""
            noMeasurement = BallControlTexts.noMeasurement
            usesDisplay = false
        } else if let r = s.tongueCircles {
            drillName = TongueHistory.title(r.variant)
            mode = TongueTexts.variantName(r.variant)
            training = [("Variante", mode), ("Status", status),
                        ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                        ("Geplante Dauer", SessionDetailText.seconds(r.plannedDurationSeconds * 1000)),
                        ("Ton", TongueTexts.audioName(r.configuration.audio)),
                        ("Ausführung", "Selbstgesteuert, ohne Messung"), ("Pausen", Self.pauses(r.pauses.count))]
                + Self.relaxation(r.relaxation)
            task = nil
            selfReport = r.feedback.map { f in
                [("Bewegung", f.control.map(TongueTexts.name) ?? "Nicht beantwortet"),
                 ("Kiefer und Gesicht entspannt", f.relaxation.map(TongueTexts.name) ?? "Nicht beantwortet"),
                 ("Beschwerden", Self.symptoms(f.complaintsAnswered, f.complaints.map(TongueTexts.name))),
                 ("Aufmerksamkeit jetzt (0–10, Selbstauskunft)", f.attentionNow.map(String.init) ?? "Nicht beantwortet")]
            }
            reportedSymptoms = r.feedback?.reportedComplaints ?? false
            safetyText = TongueTexts.complaintNotice
            noMeasurement = TongueTexts.noMeasurement
            usesDisplay = false
        } else if let r = s.gazeStabilization {
            drillName = GazeStabHistory.title(r.modeId)
            mode = r.modeId.displayName
            training = [("Trainingsmodus", mode), ("Status", status),
                        ("Aktive Trainingszeit", SessionDetailText.seconds(r.activeTrainingMs)),
                        ("Geplante Dauer", SessionDetailText.seconds(r.plannedDurationSeconds * 1000)),
                        ("Horizontal", SessionDetailText.seconds(r.horizontalActiveMs)),
                        ("Vertikal", SessionDetailText.seconds(r.verticalActiveMs)),
                        ("Ton", GazeStabTexts.audioName(r.configuration.audio)),
                        ("Ausführung", "Selbstgesteuert, sitzend"), ("Pausen", Self.pauses(r.pauses.count))]
                + Self.relaxation(r.relaxation)
            task = nil
            selfReport = r.feedback.map { f in
                [("Ziel erkannt", f.clarity.map(GazeStabTexts.name) ?? "Nicht beantwortet"),
                 ("Verträglichkeit", Self.symptoms(f.toleranceAnswered, f.complaints.map(GazeStabTexts.name))),
                 ("Anstrengung (0–10)", f.exertion.map(String.init) ?? "Nicht beantwortet")]
            }
            reportedSymptoms = r.feedback?.reportedComplaints ?? false
            safetyText = GazeStabTexts.complaintNotice
            noMeasurement = r.modeId == .display ? GazeStabTexts.displayNoMeasurement : GazeStabTexts.realWorldNoMeasurement
            usesDisplay = r.modeId == .display
        } else if let r = s.breathwork {
            drillName = BreathHistory.title(r.modeId)
            mode = BreathTexts.modeTitle(r.modeId)
            // Training facts only – the breathing pattern is a setting, not a measurement (no "Aufgabe" section).
            training = [("Kategorie", BreathworkActivity.categoryName), ("Trainingsmodus", mode), ("Status", status)]
                + Array(BreathResultFacts.facts(r, completed: s.phase == .completed).dropFirst())
                + [("Unterbrechungen", BreathworkActivity.interruptionsText(r)),
                   ("Atemmuster", BreathTexts.timing(r.configuration)),
                   ("Haptik", r.configuration.hapticCues ? "An" : "Aus"),
                   ("Endton", r.configuration.completionSound ? "An" : "Aus")]
            task = nil
            taskNote = BreathTexts.figureNote(r.modeId)
            hasSelfReport = false                                             // no self-report exists for breathwork yet
            selfReport = nil
            reportedSymptoms = false
            safetyText = BreathTexts.stopRule(r.modeId)
            noMeasurement = BreathTexts.noMeasurement
            usesDisplay = true
        } else {
            return nil
        }
    }

    private static func pauses(_ n: Int) -> String { n == 0 ? "Keine" : "\(n)" }

    private static func symptoms(_ answered: Bool, _ names: [String]) -> String {
        guard answered else { return "Nicht beantwortet" }
        return names.isEmpty ? "Keine" : names.joined(separator: ", ")
    }

    private static func relaxation(_ r: ConvergenceRelaxation?) -> [(String, String)] {
        guard let r else { return [] }
        return [("Entspannungsphase", r.outcome == .completed ? "Abgeschlossen (\(r.plannedSeconds) Sekunden)" : "Übersprungen")]
    }
}

/// Neuro Design layout: header, training facts, task metrics (if any), self-report, collapsed technical details.
private struct NeuroSessionDetailView: View {
    let session: SessionRecord
    let detail: NeuroSessionDetail
    @State private var showsTechnical = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(completed: session.phase == .completed, title: detail.drillName,
                             subtitle: session.createdAt.formatted(.dateTime.weekday(.wide).day().month(.wide).hour().minute()))
                    .padding(.top, FocusSpacing.s)

                section("Training") { FactsCard(facts: detail.training) }

                if let task = detail.task {
                    section("Aufgabe") {
                        // Task metrics (measurement role: Neural Blue) – describe the task only.
                        FactsCard(facts: task, valueColor: FocusAccentRole.measurement.color)
                        TaskOnlyNote(text: detail.taskNote)     // shown once; the footnote below does not repeat it
                    }
                }

                if !detail.hasSelfReport {
                    note(detail.noMeasurement)
                } else {
                section("Selbstauskunft") {
                    if let report = detail.selfReport {
                        FactsCard(facts: report)
                    } else {
                        FocusCard {
                            Text("Für diese Session wurde keine Rückmeldung gespeichert.")
                                .focusFont(.body).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    if detail.reportedSymptoms {
                        SafetyNoticeCard(text: detail.safetyText)
                    }
                    note("Deine Antworten sind eine Selbstauskunft. " + detail.noMeasurement)
                }
                }

                technical
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Session")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: FocusSpacing.s) {
            SectionLabel(text: title).padding(.horizontal, 4).accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
            .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
    }

    /// Device, version and lifecycle: kept for traceability, collapsed so they do not compete with the training facts.
    private var technical: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.s) {
            Button {
                withAnimation(FocusMotion.reveal) { showsTechnical.toggle() }
            } label: {
                HStack {
                    SectionLabel(text: "Technische Details")
                    Spacer()
                    Image(systemName: "chevron.down").font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(FocusColor.textMuted)
                        .rotationEffect(.degrees(showsTechnical ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 4)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(showsTechnical ? "Eingeblendet" : "Ausgeblendet")

            if showsTechnical {
                FactsCard(facts: technicalFacts)
                FactsCard(facts: session.lifecycle.events.map {
                    ($0.phase.displayName, $0.at.formatted(.dateTime.hour().minute().second()))
                })
            }
        }
    }

    private var technicalFacts: [(String, String)] {
        var facts: [(String, String)] = []
        if let drill = session.drill { facts.append(("Drill-Version", "v\(drill.drillVersion)")) }
        facts.append(("Gerät", session.device.model + (session.device.isSimulator ? " (Simulator)" : "")))
        facts.append(("iOS", session.device.osVersion))
        if detail.usesDisplay { facts.append(("Bildrate", SessionDetailText.refreshRate(session.device))) }
        #if DEBUG
        // Breathwork display-link summary: technical quality check, debug builds only (not part of the user view).
        if let r = session.breathwork?.rendering {
            facts.append(("Beobachtete Bildrate", r.observedRateHz.map { "\(Int($0.rounded())) Hz" } ?? "–"))
            facts.append(("Frames · lange Intervalle", "\(r.frames) · \(r.longIntervals)"))
            facts.append(("Verspätete Callbacks", "\(r.lateCallbacks)"))
        }
        #endif
        facts.append(("App-Version", session.appVersion))
        facts.append(("Session-ID", String(session.id.uuidString.prefix(8)) + "…"))
        return facts
    }
}
#endif
