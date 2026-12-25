#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.RFC {
        @Selection
        public struct Named: Equatable, Sendable {
            public let package: String
            public let later: String?
        }
    }

    extension Census.RFC.Named {
        static func members(of run: Census.Run.ID, hiding hidden: [String] = []) -> SQL::SQL.SelectOf<Census.Package.Record, Census.Run.Member> {
            Census.Package.Record
                .join(Census.Run.Member.all) { o, m in m.revision.eq(o.revision) && m.run.eq(run.underlying) }
                .where { o, _ in
                    let lowered: some SQL::SQL.Query.Expression<String> = o.package.lower()
                    return !o.isNested && !o.isFixture && lowered.like("%-rfc-%") && !lowered.in(hidden)
                }
        }

        public static func count(of run: Census.Run.ID, hiding hidden: [String]) -> some SQL::SQL.Statement<Int> {
            members(of: run, hiding: hidden).select { o, _ in o.package.count() }
        }

        public static func packages(of run: Census.Run.ID) -> some SQL::SQL.Statement<Self> {
            members(of: run)
                .join(left: Census.Placement.Record.all) { _, m, f in
                    let slug: some SQL::SQL.Query.Expression<String> = f.owner + "/" + f.name.lower()
                    return m.origin.eq(slug)
                }
                .order { o, _, _ in o.package }
                .select { o, _, f in Columns(package: o.package, later: f.later) }
        }

        public var answers: [Census.RFC.Answer] { later.flatMap(Census.Stored.answers) ?? [] }
    }
#endif
