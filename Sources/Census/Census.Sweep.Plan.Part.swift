public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Sweep.Plan {
    @Coded
    @Memberwise
    public struct Part: Hashable, Sendable {
        public let id: String
        public let repositories: [Census.Repository.ID]
    }
}

extension Census.Sweep.Plan.Part: JSON.Coded {}
