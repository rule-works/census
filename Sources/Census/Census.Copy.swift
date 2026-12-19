public import Package
public import Tagged

extension Census {
    public struct Copy: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let declaration: String
        public let digest: String

        public init(package: Census.Package.ID, target: Package::Package.Target.Name, declaration: String, digest: String) {
            self.package = package
            self.target = target
            self.declaration = declaration
            self.digest = digest
        }
    }
}

extension Census.Copy {
    public static let tokens = 40
}
