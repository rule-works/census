public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Time

extension Census.Hidden {
    @Coded
    public struct Entry: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let function: String
        public let sources: [String]
        public let lines: [String]
        public let run: String
        public let at: Time.Instant

        public init(
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            function: String,
            sources: [String],
            lines: [String],
            run: String,
            at: Time.Instant
        ) {
            self.repository = repository
            self.head = head
            self.function = function
            self.sources = sources
            self.lines = lines
            self.run = run
            self.at = at
        }
    }
}

extension Census.Hidden.Entry: JSON.Coded {}
