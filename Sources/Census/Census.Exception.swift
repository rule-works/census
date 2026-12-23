public import JSON
import JSON_Macros
import JSON_Time
import Product_Macro
public import Time

extension Census {
    @Coded
    @Memberwise
    public struct Exception: Hashable, Sendable {
        public let kind: Census.Check.Kind
        public let issue: Issue
        public let who: String
        @Default(nil) public let at: Time.Instant?
    }
}

extension Census.Exception {
    public func at(_ instant: Time.Instant) -> Self {
        .init(kind: kind, issue: issue, who: who, at: instant)
    }
}

extension Census.Exception: JSON.Coded {}
