public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Time

extension Census.Age {
    @Coded
    public struct Fact: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let source: Source
        public let tool: Census.Lint.Tool?
        public let kind: Census.Check.Kind?
        public let head: Git.Object.ID
        public let at: Time.Instant

        public init(
            repository: Census.Repository.ID,
            source: Source,
            tool: Census.Lint.Tool? = nil,
            kind: Census.Check.Kind? = nil,
            head: Git.Object.ID,
            at: Time.Instant
        ) {
            self.repository = repository
            self.source = source
            self.tool = tool
            self.kind = kind
            self.head = head
            self.at = at
        }
    }
}

extension Census.Age.Fact: JSON.Coded {}
