public import JSON
import JSON_Macros
import JSON_Tagged
public import Package

extension Census.Traits {
    @Coded
    public struct Requirement: Hashable, Sendable {
        public let product: Package::Package.Product.Name
        public let target: Package::Package.Target.Name
        public let traits: [String]
        public let isNamed: Bool

        public init(product: Package::Package.Product.Name, target: Package::Package.Target.Name, traits: [String], isNamed: Bool) {
            self.product = product
            self.target = target
            self.traits = traits
            self.isNamed = isNamed
        }
    }
}

extension Census.Traits.Requirement: JSON.Coded {}
