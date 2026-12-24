public import Package
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Use: Hashable, Sendable {
        public let source: Census.Revision.ID
        public let target: Census.Revision.ID
        public let within: String
        @Default([]) public let traits: [String]
        @Default(false) public let tested: Bool
        @Default("") public let product: Package::Package.Product.Name
    }
}
