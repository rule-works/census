#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Thinning.Import {
        @Selection
        @Mapped(Census.Thinning.Import.self)
        public struct Record: Equatable, Sendable {
            @Convert(Census.Repository.ID.lowercased) public let repository: String
            public let target: String
            public let module: String
            @Convert(Census.Stored.counted) public let files: Int
        }
    }

    extension Census.Thinning.Import {
        public static func statement(of run: Census.Run.ID) -> some SQL::SQL.Statement<Record> {
            let classes = Census.Repository.Class.downstream.map { Swift.String?.some($0.description) }
            let revised = Census.Import.Record
                .join(Census.Revision.Record.all) { i, r in r.id.eq(i.revision) && r.class.in(classes) }
            let members = revised.join(Census.Run.Member.all) { _, r, m in m.revision.eq(r.id) && m.run.eq(run.underlying) }
            let packaged = members.join(Census.Package.Record.all) { i, _, _, o in
                let same: some SQL::SQL.Query.Expression<Bool> = o.revision.eq(i.revision) && o.package.eq(i.package)
                return same && !o.isFixture
            }
            let targeted = packaged.join(Census.Target.Record.all) { i, _, _, _, g in
                let same: some SQL::SQL.Query.Expression<Bool> = g.revision.eq(i.revision) && g.package.eq(i.package)
                return same && g.name.eq(i.target)
            }
            let built = targeted.where { _, _, _, _, g in
                let kind: some SQL::SQL.Query.Expression<Bool> = g.kind.in(["regular", "executable"])
                return kind && !Census.Target.Record.support(g)
            }
            let grouped = built.group { i, r, _, _, _ in (r.repository, i.target, i.module) }
            return grouped.select { i, r, _, _, _ in
                let files: some SQL::SQL.Query.Expression<Int> = i.files.sum() ?? 0
                return Record.Columns(repository: r.repository, target: i.target, module: i.module, files: files)
            }
        }
    }
#endif
