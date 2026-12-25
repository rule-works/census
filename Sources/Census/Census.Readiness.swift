public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged
public import Time

extension Census {
    @Coded
    public struct Readiness: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID?
        public let state: Census.Standing.State
        public let missing: [String]
        public let reasons: [Reason]
        public let beneath: [Census.Repository.ID]
        public let readied: Time.Instant?
        public let exceptions: [Census.Exception.Held]
        public var changes: [Census.Interface.Change]?
        public var tag: Census.Interface.Tag?

        init(
            repository: Census.Repository.ID,
            head: Git.Object.ID?,
            state: Census.Standing.State,
            missing: [String],
            reasons: [Reason],
            beneath: [Census.Repository.ID],
            readied: Time.Instant?,
            exceptions: [Census.Exception.Held],
            changes: [Census.Interface.Change]? = nil,
            tag: Census.Interface.Tag? = nil
        ) {
            self.repository = repository
            self.head = head
            self.state = state
            self.missing = missing
            self.reasons = reasons
            self.beneath = beneath
            self.readied = readied
            self.exceptions = exceptions
            self.changes = changes
            self.tag = tag
        }

        public init(
            repository: Census.Repository.ID,
            head: Git.Object.ID?,
            state: Census.Standing.State? = nil,
            reasons: [Reason] = [],
            beneath: [Census.Repository.ID] = [],
            readied: Time.Instant? = nil,
            exceptions: [Census.Exception.Held] = []
        ) {
            self.init(
                repository: repository,
                head: head,
                state: state ?? .init(head: head, reasons: reasons),
                missing: reasons.map(\.description),
                reasons: reasons,
                beneath: beneath,
                readied: readied,
                exceptions: exceptions
            )
        }

        public var isReady: Bool { head != nil && missing.isEmpty }
    }
}

extension Census.Standing.State {
    init(head: Git.Object.ID?, reasons: [Census.Readiness.Reason]) {
        if reasons.contains(where: { $0.state == .red || $0.state == .excepted }) {
            self = .notReady
        } else {
            self = head != nil && reasons.isEmpty ? .ready : .rechecking
        }
    }
}

extension Census.Readiness {
    public init(
        repository: Census.Repository.ID,
        head: Git.Object.ID?,
        standing: Census.Standing?,
        below: [Census.Repository.ID: Census.Standing.State] = [:],
        exceptions: [Census.Exception.Held] = []
    ) {
        let key = repository.underlying.lowercased()
        let exceptions = exceptions.filter { $0.repository.underlying.lowercased() == key }
        guard let head else {
            self.init(repository: repository, head: nil, reasons: [.headless], exceptions: exceptions)
            return
        }
        guard let standing, standing.head == head else {
            self.init(repository: repository, head: head, reasons: [.unread], readied: standing?.readied, exceptions: exceptions)
            return
        }
        var reasons = standing.failed + standing.waiting
        var state = standing.state
        if !standing.beneath.isEmpty {
            let failed = standing.beneath.contains { below[$0] == .notReady }
            reasons.append(.beneath(failed: failed))
            if state == .ready { state = failed ? .notReady : .rechecking }
        }
        self.init(
            repository: repository,
            head: head,
            state: state,
            reasons: reasons,
            beneath: standing.beneath,
            readied: standing.readied,
            exceptions: exceptions
        )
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
