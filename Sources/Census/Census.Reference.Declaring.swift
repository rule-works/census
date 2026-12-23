public import Package
import Product_Macro
public import Tagged

extension Census.Reference {
    @Memberwise
    public struct Declaring: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
    }
}
