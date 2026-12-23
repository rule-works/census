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
    public struct Site: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let tool: Census.Lint.Tool
        public let rule: String
        public let severity: Census.Lint.Severity
        public let file: Git.Path
        public let line: Cardinal
        public let column: Cardinal
        public let message: String
        public let run: String
        public let at: Time.Instant
    }
}

extension Census.Lint.Site {
    public static let longest = 2_000
}

extension Census.Lint.Site: JSON.Coded {}
