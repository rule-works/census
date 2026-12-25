import Census
import Git
import Sweep
import Testing
import Time

@Suite struct `Census.Check.Known Tests` {
    static func check(_ kind: Census.Check.Kind, _ state: Census.Check.State = .red) -> Census.Check {
        .init(
            repository: "invented-forks/owner-coder",
            head: Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))!,
            kind: kind,
            state: state,
            detail: "invented",
            run: "",
            at: .init(secondsSinceUnixEpoch: 1)
        )
    }

    static let known = Census.Check.Known(
        differences: ["test `Box.testAccepted`: it reads the standard", "missing `Coder.gone`: why"],
        original: ["Coder_Tests.Box/testInvalid"]
    )

    static func failed(_ tests: Swift.String...) -> [Sweep::Sweep.Unpassed] {
        tests.map { .init(test: $0, outcome: .failed) }
    }

    @Test(arguments: [
        ("Coder_Tests.Box/testInvalid", true),
        ("Box/testInvalid", true),
        ("Coder_Tests.Box.testInvalid", true),
        ("Coder_Tests.Box/testAccepted", true),
        ("Other_Tests.Box/testInvalid", false),
        ("Box/testMine", false),
        ("testInvalid", false),
    ])
    func `a test is held with and without its module`(_ test: Swift.String, _ held: Swift.Bool) {
        #expect(Self.known.holds(test) == held)
    }

    @Test func `a red run whose failed tests all fail in the original or are accepted passes and names them`() {
        let judged = Self.check(.linuxDefault).judged(failing: Self.failed("Box/testInvalid", "Box/testAccepted"), against: Self.known)
        #expect(judged.state == .green)
        #expect(judged.outcome == .passed)
        #expect(judged.ground?.cause == .original)
        #expect(judged.detail.hasSuffix("Box/testInvalid, Box/testAccepted"))
    }

    @Test func `a test that fails in the fork alone, and a run that named none, stay red`() {
        let check = Self.check(.linux)
        #expect(check.judged(failing: Self.failed("Box/testInvalid", "Box/testMine"), against: Self.known) == check)
        #expect(check.judged(failing: [], against: Self.known) == check)
        #expect(check.judged(failing: nil, against: Self.known) == check)
        #expect(check.judged(failing: [.init(test: "Box/testInvalid", outcome: .skipped)], against: Self.known) == check)
    }

    @Test func `only a red build and test is judged`() {
        let unmeasured = Self.check(.linux, .notrun)
        let lint = Self.check(.lint)
        #expect(unmeasured.judged(failing: Self.failed("Box/testInvalid"), against: Self.known) == unmeasured)
        #expect(lint.judged(failing: Self.failed("Box/testInvalid"), against: Self.known) == lint)
    }
}
