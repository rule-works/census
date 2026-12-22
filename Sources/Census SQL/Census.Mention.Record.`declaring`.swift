#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Mention.Record {
        public static func declaring(_ targets: [String], in run: Census.Run.ID) -> some SQL::SQL.Statement<(Int, String)> {
            Census.Target.Record
                .join(Census.Run.Member.all) { g, m in m.revision.eq(g.revision) && m.run.eq(run.underlying) }
                .join(Census.Revision.Record.all) { g, _, r in r.id.eq(g.revision) }
                .where { g, _, _ in g.name.in(targets) }
                .select { g, _, r in (g.revision, r.repository) }
        }

        public static func dependencies(in run: Census.Run.ID) -> some SQL::SQL.Statement<(Int, Int)> {
            Census.Dependency.Record
                .join(Census.Run.Member.all) { d, m in m.revision.eq(d.revision) && m.run.eq(run.underlying) }
                .join(Census.Run.Member.all.as(Census.Rule.Origin.self)) { d, _, n in
                    n.run.eq(run.underlying) && n.origin.eq(d.repository)
                }
                .select { d, _, n in (d.revision, n.revision) }
        }

        public static func writing(_ name: String, in revisions: [Int], hiding hidden: [String]) -> SQL::SQL.Where<Self> {
            Self.where { mention in
                let visible: some SQL::SQL.Query.Expression<Bool> = !Census.Revision.Record
                    .where { r in r.id.eq(mention.revision) && r.repository.lower().in(hidden) }
                    .exists()
                return mention.name.eq(name) && mention.revision.in(revisions) && visible
            }
        }

        public static func uses(
            of mentions: SQL::SQL.Where<Self>,
            limit: Cardinal,
            after: Cardinal
        ) -> some SQL::SQL.Statement<(String, String, String, String, String)> {
            mentions
                .join(Census.Revision.Record.all) { m, r in r.id.eq(m.revision) }
                .order { m, r in (r.repository, m.file) }
                .limit(Int(clamping: limit))
                .offset(Int(clamping: after))
                .select { m, r in (r.repository, m.package, m.target, m.file, m.lines) }
        }

        public static func unread(in run: Census.Run.ID) -> some SQL::SQL.Statement<String> {
            Census.Revision.Record
                .where { r in r.id.in(Census.Run.Member.revisions(in: run)) && r.reader < Census.Revision.Facts.version.underlying }
                .select { $0.repository }
        }
    }
#endif
