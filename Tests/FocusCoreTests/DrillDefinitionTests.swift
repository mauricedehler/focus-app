import Foundation
import Testing
@testable import FocusCore

@Suite struct DrillDefinitionTests {
    @Test func validFixtureHasNoIssues() {
        #expect(Fixtures.drill().validationIssues().isEmpty)
    }

    @Test func trialBasedDrillNeedsLevelsAndScoring() {
        let issues = Fixtures.drill(levels: [], scoring: nil).validationIssues().map(\.message)
        #expect(issues.contains("trial-based drill needs at least one difficulty level"))
        #expect(issues.contains("trial-based drill needs a scoring configuration"))
    }

    @Test func detectsMultiVariableProgressionStep() {
        let levels = [Fixtures.level(1), Fixtures.level(2, trialsPerBlock: 20, targetProbability: 0.7)]
        let issues = Fixtures.drill(levels: levels, allowed: [.duration, .targetFrequency]).validationIssues()
        #expect(issues.map(\.message) == ["level 1 -> 2 changes several variables: duration, targetFrequency"])
    }

    @Test func detectsNonAllowedProgressionVariable() {
        let levels = [Fixtures.level(1), Fixtures.level(2, targetProbability: 0.7)]
        let issues = Fixtures.drill(levels: levels, allowed: [.duration]).validationIssues()
        #expect(issues.map(\.message) == ["level 1 -> 2 changes non-allowed variables: targetFrequency"])
    }

    @Test func simpleReactionRequiresOnlyTargets() {
        let issues = Fixtures.drill(paradigm: .simpleReaction, levels: [Fixtures.level(1)]).validationIssues()
        #expect(issues.map(\.message).contains("level 1: simple reaction requires target probability 1"))
    }

    @Test func nonTrialParadigmHasNoLevels() {
        let issues = Fixtures.drill(paradigm: .fixation, scoring: nil).validationIssues()
        #expect(issues.map(\.message) == ["fixation drills have no trial difficulty levels"])
        #expect(Fixtures.drill(paradigm: .fixation, levels: [], scoring: nil).validationIssues().isEmpty)
    }

    @Test func changedVariablesMapping() {
        var b = Fixtures.level(2)
        b.timing.minForeperiodMs = 100 // midpoint and range width both change
        #expect(ProgressionRules.changedVariables(from: Fixtures.level(1), to: b) == [.stimulusRate, .temporalPredictability])

        var c = Fixtures.level(2)
        c.distractors = DistractorConfiguration(modality: .visual, type: "peripheral", probability: 0.2)
        #expect(ProgressionRules.changedVariables(from: Fixtures.level(1), to: c) == [.distractorLoad])
        #expect(ProgressionRules.changedVariables(from: Fixtures.level(1), to: Fixtures.level(2)).isEmpty)
    }

    @Test func registryAcceptsValidRejectsInvalidAndDuplicates() throws {
        var registry = DrillRegistry()
        try registry.register(Fixtures.drill())
        #expect(registry.drill(id: "test-fixture") != nil)
        #expect(registry.drills(for: .sustainedAttention).count == 1)
        #expect(registry.drills(for: .workingMemory).isEmpty)
        #expect(throws: DrillRegistryError.duplicateId("test-fixture")) { try registry.register(Fixtures.drill()) }

        var other = DrillRegistry()
        #expect(throws: DrillRegistryError.self) { try other.register(Fixtures.drill(scoring: nil)) }
    }

    @Test func codableRoundTrip() throws {
        let drill = Fixtures.drill()
        let data = try FocusJSON.encoder().encode(drill)
        #expect(try FocusJSON.decoder().decode(DrillDefinition.self, from: data) == drill)
    }

    @Test func evidenceTierOrdering() {
        #expect(EvidenceTier.e0Experimental < .e1Mechanistic)
        #expect(EvidenceTier.e2ResearchSupported < .e3AppValidated)
    }
}
