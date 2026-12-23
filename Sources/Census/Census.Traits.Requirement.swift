public import JSON
import JSON_Macros
import JSON_Tagged
public import Package
import Product_Macro

extension Census.Traits {
    @Coded
    @Memberwise
    public struct Requirement: Hashable, Sendable {
        public let product: Package::Package.Product.Name
        public let target: Package::Package.Target.Name
        public let traits: [String]
        public let isNamed: Bool
    }
}

extension Census.Traits.Requirement: JSON.Coded {}
