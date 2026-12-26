import Sweep
import Tagged
public import Time

extension Array where Element == Census.Standing {
    public init(
        _ present: Census.Standing.Present,
        keyed: [Census.Measured],
        judged: [Census.Standing.Present.Gate: Census.Check] = [:],
        lint: [Census.Lint],
        exceptions: [Census.Exception.Held] = [],
        refused: [Census.Repository.ID: [Census.Readiness.Reason]] = [:],
        zeroed: Set<String> = [],
        readied: [Census.Repository.ID: Time.Instant] = [:],
        at: Time.Instant,
        controls: Census.Controls = .made
    ) {
        func key(_ repository: Census.Repository.ID) -> String { repository.underlying.lowercased() }
        var rows: [Census.Standing.Present.Gate: Census.Measured] = [:]
        for row in keyed where row.state.isVerdict {
            let gate = Census.Standing.Present.Gate(repository: .init(key(row.repository)), kind: row.kind)
            if present.keys[gate] == row.measurement.key { rows[gate] = row }
        }
        let linted = Dictionary(grouping: lint.filter(\.measured)) { key($0.repository) }
        let excepted = Dictionary(grouping: exceptions) { key($0.repository) }
        let refusals = Dictionary(refused.map { (key($0.key), $0.value) }, uniquingKeysWith: +)
        let before = Dictionary(readied.map { (key($0.key), $0.value) }, uniquingKeysWith: { first, _ in first })
        let judgesLint = controls.fails(.lint)
        let unjudged = Census.Controls.rules.filter { !controls.fails($0) }
        var own: [String: Census.Standing] = [:]
        for package in present.packages {
            let repository = key(package.repository)
            var failed: [Census.Readiness.Reason] = []
            var waiting: [Census.Readiness.Reason] = []
            if let head = package.head {
                if present.beneath[repository] == nil {
                    waiting.append(.unread)
                } else {
                    for kind in Census.Check.Kind.allCases where kind.isGate {
                        let gate = Census.Standing.Present.Gate(repository: .init(repository), kind: kind)
                        guard let row = rows[gate] else {
                            waiting.append(.unchecked(kind).because(present.causes[gate] ?? [.unmeasured]))
                            continue
                        }
                        let check = judged[gate] ?? row.check
                        if let text = Census.Check.State.refusal(of: check, exceptions: excepted[repository] ?? []) {
                            failed.append(.init(check, text: text))
                        }
                    }
                }
                let counts = judgesLint ? (linted[repository] ?? []).filter { $0.head == head } : []
                let isMeasured = Census.Check.Kind.allCases.contains { present.keys[.init(repository: .init(repository), kind: $0)] != nil }
                for tool in Census.Lint.Tool.allCases where !counts.contains(where: { $0.tool == tool }) {
                    waiting.append(.unmeasured(tool).because([isMeasured ? .code : .unmeasured]))
                }
                waiting += unjudged.map(Census.Readiness.Reason.unmeasured)
                if let judged = Census.Lint.judged(counts), judged.state == .red {
                    let lead = zeroed.contains(repository) ? "red, " : ""
                    failed.append(.init(kind: .check(.lint), state: .red, text: "\(lead)\(judged.detail)"))
                }
            } else {
                waiting.append(.headless)
            }
            failed += (refusals[repository] ?? []).filter { reason in
                if case .rule(let rule) = reason.kind { return !unjudged.contains(rule) }
                return true
            }
            let state: Census.Standing.State = !failed.isEmpty ? .notReady : waiting.isEmpty ? .ready : .rechecking
            own[repository] = .init(repository: package.repository, head: package.head, state: state, failed: failed, waiting: waiting)
        }
        self = present.packages.compactMap { package in
            let repository = key(package.repository)
            guard var standing = own[repository] else { return nil }
            standing.beneath = (present.beneath[repository] ?? [])
                .compactMap { own[$0] }
                .filter { $0.state != .ready }
                .map(\.repository)
                .sorted { $0.underlying < $1.underlying }
            standing.readied = standing.isReady ? at : before[repository]
            let failing = (present.beneath[repository] ?? []).compactMap { own[$0] }.reduce(into: Set<Census.Check.Kind>()) { kinds, under in
                for reason in under.failed where reason.isFailing {
                    if case .check(let kind) = reason.kind, kind.isBuild { kinds.insert(kind) }
                }
            }
            return standing.attributed(beneath: failing)
        }
    }
}
