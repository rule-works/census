public import JSON
extension Census.Verdict {
    public enum Judgement: String, CaseIterable, Hashable, Sendable {
        case duplicate
        case different
        case moves
        case splits
        case connects
        case removed
        case rule
        case exception
        case refused
    }
}

extension Census.Verdict.Judgement {
    public static func judging(_ report: Census.Verdict.Report) -> [Self] {
        switch report {
        case .namesake, .shape: [.duplicate, .different]
        case .conformance: [.refused]
        case .generalBody, .unlinkedParts, .bodyCopy, .repeatedPassage, .sharedPassage, .lowerPassage, .sharedNumber, .thinning: [.moves, .splits, .connects, .removed, .rule, .exception]
        }
    }
}

extension Census.Verdict.Judgement: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Verdict.Judgement: LosslessStringConvertible {
    public init?(_ description: String) {
        self.init(rawValue: description)
    }
}

extension Census.Verdict.Judgement: JSON.Coded {
    public static var coder: JSON.Choice<Self> { JSON.Choice() }
}
