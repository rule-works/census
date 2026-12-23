public import Cardinal
public import Git
import Product_Macro
public import Time

extension Census {
    // UNFROZEN: A record of fields still being designed.
    @Memberwise
    public struct Testing: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let platform: String
        public let run: String
        public let at: Time.Instant
        public let counts: [Count]
        public let bodies: [Body]
    }
}
