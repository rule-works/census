public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import Product_Macro
public import Tagged

extension Census.Coverage {
    // UNFROZEN: A record of fields still being designed.
    @Coded
    @Memberwise
    public struct Function: Hashable, Sendable {
        public let target: String
        public let name: String
        @Default(nil) public let file: Git.Path?
        @Default(0) public let line: Line
        @Default(0) public let count: Cardinal
        public let state: State
    }
}

extension Census.Coverage.Function {
    public typealias Line = Tagged<Census.Coverage.Function, Int>
}

extension Census.Coverage.Function: JSON.Coded {}
