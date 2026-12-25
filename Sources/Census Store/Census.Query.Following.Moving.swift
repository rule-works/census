#if Store
    import Census
    import Census_Rules
    import ISO_9075_2
    import ISO_9075_3
    import SQL
    import SQL_Macros

    extension Census.Query.Following {
        struct Moving: Sendable {
            let table: Census.Query.Following.Table
            let renamed: [Census.Query.Following.Renamed]
        }
    }

    extension Census.Query.Following.Moving {
        func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) {
            let column: ISO.`9075`.`2`.Fragment = table.isSpelled ? "lower(\"repository\")" : "\"repository\""
            let names = renamed.flatMap(\.former)
                .map { name -> ISO.`9075`.`2`.Fragment in "\(bind: name)" }
                .joined(separator: ", ")
            let found = Swift.Set(
                try #sql("SELECT DISTINCT \(column) FROM \"\(raw: table.name)\" WHERE \(column) IN (\(names))", as: Swift.String.self)
                    .fetch.all(connection, maximum: Census.Bound.fleet)
            )
            for repository in renamed {
                for former in repository.former where found.contains(former) {
                    try Census.Query.Proceeding().run(connection)
                    try remove(former, held: repository.current, connection)
                    let name = table.isSpelled ? repository.spelled : repository.current
                    try #sql("UPDATE \"\(raw: table.name)\" SET \"repository\" = \(bind: name) WHERE \(column) = \(bind: former)", as: Void.self)
                        .execute(connection)
                }
            }
        }

        func remove(
            _ former: Swift.String,
            held current: Swift.String,
            _ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable
        ) throws(ISO.`9075`.`3`.Error) {
            let moved: ISO.`9075`.`2`.Fragment =
                table.isSpelled ? "lower(\"\(raw: table.name)\".\"repository\")" : "\"\(raw: table.name)\".\"repository\""
            let kept: ISO.`9075`.`2`.Fragment = table.isSpelled ? "lower(\"kept\".\"repository\")" : "\"kept\".\"repository\""
            let same = table.key
                .map { key -> ISO.`9075`.`2`.Fragment in " AND \"kept\".\"\(raw: key)\" = \"\(raw: table.name)\".\"\(raw: key)\"" }
                .joined()
            try #sql(
                "DELETE FROM \"\(raw: table.name)\" WHERE \(moved) = \(bind: former) AND EXISTS (SELECT 1 FROM \"\(raw: table.holder)\" AS \"kept\" WHERE \(kept) = \(bind: current)\(same))",
                as: Void.self
            )
            .execute(connection)
        }
    }
#endif
