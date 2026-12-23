public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Burden {
    @Coded
    @Memberwise
    public struct User: Hashable, Sendable {
        public let package: Census.Package.ID
        public let products: [Swift.String]
        public let traits: [Swift.String]
        public let built: [Swift.String]
        public let unbuilt: [Swift.String]
        public let resolved: [Swift.String]
        public let kept: [Swift.String]
    }
}

extension Census.Burden.User: JSON.Coded {}
