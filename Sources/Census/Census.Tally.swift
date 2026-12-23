public import Cardinal

extension Census {
    public struct Tally: Hashable, Sendable {
        public let revisions: Cardinal
        public let packages: Cardinal
        public let dependencies: Cardinal
        public let products: Cardinal
        public let targets: Cardinal
        public let declarations: Cardinal
        public let traits: Cardinal
        public let requirements: Cardinal
        public let imports: Cardinal
        public let failures: Cardinal
        public let written: Cardinal
        public let members: Cardinal
        public let extensions: Cardinal
        public let uses: Cardinal
        public let calls: Cardinal
        public let references: Cardinal
        public let resolved: Cardinal

        public init(
            revisions: Cardinal = 0,
            packages: Cardinal = 0,
            dependencies: Cardinal = 0,
            products: Cardinal = 0,
            targets: Cardinal = 0,
            declarations: Cardinal = 0,
            traits: Cardinal = 0,
            requirements: Cardinal = 0,
            imports: Cardinal = 0,
            failures: Cardinal = 0,
            written: Cardinal = 0,
            members: Cardinal = 0,
            extensions: Cardinal = 0,
            uses: Cardinal = 0,
            calls: Cardinal = 0,
            references: Cardinal = 0,
            resolved: Cardinal = 0
        ) {
            self.revisions = revisions
            self.packages = packages
            self.dependencies = dependencies
            self.products = products
            self.targets = targets
            self.declarations = declarations
            self.traits = traits
            self.requirements = requirements
            self.imports = imports
            self.failures = failures
            self.written = written
            self.members = members
            self.extensions = extensions
            self.uses = uses
            self.calls = calls
            self.references = references
            self.resolved = resolved
        }
    }
}
