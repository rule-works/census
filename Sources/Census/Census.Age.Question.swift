import Product_Macro

extension Census.Age {
    @Memberwise
    public struct Question: Hashable, Sendable {
        @Default(nil) public let run: Census.Run.ID?
        @Default(nil) public let repository: Census.Repository.ID?
    }
}
