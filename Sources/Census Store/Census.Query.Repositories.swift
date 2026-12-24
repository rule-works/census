#if Store
    public import GitHub_API
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Repositories: Sendable {
            public let run: Census.Run.ID?

            public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>

            public init(in run: Census.Run.ID?, showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every) {
                self.run = run
                self.visibilities = visibilities
            }
        }
    }

    extension Census.Query.Repositories: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Repository.ID] {
            let latest = try Census.Run.Record.latest.fetch.one(connection).flatMap { $0 }
            guard let asked = run?.underlying ?? latest else { return [] }
            let visibilities = visibilities
            return try Census.Revision.Record.all
                .where { $0.id.in(Census.Run.Member.revisions(in: Census.Run.ID(asked))) }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                .select { $0.repository }
                .fetch.all(connection, maximum: Census.Bound.fleet)
                .map { Census.Repository.ID($0) }
        }
    }
#endif
