public import Cardinal
public import Git
import Product_Macro
public import Time

extension Census {
    // UNFROZEN: A record of fields still being designed.
    @Memberwise
    public struct Speed: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let baseline: Git.Object.ID
        public let platform: Census.Check.Kind
        public let load: Census.Measure.Load
        public let run: String
        public let at: Time.Instant
        public let amounts: [Amount]
    }
}

extension Census.Speed {
    public var original: [Census.Measure] {
        amounts.map { amount in
            .init(
                repository: repository,
                head: baseline,
                platform: platform,
                suite: amount.suite,
                metric: amount.metric,
                value: amount.before,
                load: load,
                run: run,
                at: at
            )
        }
    }

    public func measures(reached: [Amount.Key: Census.Measure.Factor] = [:]) -> [Census.Measure] {
        amounts.map { amount in
            let factor = Census.Measure.Factor(before: amount.before, after: amount.after)
            return .init(
                repository: repository,
                head: head,
                platform: platform,
                suite: amount.suite,
                metric: amount.metric,
                value: amount.after,
                load: load,
                before: amount.before,
                factor: factor,
                reached: reached[amount.key].map { min($0, factor) } ?? factor,
                run: run,
                at: at
            )
        }
    }
}
