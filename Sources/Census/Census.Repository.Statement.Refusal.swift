extension Census.Repository.Statement {
    public struct Refusal: Swift.Error, Hashable, Sendable {
        public let unplaced: [String]
        public let unreadable: [String]

        public init(unplaced: [String] = [], unreadable: [String] = []) {
            self.unplaced = unplaced
            self.unreadable = unreadable
        }
    }
}

extension Census.Repository.Statement.Refusal: CustomStringConvertible {
    public var description: String {
        guard unreadable.isEmpty else {
            return "census cannot read what its inventory holds of \(unreadable.joined(separator: ", ")), so it writes nothing; a release that reads it, or a migration, comes first"
        }
        return "census's inventory holds none of \(unplaced.joined(separator: ", ")); say where each is held: its visibility and whether it is archived"
    }
}
