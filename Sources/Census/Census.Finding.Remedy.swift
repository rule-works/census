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

extension Census.Finding.Remedy {
    static let requirement = "a protocol requires the member of its own type"
    static let platforms = "no two of the copies are compiled for one platform"
    static let unread = "whether the compiler would write it is not known"

    public var isUnrepairable: Bool { kind == .nothing && (named == Self.requirement || named == Self.platforms) }
}

extension Census.Finding.Remedy: CustomStringConvertible {
    public var description: String { kind.phrase + ": " + named }
}

extension Census.Finding.Remedy {
    public var isComputed: Bool { kind != .nothing }
}

extension Census.Finding.Remedy: JSON.Coded {}
