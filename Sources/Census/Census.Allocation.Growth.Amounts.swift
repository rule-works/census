public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Allocation.Growth {
    @Coded
    @Memberwise
    public struct Amounts: Hashable, Sendable {
        public let calls: Cardinal
        public let bytes: Cardinal
    }
}

extension Census.Allocation.Growth.Amounts: JSON.Coded {}
