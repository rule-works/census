import Cardinal
import GitHub_API
import JSON

extension Census.Repository.Statement {
    public struct Change: Hashable, Sendable {
        public var values: Census.Repository.Statement
        public var named: Set<Field>

        public init(_ values: Census.Repository.Statement, naming named: Set<Field> = Set(Field.allCases)) {
            self.values = values
            self.named = named
        }
    }
}

extension Census.Repository.Statement {
    public init(_ held: Census.Repository.Statement, changing change: Change) {
        var stated = held
        let values = change.values
        for field in change.named {
            switch field {
            case .class: stated.class = values.class
            case .governs: stated.governs = values.governs
            case .readme: stated.readme = values.readme
            case .vendor: stated.vendor = values.vendor
            case .clash: stated.clash = values.clash
            case .platforms: stated.platforms = values.platforms
            case .embeddedTarget: stated.embeddedTarget = values.embeddedTarget
            case .upstream: stated.upstream = values.upstream
            case .matches: stated.matches = values.matches
            case .baselines: if values.baselines.isEmpty { stated.baselines = [] } else { stated.add(values.baselines) }
            case .ci: stated.ci = values.ci
            case .role: stated.role = values.role
            case .latest: stated.latest = values.latest
            case .organization: stated.organization = values.organization
            case .layer: stated.layer = values.layer
            case .proof: stated.proof = values.proof
            case .differences: stated.listed = values.listed
            case .tagged: stated.tagged = values.tagged
            case .names: stated.names = values.names
            case .later: stated.later = values.later
            case .exceptions: stated.exceptions = values.exceptions
            }
        }
        self = stated
    }
}

extension Census.Repository.Statement.Change {
    public init(stating values: Census.Repository.Statement) {
        let stated: [(Census.Repository.Statement.Field, Bool)] = [
            (.class, values.class != nil),
            (.governs, values.governs != nil),
            (.readme, values.readme != nil),
            (.vendor, values.vendor != nil),
            (.clash, values.clash != nil),
            (.platforms, !values.platforms.isEmpty),
            (.embeddedTarget, values.embeddedTarget != nil),
            (.upstream, values.upstream != nil),
            (.matches, values.matches != nil),
            (.baselines, !values.baselines.isEmpty),
            (.ci, values.ci != nil),
            (.role, values.role != nil),
            (.latest, values.latest != nil),
            (.organization, values.organization != nil),
            (.layer, values.layer != nil),
            (.proof, values.proof != nil),
            (.differences, values.differences != nil),
            (.tagged, values.tagged != nil),
            (.names, !values.names.isEmpty),
            (.later, !values.later.isEmpty),
            (.exceptions, !values.exceptions.isEmpty),
        ]
        self.init(values, naming: Set(stated.filter(\.1).map(\.0)))
    }
}

extension Census.Repository.Statement.Change {
    public init(_ row: Census.Statements.Repository) throws(Census.Statements.Refusal) {
        self.init(.init(), naming: [])
        Self.take(row.class, as: .class, in: &self) { $0.class = $1 }
        Self.take(row.readme, as: .readme, in: &self) { $0.readme = $1 }
        Self.take(row.vendor, as: .vendor, in: &self) { $0.vendor = $1 }
        Self.take(row.clash, as: .clash, in: &self) { $0.clash = $1 }
        Self.take(row.upstream, as: .upstream, in: &self) { $0.upstream = $1 }
        Self.take(row.matches, as: .matches, in: &self) { $0.matches = $1 }
        Self.take(row.baseline, as: .baselines, in: &self) { $0.baselines = $1.map { [.init(version: $0.version, commit: $0.commit)] } ?? [] }
        Self.take(row.ci, as: .ci, in: &self) { $0.ci = $1 }
        Self.take(row.role, as: .role, in: &self) { $0.role = $1 }
        Self.take(row.latest, as: .latest, in: &self) { $0.latest = $1 }
        Self.take(row.organization, as: .organization, in: &self) { $0.organization = $1 }
        Self.take(row.layer, as: .layer, in: &self) { $0.layer = $1 }
        Self.take(row.governs, as: .governs, in: &self) { $0.governs = $1 }
        Self.take(row.differences, as: .differences, in: &self) { $0.listed = $1 }
        Self.take(row.tagged, as: .tagged, in: &self) { $0.tagged = $1 }
        Self.take(row.target, as: .embeddedTarget, in: &self) { $0.embeddedTarget = $1 }
        Self.take(row.platforms, as: .platforms, in: &self) { $0.platforms = $1 ?? [] }
        Self.take(row.names, as: .names, in: &self) { $0.names = ($1 ?? []).filter { !$0.isEmpty } }
        if row.tests != .kept || row.passing != .kept {
            named.insert(.proof)
            values.proof = try Census.Repository.Statement.Proof(row)
        }
        Self.take(row.later, as: .later, in: &self) { $0.later = $1 ?? [] }
        if let refusal = Census.RFC.Answer.refusal(of: values.later) { throw .init("\(row.repository) \(refusal)") }
        if row.exceptions != .kept {
            named.insert(.exceptions)
            values.exceptions = try (row.exceptions.applied(to: nil) ?? []).map { stated throws(Census.Statements.Refusal) in
                try Census.Exception(stated, of: row.repository)
            }
        }
    }

    private static func take<Value: Equatable>(
        _ change: JSON.Change<Value>,
        as field: Census.Repository.Statement.Field,
        in stated: inout Self,
        into store: (inout Census.Repository.Statement, Value?) -> Void
    ) {
        guard change != .kept else { return }
        stated.named.insert(field)
        store(&stated.values, change.applied(to: nil))
    }

    private static func take<Value: Equatable>(
        _ change: JSON.Change<Census.Statements.Text<Value>>,
        as field: Census.Repository.Statement.Field,
        in stated: inout Self,
        into store: (inout Census.Repository.Statement, Value?) -> Void
    ) {
        guard change != .kept else { return }
        stated.named.insert(field)
        store(&stated.values, change.applied(to: nil)?.value)
    }
}

extension Census.Repository.Statement.Proof {
    init?(_ row: Census.Statements.Repository) throws(Census.Statements.Refusal) {
        let counts = (row.tests.applied(to: nil), row.passing.applied(to: nil))
        if counts.0 == nil, counts.1 == nil { return nil }
        guard let tests = counts.0, let passing = counts.1, let proof = Self(tests: tests, passing: passing) else {
            throw .init("\(row.repository) states upstream-tests and upstream-passing that are no two counts, the second at most the first")
        }
        self = proof
    }
}
