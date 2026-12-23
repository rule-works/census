import Product_Macro
public import Tagged

extension Census.Catalogue {
    @Memberwise
    public struct Unclassed: Hashable, Sendable {
        public let revision: Census.Revision.ID
        public let package: Census.Package.ID
    }
}
