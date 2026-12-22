public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Time

extension Census.Interface {
    @Coded
    public struct Match: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let module: String
        public let kind: String
        public let name: String
        public let declaration: String
        public let `class`: Census.Repository.Class?
        public let depth: Cardinal?
        public let head: Git.Object.ID?
        public let at: Time.Instant?

        public init(
            repository: Census.Repository.ID,
            module: String,
            kind: String,
            name: String,
            declaration: String,
            class: Census.Repository.Class? = nil,
            depth: Cardinal? = nil,
            head: Git.Object.ID? = nil,
            at: Time.Instant? = nil
        ) {
            self.repository = repository
            self.module = module
            self.kind = kind
            self.name = name
            self.declaration = declaration
            self.class = `class`
            self.depth = depth
            self.head = head
            self.at = at
        }
    }
}

extension Census.Interface.Match: JSON.Coded {}
