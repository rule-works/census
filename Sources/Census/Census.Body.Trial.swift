public import Package
public import Path
public import Tagged

extension Census.Body {
    public struct Trial: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let `class`: Census.Repository.Class
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let owner: Census.Declaration.Path
        public let member: String
        public let file: Path::Path
        public let line: UInt
        public let named: [Census.Package.ID]
        public let lowest: Census.Package.ID?
        public let outside: [String]
        public var kinds: Set<Kind>

        public init(
            repository: Census.Repository.ID,
            class: Census.Repository.Class,
            package: Census.Package.ID,
            target: Package::Package.Target.Name,
            owner: Census.Declaration.Path,
            member: String,
            file: Path::Path,
            line: UInt,
            named: [Census.Package.ID] = [],
            lowest: Census.Package.ID? = nil,
            outside: [String] = [],
            kinds: Set<Kind> = []
        ) {
            self.repository = repository
            self.class = `class`
            self.package = package
            self.target = target
            self.owner = owner
            self.member = member
            self.file = file
            self.line = line
            self.named = named
            self.lowest = lowest
            self.outside = outside
            self.kinds = kinds
        }
    }
}
