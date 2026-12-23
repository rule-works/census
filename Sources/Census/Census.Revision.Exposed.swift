public import Package
import Product_Macro
public import Tagged

extension Census.Revision {
    @Memberwise
    public struct Exposed: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
    }
}
