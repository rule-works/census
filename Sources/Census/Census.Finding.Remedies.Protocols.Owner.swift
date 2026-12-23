import Package
import Tagged

extension Census.Finding.Remedies.Protocols {
    struct Owner: Hashable, Sendable {
        let package: Census.Package.ID
        let path: Census.Declaration.Path
    }
}
