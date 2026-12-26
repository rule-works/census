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

        public static func writing(_ name: String, in revisions: [Int], hiding hidden: [String]) -> SQL::SQL.SelectOf<Self, Census.Mention.File> {
            let unseen = Census.Revision.Record.where { $0.repository.lower().in(hidden) }.select { $0.id }
            return Self.where { $0.name.eq(name) }
                .join(Census.Mention.File.all.of(revisions)) { mention, file in file.id.eq(mention.file) }
                .where { _, file in !file.revision.in(unseen) }
        }

        public static func total(of mentions: SQL::SQL.SelectOf<Self, Census.Mention.File>) -> some SQL::SQL.Statement<Int> {
            mentions.select { mention, _ in mention.file.count() }
        }

        public static func uses(
            of mentions: SQL::SQL.SelectOf<Self, Census.Mention.File>,
            limit: Cardinal,
            after: Cardinal
        ) -> some SQL::SQL.Statement<(String, String, String, String, String)> {
            mentions
                .join(Census.Revision.Record.all) { _, f, r in r.id.eq(f.revision) }
                .order { _, f, r in (r.repository, f.file, f.id) }
                .limit(Int(clamping: limit))
                .offset(Int(clamping: after))
                .select { m, f, r in (r.repository, f.package, f.target, f.file, m.lines) }
        }

        public static func unread(in run: Census.Run.ID) -> some SQL::SQL.Statement<String> {
            Census.Revision.Record
                .where { r in r.id.in(Census.Run.Member.revisions(in: run)) && r.reader < Census.Revision.Facts.version.underlying }
                .select { $0.repository }
        }
    }
#endif
