public import JSON
extension Census.Verdict {
    public enum Judgement: String, CaseIterable, Hashable, Sendable {
        case duplicate
        case different
    }
}

extension Census.Verdict.Judgement: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Verdict.Judgement: JSON.Coded {}
