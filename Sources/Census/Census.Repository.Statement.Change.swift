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
            case .baseline: stated.baseline = values.baseline
            case .ci: stated.ci = values.ci
            case .role: stated.role = values.role
            case .latest: stated.latest = values.latest
            case .organization: stated.organization = values.organization
            case .layer: stated.layer = values.layer
            case .proof: stated.proof = values.proof
            case .differences: stated.differences = values.differences
            case .tagged: stated.tagged = values.tagged
            case .names: stated.names = values.names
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
            (.baseline, values.baseline != nil),
            (.ci, values.ci != nil),
            (.role, values.role != nil),
            (.latest, values.latest != nil),
            (.organization, values.organization != nil),
            (.layer, values.layer != nil),
            (.proof, values.proof != nil),
            (.differences, values.differences != nil),
            (.tagged, values.tagged != nil),
            (.names, !values.names.isEmpty),
            (.exceptions, !values.exceptions.isEmpty),
        ]
        self.init(values, naming: Set(stated.filter(\.1).map(\.0)))
    }
}
