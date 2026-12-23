public import JSON
import JSON_Macros
import Product_Macro

extension Census.Interface {
    @Coded
    @Memberwise
    public struct Symbol: Hashable, Sendable {
        public let module: String
        public let kind: String
        public let name: String
        public let declaration: String
        @Default([]) public let conformances: [String]
    }
}

extension Census.Interface.Symbol: JSON.Coded {}
