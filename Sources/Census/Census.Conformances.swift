public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census {
    // UNFROZEN: A record of fields still being designed.
    @Coded
    @Memberwise
    public struct Conformances: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let platform: String
        public let run: String
        public let at: Time.Instant
        public let state: Census.Check.State
        public let types: Cardinal
        public let answers: [Answer]
    }
}

extension Census.Conformances.Answer {
    public var isOpen: Bool { !finding.isEmpty || state == "unknown" }
}

extension Census.Conformances {
    public func refusing(_ verdicts: [Census.Verdict]) -> Self {
        var reasons: [String: String] = [:]
        for verdict in verdicts where verdict.report == .conformance { reasons[verdict.key] = verdict.reason }
        let answered = answers.map { answer in
            guard answer.isOpen, let reason = reasons[Census.Verdict.key(conformance: answer, of: repository)] else { return answer }
            return .init(
                target: answer.target,
                type: answer.type,
                conformance: answer.conformance,
                state: answer.state,
                frozen: answer.frozen,
                generic: answer.generic,
                finding: answer.finding,
                message: answer.message,
                refused: reason
            )
        }
        return .init(repository: repository, head: head, platform: platform, run: run, at: at, state: state, types: types, answers: answered)
    }

    public var findings: [Answer] { .init(findings: self) }

    public func count(_ finding: String) -> Cardinal { Self.count(self, finding) }

    public var unknown: Int { Int(unknown: self) }

    public var absent: Int { Int(absent: self) }

    static func count(_ conformances: Self, _ finding: String) -> Cardinal {
        Cardinal(UInt(conformances.answers.count { $0.finding == finding }))
    }
}

extension Array where Element == Census.Conformances.Answer {
    init(findings conformances: Census.Conformances) {
        self = conformances.answers.filter { !$0.finding.isEmpty }
    }
}

extension Int {
    init(unknown conformances: Census.Conformances) {
        self = conformances.answers.count { $0.state == "unknown" }
    }

    init(absent conformances: Census.Conformances) {
        self = conformances.answers.count { $0.state == "absent" }
    }
}

extension Census.Conformances: JSON.Coded {}
