public import Cardinal
public import Git
public import Time

extension Census {
    // UNFROZEN: A record of fields still being designed.
    public struct Testing: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let platform: String
        public let run: String
        public let at: Time.Instant
        public let counts: [Count]
        public let bodies: [Body]

        public init(
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            platform: String,
            run: String,
            at: Time.Instant,
            counts: [Count],
            bodies: [Body]
        ) {
            self.repository = repository
            self.head = head
            self.platform = platform
            self.run = run
            self.at = at
            self.counts = counts
            self.bodies = bodies
        }
    }
}
