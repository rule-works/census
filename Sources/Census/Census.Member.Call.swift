public import Cardinal
public import Package
public import Path
import Product_Macro
public import Tagged

extension Census.Member {
    @Memberwise
    public struct Call: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        @Default([]) public let from: Census.Declaration.Path
        @Default("") public let member: String
        public let name: String
        @Default("") public let type: String
        public let file: Path
        public var count: Cardinal = 1
    }
}
