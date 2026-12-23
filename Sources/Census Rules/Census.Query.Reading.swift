#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Reading: Sendable {
            public let rules: [Census.Rule]
            public let run: Census.Run.ID
            public let hidden: [Swift.String]

            public init(of rules: [Census.Rule], in run: Census.Run.ID, hiding hidden: [Swift.String] = []) {
                self.rules = rules
                self.run = run
                self.hidden = hidden
            }
        }
    }

    extension Census.Query.Reading: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Rule.Reading] {
            var packages = try Census.Rule.Reading.packages(of: run, hiding: hidden).fetch.all(connection, maximum: Census.Bound.run).map { Census.Rule.Reading.Population($0) }
            let failed = try Census.Rule.Reading.failures(of: run, hiding: hidden).fetch.all(connection, maximum: Census.Bound.run)
            packages += failed.map { Census.Rule.Reading.Population(unread: $0) }
            let forks = try Census.Rule.Reading.forks(of: run, hiding: hidden).fetch.all(connection, maximum: Census.Bound.run).map { Census.Rule.Reading.Forks($0) }
            return rules.map { Census.Rule.Reading($0, packages: packages, forks: forks) }
        }
    }
#endif
