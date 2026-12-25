public import Package
public import Tagged

extension Package::Package.Concept {
    public init(_ repository: Census.Repository.ID) {
        self.init(Package::Package.Name(repository.publisher(before: "-publications") ?? repository.name))
    }

    public init(_ repository: Census.Repository.ID, targets: some Swift.Sequence<Package::Package.Target.Name>) {
        let own = Self(repository)
        guard let publisher = repository.publisher(before: "-api"), !targets.contains(where: { Self($0) == own }) else {
            self = own
            return
        }
        self.init(Package::Package.Name(publisher))
    }

    static func claims(of repository: Census.Repository.ID) -> [Self] {
        let publisher = repository.publisher(before: "-api").map { Self(Package::Package.Name($0)) }
        return [Self(repository)] + (publisher.map { [$0] } ?? [])
    }
}

extension Census.Repository.ID {
    var name: String { underlying.split(separator: "/").last.map(String.init) ?? underlying }

    func publisher(before suffix: String) -> String? {
        let name = name.lowercased()
        guard name.hasSuffix(suffix), name.count > suffix.count else { return nil }
        return String(name.dropLast(suffix.count))
    }
}
