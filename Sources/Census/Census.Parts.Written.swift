public import Package
import Product_Macro
public import Tagged

extension Census.Parts {
    /// A top level declaration of a target that a macro of its own package writes into its expansion.
    @Memberwise
    public struct Written: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let name: String
    }
}
