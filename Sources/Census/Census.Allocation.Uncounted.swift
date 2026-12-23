public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census.Allocation {
    @Coded
    @Memberwise
    public struct Uncounted: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let target: String
        public let declaration: String
        public let reason: String
        public let run: String
        public let at: Time.Instant
    }
}

extension Census.Allocation.Uncounted: JSON.Coded {}
