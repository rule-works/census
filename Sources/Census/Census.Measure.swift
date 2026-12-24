public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census {
    @Coded
    @Memberwise
    public struct Measure: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        @Default(nil) public let platform: Census.Check.Kind?
        public let suite: String
        public let metric: Metric
        public let value: Cardinal
        @Default(nil) public let load: Load?
        @Default(nil) public let before: Cardinal?
        @Default(nil) public let factor: Factor?
        @Default(nil) public let reached: Factor?
        public let run: String
        public let at: Time.Instant
    }
}

extension Array where Element == Census.Measure {
    public init(_ lint: Census.Lint) {
        guard lint.measured else {
            self = []
            return
        }
        self = [
            .init(
                repository: lint.repository,
                head: lint.head,
                suite: lint.tool.rawValue,
                metric: .findings,
                value: lint.findings,
                run: lint.run,
                at: lint.at
            )
        ]
    }

    public init(_ count: Census.Allocation.Count) {
        self = [
            .init(
                repository: count.repository,
                head: count.head,
                suite: count.target + Census.Measure.separator + count.call,
                metric: .allocations,
                value: count.count,
                run: count.run,
                at: count.at
            )
        ]
    }

    public init(_ hops: Census.Hop.Count) {
        self = [(Census.Measure.Metric.switches, hops.switches), (.spawns, hops.spawns)].map { metric, value in
            .init(repository: hops.repository, head: hops.head, suite: "", metric: metric, value: value, run: hops.run, at: hops.at)
        }
    }
}

extension Census.Measure {
    public static let separator = ": "
}

extension Census.Measure: JSON.Coded {}
