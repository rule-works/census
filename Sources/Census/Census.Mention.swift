public import Package
public import Path
public import Tagged
public import Text

extension Census {
    public struct Mention: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let file: Path
        public let name: String
        public let lines: [Text.Line.Number]

        public init(
            package: Census.Package.ID,
            target: Package::Package.Target.Name,
            file: Path,
            name: String,
            lines: [Text.Line.Number]
        ) {
            self.package = package
            self.target = target
            self.file = file
            self.name = name
            self.lines = lines
        }
    }
}
