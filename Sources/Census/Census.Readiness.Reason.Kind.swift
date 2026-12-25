public import JSON

extension Census.Readiness.Reason {
    // UNFROZEN: the kinds of check and the rules it joins still grow.
    public enum Kind: Hashable, Sendable {
        case head
        case beneath
        case check(Census.Check.Kind)
        case rule(Census.Rule)
    }
}

extension Census.Readiness.Reason.Kind: RawRepresentable, CaseIterable {
    public static var allCases: [Self] { [.head, .beneath] + Census.Check.Kind.allCases.map(Self.check) + Census.Rule.allCases.map(Self.rule) }

    public var rawValue: String {
        switch self {
        case .head: "head"
        case .beneath: "beneath"
        case .check(let kind): kind.rawValue
        case .rule(let rule): rule.rawValue
        }
    }

    public init?(rawValue: String) {
        if rawValue == Self.head.rawValue {
            self = .head
        } else if rawValue == Self.beneath.rawValue {
            self = .beneath
        } else if let kind = Census.Check.Kind(rawValue: rawValue) {
            self = .check(kind)
        } else if let rule = Census.Rule(rawValue: rawValue) {
            self = .rule(rule)
        } else {
            return nil
        }
    }
}

extension Census.Readiness.Reason.Kind: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Readiness.Reason.Kind: JSON.Coded {}
