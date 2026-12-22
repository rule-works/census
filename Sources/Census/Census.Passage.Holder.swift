import Package
import Tagged

extension Census.Passage {
    struct Holder: Hashable, Sendable {
        let package: Census.Package.ID
        let target: Package::Package.Target.Name
        let declaration: String
        let number: Digest

        init(_ place: Place, number: Digest) {
            package = place.passage.package
            target = place.passage.target
            declaration = place.passage.declaration
            self.number = number
        }
    }
}

extension Census.Passage.Holder {
    static func name(_ holder: Self) -> String { "\(holder.package.underlying) \(holder.target.underlying): \(holder.declaration)" }
}
