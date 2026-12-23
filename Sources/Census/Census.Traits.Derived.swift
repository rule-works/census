public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Traits {
    @Coded
    @Memberwise
    public struct Derived: Hashable, Sendable {
        public let package: Census.Package.ID
        public let dependency: Census.Dependency
        public let from: Census.Package.ID
        public let named: [String]
        public let required: [Requirement]
        public let unneeded: [String]
    }
}

extension Census.Traits.Derived: JSON.Coded {}
