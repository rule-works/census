public import GitHub_API
public import Time

extension Census.Placement {
    public struct Listing: Hashable, Sendable {
        public let owners: [GitHub.API.Owner.Login]
        public let placements: [Census.Placement]
        public let at: Time.Instant
        public let complete: Bool
        public let `public`: Bool
        public let gone: [GitHub.API.Owner.Login]

        public init(
            owners: [GitHub.API.Owner.Login],
            placements: [Census.Placement],
            at: Time.Instant,
            complete: Bool,
            public: Bool = false,
            gone: [GitHub.API.Owner.Login] = []
        ) {
            self.owners = owners
            self.placements = placements
            self.at = at
            self.complete = complete
            self.public = `public`
            self.gone = gone
        }
    }
}
