extension Census.RFC {
    public enum Relation: String, CaseIterable, Hashable, Sendable {
        case replaced
        case changed
    }
}

extension Census.RFC.Relation: CustomStringConvertible {
    public var description: String { rawValue }
}
