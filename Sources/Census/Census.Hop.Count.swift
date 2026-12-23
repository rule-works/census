public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census.Hop {
    @Coded
    @Memberwise
    public struct Count: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let functions: Cardinal
        public let switches: Cardinal
        public let spawns: Cardinal
        public let unknown: Cardinal
        public let neither: Cardinal
        public let run: String
        public let at: Time.Instant
    }
}

extension Census.Hop.Count: JSON.Coded {}
