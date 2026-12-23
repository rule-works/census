public import Cardinal
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Kind: Hashable, Sendable {
        public let package: Census.Package.ID
        public let parent: Census.Package.ID
        public let standing: Standing
        @Default(nil) public let round: Cardinal?
    }
}
