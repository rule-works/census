public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census.Lint {
    @Coded
    @Memberwise
    public struct Count: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let tool: Census.Lint.Tool
        public let rule: String
        public let severity: Census.Lint.Severity
        public let findings: Cardinal
        public let run: String
        public let at: Time.Instant
    }
}

extension Census.Lint.Count: JSON.Coded {}
