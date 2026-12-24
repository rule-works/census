public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Sweep
public import Time

extension Census {
    @Coded
    public struct Result: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let kind: Census.Check.Kind
        public let state: Census.Check.State
        public let reason: Reason?
        public let detail: String
        public let tests: Cardinal?
        public let passed: Cardinal?
        public let untested: String?
        public let unpassed: [Sweep::Sweep.Unpassed]?
        public private(set) var outcome: Census.Check.Outcome
        public private(set) var ground: Census.Check.Ground?
        public let testSeconds: Cardinal?
        public let seconds: Cardinal?
        public let run: String
        public let at: Time.Instant

        public init(
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            kind: Census.Check.Kind,
            state: Census.Check.State,
            reason: Reason? = nil,
            detail: String,
            tests: Cardinal? = nil,
            passed: Cardinal? = nil,
            untested: String? = nil,
            unpassed: [Sweep::Sweep.Unpassed]? = nil,
            outcome: Census.Check.Outcome? = nil,
            ground: Census.Check.Ground? = nil,
            testSeconds: Cardinal? = nil,
            seconds: Cardinal? = nil,
            run: String,
            at: Time.Instant
        ) {
            self.repository = repository
            self.head = head
            self.kind = kind
            self.state = state
            self.reason = reason ?? Reason(state: state, detail: detail)
            self.detail = detail
            self.tests = tests
            self.passed = passed
            self.untested = untested
            self.unpassed = unpassed
            self.outcome = outcome ?? Census.Check.Outcome(state: state, kind: kind, tests: tests, passed: passed, untested: untested)
            self.ground = ground ?? Census.Check.Ground(state: state, detail: detail)
            self.testSeconds = testSeconds
            self.seconds = seconds
            self.run = run
            self.at = at
        }
    }
}

extension Census.Result {
    public func grounded(_ ground: Census.Check.Ground) -> Self {
        var grounded = self
        grounded.ground = ground
        return grounded
    }

    public func judged(by exceptions: [Census.Exception.Held]) -> Self {
        let held = check.judged(by: exceptions)
        var judged = self
        judged.outcome = held.outcome
        judged.ground = held.ground
        return judged
    }
}

extension Census.Result {
    public var check: Census.Check { .init(result: self) }
}

extension Census.Check {
    init(result: Census.Result) {
        self.init(
            repository: result.repository,
            head: result.head,
            kind: result.kind,
            state: result.state,
            detail: result.detail,
            tests: result.tests,
            passed: result.passed,
            untested: result.untested,
            run: result.run,
            at: result.at
        )
    }
}

extension Census.Result: JSON.Coded {}

extension Census.Result {
    public var failing: [String]? { unpassed.map { tests in tests.filter { $0.outcome == .failed }.map(\.test) } }
}
