public import Package
public import Tagged

extension Census {
    public struct Parts: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let parts: [Census.Part]

        public init(package: Census.Package.ID, target: Package::Package.Target.Name, parts: [Census.Part]) {
            self.package = package
            self.target = target
            self.parts = parts
        }
    }
}

extension Census.Parts {
    public static let classes: [Census.Repository.Class] = [.atom, .composition]

    public static func described(_ parts: Self) -> String {
        "\(parts.parts.count) parts share no type: " + parts.parts.map(Census.Part.described).joined(separator: "; ")
    }
}
