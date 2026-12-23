public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census.Harness {
    @Coded
    @Memberwise
    public struct Result: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let tool: String
        public let verdict: String
        public let reason: String
        public let before: Cardinal
        public let after: Cardinal
        public let run: String
        public let at: Time.Instant
    }
}

extension Census.Harness.Result: JSON.Coded {}
