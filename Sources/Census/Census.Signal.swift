public import JSON

extension Census {
    public enum Signal: String, CaseIterable, Hashable, Sendable {
        case red
        case timeout
        case budget = "test budget"
        case slowdown
        case occasional = "now and then"
        case stopped = "could not run"
    }
}

extension Census.Signal: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Signal {
    public static let limit: Int = 10
    public static let factor: Int = 2
    public static let floor: Int = 30
    public static let days: Int = 7
}

extension Census.Signal: JSON.Coded {}
