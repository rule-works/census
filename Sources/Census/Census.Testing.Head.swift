public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Time
public import Time

extension Census.Testing {
    // UNFROZEN: A record of fields still being designed.
    @Coded
    public struct Head: Hashable, Sendable {
        public let head: Git.Object.ID
        public let platform: String
        public let run: String
        public let at: Time.Instant
        public let counts: [Count]

        public init(head: Git.Object.ID, platform: String, run: String, at: Time.Instant, counts: [Count]) {
            self.head = head
            self.platform = platform
            self.run = run
            self.at = at
            self.counts = counts
        }
    }
}

extension Census.Testing.Head: JSON.Coded {}
