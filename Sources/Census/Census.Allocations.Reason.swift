public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Allocations {
    @Coded
    @Memberwise
    public struct Reason: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let reason: String
        public let declarations: Cardinal
    }
}

extension Census.Allocations.Reason: JSON.Coded {}
