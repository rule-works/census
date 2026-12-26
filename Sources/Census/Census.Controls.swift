import Cardinal
import Git
import Package
import Path
import Product_Macro
import Tagged
import Time

extension Census {
    // UNFROZEN: One made-up package for each check and rule census decides from stored facts; gains a field for each new one.
    @Memberwise
    public struct Controls: Hashable, Sendable {
        public var replay: Census.Replay
        public var lint: [Census.Lint]
        public var conformances: Census.Check
        public var answers: [Census.Conformances.Answer]
        public var verdicts: [Census.Verdict]
        public var graph: Census.Graph
        public var parted: Census.Revision.Facts
        public var resolved: [Census.Reference.Resolved]
        public var copies: [Census.Copy.Place]
    }
}

extension Census.Controls {
    public static let unmeasured = "not measured: the made-up package that must fail did not fail for its stated reason"

    public static let kinds: [Census.Check.Kind] = [.conformances, .lint, .replay]

    public static let rules: [Census.Rule] = [.packageCycle] + Census.Rule.ratchets

    public static let made: Self = {
        let repository = Census.Repository.ID("invented/must-fail")
        let package = Census.Package.ID(repository.underlying)
        let back = Census.Package.ID("invented/must-fail-back")
        let first = made(commit: "1")
        let second = made(commit: "2")
        let at = Time.Instant(secondsSinceUnixEpoch: 0)
        return .init(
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
            verdicts: [],
            graph: .init(
                nodes: [.init(revision: 0, package: package, class: .atom), .init(revision: 1, package: back, class: .atom)],
                edges: [],
                candidates: [],
                uses: [
                    .init(source: 0, target: 1, within: "MustFail", product: "MustFailBack"),
                    .init(source: 1, target: 0, within: "MustFailBack", product: "MustFail"),
                ]
            ),
            parted: .init(
                revision: .init(repository: .init(id: repository, origin: nil, organization: "invented"), commit: first),
                products: [.init(package: package, name: "MustFail", targets: ["MustFail"])],
                targets: [.init(package: package, name: "MustFail", path: "Sources/MustFail")],
                declarations: ["First", "Second"].map {
                    .init(package: package, target: "MustFail", path: [$0], kind: .struct, file: "Sources/MustFail/MustFail.swift")
                }
            ),
            resolved: [
                .init(
                    package: package,
                    target: "MustFail",
                    from: ["First"],
                    position: .stored,
                    type: ["Value"],
                    declaring: .init(package: "invented/elsewhere", target: "Elsewhere")
                )
            ],
            copies: [(repository, package), (.init(back.underlying), back)].map { repository, package in
                .init(
                    repository: repository,
                    copy: .init(package: package, target: "MustFail", declaration: "MustFail.value()", digest: "1", words: ["value"])
                )
            }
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

extension Census.Controls {
    public func fails(_ rule: Census.Rule) -> Bool {
        let package = Census.Package.ID("invented/must-fail")
        let repository = Census.Repository.ID(package.underlying)
        switch rule {
        case .packageCycle:
            let reasons = [Census.Repository.ID: [Census.Readiness.Reason]](refusing: [], cycles: graph.findings(of: rule))
            let cycle =
                "invented/must-fail → invented/must-fail-back (target MustFail, product MustFailBack, no trait)"
                + " → invented/must-fail (target MustFailBack, product MustFail, no trait)"
            let refused = Census.Readiness.Reason(kind: .rule(rule), state: .red, text: cycle)
            return reasons == [repository: [refused], "invented/must-fail-back": [refused]]

        case .unlinkedParts:
            let found = [Census.Parts](parted: parted, resolved: resolved, users: .init([], tests: []))
                .map { Census.Finding(rule: rule, package: $0.package, detail: "\($0.target): \(Census.Parts.described($0))") }
            return Self.refuses(found, of: rule, in: repository, as: "red, MustFail: 2 parts share no type: ")

        case .bodyCopy:
            return Self.refuses(
                .init(copying: copies),
                of: rule,
                in: repository,
                as: "red, MustFail: MustFail.value() has the same body as invented/must-fail-back MustFail: MustFail.value()"
            )

        default:
            return !Census.Rule.ratchets.contains(rule)
        }
    }

    private static func refuses(_ found: [Census.Finding], of rule: Census.Rule, in repository: Census.Repository.ID, as text: String) -> Bool {
        let risen = [Census.Finding](risen: .init(found, by: [], open: [])) { name, ratchet in
            name == repository.underlying && ratchet == rule
        }
        let reasons = [Census.Repository.ID: [Census.Readiness.Reason]](refusing: risen, cycles: [])
        guard reasons.count == 1, let refused = reasons[repository], refused.count == 1 else { return false }
        return refused[0].kind == .rule(rule) && refused[0].state == .red && refused[0].text.hasPrefix(text)
    }
}
