#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Height {
        @Selection
        public struct Taken: Equatable, Sendable {
            public let source: String
            public let target: String
        }
    }

    extension Census.Height {
        public static func packages(of run: Census.Run.ID) -> some SQL::SQL.Statement<String> {
            let top = Census.Repository.Class.downstream.map { Swift.String?.some($0.description) }
            return Census.Package.Record
                .join(Census.Revision.Record.all) { p, r in r.id.eq(p.revision) }
                .join(Census.Run.Member.all) { _, r, m in m.revision.eq(r.id) && m.run.eq(run.underlying) }
                .where { p, r, _ in
                    let apart: some SQL::SQL.Query.Expression<Bool> = !p.isNested || r.class.in(top)
                    return !p.isFixture && apart
                }
                .select { p, _, _ in p.package }
        }

        public static func remote(in run: Census.Run.ID) -> SQL.Expression<Taken> {
            let product = Census.Requirement.Kind.product.rawValue
            let libraries = Census.Repository.Class.libraries.map { Swift.String?.some($0.description) }
            let targeted = Census.Requirement.Record
                .join(Census.Target.Record.all) { e, g in
                    let same: some SQL::SQL.Query.Expression<Bool> = g.revision.eq(e.revision) && g.package.eq(e.package)
                    return same && g.name.eq(e.target)
                }
            let depended = targeted.join(Census.Dependency.Record.all) { e, _, d in
                let same: some SQL::SQL.Query.Expression<Bool> = d.revision.eq(e.revision) && d.package.eq(e.package)
                return same && e.provider.lower().eq(d.identity)
            }
            let placed = depended.join(Census.Revision.Record.all) { _, _, d, r in r.id.eq(d.revision) }
            let members = placed.where { e, g, _, r in
                let built: some SQL::SQL.Query.Expression<Bool> = Census.Target.Record.built(g, by: r, libraries: libraries)
                return e.kind.eq(product) && built && r.id.in(Census.Run.Member.revisions(in: run))
            }
            let origins = members.join(Census.Run.Member.all.as(Census.Rule.Origin.self)) { _, _, d, _, n in
                n.run.eq(run.underlying) && n.origin.eq(d.repository)
            }
            let taken = origins.join(Census.Revision.Record.all.as(Census.Rule.Held.self)) { _, _, _, _, n, t in t.id.eq(n.revision) }
            return SQL.Expression(taken.distinct().select { _, _, d, _, _, t in Taken.Columns(source: d.package, target: t.repository) })
        }

        public static func beside(in run: Census.Run.ID) -> SQL.Expression<Taken> {
            let product = Census.Requirement.Kind.product.rawValue
            let libraries = Census.Repository.Class.libraries.map { Swift.String?.some($0.description) }
            let paths = [Census.Dependency.Kind.path, .local].map(\.rawValue)
            let targeted = Census.Requirement.Record
                .join(Census.Target.Record.all) { e, g in
                    let same: some SQL::SQL.Query.Expression<Bool> = g.revision.eq(e.revision) && g.package.eq(e.package)
                    return same && g.name.eq(e.target)
                }
            let depended = targeted.join(Census.Dependency.Record.all) { e, _, d in
                let same: some SQL::SQL.Query.Expression<Bool> = d.revision.eq(e.revision) && d.package.eq(e.package)
                return same && e.provider.lower().eq(d.identity)
            }
            let placed = depended.join(Census.Revision.Record.all) { _, _, d, r in r.id.eq(d.revision) }
            let members = placed.where { e, g, d, r in
                let built: some SQL::SQL.Query.Expression<Bool> = Census.Target.Record.built(g, by: r, libraries: libraries)
                return e.kind.eq(product) && built && d.kind.in(paths) && r.id.in(Census.Run.Member.revisions(in: run))
            }
            return SQL.Expression(members.distinct().select { _, _, d, _ in Taken.Columns(source: d.package, target: d.location) })
        }
    }
#endif
