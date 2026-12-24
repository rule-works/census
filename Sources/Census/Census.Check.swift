public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Time

extension Census {
    @Coded
    public struct Check: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let kind: Kind
        public let state: State
        public let since: Time.Instant
        public let detail: String
        public let tests: Cardinal?
        public let passed: Cardinal?
        public let untested: String?
        public private(set) var outcome: Outcome
        public private(set) var ground: Ground?
        public let run: String
        public let at: Time.Instant

        public init(
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            kind: Kind,
            state: State,
            since: Time.Instant? = nil,
            detail: String,
            tests: Cardinal? = nil,
            passed: Cardinal? = nil,
            untested: String? = nil,
            outcome: Outcome? = nil,
            ground: Ground? = nil,
            run: String,
            at: Time.Instant
        ) {
            self.repository = repository
            self.head = head
            self.kind = kind
            self.state = state
            self.since = since ?? at
            self.detail = detail
            self.tests = tests
            self.passed = passed
            self.untested = untested
            let unread = Bool(unread: kind, state: state, detail: detail, at: at)
            self.outcome = outcome ?? (unread ? .notMeasured : Outcome(state: state, kind: kind, tests: tests, passed: passed, untested: untested))
            self.ground = ground ?? Ground(state: state, detail: detail)
            self.run = run
            self.at = at
        }
    }
}

extension Census.Check {
    public init(
        repository: Census.Repository.ID,
        head: Git.Object.ID,
        kind: Kind,
        state: State,
        since: Time.Instant?,
        detail: String,
        tests: Cardinal?,
        passed: Cardinal?,
        untested: String?,
        run: String,
        at: Time.Instant
    ) {
        self.init(
            repository: repository,
            head: head,
            kind: kind,
            state: state,
            since: since,
            detail: detail,
            tests: tests,
            passed: passed,
            untested: untested,
            outcome: nil,
            ground: nil,
            run: run,
            at: at
        )
    }
}

extension Census.Check {
    public init?(lint counts: [Census.Lint]) {
        guard let newest = counts.max(by: { $0.at.seconds < $1.at.seconds }) else { return nil }
        let held = counts.filter { $0.head == newest.head && $0.measured }
        let found = held.filter { $0.findings > 0 }
        self.init(
            repository: newest.repository,
            head: newest.head,
            kind: .lint,
            state: found.isEmpty ? .green : .red,
            detail: found.isEmpty ? "zero findings" : Census.Lint.named(found),
            run: newest.run,
            at: newest.at
        )
    }
}

extension Census.Check {
    public func judged(by answers: [Census.Conformances.Answer], at answered: Git.Object.ID, refusing verdicts: [Census.Verdict]) -> Self {
        guard kind == .conformances, !outcome.isPassing, state == .green || state == .red, answered == head else { return self }
        let open = answers.filter(\.isOpen)
        let refused = Set(verdicts.filter { $0.report == .conformance }.map(\.key))
        guard !open.isEmpty, open.allSatisfy({ refused.contains(Census.Verdict.key(conformance: $0, of: repository)) }) else { return self }
        var judged = self
        judged.outcome = .passed
        judged.ground = .init(cause: .refusal, name: "\(open.count) refused with a reason")
        return judged
    }
}

extension Census.Check {
    public var isUnproven: Bool { Bool(unproven: self) }

    public var isProvenGreen: Bool { Bool(provenGreen: self) }
}

extension Bool {
    init(unproven check: Census.Check) {
        self = check.state == .green && check.outcome == .notMeasured
    }

    init(provenGreen check: Census.Check) {
        self = check.state == .green && check.outcome != .notMeasured
    }
}

extension Census.Check {
    public func grounded(_ ground: Ground) -> Self {
        var grounded = self
        grounded.ground = ground
        return grounded
    }

    public func judged(by exceptions: [Census.Exception.Held]) -> Self {
        guard state == .excepted, let held = exceptions.excepting(repository, from: kind) else { return self }
        var judged = self
        judged.outcome = .doesNotApply
        judged.ground = .init(cause: .exception, name: held.exception.issue.description)
        return judged
    }
}

extension Census.Check: JSON.Coded {}
