public import JSON
import JSON_Macros
import Product_Macro

extension Census.Unused {
    // UNFROZEN: A record of fields still being designed.
    @Coded
    @Memberwise
    public struct Symbol: Hashable, Sendable {
        public let module: String
        public let name: String
        public let kind: String
        public let word: String
        @Default([]) public let dependents: [String]
    }
}

extension Census.Unused.Symbol: JSON.Coded {}
