import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Failure: Hashable, Sendable {
        public let package: Census.Package.ID
        public let reason: String
    }
}
