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
        public let reasons: [Reason]
        public let exceptions: [Census.Exception.Held]
        public var changes: [Census.Interface.Change]?
        public var tag: Census.Interface.Tag?

        init(
            repository: Census.Repository.ID,
            head: Git.Object.ID?,
            missing: [String],
            reasons: [Reason],
            exceptions: [Census.Exception.Held],
            changes: [Census.Interface.Change]? = nil,
            tag: Census.Interface.Tag? = nil
        ) {
            self.repository = repository
            self.head = head
            self.missing = missing
            self.reasons = reasons
            self.exceptions = exceptions
            self.changes = changes
            self.tag = tag
        }

        public init(repository: Census.Repository.ID, head: Git.Object.ID?, reasons: [Reason] = [], exceptions: [Census.Exception.Held] = []) {
            self.init(repository: repository, head: head, missing: reasons.map(\.description), reasons: reasons, exceptions: exceptions)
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
            self.init(repository: repository, head: nil, reasons: [.headless], exceptions: exceptions)
            return
        }
        var reasons: [Reason] = []
        let measured = lint.filter { $0.head == head && $0.measured }
        for tool in Census.Lint.Tool.allCases where !measured.contains(where: { $0.tool == tool }) {
            reasons.append(.unmeasured(tool))
        }
        if measured.contains(where: { $0.findings > 0 }) {
            reasons.append(.init(kind: .check(.lint), state: .red, text: "\(zeroed ? "red, " : "")\(Census.Lint.named(measured))"))
        }
        var standing: [Census.Check.Kind: Census.Check] = [:]
        for check in checks.sorted(by: { $0.at.seconds < $1.at.seconds }) where check.head == head {
            if let held = standing[check.kind], held.state.isVerdict, !check.state.isVerdict { continue }
            standing[check.kind] = check
        }
        var latest: [Census.Check.Kind: Census.Check] = [:]
        for check in earlier.sorted(by: { $0.at.seconds < $1.at.seconds }) where check.state.isVerdict { latest[check.kind] = check }
        standing.merge(latest) { atHead, _ in atHead }
        for kind in Census.Check.Kind.allCases where kind.isGate {
            guard let check = standing[kind] else {
                reasons.append(.unchecked(kind))
                continue
            }
            if let text = Census.Check.State.refusal(of: check, exceptions: exceptions) {
                reasons.append(.init(check, text: text))
            }
        }
        reasons += risen.map { .init(kind: .rule($0.rule), state: .red, text: "red, \($0.detail)") }
        for finding in cycles where finding.cycle.contains(where: { $0.underlying.lowercased() == key }) {
            reasons.append(.init(kind: .rule(finding.rule), state: .red, text: finding.detail))
        }
        self.init(repository: repository, head: head, reasons: reasons, exceptions: exceptions)
    }
}

extension Census.Check.State {
    public static func refusal(of check: Census.Check, exceptions: [Census.Exception.Held]) -> String? {
        if check.kind == .validate { return check.state == .green ? nil : check.state.description }
        if check.judged(by: exceptions).outcome.isPassing { return nil }
        return switch check.state {
        case .excepted: "exception without an open issue"
        case .green: "not measured: green without a test count or a reason"
        case .red, .empty, .offplatform, .notbuilt, .notrun: check.state.description
        }
    }
}

extension Census.Readiness: JSON.Coded {}
