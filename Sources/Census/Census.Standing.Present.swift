import Sweep
public import Tagged
import Time

extension Census.Standing {
    public struct Present: Sendable {
        public struct Gate: Hashable, Sendable {
            public let repository: Census.Repository.ID
            public let kind: Census.Check.Kind
        }

        public let packages: [Census.Standing.Package]
        public private(set) var keys: [Gate: String] = [:]
        public private(set) var beneath: [String: [String]] = [:]
    }
}

extension Census.Standing.Present {
    public init(packages: [Census.Standing.Package], newest: [Census.Measured]) {
        self.packages = packages
        func name(_ repository: Census.Repository.ID) -> String { String(repository.underlying.split(separator: "/").last ?? "") }
        let owners = Set(packages.compactMap { package in package.repository.underlying.split(separator: "/").first.map(String.init) })
        let organizations = owners.sorted()
        let sourced = packages.filter { $0.source != nil && $0.head != nil }
        let names = Set(sourced.map { name($0.repository) })
        var nodes: [String: Sweep::Sweep.Node] = [:]
        var named: [String: String] = [:]
        for package in sourced.sorted(by: { $0.repository.underlying < $1.repository.underlying }) {
            guard let source = package.source else { continue }
            let own = name(package.repository)
            guard nodes[own] == nil else { continue }
            named[own] = package.repository.underlying.lowercased()
            nodes[own] = Sweep::Sweep.Node(
                name: own,
                content: source.content,
                manifests: .init(named: Set(source.named), tested: Set(source.tested)),
                organizations: organizations
            ).among(names, organizations: organizations)
        }
        var latest: [Census.Check.Kind: Sweep::Sweep.Measurement] = [:]
        var resolved: [Census.Check.Kind: [String: String]] = [:]
        var outside: [Gate: [String]] = [:]
        for row in newest.filter(\.state.isVerdict).sorted(by: { ($0.at.seconds, $0.run) < ($1.at.seconds, $1.run) }) {
            latest[row.kind] = row.measurement
            var pinned: [String] = []
            for pin in row.measurement.outside.split(separator: " ") {
                guard let mark = pin.lastIndex(of: "@") else { continue }
                let repository = String(pin[..<mark])
                let revision = String(pin[pin.index(after: mark)...])
                pinned.append(repository)
                if revision != "unresolved" { resolved[row.kind, default: [:]][repository] = revision }
            }
            outside[.init(repository: .init(row.repository.underlying.lowercased()), kind: row.kind)] = pinned
        }
        for (own, repository) in named {
            guard let subject = Sweep::Sweep.Subject(own, in: nodes) else { continue }
            beneath[repository] = subject.beneath.keys.compactMap { named[$0] }
            for kind in Census.Check.Kind.allCases where kind.isGate {
                let gate = Gate(repository: .init(repository), kind: kind)
                guard let measured = latest[kind], let pinned = outside[gate] else { continue }
                keys[gate] =
                    Sweep::Sweep.Measurement(
                        content: subject.content,
                        beneath: subject.beneath,
                        outside: Dictionary(pinned.map { ($0, resolved[kind]?[$0] ?? "unresolved") }, uniquingKeysWith: { first, _ in first }),
                        compiler: measured.compiler,
                        machine: measured.machine,
                        check: measured.check
                    ).key
            }
        }
    }
}
