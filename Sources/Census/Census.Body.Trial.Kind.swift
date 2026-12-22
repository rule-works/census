extension Census.Body.Trial {
    public enum Kind: String, CaseIterable, Comparable, Hashable, Sendable {
        case standardLibraryOnly = "standard library only"
        case outsideFleetOnly = "modules outside the fleet only"
        case macroTarget = "macro implementation target"
        case testSupport = "test support target"
        case conditioned = "behind a trait or platform condition"
        case joining = "extension joining two other packages"
        case declaration = "body is only a declaration"
    }
}

extension Census.Body.Trial.Kind {
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}
