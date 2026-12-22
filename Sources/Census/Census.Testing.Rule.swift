public import JSON

extension Census.Testing {
    // UNFROZEN: The rules that are counted will grow.
    public enum Rule: String, CaseIterable, Hashable, Sendable {
        case met = "J1"
        case paired = "J2"
        case snapshot = "J3"
    }
}

extension Census.Testing.Rule: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Testing.Rule: JSON.Coded {}
