public import Cardinal
public import Package
import Product_Macro
public import Tagged

extension Census.Member {
    @Memberwise
    public struct Use: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let name: String
        public var count: Cardinal = 1
    }
}
