import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Node: Hashable, Sendable {
        public let revision: Census.Revision.ID
        public let package: Census.Package.ID
        public let `class`: Census.Repository.Class
    }
}
