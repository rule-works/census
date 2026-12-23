#if SQL
    public import Cardinal
    public import Census
    import Package
    import Package_Manager_Model
    import Path
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Target {
        @Table("targets")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let name: String
            public let kind: String
            public let path: String?
            public let files: Int
            public let lines: Int
            public let concept: String
            public let exposed: Bool
            public let members: Int
            public let gates: String
            public let reads: String

            public init(_ target: Census.Target, revision: Census.Revision.ID, exposed: Bool, members: Cardinal) {
                self.revision = revision.underlying
                package = target.package.underlying
                name = target.name.underlying
                kind = target.kind.rawValue
                path = target.path?.string
                files = Int(clamping: target.files)
                lines = Int(clamping: target.lines)
                concept = Package::Package.Concept(target.name).text
                self.exposed = exposed
                self.members = Int(clamping: members)
                gates = Census.Stored.list(target.gates)
                reads = Census.Stored.list(target.reads)
            }
        }
    }

    extension Census.Target.Record {
        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }

    extension Census.Target.Record {
        static func support(_ target: Definition) -> some SQL::SQL.Query.Expression<Bool> {
            target.name.hasSuffix(" Test Support")
        }

        static func regular(_ target: Definition) -> some SQL::SQL.Query.Expression<Bool> {
            target.kind.eq("regular") && !support(target)
        }

        static func run(_ target: Definition) -> some SQL::SQL.Query.Expression<Bool> {
            let placed: SQL::SQL.Query.Coalesce<Swift.String> = target.path ?? ""
            return target.kind.eq("executable") && !placed.hasPrefix("Tests/") && !placed.hasPrefix("Benchmarks/")
        }

        static func built(
            _ target: Definition,
            by revision: Census.Revision.Record.Definition,
            libraries: [Swift.String?]
        ) -> some SQL::SQL.Query.Expression<Bool> {
            let library: some SQL::SQL.Query.Expression<Bool> = revision.class.isNot(nil) && revision.class.in(libraries)
            let executable: some SQL::SQL.Query.Expression<Bool> = target.kind.eq("executable") && !library
            return regular(target) || executable
        }

        static func shipped(_ target: Definition) -> some SQL::SQL.Query.Expression<Bool> {
            regular(target) && target.exposed
        }
    }

    extension Census.Target.Record {
        public var fact: Census.Target? {
            guard let kind = Package::Package.Manifest.Target.Kind(rawValue: kind) else { return nil }
            var at: Path::Path?
            if let path {
                guard let read = Census.Stored.path(path) else { return nil }
                at = read
            }
            return .init(
                package: .init(package),
                name: .init(name),
                kind: kind,
                path: at,
                files: Census.Stored.count(files),
                lines: Census.Stored.count(lines),
                gates: Census.Stored.strings(gates),
                reads: Census.Stored.strings(reads)
            )
        }

        public static func of(_ revision: Int) -> SQL::SQL.Where<Self> {
            Self.where { $0.revision.eq(revision) }
        }
    }
#endif
