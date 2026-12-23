public import Cardinal
public import Package
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Reference: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        @Default([]) public let from: Census.Declaration.Path
        @Default("") public let member: String
        public let written: Name
        @Default(Position.body) public let position: Position
        @Default(false) public let isGeneric: Bool
        public var count: Cardinal = 1
    }
}
