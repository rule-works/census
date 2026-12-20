extension Census {
    public enum Absence: Swift.String, Swift.Error, Swift.Sendable, Swift.Equatable {
        case notFound
        case unreadable
        case unreachable
    }
}

extension Census.Absence: Swift.CustomStringConvertible {
    public var description: Swift.String {
        switch self {
        case .notFound: "not held by the census"
        case .unreadable, .unreachable: "the census could not be read just now; try again"
        }
    }
}
