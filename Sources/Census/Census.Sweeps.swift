public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census {
    @Coded
    @Memberwise
    public struct Sweeps: Hashable, Sendable {
        public let database: Cardinal?
        public let bound: Cardinal?
        public let tables: [Census.Storage.Table]
        public let sweeps: [Census.Sweep.Held]
    }
}

extension Census.Sweeps: JSON.Coded {}
