public import Cardinal

extension Census.Interface {
    public struct Match: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let module: String
        public let kind: String
        public let name: String
        public let declaration: String
        public let `class`: Census.Repository.Class?
        public let depth: Cardinal?

        public init(
            repository: Census.Repository.ID,
            module: String,
            kind: String,
            name: String,
            declaration: String,
            class: Census.Repository.Class? = nil,
            depth: Cardinal? = nil
        ) {
            self.repository = repository
            self.module = module
            self.kind = kind
            self.name = name
            self.declaration = declaration
            self.class = `class`
            self.depth = depth
        }
    }
}
