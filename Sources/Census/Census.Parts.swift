public import Package
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Parts: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let parts: [Census.Part]
    }
}

extension Census.Parts {
    public static let classes: [Census.Repository.Class] = [.atom, .composition]

    public static func described(_ parts: Self) -> String {
        "\(parts.parts.count) parts share no type: " + parts.parts.map(Census.Part.described).joined(separator: "; ")
    }
}
