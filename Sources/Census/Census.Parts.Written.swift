public import Package
import Product_Macro
public import Tagged

extension Census.Parts {
    @Memberwise
    public struct Written: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let name: String
        public let expansion: Census.Declaration.Path
    }
}
