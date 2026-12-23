#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Copy {
        @Selection
        public struct Placed: Equatable, Sendable {
            public let repository: String
            public let package: String
            public let target: String
            public let declaration: String
            public let digest: String
            public let words: String
        }
    }

    extension Census.Copy.Placed {
        public static func repeated(in run: Census.Run.ID) -> some SQL::SQL.Statement<Self> {
            let repeated = Census.Copy.Record
                .where { $0.revision.in(Census.Run.Member.revisions(in: run)) }
                .group { $0.digest }
                .having { $0.digest.count().gt(1) }
                .select { $0.digest }
            return Census.Copy.Record
                .join(Census.Revision.Record.all) { c, r in r.id.eq(c.revision) }
                .join(Census.Run.Member.all) { _, r, m in m.revision.eq(r.id) && m.run.eq(run.underlying) }
                .where { c, _, _ in c.digest.in(repeated) }
                .select { c, r, _ in
                    Self.Columns(repository: r.repository, package: c.package, target: c.target, declaration: c.declaration, digest: c.digest, words: c.words)
                }
        }
    }

    extension Census.Copy.Place {
        public init(_ placed: Census.Copy.Placed) {
            self.init(
                repository: .init(placed.repository),
                copy: .init(package: .init(placed.package), target: .init(placed.target), declaration: placed.declaration, digest: .init(placed.digest), words: Census.Stored.strings(placed.words))
            )
        }
    }
#endif
