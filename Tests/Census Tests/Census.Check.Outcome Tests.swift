import Census
import Git
import Testing
import Time

@Suite struct `Census.Check.Outcome Tests` {
    static let head = Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))!
    static let after = Census.Check.Kind.settingsChanged.seconds + 1
    static let before = Census.Check.Kind.settingsChanged.seconds - 1

    static func check(
        _ kind: Census.Check.Kind,
        _ state: Census.Check.State,
        _ detail: Swift.String,
        at: Int64 = after
    ) -> Census.Check {
        .init(repository: "invented/alpha", head: head, kind: kind, state: state, detail: detail, run: "", at: .init(secondsSinceUnixEpoch: at))
    }

    static func counted(_ missing: Int, _ redundant: Int, _ unasked: Int) -> Swift.String {
        "2 types: \(missing) possible and missing, \(redundant) declared and inferred, \(unasked) not asked"
    }

    @Test(
        arguments: [
            (Census.Check.State.green, "the repository has a description, ci.yml is the standard one", after, Census.Check.Outcome.passed),
            (.green, "the repository has a description", after, .passed),
            (.red, "the repository has no description", after, .failed),
            (.red, "ci.yml differs from the standard one", after, .failed),
            (.notrun, "GitHub did not answer about ci.yml", after, .notMeasured),
            (.notrun, "GitHub did not answer about invented/alpha", after, .notMeasured),
            (.green, "main and tags protected", before, .notMeasured),
            (.red, "secret scanning is off", before, .notMeasured),
        ]
    )
    func `settings pass, fail or are not measured`(_ state: Census.Check.State, _ detail: Swift.String, _ at: Int64, _ outcome: Census.Check.Outcome) {
        #expect(Self.check(.settings, state, detail, at: at).outcome == outcome)
    }

    @Test(
        arguments: [
            (Census.Check.State.green, "the README is the generated one", Census.Check.Outcome.passed),
            (.red, "README-GENERATED 1", .failed),
            (.red, "README-NOTICE 1", .failed),
            (.red, "README-INTERFACE-STALE 1", .notMeasured),
            (.red, "README-INTERFACE-STALE 1, README-NOTICE 1", .failed),
            (.notrun, "the shard's time ran out", .notMeasured),
        ]
    )
    func `a README passes, fails or is not measured`(_ state: Census.Check.State, _ detail: Swift.String, _ outcome: Census.Check.Outcome) {
        #expect(Self.check(.readme, state, detail).outcome == outcome)
    }

    @Test(
        arguments: [
            (Census.Check.State.green, counted(0, 0, 0), Census.Check.Outcome.passed),
            (.green, counted(0, 0, 3), .notMeasured),
            (.red, counted(1, 0, 0), .failed),
            (.red, counted(0, 2, 5), .failed),
            (.red, counted(0, 0, 5), .notMeasured),
            (.empty, "no public value type", .doesNotApply),
            (.notrun, "the package does not build", .notMeasured),
        ]
    )
    func `conformances pass, fail or are not measured`(_ state: Census.Check.State, _ detail: Swift.String, _ outcome: Census.Check.Outcome) {
        #expect(Self.check(.conformances, state, detail).outcome == outcome)
    }

    static func answer(_ type: Swift.String, _ conformance: Swift.String, _ state: Swift.String, finding: Swift.String = "") -> Census.Conformances.Answer {
        .init(target: "Pair", type: type, conformance: conformance, state: state, finding: finding)
    }

    static func refusal(_ type: Swift.String, _ conformance: Swift.String, target: Swift.String = "Pair") -> Census.Verdict {
        .init(
            report: .conformance,
            key: Census.Verdict.key(conformance: conformance, type: type, target: target, of: "invented/alpha"),
            judgement: .refused,
            reason: "its order has no meaning"
        )
    }

    @Test func `a conformance refused with its reason passes, only for its exact type and conformance`() {
        let check = Self.check(.conformances, .red, Self.counted(1, 0, 1))
        let answers = [
            Self.answer("Pair", "Hashable", "missing", finding: "possible and missing"),
            Self.answer("Pair.Value", "Equatable", "unknown"),
            Self.answer("Pair", "Sendable", "inferred"),
        ]
        func outcome(_ refusals: [Census.Verdict], at head: Git.Object.ID = Self.head) -> Census.Check.Outcome {
            check.judged(by: answers, at: head, refusing: refusals).outcome
        }
        let both = [Self.refusal("Pair", "Hashable"), Self.refusal("Pair.Value", "Equatable")]
        #expect(outcome(both) == .passed)
        #expect(outcome([both[0]]) == .failed)
        #expect(outcome([both[0], Self.refusal("Pair.Value", "Hashable")]) == .failed)
        #expect(outcome([both[0], Self.refusal("Pair", "Equatable")]) == .failed)
        #expect(outcome([both[0], Self.refusal("Pair.Value", "Equatable", target: "Box")]) == .failed)
        #expect(outcome(both, at: Git.Object.ID(rawValue: Swift.String(repeating: "b", count: 40))!) == .failed)
    }
}
