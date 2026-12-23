import Product_Macro

extension Census.Repository.Statement {
    @Memberwise
    public struct Refusal: Swift.Error, Hashable, Sendable {
        @Default([]) public let unplaced: [String]
        @Default([]) public let unreadable: [String]
        @Default([]) public let open: [String]
        @Default([]) public let computed: [String]
    }
}

extension Census.Repository.Statement.Refusal: CustomStringConvertible {
    public var description: String {
        guard unreadable.isEmpty else {
            return "census cannot read what its inventory holds of \(unreadable.joined(separator: ", ")), so it writes nothing; a release that reads it, or a migration, comes first"
        }
        guard open.isEmpty else {
            return "\(open.joined(separator: ", ")) is public, and names are stated of a private repository alone"
        }
        guard computed.isEmpty else {
            return "\(computed.joined(separator: ", ")) states atom or composition, and census computes that class from what a library takes; state no class of it"
        }
        return "census's inventory holds none of \(unplaced.joined(separator: ", ")); say where each is held: its visibility and whether it is archived"
    }
}
