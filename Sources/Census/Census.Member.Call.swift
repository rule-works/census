public import Cardinal
public import Package
public import Path
public import Tagged

extension Census.Member {
    public struct Call: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let from: Census.Declaration.Path
        public let member: String
        public let name: String
        public let type: String
        public let file: Path
        public var count: Cardinal

        public init(
            package: Census.Package.ID,
            target: Package::Package.Target.Name,
            from: Census.Declaration.Path = [],
            member: String = "",
            name: String,
            type: String = "",
            file: Path,
            count: Cardinal = 1
        ) {
            self.package = package
            self.target = target
            self.from = from
            self.member = member
            self.name = name
            self.type = type
            self.file = file
            self.count = count
        }
    }
}
