#if Store
    public import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        public struct Tagging: Sendable {
            public let interface: Census.Interface
            public let tag: Swift.String

            public init(_ interface: Census.Interface, as tag: Swift.String) {
                self.interface = interface
                self.tag = tag
            }
        }
    }

    extension Census.Query.Tagging: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Cardinal {
            let held = Census.Interface.Tag.Record.all.of([interface.repository])
            guard try !held.later(than: interface.at).fetch.exists(connection) else { return 0 }
            try held.delete().execute(connection)
            try Census.Interface.Tag.Entry.all.of(interface.repository).delete().execute(connection)
            try Census.Interface.Tag.Record.insertion([.init(interface, tag: tag)]).execute(connection)
            let entries = interface.entries
            let rows = entries.enumerated().map {
                Census.Interface.Tag.Entry($0.element, of: interface.repository, at: Cardinal(Swift.UInt($0.offset)))
            }
            try Census.Query.Inserting(rows).run(connection)
            if let current = try Census.Query.Interface(repository: interface.repository).run(connection), current.platform == interface.platform {
                try Census.Query.Resetting(current, since: entries).run(connection)
            }
            return Cardinal(Swift.UInt(interface.symbols.count))
        }
    }
#endif
