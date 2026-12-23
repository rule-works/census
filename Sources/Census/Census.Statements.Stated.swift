public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Statements {
    @Coded
    @Memberwise
    public struct Stated: Hashable, Sendable {
        public let stated: Cardinal
    }
}

extension Census.Statements.Stated: JSON.Coded {}
