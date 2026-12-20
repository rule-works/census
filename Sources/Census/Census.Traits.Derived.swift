public import JSON
import JSON_Macros
import JSON_Tagged

extension Census.Traits {
    @Coded
    public struct Derived: Hashable, Sendable {
        public let package: Census.Package.ID
        public let dependency: Census.Dependency
        public let from: Census.Package.ID
        public let named: [String]
        public let required: [Requirement]
        public let unneeded: [String]

        public init(
            package: Census.Package.ID,
            dependency: Census.Dependency,
            from: Census.Package.ID,
            named: [String],
            required: [Requirement],
            unneeded: [String]
        ) {
            self.package = package
            self.dependency = dependency
            self.from = from
            self.named = named
            self.required = required
            self.unneeded = unneeded
        }
    }
}

extension Census.Traits.Derived: JSON.Coded {}
