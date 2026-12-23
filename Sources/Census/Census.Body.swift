public import Package
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Body: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let owner: Census.Declaration.Path
        public let member: String
        @Default(nil) public let highest: Census.Package.ID?
    }
}

extension Census.Body {
    public static let classes: [Census.Repository.Class] = [.product, .instance, .host]

    public static func declaration(_ body: Self) -> String {
        body.owner.components.isEmpty ? body.member : "\(body.owner).\(body.member)"
    }
}
