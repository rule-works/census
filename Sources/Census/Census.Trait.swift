import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Trait: Hashable, Sendable {
        public let package: Census.Package.ID
        public let name: String
        @Default([]) public let enables: [String]
    }
}
