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
    public init?(lint counts: [Census.Lint], controls: Census.Controls = .made) {
        guard let newest = counts.max(by: { $0.at.seconds < $1.at.seconds }), let judged = Census.Lint.judged(counts) else { return nil }
        let holds = controls.fails(.lint)
        self.init(
            repository: newest.repository,
            head: newest.head,
            kind: .lint,
            state: holds ? judged.state : .notrun,
            detail: holds ? judged.detail : Census.Controls.unmeasured,
            run: newest.run,
            at: newest.at
        )
    }
}

extension Census.Check {
    public func judged(
        by answers: [Census.Conformances.Answer],
        at answered: Git.Object.ID,
        refusing verdicts: [Census.Verdict],
        controls: Census.Controls = .made
    ) -> Self {
        guard isRefused(by: answers, at: answered, refusing: verdicts) else { return self }
        var judged = self
        if controls.fails(.conformances) {
            judged.outcome = .passed
            judged.ground = .init(cause: .refusal, name: "\(answers.filter(\.isOpen).count) refused with a reason")
        } else {
            judged.outcome = .notMeasured
            judged.ground = nil
        }
        return judged
    }

    func isRefused(by answers: [Census.Conformances.Answer], at answered: Git.Object.ID, refusing verdicts: [Census.Verdict]) -> Bool {
        guard kind == .conformances, !outcome.isPassing, state == .green || state == .red, answered == head else { return false }
        let open = answers.filter(\.isOpen)
        let refused = Set(verdicts.filter { $0.report == .conformance }.map(\.key))
        return !open.isEmpty && open.allSatisfy { refused.contains(Census.Verdict.key(conformance: $0, of: repository)) }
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
