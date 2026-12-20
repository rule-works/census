public import JSON
extension Census.Coverage.Function {
    @frozen public enum State: String, CaseIterable, Hashable, Sendable {
        case executed
        case never = "never executed"
        case absent
        case generated
    }
}

extension Census.Coverage.Function.State: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Coverage.Function.State: JSON.Coded {}
