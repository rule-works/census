public import Cardinal
public import Package
import Product_Macro
public import Tagged

extension Census.Reference {
    @Memberwise
    public struct Unresolved: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let written: Census.Reference.Name
        public var count: Cardinal = 1
    }
}
