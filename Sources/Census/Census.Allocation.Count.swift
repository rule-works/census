public import Cardinal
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
    public struct Count: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let target: String
        public let call: String
        public let count: Cardinal
        public let expected: Cardinal
        public let held: Bool
        public let run: String
        public let at: Time.Instant
    }
}

extension Census.Allocation.Count: JSON.Coded {}
