#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import GitHub_API
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Tagged

    extension Census.Query {
        public struct Exceptions: Sendable {
            public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>

            public init(showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every) {
                self.visibilities = visibilities
            }
        }
    }

    extension Census.Query.Exceptions: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Exception.Held] {
            var states: [Swift.String: GitHub.API.Issue.State] = [:]
            for row in try Census.Exception.Issue.Record.fetch.all(connection, maximum: Census.Bound.fleet) {
                states[row.issue.lowercased()] = GitHub.API.Issue.State(rawValue: row.state)
            }
            var held: [Census.Exception.Held] = []
            let listed = visibilities.map(\.rawValue).sorted()
            let excepting = Census.Placement.Record.where { $0.exceptions.isNot(nil) && $0.visibility.in(listed) }
            for row in try excepting.fetch.all(connection, maximum: Census.Bound.fleet) {
                guard let placement = Census.Placement(row) else { continue }
                let repository = Census.Repository.ID(placement.repository.description)
                for exception in placement.statement.exceptions {
                    held.append(.init(repository: repository, exception: exception, state: states[exception.issue.description.lowercased()]))
                }
            }
            return held.sorted { first, second in
                if first.repository != second.repository {
                    return first.repository.underlying.utf8.lexicographicallyPrecedes(second.repository.underlying.utf8)
                }
                return first.exception.issue.description.utf8.lexicographicallyPrecedes(second.exception.issue.description.utf8)
            }
        }
    }
#endif
