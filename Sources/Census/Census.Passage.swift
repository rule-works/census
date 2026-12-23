public import Package
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Passage: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let declaration: String
        public let kind: Kind
        public let digest: Digest
    }
}

extension Census.Passage {
    public typealias Digest = Tagged<Census.Passage, Swift.String>

    public static let tokens = 30
}
