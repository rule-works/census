public import Git
import Product_Macro

extension Census.Standing {
    @Memberwise
    public struct Package: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID?
        public let source: Census.Source?
    }
}
