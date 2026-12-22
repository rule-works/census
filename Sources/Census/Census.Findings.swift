public import JSON
import JSON_Macros
import JSON_Tagged

extension Census {
    @Coded
    public struct Findings: Hashable, Sendable {
        public let findings: [Census.Finding]
        public let rules: [Census.Rule.Reading]

        public init(findings: [Census.Finding], rules: [Census.Rule.Reading]) {
            self.findings = findings
            self.rules = rules
        }
    }
}

extension Census.Findings: JSON.Coded {}
