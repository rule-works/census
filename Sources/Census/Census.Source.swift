import Product_Macro

extension Census {
    @Memberwise
    public struct Source: Hashable, Sendable {
        public let content: String
        @Default([]) public let named: [String]
        @Default([]) public let tested: [String]
    }
}
