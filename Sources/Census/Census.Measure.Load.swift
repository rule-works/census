public import JSON

extension Census.Measure {
    // UNFROZEN: What a fork and its original were given to do; a new kind of load gains a case.
    public enum Load: String, CaseIterable, Hashable, Sendable {
        case benchmarks
        case package
        case tests
    }
}

extension Census.Measure.Load {
    public var isWeak: Bool { self == .tests }
}

extension Census.Measure.Load: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Measure.Load: JSON.Coded {}
