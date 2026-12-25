import Product_Macro

extension Census.RFC {
    @Memberwise
    public struct Link: Hashable, Sendable {
        public let document: Census.RFC
        public let relation: Relation
        public let later: Census.RFC
    }
}
