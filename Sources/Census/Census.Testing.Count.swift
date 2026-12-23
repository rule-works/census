public import Cardinal
public import JSON
import JSON_Macros

extension Census.Testing {
    @Coded
    public struct Count: Hashable, Sendable {
        public let rule: Rule
        public let findings: Cardinal

        public init(rule: Rule, findings: Cardinal) {
            self.rule = rule
            self.findings = findings
        }
    }
}

extension Census.Testing.Count: JSON.Coded {}
