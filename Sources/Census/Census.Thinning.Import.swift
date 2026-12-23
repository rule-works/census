public import Cardinal
import Product_Macro
public import Tagged

extension Census.Thinning {
    @Memberwise
    public struct Import: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let target: String
        public let module: String
        public let files: Cardinal
    }
}
