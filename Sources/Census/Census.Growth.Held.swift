public import Git
import Product_Macro

extension Census.Growth {
    @Memberwise
    public struct Held: Hashable, Sendable {
        public let head: Git.Object.ID
        public let targets: [Target]
    }
}
