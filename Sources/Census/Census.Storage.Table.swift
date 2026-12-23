public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Storage {
    @Coded
    @Memberwise
    public struct Table: Hashable, Sendable {
        public let name: String
        public let bytes: Cardinal
        public let rows: Cardinal
        public let dead: Cardinal
    }
}

extension Census.Storage.Table: JSON.Coded {}
