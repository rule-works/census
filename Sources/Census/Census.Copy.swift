public import Package
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Copy: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let declaration: String
        public let digest: Census.Member.Digest
        public var words: [String] = []
    }
}

extension Census.Copy {
    public static let tokens = 40
}
