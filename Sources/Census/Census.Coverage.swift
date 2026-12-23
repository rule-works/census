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
    public struct Coverage: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let platform: String
        public let run: String
        public let at: Time.Instant
        public let state: Census.Check.State
        public let lines: Lines
        public let passed: Bool
        public let functions: [Function]
        @Default(0) public let generated: Cardinal
    }
}

extension Census.Coverage {
    public var executed: Int { Int(executed: self) }

    public var never: Int { Int(never: self) }

    public var absent: Int { Int(absent: self) }

    public var targets: [String] { .init(targets: self) }
}

extension Int {
    init(executed coverage: Census.Coverage) {
        self = coverage.functions.count { $0.state == .executed }
    }

    init(never coverage: Census.Coverage) {
        self = coverage.functions.count { $0.state == .never }
    }

    init(absent coverage: Census.Coverage) {
        self = coverage.functions.count { $0.state == .absent }
    }
}

extension Array where Element == String {
    init(targets coverage: Census.Coverage) {
        var seen: Set<String> = []
        self = coverage.functions.map(\.target).filter { seen.insert($0).inserted }
    }
}

extension Census.Coverage: JSON.Coded {}
