import Product_Macro

extension Census.Usage.Facts {
    @Memberwise
    public struct Declaration: Hashable, Sendable {
        public let target: Census.Revision.Exposed
        public let path: Census.Declaration.Path
        public let kind: Census.Declaration.Kind
        public let associated: [String]
        public let inherits: [String]
        public let file: String
        public let line: Int
    }
}
