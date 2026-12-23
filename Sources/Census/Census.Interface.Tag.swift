public import Git
import Git_JSON
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Interface {
    @Coded
    @Memberwise
    public struct Tag: Hashable, Sendable {
        public let name: String
        public let head: Git.Object.ID
    }
}

extension Census.Interface.Tag: JSON.Coded {}
