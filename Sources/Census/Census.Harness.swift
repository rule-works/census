import Product_Macro
public import Time

extension Census {
    @Memberwise
    public struct Harness: Hashable, Sendable {
        public let tool: String
        public let run: String
        public let rule: String
        public let at: Time.Instant
        public let results: [Result]
    }
}
