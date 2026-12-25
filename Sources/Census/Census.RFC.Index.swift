import Product_Macro
public import Time

extension Census.RFC {
    @Memberwise
    public struct Index: Hashable, Sendable {
        public let links: [Link]
        public let at: Time.Instant
    }
}
