import Package
import Tagged

extension Census.Finding.Remedies.Protocols {
    struct Owner: Hashable, Sendable {
        let package: Census.Package.ID
        let path: Census.Declaration.Path
    }
}

extension Census.Finding.Remedies.Protocols.Owner {
    init?(_ holder: Census.Finding.Remedies.Holder) {
        guard let dot = holder.declaration.lastIndex(of: ".") else { return nil }
        self.init(package: holder.package, path: Census.Declaration.Path(dotted: holder.declaration[..<dot]))
    }
}
