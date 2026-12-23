public import Cardinal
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
    public struct Count: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let functions: Cardinal
        public let hidden: Cardinal
        public let unknown: Cardinal
        public let clean: Cardinal
        public let sources: Census.Hidden.Sources
        public let run: String
        public let at: Time.Instant
    }
}

extension Census.Hidden.Count: JSON.Coded {}
