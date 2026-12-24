public import JSON
import JSON_Macros
import Product_Macro

extension Census.Conformances {
    // UNFROZEN: A record of fields still being designed.
    @Coded
    @Memberwise
    public struct Answer: Hashable, Sendable {
        public let target: String
        public let type: String
        public let conformance: String
        public let state: String
        @Default(false) public let frozen: Bool
        @Default(false) public let generic: Bool
        @Default("") public let finding: String
        @Default("") public let message: String
        @Default("") public let refused: String
    }
}

extension Census.Conformances.Answer: JSON.Coded {}
