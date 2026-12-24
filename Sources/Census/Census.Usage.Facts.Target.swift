import Package
public import Package_Manager_Model
import Product_Macro

extension Census.Usage.Facts {
    @Memberwise
    public struct Target: Hashable, Sendable {
        public let id: Census.Revision.Exposed
        public let kind: Package::Package.Manifest.Target.Kind
    }
}
