public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census.Finding {
    @Coded
    @Memberwise
    public struct Level: Hashable, Sendable {
        public let run: Census.Run.ID
        public let at: Time.Instant
        public let rule: Census.Rule
        public let findings: Cardinal
        public let exceptions: Cardinal
    }
}

extension Census.Finding.Level: JSON.Coded {}
