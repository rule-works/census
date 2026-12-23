import Product_Macro

extension Census.Signal {
    @Memberwise
    public struct Found: Hashable, Sendable {
        public let signal: Census.Signal
        public let repository: Census.Repository.ID
        public let kind: Census.Check.Kind
        public let detail: String
    }
}
