public import Cardinal
import Product_Macro

extension Census.Sweep {
    @Memberwise
    public struct Recorded: Hashable, Sendable {
        public let checks: Cardinal
        public let lint: Cardinal
        @Default(0) public let results: Cardinal
        @Default([]) public let left: [Census.Repository.ID]
    }
}
