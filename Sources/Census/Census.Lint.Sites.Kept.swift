public import Cardinal
public import JSON
import JSON_Macros

extension Census.Lint.Sites {
    @Coded
    public struct Kept: Hashable, Sendable {
        public let tool: Census.Lint.Tool
        public let rule: String
        public let severity: Census.Lint.Severity
        public let findings: Cardinal
        public let kept: Cardinal

        public init(tool: Census.Lint.Tool, rule: String, severity: Census.Lint.Severity, findings: Cardinal, kept: Cardinal) {
            self.tool = tool
            self.rule = rule
            self.severity = severity
            self.findings = findings
            self.kept = kept
        }
    }
}

extension Census.Lint.Sites.Kept: JSON.Coded {}
