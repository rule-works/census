public import JSON
extension Census.Verdict {
    public enum Report: String, CaseIterable, Hashable, Sendable {
        case namesake
        case shape
        case generalBody = "general body"
        case unlinkedParts = "unlinked parts"
        case bodyCopy = "body copy"
        case repeatedPassage = "repeated passage"
        case sharedPassage = "shared passage"
        case lowerPassage = "lower passage"
        case sharedNumber = "shared number"
        case thinning
        case conformance
    }
}

extension Census.Verdict.Report {
    public init?(_ rule: Census.Rule) {
        switch rule {
        case .generalBody: self = .generalBody
        case .unlinkedParts: self = .unlinkedParts
        case .bodyCopy: self = .bodyCopy
        case .repeatedPassage: self = .repeatedPassage
        case .sharedPassage: self = .sharedPassage
        case .lowerPassage: self = .lowerPassage
        case .sharedNumber: self = .sharedNumber
        default: return nil
        }
    }

    public var rule: Census.Rule? { Census.Rule(rawValue: rawValue) }
}

extension Census.Verdict.Report: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Verdict.Report: LosslessStringConvertible {
    public init?(_ description: String) {
        self.init(rawValue: description)
    }
}

extension Census.Verdict.Report: JSON.Coded {
    public static var coder: JSON.Choice<Self> { JSON.Choice() }
}
