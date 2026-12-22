public import Package
public import Tagged

extension Census {
    public struct Passage: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let declaration: String
        public let kind: Kind
        public let digest: Digest

        public init(package: Census.Package.ID, target: Package::Package.Target.Name, declaration: String, kind: Kind, digest: Digest) {
            self.package = package
            self.target = target
            self.declaration = declaration
            self.kind = kind
            self.digest = digest
        }
    }
}

extension Census.Passage {
    public typealias Digest = Tagged<Census.Passage, Swift.String>

    public static let tokens = 30
}
