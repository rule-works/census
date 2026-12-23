public import Package
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Requirement: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        @Default(Kind.product) public let kind: Kind
        public let name: String
        @Default(nil) public let provider: Package::Package.Name?
        @Default([]) public let platforms: [String]
        @Default([]) public let traits: [String]
    }
}
