import Product_Macro

extension Census.Usage.Facts {
    @Memberwise
    public struct Name: Hashable, Sendable {
        public let target: Census.Revision.Exposed
        public let name: String
    }
}
