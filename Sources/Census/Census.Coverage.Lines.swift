public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Coverage {
    @Coded
    @Memberwise
    public struct Lines: Hashable, Sendable {
        public let total: Cardinal
        public let executed: Cardinal
    }
}

extension Census.Coverage.Lines: JSON.Coded {}
