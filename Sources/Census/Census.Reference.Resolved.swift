public import Cardinal
public import Package
import Product_Macro
public import Tagged

extension Census.Reference {
    @Memberwise
    public struct Resolved: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        @Default([]) public let from: Census.Declaration.Path
        @Default("") public let member: String
        @Default(Census.Reference.Position.body) public let position: Census.Reference.Position
        public let type: Census.Declaration.Path
        public let declaring: Declaring
        @Default(false) public let isAmbiguous: Bool
        public var count: Cardinal = 1
    }
}
