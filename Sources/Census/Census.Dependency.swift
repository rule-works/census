public import JSON
import JSON_Macros
import JSON_Tagged
public import Package_Manager_Model
import Product_Macro
public import Tagged

extension Census {
    @Coded
    @Memberwise
    public struct Dependency: Hashable, Sendable {
        public let package: Census.Package.ID
        public let identity: Package::Package.Dependency.Evaluation.Identity
        @Default(Kind.url) public let kind: Kind
        public let location: String
        @Default("branch main") public let requirement: String
        @Default(["default"]) public let traits: [String]
        @Default([]) public let conditions: [String]
    }
}

extension Census.Dependency: JSON.Coded {}
