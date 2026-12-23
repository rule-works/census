import Package
import Tagged

extension Census.Finding.Remedies {
    struct Holder: Hashable, Sendable {
        let package: Census.Package.ID
        let target: Package::Package.Target.Name
        let declaration: String
    }
}

extension Census.Finding.Remedies.Holder {
    init(_ member: Census.Member) {
        let declaration = member.owner.components.isEmpty ? member.name : "\(member.owner).\(member.name)"
        self.init(package: member.package, target: member.target, declaration: declaration)
    }

    init(_ copy: Census.Copy) {
        self.init(package: copy.package, target: copy.target, declaration: copy.declaration)
    }

    var named: String { "\(package.underlying) \(target.underlying): \(declaration)" }
}
