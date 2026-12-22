import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged
import Time

extension Census {
    @Coded
    public struct Readiness: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID?
        public let missing: [String]
        public let exceptions: [Census.Exception.Held]

        public init(repository: Census.Repository.ID, head: Git.Object.ID?, missing: [String], exceptions: [Census.Exception.Held] = []) {
            self.repository = repository
            self.head = head
            self.missing = missing
            self.exceptions = exceptions
        }

        public var isReady: Bool { head != nil && missing.isEmpty }
    }
}

extension Census.Readiness {
    public init(
        repository: Census.Repository.ID,
        head: Git.Object.ID?,
        checks: [Census.Check],
        lint: [Census.Lint],
        exceptions: [Census.Exception.Held] = [],
        earlier: [Census.Check] = [],
        zeroed: Bool = false,
        risen: [Census.Finding] = [],
        cycles: [Census.Finding] = []
    ) {
        let key = repository.underlying.lowercased()
        let exceptions = exceptions.filter { $0.repository.underlying.lowercased() == key }
        guard let head else {
            self.init(repository: repository, head: nil, missing: ["no head read"], exceptions: exceptions)
            return
        }
        var missing: [String] = []
        let measured = lint.filter { $0.head == head && $0.measured }
        for tool in Census.Lint.Tool.allCases where !measured.contains(where: { $0.tool == tool }) {
            missing.append("lint: \(tool) not measured")
        }
        if measured.contains(where: { $0.findings > 0 }) {
            missing.append("lint: \(zeroed ? "red, " : "")\(Census.Lint.named(measured))")
        }
        var states: [Census.Check.Kind: Census.Check.State] = [:]
        for check in checks.sorted(by: { $0.at.seconds < $1.at.seconds }) where check.head == head {
            if let held = states[check.kind], held.isVerdict, !check.state.isVerdict { continue }
            states[check.kind] = check.state
        }
        var latest: [Census.Check.Kind: Census.Check.State] = [:]
        for check in earlier.sorted(by: { $0.at.seconds < $1.at.seconds }) where check.state.isVerdict { latest[check.kind] = check.state }
        states.merge(latest) { atHead, _ in atHead }
        for kind in Census.Check.Kind.allCases where kind.isGate {
            guard let state = states[kind] else {
                missing.append("\(kind): no check")
                continue
            }
            if let reason = Census.Check.State.refusal(of: state, kind: kind, repository: repository, exceptions: exceptions) {
                missing.append("\(kind): \(reason)")
            }
        }
        missing += risen.map { "\($0.rule): red, \($0.detail)" }
        for finding in cycles where finding.cycle.contains(where: { $0.underlying.lowercased() == key }) {
            missing.append("\(finding.rule.rawValue): \(finding.detail)")
        }
        self.init(repository: repository, head: head, missing: missing, exceptions: exceptions)
    }
}

extension Census.Check.State {
    public static func refusal(
        of state: Self,
        kind: Census.Check.Kind,
        repository: Census.Repository.ID,
        exceptions: [Census.Exception.Held]
    ) -> String? {
        if kind == .validate { return state == .green ? nil : state.description }
        if state.isPassing { return nil }
        if state == .excepted {
            return exceptions.excepts(repository, from: kind) ? nil : "exception without an open issue"
        }
        return state.description
    }
}

extension Census.Readiness: JSON.Coded {}
