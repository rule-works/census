public import Cardinal
public import Package
public import Package_Manager_Model
public import Path
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Target: Hashable, Sendable {
        public let package: Census.Package.ID
        public let name: Package::Package.Target.Name
        @Default(Package::Package.Manifest.Target.Kind.regular) public let kind: Package::Package.Manifest.Target.Kind
        public let path: Path::Path?
        @Default(1) public let files: Cardinal
        @Default(1) public let lines: Cardinal
        @Default([]) public let gates: [String]
        @Default([]) public let reads: [String]
    }
}
