public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Status {
    @Coded
    @Memberwise
    public struct Platform: Hashable, Sendable {
        public let kind: Census.Check.Kind
        public let green: Cardinal
        public let red: Cardinal
        public let excepted: Cardinal
        @Default(0) public let unexcepted: Cardinal
        @Default(0) public let empty: Cardinal
        @Default(0) public let offplatform: Cardinal
        public let unchecked: Cardinal
    }
}

extension Census.Status.Platform: JSON.Coded {}
