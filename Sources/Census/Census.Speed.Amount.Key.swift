import Product_Macro

extension Census.Speed.Amount {
    @Memberwise
    public struct Key: Hashable, Sendable {
        public let suite: String
        public let metric: Census.Measure.Metric
    }
}
