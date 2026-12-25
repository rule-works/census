import Cardinal
import Git
import Tagged
import Time

extension Census {
    // UNFROZEN: One made-up package for each check census decides from stored facts; gains a field for each new one.
    public struct Controls: Hashable, Sendable {
        public var growth: Census.Growth
        public var earlier: Census.Growth.Held
        public var replay: Census.Replay
        public var lint: [Census.Lint]
        public var conformances: Census.Check
        public var answers: [Census.Conformances.Answer]
        public var verdicts: [Census.Verdict]

        public init(
            growth: Census.Growth,
            earlier: Census.Growth.Held,
            replay: Census.Replay,
            lint: [Census.Lint],
            conformances: Census.Check,
            answers: [Census.Conformances.Answer],
            verdicts: [Census.Verdict]
        ) {
            self.growth = growth
            self.earlier = earlier
            self.replay = replay
            self.lint = lint
            self.conformances = conformances
            self.answers = answers
            self.verdicts = verdicts
        }
    }
}

extension Census.Controls {
    public static let unmeasured = "not measured: the made-up package that must fail did not fail for its stated reason"

    public static let kinds: [Census.Check.Kind] = [.conformances, .lint, .growth, .replay]

    public static let made: Self = {
        let repository = Census.Repository.ID("invented/must-fail")
        let first = made(commit: "1")
        let second = made(commit: "2")
        let at = Time.Instant(secondsSinceUnixEpoch: 0)
        return .init(
            growth: .init(
                repository: repository,
                head: second,
                run: "",
                at: at,
                isJudged: true,
                allowance: 50,
                targets: [.init(name: "MustFail", lines: 151)],
                commits: [.init(id: second, parents: [first], targets: ["MustFail"], issues: []), .init(id: first, parents: [], targets: [], issues: [])]
            ),
            earlier: .init(head: first, targets: [.init(name: "MustFail", lines: 100)]),
            replay: .init(
                repository: repository,
                head: second,
                run: "",
                at: at,
                resident: [100, 100, 120, 140, 160].map { Cardinal(UInt($0 << 20)) },
                running: 0
            ),
            lint: [.init(repository: repository, head: second, tool: .swiftLinter, findings: 1, run: "", at: at)],
            conformances: .init(repository: repository, head: second, kind: .conformances, state: .red, detail: "1 possible and missing", run: "", at: at),
            answers: [.init(target: "MustFail", type: "MustFail", conformance: "Equatable", state: "possible", finding: "possible and missing")],
            verdicts: []
        )
    }()

    private static func made(commit digit: Character) -> Git.Object.ID {
        guard let id = Git.Object.ID(rawValue: String(repeating: digit, count: 40)) else {
            preconditionFailure("forty hexadecimal digits are an object ID")
        }
        return id
    }
}

extension Census.Controls {
    public func fails(_ kind: Census.Check.Kind) -> Bool {
        switch kind {
        case .growth:
            let (state, detail) = Census.Growth.judged(growth, after: earlier)
            return state == .red && detail.contains("MustFail grew from 100 to 151 lines, more than 50 (commit 222222222222 names no issue)")

        case .replay:
            let (state, detail) = Census.Replay.judged(replay)
            return state == .red && detail.hasPrefix("memory keeps growing across the passes, by 60 MiB after the first;")

        case .lint:
            let judged = Census.Lint.judged(lint)
            return judged?.state == .red && judged?.detail == "1 findings (swift-linter 1)"

        case .conformances:
            return !conformances.isRefused(by: answers, at: conformances.head, refusing: verdicts)

        case .linux, .macos, .windows, .embedded, .linuxRelease, .linuxDefault, .allocations, .validate, .hops, .hidden, .interface, .coverage,
            .laws, .settings, .readme, .ios, .tvos, .watchos, .visionos:
            return true
        }
    }
}
