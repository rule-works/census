public import GitHub_API
import Product_Macro
public import Time

extension Census.Placement {
    @Memberwise
    public struct Listing: Hashable, Sendable {
        public let owners: [GitHub.API.Owner.Login]
        public let placements: [Census.Placement]
        public let at: Time.Instant
        public let complete: Bool
        @Default(false) public let `public`: Bool
        @Default([]) public let gone: [GitHub.API.Owner.Login]
        @Default([]) public let unread: [GitHub.API.Owner.Login]
    }
}
