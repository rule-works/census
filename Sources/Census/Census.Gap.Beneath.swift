public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Gap {
    @Coded
    @Memberwise
    public struct Beneath: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let users: Cardinal
    }
}

extension Census.Gap.Beneath: JSON.Coded {}
