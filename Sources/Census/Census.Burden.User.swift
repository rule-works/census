public import JSON
import JSON_Macros
import JSON_Tagged

extension Census.Burden {
    @Coded
    public struct User: Hashable, Sendable {
        public let package: Census.Package.ID
        public let products: [Swift.String]
        public let traits: [Swift.String]
        public let built: [Swift.String]
        public let unbuilt: [Swift.String]
        public let resolved: [Swift.String]
        public let kept: [Swift.String]

        public init(
            package: Census.Package.ID,
            products: [Swift.String],
            traits: [Swift.String],
            built: [Swift.String],
            unbuilt: [Swift.String],
            resolved: [Swift.String],
            kept: [Swift.String]
        ) {
            self.package = package
            self.products = products
            self.traits = traits
            self.built = built
            self.unbuilt = unbuilt
            self.resolved = resolved
            self.kept = kept
        }
    }
}

extension Census.Burden.User: JSON.Coded {}
