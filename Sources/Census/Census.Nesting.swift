import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Nesting: Hashable, Sendable {
        public let revision: Census.Revision.ID
        public let package: Census.Package.ID
        public let path: Census.Declaration.Path
        public let holder: Census.Revision.ID
    }
}
