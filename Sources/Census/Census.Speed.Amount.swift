public import Cardinal
import Product_Macro

extension Census.Speed {
    @Memberwise
    public struct Amount: Hashable, Sendable {
        public let suite: String
        public let metric: Census.Measure.Metric
        public let before: Cardinal
        public let after: Cardinal
    }
}

extension Census.Speed.Amount {
    var key: Key { .init(suite: suite, metric: metric) }
}
