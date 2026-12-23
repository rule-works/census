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

extension Census.Conformances {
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
