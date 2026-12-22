public import Tagged

extension Census.Catalogue {
    public struct Unclassed: Hashable, Sendable {
        public let revision: Census.Revision.ID
        public let package: Census.Package.ID

        public init(revision: Census.Revision.ID, package: Census.Package.ID) {
            self.revision = revision
            self.package = package
        }
    }
}
