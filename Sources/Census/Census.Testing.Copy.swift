public import JSON
import JSON_Macros
import Product_Macro

extension Census.Testing {
    @Coded
    @Memberwise
    public struct Copy: Hashable, Sendable {
        public let test: Place
        public let below: [Place]
    }
}

extension Census.Testing.Copy: JSON.Coded {}
