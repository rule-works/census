public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Time

extension Census.Finding {
    @Coded
    public struct Level: Hashable, Sendable {
        public let run: Census.Run.ID
        public let at: Time.Instant
        public let rule: Census.Rule
        public let findings: Cardinal
        public let exceptions: Cardinal

        public init(run: Census.Run.ID, at: Time.Instant, rule: Census.Rule, findings: Cardinal, exceptions: Cardinal) {
            self.run = run
            self.at = at
            self.rule = rule
            self.findings = findings
            self.exceptions = exceptions
        }
    }
}

extension Census.Finding.Level: JSON.Coded {}
