public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census {
    @Coded
    @Memberwise
    public struct Loosening: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let commit: Git.Object.ID
        public let file: Git.Path
        public let line: Cardinal
        public let kind: String
        public let test: String
        public let named: Bool
        public let run: String
        public let at: Time.Instant
    }
}

extension Census.Loosening {
    public static var listed: Cardinal { 100 }
}

extension Census.Loosening: JSON.Coded {}
