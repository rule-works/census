public import Package
public import Package_Manager_Model
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Product: Hashable, Sendable {
        public let package: Census.Package.ID
        public let name: Package::Package.Product.Name
        @Default(Package::Package.Manifest.Product.Kind.library(.automatic)) public let kind: Package::Package.Manifest.Product.Kind
        public let targets: [Package::Package.Target.Name]
    }
}
