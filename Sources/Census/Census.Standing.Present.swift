import Sweep
public import Tagged
import Time

extension Census.Standing {
    public struct Present: Sendable {
        public struct Gate: Hashable, Sendable {
            public let repository: Census.Repository.ID
            public let kind: Census.Check.Kind

            public init(repository: Census.Repository.ID, kind: Census.Check.Kind) {
                self.repository = repository
                self.kind = kind
            }
        }

        public let packages: [Census.Standing.Package]
        public private(set) var keys: [Gate: String] = [:]
        public private(set) var causes: [Gate: [Census.Readiness.Cause]] = [:]
        public private(set) var beneath: [String: [String]] = [:]
    }
}

extension Census.Standing.Present {
    public init(packages: [Census.Standing.Package], newest: [Census.Measured], settings: [Census.Standing.Setting] = []) {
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
        let rows = newest.filter(\.state.isVerdict)
        let held = Dictionary(
            rows.map { (Gate(repository: .init($0.repository.underlying.lowercased()), kind: $0.kind), $0) },
            uniquingKeysWith: { first, second in (first.at.seconds, first.run) < (second.at.seconds, second.run) ? second : first }
        )
        var present: [Census.Check.Kind: Census.Standing.Setting] = [:]
        for (kind, rows) in Dictionary(grouping: rows, by: \.kind) { present[kind] = .init(until: kind, newest: rows) }
        for setting in settings { present[setting.kind] = setting }
        for (own, repository) in named {
            guard let subject = Sweep::Sweep.Subject(own, in: nodes) else { continue }
            beneath[repository] = subject.beneath.keys.compactMap { named[$0] }
            for kind in Census.Check.Kind.allCases where kind.isGate {
                let gate = Gate(repository: .init(repository), kind: kind)
                guard let setting = present[kind], let measured = held[gate]?.measurement else { continue }
                let measurement = Sweep::Sweep.Measurement(
                    content: subject.content,
                    beneath: subject.beneath,
                    outside: .init(present: Census.Standing.Setting.pins(measured.outside), of: gate.repository, in: setting),
                    compiler: setting.compiler,
                    machine: setting.machine,
                    check: setting.check
                )
                keys[gate] = measurement.key
                causes[gate] = .init(measured, present: measurement)
            }
        }
    }
}
