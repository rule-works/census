import Sweep
import Tagged
public import Time

extension Array where Element == Census.Standing {
    public init(
        _ present: Census.Standing.Present,
        keyed: [Census.Measured],
        lint: [Census.Lint],
        exceptions: [Census.Exception.Held] = [],
        refused: [Census.Repository.ID: [Census.Readiness.Reason.Kind]] = [:],
        readied: [Census.Repository.ID: Time.Instant] = [:],
        at: Time.Instant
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
        var own: [String: Census.Standing] = [:]
        for package in present.packages {
            let repository = key(package.repository)
            var failed: [Census.Readiness.Reason.Kind] = []
            var waiting: [Census.Readiness.Reason.Kind] = []
            if let head = package.head, present.beneath[repository] != nil {
                for kind in Census.Check.Kind.allCases where kind.isGate {
                    guard let row = rows[.init(repository: .init(repository), kind: kind)] else {
                        waiting.append(.check(kind))
                        continue
                    }
                    if Census.Check.State.refusal(of: row.check, exceptions: excepted[repository] ?? []) != nil {
                        failed.append(.check(kind))
                    }
                }
                let counts = (linted[repository] ?? []).filter { $0.head == head }
                if Census.Lint.Tool.allCases.contains(where: { tool in !counts.contains { $0.tool == tool } }) {
                    waiting.append(.check(.lint))
                }
                if counts.contains(where: { $0.findings > 0 }) { failed.append(.check(.lint)) }
            } else {
                waiting.append(.head)
            }
            failed += refusals[repository] ?? []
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
            return standing
        }
    }
}
