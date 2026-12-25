import Product_Macro

extension Census.RFC {
    @Memberwise
    public struct Later: Hashable, Sendable {
        public let document: Census.RFC
        public let relation: Relation
        @Default(nil) public let after: Census.RFC?
    }
}

extension Census.RFC.Later: CustomStringConvertible {
    public var description: String {
        guard let after else { return document.description }
        return "\(document) (which replaced \(after))"
    }
}
