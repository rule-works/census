import Product_Macro

extension Census.Catalogue {
    @Memberwise
    public struct Licence: Hashable, Sendable {
        public let text: String
        public let address: String
        public let label: String
    }
}
