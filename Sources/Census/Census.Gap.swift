public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census {
    @Coded
    @Memberwise
    public struct Gap: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let platform: Census.Check.Kind
        public let suite: String
        public let metric: Census.Measure.Metric
        public let load: Census.Measure.Load
        public let before: Cardinal
        public let after: Cardinal
        public let factor: Census.Measure.Factor
        public let reached: Census.Measure.Factor
        @Default(0) public let users: Cardinal
        @Default([]) public let beneath: [Beneath]
        public let head: Git.Object.ID
        public let run: String
    }
}

extension Census.Gap {
    public init?(_ measure: Census.Measure, beneath: [Beneath] = []) {
        guard let platform = measure.platform, let load = measure.load, let before = measure.before, let factor = measure.factor,
            let reached = measure.reached
        else { return nil }
        self.init(
            repository: measure.repository,
            platform: platform,
            suite: measure.suite,
            metric: measure.metric,
            load: load,
            before: before,
            after: measure.value,
            factor: factor,
            reached: reached,
            users: beneath.map(\.users).max() ?? 0,
            beneath: beneath,
            head: measure.head,
            run: measure.run
        )
    }

    var weight: Double { Double(UInt(factor.thousandths)) * Double(max(UInt(users), 1)) }

    public static func ranked(_ gaps: [Self]) -> [Self] {
        gaps.sorted { first, second in
            if first.weight != second.weight { return first.weight > second.weight }
            return (first.repository.underlying, first.platform.rawValue, first.suite, first.metric.rawValue)
                < (second.repository.underlying, second.platform.rawValue, second.suite, second.metric.rawValue)
        }
    }
}

extension Census.Gap: JSON.Coded {}
