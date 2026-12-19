extension Census {
    public struct Part: Hashable, Sendable {
        public let declarations: [String]
        public let users: [String]
        public let isTraced: Bool

        public init(declarations: [String], users: [String], isTraced: Bool = true) {
            self.declarations = declarations
            self.users = users
            self.isTraced = isTraced
        }
    }
}

extension Census.Part {
    public static let shown = 4

    public static func described(_ part: Self) -> String {
        let named = Self.listed(part.declarations)
        guard part.isTraced else { return named + ", no type to trace its users" }
        guard !part.users.isEmpty else { return named + ", used by no target read" }
        return named + ", used by " + Self.listed(part.users)
    }

    static func listed(_ names: [String]) -> String {
        let first = names.prefix(Self.shown).joined(separator: ", ")
        let rest = names.count - Self.shown
        return rest > 0 ? "\(first) and \(rest) more" : first
    }
}
