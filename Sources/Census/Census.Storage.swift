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

extension Census.Storage {
    public static var bound: Cardinal { 1_500_000_000 }
}
