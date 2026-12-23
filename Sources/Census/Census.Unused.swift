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
    public struct Unused: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let platform: String
        public let run: String
        public let at: Time.Instant
        public let dependents: [String]
        public let symbols: [Symbol]
    }
}

extension Census.Unused {
    public var unused: [Symbol] { .init(unused: self) }

    public var names: Names { .init(self) }
}

extension Array where Element == Census.Unused.Symbol {
    init(unused: Census.Unused) {
        self = unused.symbols.filter { $0.dependents.isEmpty }
    }
}

extension Census.Unused: JSON.Coded {}
