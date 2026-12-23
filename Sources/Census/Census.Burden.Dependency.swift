public import JSON
import JSON_Macros
import Product_Macro

extension Census.Burden {
    @Coded
    @Memberwise
    public struct Dependency: Hashable, Sendable {
        public let name: Swift.String
        public let targets: [Swift.String]
        public let products: [Swift.String]
        public let traits: [Swift.String]
    }
}

extension Census.Burden.Dependency: JSON.Coded {}
