public import Cardinal
import Product_Macro

extension Census.Growth {
    @Memberwise
    public struct Target: Hashable, Sendable {
        public let name: String
        public let lines: Cardinal
    }
}
