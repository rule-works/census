extension Census.Statements.Refusal {
    public enum Kind: String, Hashable, Sendable {
        case refused
        case passing
        case failed
    }
}
