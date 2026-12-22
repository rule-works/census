public import JSON

extension Census.Age.Fact {
    public enum Source: String, CaseIterable, Hashable, Sendable {
        case interface
        case lint
        case check
    }
}

extension Census.Age.Fact.Source: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Age.Fact.Source: LosslessStringConvertible {
    public init?(_ description: String) {
        self.init(rawValue: description)
    }
}

extension Census.Age.Fact.Source: JSON.Coded {}
