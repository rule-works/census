public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Finding {
    @Coded
    @Memberwise
    public struct Remedy: Hashable, Sendable {
        public let kind: Kind
        public let named: String
    }
}

extension Census.Finding.Remedy: CustomStringConvertible {
    public var description: String { kind.phrase + ": " + named }
}

extension Census.Finding.Remedy {
    public var isComputed: Bool { kind != .nothing }
}

extension Census.Finding.Remedy: JSON.Coded {}
