#if SQL
    public import Census
    public import GitHub_API
    public import SQL
    import Tagged

    extension Census.Placement.Record.Definition {
        public var slug: some SQL::SQL.Query.Expression<Swift.String> { owner + "/" + name.lower() }
    }

    extension Census.Placement.Record {
        public static func slugs(of visibilities: Swift.Set<GitHub.API.Repository.Visibility>) -> some SQL::SQL.Statement<Swift.String> {
            let listed = visibilities.map(\.rawValue).sorted()
            return Self.where { $0.visibility.in(listed) }.select { $0.slug }
        }
    }

    extension SQL::SQL.Query.Expression where QueryValue == Swift.String {
        public func shown(to visibilities: Swift.Set<GitHub.API.Repository.Visibility>) -> some SQL::SQL.Query.Expression<Swift.Bool> {
            let lowered = lower()
            let listed = lowered.in(Census.Placement.Record.slugs(of: visibilities))
            let unplaced = !lowered.in(Census.Placement.Record.slugs(of: .every))
            return listed || (visibilities.contains(.private) && unplaced)
        }

        public func held(in run: Census.Run.ID) -> some SQL::SQL.Query.Expression<Swift.Bool> {
            lower().in(Census.Revision.Record.where { $0.id.in(Census.Run.Member.revisions(in: run)) }.select { $0.repository.lower() })
        }
    }
#endif
