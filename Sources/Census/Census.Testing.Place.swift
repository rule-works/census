public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Testing {
    @Coded
    @Memberwise
    public struct Place: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let name: String
        public let file: Git.Path
        public let line: Cardinal
    }
}

extension Census.Testing.Place: JSON.Coded {}
