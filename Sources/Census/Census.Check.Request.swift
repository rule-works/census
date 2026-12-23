public import Git
import Product_Macro
public import Tagged
public import Time

extension Census.Check {
    @Memberwise
    public struct Request: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let kind: Kind
        public let at: Time.Instant
    }
}
