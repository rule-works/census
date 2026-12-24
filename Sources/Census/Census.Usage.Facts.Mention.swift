import Product_Macro

extension Census.Usage.Facts {
    @Memberwise
    public struct Mention: Hashable, Sendable {
        public let target: Census.Revision.Exposed
        public let from: Census.Declaration.Path
        public let chain: Census.Declaration.Path
    }
}
