#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Passage {
        @Selection
        public struct Placed: Equatable, Sendable {
            public let repository: String
            public let package: String
            public let target: String
            public let declaration: String
            public let kind: String
            public let digest: String
        }
    }

    extension Census.Passage.Placed {
        public static func repeated(in run: Census.Run.ID) -> some SQL::SQL.Statement<Self> {
            let repeated = Census.Passage.Record
                .where { $0.revision.in(Census.Run.Member.revisions(in: run)) }
                .group { $0.digest }
                .having { $0.digest.count().gt(1) }
                .select { $0.digest }
            return Census.Passage.Record
                .join(Census.Revision.Record.all) { p, r in r.id.eq(p.revision) }
                .join(Census.Run.Member.all) { _, r, m in m.revision.eq(r.id) && m.run.eq(run.underlying) }
                .where { p, _, _ in p.digest.in(repeated) }
                .select { p, r, _ in
                    Self.Columns(repository: r.repository, package: p.package, target: p.target, declaration: p.declaration, kind: p.kind, digest: p.digest)
                }
        }
    }

    extension Census.Passage.Place {
        public init?(_ placed: Census.Passage.Placed) {
            guard let kind = Census.Passage.Kind(rawValue: placed.kind) else { return nil }
            self.init(
                repository: .init(placed.repository),
                passage: .init(
                    package: .init(placed.package),
                    target: .init(placed.target),
                    declaration: placed.declaration,
                    kind: kind,
                    digest: .init(placed.digest)
                )
            )
        }
    }
#endif
