import Product_Macro
public import Tagged

extension Census.Copy {
    @Memberwise
    public struct Place: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let copy: Census.Copy
    }
}
