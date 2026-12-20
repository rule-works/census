public import JSON
extension Census.Worklist.Item {
    public enum Source: Hashable, Sendable {
        case rule(Census.Rule)
        case signal(Census.Signal)
    }
}

extension Census.Worklist.Item.Source: CustomStringConvertible {
    public var description: String {
        switch self {
        case .rule(let rule): rule.rawValue
        case .signal(let signal): signal.rawValue
        }
    }
}

extension Census.Worklist.Item.Source: LosslessStringConvertible {
    public init?(_ description: String) {
        if let rule = Census.Rule(rawValue: description) {
            self = .rule(rule)
        } else if let signal = Census.Signal(rawValue: description) {
            self = .signal(signal)
        } else {
            return nil
        }
    }
}

extension Census.Worklist.Item.Source: CaseIterable {
    public static var allCases: [Self] {
        Census.Rule.allCases.map(Self.rule) + Census.Signal.allCases.map(Self.signal)
    }
}

extension Census.Worklist.Item.Source: JSON.Coded {
    public static var coder: JSON.Choice<Self> { JSON.Choice() }
}
