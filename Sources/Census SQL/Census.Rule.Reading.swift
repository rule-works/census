#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Rule.Reading {
        @Selection
        public struct Counted: Equatable, Sendable {
            public let `class`: String
            public let reader: Int
            public let packages: Int
        }

        @Selection
        public struct Failed: Equatable, Sendable {
            public let `class`: String
            public let packages: Int
        }

        @Selection
        public struct Stated: Equatable, Sendable {
            public let upstream: String?
            public let matches: String?
            public let latest: String?
            public let tagged: String?
            public let forks: Int
        }
    }

    extension Census.Rule.Reading {
        public static func packages(of run: Census.Run.ID, hiding hidden: [String]) -> some SQL::SQL.Statement<Counted> {
            Census.Package.Record
                .join(Census.Revision.Record.all) { o, r in r.id.eq(o.revision) }
                .join(Census.Run.Member.all) { _, r, m in m.revision.eq(r.id) && m.run.eq(run.underlying) }
                .where { o, r, _ in !o.isFixture && !r.repository.lower().in(hidden) }
                .group { _, r, _ in (r.class, r.reader) }
                .select { o, r, _ in Counted.Columns(class: r.class ?? "", reader: r.reader, packages: o.package.count()) }
        }

        public static func failures(of run: Census.Run.ID, hiding hidden: [String]) -> some SQL::SQL.Statement<Failed> {
            Census.Failure.Record
                .join(Census.Revision.Record.all) { f, r in r.id.eq(f.revision) }
                .join(Census.Run.Member.all) { _, r, m in m.revision.eq(r.id) && m.run.eq(run.underlying) }
                .where { f, r, _ in !f.isFixture && !r.repository.lower().in(hidden) }
                .group { _, r, _ in r.class }
                .select { f, r, _ in Failed.Columns(class: r.class ?? "", packages: f.package.count()) }
        }

        public static func forks(of run: Census.Run.ID, hiding hidden: [String]) -> some SQL::SQL.Statement<Stated> {
            let fork = Census.Repository.Class.fork.description
            let members = Census.Package.Record
                .join(Census.Run.Member.all) { o, m in m.revision.eq(o.revision) && m.run.eq(run.underlying) }
            let placed = members.join(Census.Placement.Record.all) { _, m, f in
                let slug: some SQL::SQL.Query.Expression<Swift.String> = f.owner + "/" + f.name.lower()
                let forked: some SQL::SQL.Query.Expression<Bool> = f.class.eq(fork) && !f.archived
                return m.origin.eq(slug) && forked
            }
            let shown = placed.where { o, _, f in
                let slug: some SQL::SQL.Query.Expression<Swift.String> = (f.owner + "/" + f.name).lower()
                return !o.isFixture && !slug.in(hidden)
            }
            return shown.group { _, _, f in (f.upstream, f.matches, f.latest, f.tagged) }
                .select { o, _, f in
                    Stated.Columns(upstream: f.upstream, matches: f.matches, latest: f.latest, tagged: f.tagged, forks: o.package.count())
                }
        }
    }

    extension Census.Rule.Reading.Population {
        public init(_ counted: Census.Rule.Reading.Counted) {
            self.init(
                class: Census.Repository.Class(rawValue: counted.class),
                isCurrent: counted.reader == Census.Revision.Facts.version.underlying,
                packages: .init(UInt(counted.packages))
            )
        }

        public init(unread failed: Census.Rule.Reading.Failed) {
            self.init(class: Census.Repository.Class(rawValue: failed.class), isUnread: true, packages: .init(UInt(failed.packages)))
        }
    }

    extension Census.Rule.Reading.Forks {
        public init(_ stated: Census.Rule.Reading.Stated) {
            self.init(
                upstream: stated.upstream != nil,
                matches: stated.matches != nil,
                latest: stated.latest != nil,
                tagged: stated.tagged != nil,
                forks: .init(UInt(stated.forks))
            )
        }
    }
#endif
