public import Cardinal
public import Git
import Product_Macro
public import Time

extension Census {
    // UNFROZEN: A record of fields still being designed.
    @Memberwise
    public struct Requests: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let run: String
        public let at: Time.Instant
        public let budget: Cardinal
        public let measured: [Census.Allocation.Growth]
        public let unmade: [Census.Allocation.Uncounted]
    }
}

extension Census.Requests {
    public static func budget(memory: Cardinal, atOnce requests: Cardinal) -> Cardinal? {
        requests == 0 ? nil : Cardinal(UInt(memory) / UInt(requests))
    }
}
