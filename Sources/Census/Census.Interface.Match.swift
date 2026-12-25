public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census.Interface {
    @Coded
    @Memberwise
    public struct Match: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let module: String
        public let kind: String
        public let name: String
        public let declaration: String
        @Default(nil) public let `class`: Census.Repository.Class?
        @Default(nil) public let depth: Cardinal?
        @Default(nil) public let head: Git.Object.ID?
        @Default(nil) public let at: Time.Instant?
    }
}

extension Census.Interface.Match: JSON.Coded {}
