public import JSON
extension Census.Check.Ground {
    public enum Cause: String, CaseIterable, Hashable, Sendable {
        case platform
        case nothingToJudge = "nothing-to-judge"
        case exception
        case refusal
        case original
    }
}

extension Census.Check.Ground.Cause: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Check.Ground.Cause: JSON.Coded {
    public static var coder: JSON.Choice<Self> { JSON.Choice() }
}

extension Census.Check.Ground.Cause: LosslessStringConvertible {
    public init?(_ description: String) {
        self.init(rawValue: description)
    }
}
