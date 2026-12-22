extension Census.Passage {
    public enum Kind: String, CaseIterable, Hashable, Sendable {
        case statements
        case number
    }
}
