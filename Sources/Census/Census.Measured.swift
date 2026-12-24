public import Cardinal
public import Git
import Product_Macro
public import Sweep
public import Time

extension Census {
    @Memberwise
    public struct Measured: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let kind: Census.Check.Kind
        public let measurement: Sweep::Sweep.Measurement
        public let state: Census.Check.State
        public let detail: String
        @Default(nil) public let tests: Cardinal?
        @Default(nil) public let passed: Cardinal?
        @Default(nil) public let untested: String?
        public let run: String
        public let at: Time.Instant
    }
}

extension Census.Measured {
    public static let kept = 4

    public var check: Census.Check {
        .init(
            repository: repository,
            head: head,
            kind: kind,
            state: state,
            since: nil,
            detail: detail,
            tests: tests,
            passed: passed,
            untested: untested,
            run: run,
            at: at
        )
    }
}
