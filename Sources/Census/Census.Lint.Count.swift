public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Time

extension Census.Lint {
    @Coded
    public struct Count: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let tool: Census.Lint.Tool
        public let rule: String
        public let severity: Census.Lint.Severity
        public let findings: Cardinal
        public let run: String
        public let at: Time.Instant

        public init(
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            tool: Census.Lint.Tool,
            rule: String,
            severity: Census.Lint.Severity,
            findings: Cardinal,
            run: String,
            at: Time.Instant
        ) {
            self.repository = repository
            self.head = head
            self.tool = tool
            self.rule = rule
            self.severity = severity
            self.findings = findings
            self.run = run
            self.at = at
        }
    }
}

extension Census.Lint.Count: JSON.Coded {}
