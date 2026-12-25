import Package
public import Tagged

extension Census.Part {
    public struct Beneath: Sendable {
        public let named: [Census.Reference.Declaring: Set<Census.Reference.Declaring>]

        public init(_ resolved: [Census.Reference.Resolved]) {
            var named: [Census.Reference.Declaring: Set<Census.Reference.Declaring>] = [:]
            for reference in resolved {
                let from = Census.Reference.Declaring(package: reference.package, target: reference.target)
                guard from != reference.declaring else { continue }
                named[from, default: []].insert(reference.declaring)
            }
            self.named = named
        }
    }
}

extension Census.Part.Beneath {
    public static func packages(under targets: Set<Census.Reference.Declaring>, in beneath: Self) -> Set<Census.Package.ID> {
        var seen = targets
        var waiting = Swift.Array(targets)
        while let target = waiting.popLast() {
            for next in beneath.named[target] ?? [] where seen.insert(next).inserted { waiting.append(next) }
        }
        return Set(seen.map(\.package))
    }
}
