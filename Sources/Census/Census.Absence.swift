extension Census {
    public enum Absence: Swift.String, Swift.Error, Swift.Sendable, Swift.Equatable {
        case notFound
        case unreadable
        case unreachable
    }
}
