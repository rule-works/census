public import GitHub
public import Time

extension Census.Placement {
    public struct Listing: Hashable, Sendable {
        public let owners: [GitHub.Owner.Login]
        public let placements: [Census.Placement]
        public let at: Time.Instant
        public let complete: Bool
        /// Whether it names every public repository of its owners: one held as public that it leaves out is private now.
        public let `public`: Bool
        public let gone: [GitHub.Owner.Login]

        public init(
            owners: [GitHub.Owner.Login],
            placements: [Census.Placement],
            at: Time.Instant,
            complete: Bool,
            public: Bool = false,
            gone: [GitHub.Owner.Login] = []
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
