import Product_Macro
public import Tagged

extension Census.Passage {
    @Memberwise
    public struct Place: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let passage: Census.Passage
    }
}
