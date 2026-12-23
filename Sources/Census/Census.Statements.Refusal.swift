public import JSON
import JSON_Macros
import Product_Macro

extension Census.Statements {
    @Coded
    @Memberwise
    public struct Refusal: Swift.Error, Hashable, Sendable {
        public let kind: Kind
        public let reason: String
    }
}

extension Census.Statements.Refusal {
    public init(_ reason: String) {
        self.init(kind: .refused, reason: reason)
    }
}

extension Census.Statements.Refusal: CustomStringConvertible {
    public var description: String { reason }
}

extension Census.Statements.Refusal: JSON.Coded {}
