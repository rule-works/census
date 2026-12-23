public import JSON
import JSON_Macros
import Product_Macro

extension Census {
    @Coded
    @Memberwise
    public struct Age: Hashable, Sendable {
        public let run: Census.Run?
        @Default([]) public let facts: [Fact]
    }
}

extension Census.Age: JSON.Coded {}
