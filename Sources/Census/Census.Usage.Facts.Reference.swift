import Product_Macro

extension Census.Usage.Facts {
    @Memberwise
    public struct Reference: Hashable, Sendable {
        public let target: Census.Revision.Exposed
        public let from: Census.Declaration.Path
        public let type: Census.Declaration.Path
        public let declaring: Census.Revision.Exposed
    }
}
