extension Census.Placement {
    public enum Answer: Hashable, Sendable {
        case found(Census.Placement)
        case missing
        case unknown
    }
}
