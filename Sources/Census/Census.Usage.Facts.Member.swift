public import Git
import Product_Macro

extension Census.Usage.Facts {
    @Memberwise
    public struct Member: Hashable, Sendable {
        public let target: Census.Revision.Exposed
        public let owner: Census.Declaration.Path
        public let kind: Census.Member.Kind
        public let name: String
        public let access: Census.Access
        public let isStatic: Bool
        public let isStored: Bool
        public let passes: String
        public let file: Git.Path
        public let line: Int
    }
}
