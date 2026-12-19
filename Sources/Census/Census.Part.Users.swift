import Package
import Package_Manager_Model
import Tagged

extension Census.Part {
    public struct Users: Sendable {
        public let named: [Census.Reference.Declaring: [String: Set<String>]]

        public init(_ resolved: [Census.Reference.Resolved], tests: Set<Census.Revision.Exposed>) {
            var named: [Census.Reference.Declaring: [String: Set<String>]] = [:]
            for reference in resolved {
                let from = Census.Revision.Exposed(package: reference.package, target: reference.target)
                let declaring = reference.declaring
                guard from != .init(package: declaring.package, target: declaring.target), !tests.contains(from) else { continue }
                named[declaring, default: [:]][reference.type.description, default: []].insert(reference.target.underlying)
            }
            self.named = named
        }
    }
}

extension Census.Part.Users {
    public init(_ resolved: [Census.Reference.Resolved], of revisions: [Census.Revision.Facts]) {
        let tests = revisions.flatMap { facts in
            facts.targets.filter { $0.kind == .test }.map { Census.Revision.Exposed(package: $0.package, target: $0.name) }
        }
        self.init(resolved, tests: Set(tests))
    }

    public static func users(of types: [String], in declaring: Census.Reference.Declaring, from users: Self) -> [String] {
        let held = users.named[declaring] ?? [:]
        var found: Set<String> = []
        for type in types { found.formUnion(held[type] ?? []) }
        return found.sorted()
    }
}
