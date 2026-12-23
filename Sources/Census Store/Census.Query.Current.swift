#if Store
    import Census
    import ISO_9075_Call_Level_Interface
    import SQL
    import Census_Rules
    import Census_SQL

    extension Census.Query {
        struct Current: Sendable {
            static func run(
                on connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable
            ) throws(ISO.`9075`.Error) -> Census.Run.ID {
                Census.Run.ID(try Census.Run.Record.latest.fetch.one(connection).flatMap { $0 } ?? 0)
            }
        }
    }
#endif
