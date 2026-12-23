public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census.Hidden {
    @Coded
    @Memberwise
    public struct Entry: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let function: String
        public let sources: [String]
        public let lines: [String]
        public let run: String
        public let at: Time.Instant
    }
}

extension Census.Hidden.Entry: JSON.Coded {}
