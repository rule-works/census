#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Graph {
        public static func nodes(of run: Census.Run.ID) -> Census.Node.Statement {
            let libraries = Census.Repository.Class.libraries.map { Swift.String?.some($0.description) }
            return SQL.Expression(
                Census.Revision.Record
                    .join(Census.Run.Member.all) { r, m in m.revision.eq(r.id) && m.run.eq(run.underlying) }
                    .where { r, _ in r.class.in(libraries) }
                    .select { r, _ in Census.Node.Record.Columns(revision: r.id, package: r.repository, class: r.class ?? "") }
            )
        }

        public static func edges(of run: Census.Run.ID) -> Census.Edge.Statement {
            let edges = Census.Rule.Takes
                .where { e in !e.nested }
                .group { e in (e.source, e.target) }
                .select { e in
                    let ungated: some SQL::SQL.Query.Expression<Int> = e.ungated.max() ?? 0
                    return Census.Edge.Record.Columns(source: e.source, target: e.target, ungated: ungated)
                }
            return SQL.Expression(
                SQL::SQL.With {
                    Census.Rule.Takes.statement(in: run)
                } query: {
                    edges
                }
            )
        }

        public static func unclassed(of run: Census.Run.ID) -> Census.Node.Statement {
            SQL.Expression(
                Census.Revision.Record
                    .join(Census.Run.Member.all) { r, m in m.revision.eq(r.id) && m.run.eq(run.underlying) }
                    .where { r, _ in
                        let vends: some SQL::SQL.Query.Expression<Bool> = Census.Product.Record
                            .where { o in o.revision.eq(r.id) && o.package.eq(r.repository) && o.kind.eq("library") }
                            .exists()
                        return r.class.is(nil) && vends
                    }
                    .select { r, _ in Census.Node.Record.Columns(revision: r.id, package: r.repository, class: "") }
            )
        }

        public static func catalogued(of run: Census.Run.ID, through taking: Census.Rule.Takes.Taking = .linked) -> Census.Edge.Statement {
            let edges = Census.Rule.Takes
                .where { e in !e.nested }
                .group { e in (e.source, e.target) }
                .select { e in
                    let ungated: some SQL::SQL.Query.Expression<Int> = e.ungated.max() ?? 0
                    return Census.Edge.Record.Columns(source: e.source, target: e.target, ungated: ungated)
                }
            return SQL.Expression(
                SQL::SQL.With {
                    Census.Rule.Takes.statement(in: run, through: taking, unclassed: true)
                } query: {
                    edges
                }
            )
        }

        public static func executions(of run: Census.Run.ID) -> Census.Edge.Statement {
            let edges = Census.Rule.Takes
                .where { e in !e.nested }
                .group { e in (e.source, e.target) }
                .select { e in
                    let ungated: some SQL::SQL.Query.Expression<Int> = e.ungated.max() ?? 0
                    return Census.Edge.Record.Columns(source: e.source, target: e.target, ungated: ungated)
                }
            return SQL.Expression(
                SQL::SQL.With {
                    Census.Rule.Takes.statement(in: run, through: .executed)
                } query: {
                    edges
                }
            )
        }

        public static func uses(of run: Census.Run.ID) -> Census.Use.Statement {
            let libraries = Census.Repository.Class.libraries.map { Swift.String?.some($0.description) }
            let product = Census.Requirement.Kind.product.rawValue
            let test = "test"
            let targeted = Census.Requirement.Record
                .join(Census.Target.Record.all) { e, g in
                    let same: some SQL::SQL.Query.Expression<Bool> = g.revision.eq(e.revision) && g.package.eq(e.package)
                    return same && g.name.eq(e.target)
                }
            let depended = targeted.join(Census.Dependency.Record.all) { e, _, d in
                let same: some SQL::SQL.Query.Expression<Bool> = d.revision.eq(e.revision) && d.package.eq(e.package)
                return same && e.provider.lower().eq(d.identity)
            }
            let placed = depended.join(Census.Revision.Record.all) { _, _, d, r in r.id.eq(d.revision) && r.class.in(libraries) }
            let members = placed.where { _, _, _, r in r.id.in(Census.Run.Member.revisions(in: run)) }
            let packaged = members.join(Census.Package.Record.all) { _, _, d, _, o in
                let same: some SQL::SQL.Query.Expression<Bool> = o.revision.eq(d.revision) && o.package.eq(d.package)
                return same && !o.isFixture && !o.isNested
            }
            let origins = packaged.join(Census.Run.Member.all.as(Census.Rule.Origin.self)) { _, _, d, _, _, n in
                n.run.eq(run.underlying) && n.origin.eq(d.repository)
            }
            let taken = origins.join(Census.Revision.Record.all.as(Census.Rule.Held.self)) { _, _, d, _, _, n, t in
                let same: some SQL::SQL.Query.Expression<Bool> = t.id.eq(n.revision) && t.class.in(libraries)
                return same && t.id.neq(d.revision)
            }
            let products = taken.where { e, _, _, _, _, _, _ in e.kind.eq(product) }
            let rows = products.distinct().select { e, g, d, _, _, _, t in
                let tested: some SQL::SQL.Query.Expression<Int> = SQL::SQL.Case<Bool, Int>()
                    .when(g.kind.eq(test) || Census.Target.Record.support(g), then: 1).else(0)
                return Census.Use.Record.Columns(source: d.revision, target: t.id, within: g.name, traits: e.traits, tested: tested, product: e.name)
            }
            return SQL.Expression(rows)
        }

        public static func candidates(of run: Census.Run.ID) -> Census.Candidate.Statement {
            let standard = Census.Repository.Class.standard.rawValue
            let kinds = Census.Rule.Takes
                .join(Census.Revision.Record.all.as(Census.Rule.Holder.self)) { e, k in k.id.eq(e.source) }
            let parents = kinds.join(Census.Revision.Record.all.as(Census.Rule.Held.self)) { e, _, p in p.id.eq(e.target) }
            let kept = parents.where { e, k, p in
                let classed: some SQL::SQL.Query.Expression<Bool> = k.class.neq(standard) && p.concept.neq("")
                return !e.nested && classed
            }
            let owned = kept.where { e, k, p in Census.Rule.declares(e, concept: k.concept, enclosing: p.concept) }
            let unglued = owned.where { e, _, _ in !Census.Rule.glued(e) }
            let rows = unglued.distinct().select { e, _, p in Census.Candidate.Record.Columns(kind: e.source, parent: p.id) }
            return SQL.Expression(
                SQL::SQL.With {
                    Census.Rule.Takes.statement(in: run)
                } query: {
                    rows
                }
            )
        }

        public static func nestings(of run: Census.Run.ID) -> Census.Nesting.Statement {
            let kinds = [Census.Declaration.Kind.macro, .typealias].map(\.rawValue)
            let nested = Census.Rule.Own.where { y in !y.kind.in(kinds) && y.enclosing.neq("") && !y.claimed }
            let outermost = nested.where { y in
                let enclosing = Census.Rule.Own.all.as(Census.Rule.Held.self).where { o in
                    let same: some SQL::SQL.Query.Expression<Bool> = o.revision.eq(y.revision) && o.package.eq(y.package)
                    return same && o.concept.eq(y.enclosing)
                }
                return !enclosing.exists()
            }
            let held = outermost.join(Census.Rule.Own.all.as(Census.Rule.Holder.self)) { y, o in
                o.concept.eq(y.enclosing) && o.revision.neq(y.revision)
            }
            let rows = held.distinct().select { y, o in
                Census.Nesting.Record.Columns(revision: y.revision, package: y.package, path: y.path, holder: o.revision)
            }
            return SQL.Expression(
                SQL::SQL.With {
                    Census.Rule.Own.statement(in: run).materialized()
                } query: {
                    rows
                }
            )
        }
    }
#endif
