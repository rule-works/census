public import Cardinal
import Product_Macro

extension Census {
    @Memberwise
    public struct Storage: Hashable, Sendable {
        public let bytes: Cardinal
        public let bound: Cardinal?
        public let tables: [Census.Storage.Table]
    }
}
