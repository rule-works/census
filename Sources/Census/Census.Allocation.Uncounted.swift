public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Time

extension Census.Allocation {
    @Coded
    public struct Uncounted: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let target: String
        public let declaration: String
        public let reason: String
        public let run: String
        public let at: Time.Instant

        public init(
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            target: String,
            declaration: String,
            reason: String,
            run: String,
            at: Time.Instant
        ) {
            self.repository = repository
            self.head = head
            self.target = target
            self.declaration = declaration
            self.reason = reason
            self.run = run
            self.at = at
        }
    }
}

extension Census.Allocation.Uncounted: JSON.Coded {}
