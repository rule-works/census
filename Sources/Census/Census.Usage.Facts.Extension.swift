import Product_Macro

extension Census.Usage.Facts {
    @Memberwise
    public struct Extension: Hashable, Sendable {
        public let target: Census.Revision.Exposed
        public let extended: Census.Declaration.Path
        public let conformances: [String]
    }
}
